"""Development API. Run behind HTTPS and a rate-limiting proxy before public use."""
import hashlib
import hmac
import json
import os
import re
import secrets
import sqlite3
import time
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

SCHEMA = """
CREATE TABLE IF NOT EXISTS accounts (
 id INTEGER PRIMARY KEY, name TEXT UNIQUE COLLATE NOCASE NOT NULL,
 salt TEXT NOT NULL, password TEXT NOT NULL, created INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS sessions (
 token TEXT PRIMARY KEY, account INTEGER REFERENCES accounts(id), expires INTEGER
);
CREATE TABLE IF NOT EXISTS clans (
 id INTEGER PRIMARY KEY, name TEXT UNIQUE COLLATE NOCASE NOT NULL,
 owner INTEGER REFERENCES accounts(id)
);
CREATE TABLE IF NOT EXISTS members (
 account INTEGER PRIMARY KEY REFERENCES accounts(id),
 clan INTEGER REFERENCES clans(id)
);
CREATE TABLE IF NOT EXISTS messages (
 id INTEGER PRIMARY KEY, clan INTEGER REFERENCES clans(id),
 account INTEGER REFERENCES accounts(id), body TEXT NOT NULL, created INTEGER
);
"""
class Problem(Exception):
    def __init__(self,status,message):
        self.status=status
        self.message=message

class Store:
    def __init__(self,path):
        self.path=path
        with self.db() as db:
            db.executescript(SCHEMA)

    @contextmanager
    def db(self):
        db=sqlite3.connect(self.path,timeout=10)
        db.row_factory=sqlite3.Row
        db.execute("PRAGMA foreign_keys=ON")
        try:
            yield db
            db.commit()
        except BaseException:
            db.rollback()
            raise
        finally:
            db.close()

    @staticmethod
    def digest(password,salt):
        return hashlib.scrypt(password.encode(),salt=bytes.fromhex(salt),n=16384,r=8,p=1).hex()

    @staticmethod
    def name(value):
        if not isinstance(value,str) or not re.fullmatch(r"[\w -]{3,24}",value,re.UNICODE):
            raise Problem(400,"invalid_name")
        return value

    def register(self,name,password):
        name=self.name(name)
        if not isinstance(password,str) or not 8<=len(password)<=128:
            raise Problem(400,"invalid_password")
        salt=secrets.token_hex(16)
        with self.db() as db:
            try:
                cur=db.execute("INSERT INTO accounts(name,salt,password,created) VALUES(?,?,?,?)",(name,salt,self.digest(password,salt),int(time.time())))
            except sqlite3.IntegrityError:
                raise Problem(409,"name_taken")
            return {"id":cur.lastrowid,"name":name}

    def login(self,name,password):
        name=self.name(name)
        if not isinstance(password,str) or len(password)>128:
            raise Problem(401,"invalid_credentials")
        with self.db() as db:
            row=db.execute("SELECT * FROM accounts WHERE name=?",(name,)).fetchone()
            expected=row["password"] if row else "0"*128
            actual=self.digest(password,row["salt"] if row else "0"*32)
            if not hmac.compare_digest(expected,actual) or row is None:
                raise Problem(401,"invalid_credentials")
            token=secrets.token_urlsafe(32)
            db.execute("DELETE FROM sessions WHERE expires<=?",(int(time.time()),))
            db.execute("INSERT INTO sessions VALUES(?,?,?)",(hashlib.sha256(token.encode()).hexdigest(),row["id"],int(time.time())+86400*7))
            return {"token":token,"id":row["id"],"name":row["name"]}

    def authenticate(self,token):
        if not isinstance(token,str) or len(token)>200:
            raise Problem(401,"unauthorized")
        with self.db() as db:
            row=db.execute("SELECT account FROM sessions WHERE token=? AND expires>?",(hashlib.sha256(token.encode()).hexdigest(),int(time.time()))).fetchone()
            if row is None:
                raise Problem(401,"unauthorized")
            return row["account"]

    def profile(self,uid):
        with self.db() as db:
            row=db.execute("SELECT a.id,a.name,c.id AS clan_id,c.name AS clan FROM accounts a LEFT JOIN members m ON m.account=a.id LEFT JOIN clans c ON c.id=m.clan WHERE a.id=?",(uid,)).fetchone()
            if row is None:
                raise Problem(404,"account_not_found")
            return dict(row)

    def clans(self):
        with self.db() as db:
            return [dict(r) for r in db.execute("SELECT c.id,c.name,COUNT(m.account) AS members FROM clans c LEFT JOIN members m ON m.clan=c.id GROUP BY c.id ORDER BY c.id LIMIT 100")]

    def create_clan(self,uid,name):
        name=self.name(name)
        with self.db() as db:
            db.execute("BEGIN IMMEDIATE")
            if db.execute("SELECT 1 FROM members WHERE account=?",(uid,)).fetchone():
                raise Problem(409,"already_member")
            try:
                cur=db.execute("INSERT INTO clans(name,owner) VALUES(?,?)",(name,uid))
            except sqlite3.IntegrityError:
                raise Problem(409,"name_taken")
            db.execute("INSERT INTO members VALUES(?,?)",(uid,cur.lastrowid))
            return {"id":cur.lastrowid,"name":name}

    def join(self,uid,clan):
        if type(clan) is not int:
            raise Problem(400,"invalid_clan")
        with self.db() as db:
            db.execute("BEGIN IMMEDIATE")
            if db.execute("SELECT 1 FROM members WHERE account=?",(uid,)).fetchone():
                raise Problem(409,"already_member")
            if not db.execute("SELECT 1 FROM clans WHERE id=?",(clan,)).fetchone():
                raise Problem(404,"clan_not_found")
            if db.execute("SELECT COUNT(*) FROM members WHERE clan=?",(clan,)).fetchone()[0]>=50:
                raise Problem(409,"clan_full")
            db.execute("INSERT INTO members VALUES(?,?)",(uid,clan))
            return {"clan_id":clan}

    def messages(self,uid,body=None):
        with self.db() as db:
            db.execute("BEGIN IMMEDIATE")
            row=db.execute("SELECT clan FROM members WHERE account=?",(uid,)).fetchone()
            if row is None:
                raise Problem(403,"not_a_member")
            clan=row["clan"]
            if body is not None:
                if not isinstance(body,str) or not 1<=len(body.strip())<=500:
                    raise Problem(400,"invalid_message")
                db.execute("INSERT INTO messages(clan,account,body,created) VALUES(?,?,?,?)",(clan,uid,body.strip(),int(time.time())))
            rows=db.execute("SELECT m.id,a.name,m.body,m.created FROM messages m JOIN accounts a ON a.id=m.account WHERE m.clan=? ORDER BY m.id DESC LIMIT 50",(clan,)).fetchall()
            return [dict(r) for r in reversed(rows)]

class Handler(BaseHTTPRequestHandler):
    def reply(self,status,data):
        raw=json.dumps(data,ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type","application/json; charset=utf-8")
        self.send_header("Content-Length",str(len(raw)))
        self.send_header("Cache-Control","no-store")
        self.end_headers()
        self.wfile.write(raw)

    def dispatch(self,method):
        try:
            data={}
            if method=="POST":
                try:
                    length=int(self.headers.get("Content-Length","0"))
                except ValueError:
                    raise Problem(400,"invalid_length")
                if not 0<length<=8192:
                    raise Problem(400,"invalid_length")
                try:
                    data=json.loads(self.rfile.read(length))
                except (ValueError,UnicodeError):
                    raise Problem(400,"invalid_json")
                if not isinstance(data,dict):
                    raise Problem(400,"invalid_json")
            store=self.server.store
            path=self.path.split("?",1)[0]
            if method=="GET" and path=="/health":
                return self.reply(200,{"ok":True})
            if method=="POST" and path=="/register":
                return self.reply(201,store.register(data.get("name"),data.get("password")))
            if method=="POST" and path=="/login":
                return self.reply(200,store.login(data.get("name"),data.get("password")))
            header=self.headers.get("Authorization","")
            if not header.startswith("Bearer "):
                raise Problem(401,"unauthorized")
            uid=store.authenticate(header[7:])
            if method=="GET" and path=="/profile":
                return self.reply(200,store.profile(uid))
            if method=="GET" and path=="/clans":
                return self.reply(200,store.clans())
            if method=="POST" and path=="/clans":
                return self.reply(201,store.create_clan(uid,data.get("name")))
            if method=="POST" and path=="/clans/join":
                return self.reply(200,store.join(uid,data.get("id")))
            if path=="/clans/messages":
                if method=="GET":
                    return self.reply(200,store.messages(uid))
                if method=="POST" and "body" in data and data["body"] is not None:
                    return self.reply(201,store.messages(uid,data["body"]))
            raise Problem(404,"not_found")
        except Problem as ex:
            self.reply(ex.status,{"error":ex.message})

    def do_GET(self):
        self.dispatch("GET")
    def do_POST(self):
        self.dispatch("POST")

if __name__=="__main__":
    server=ThreadingHTTPServer((os.getenv("HOST","127.0.0.1"),int(os.getenv("PORT","8080"))),Handler)
    server.store=Store(os.getenv("DATABASE","reborn.sqlite3"))
    server.serve_forever()
