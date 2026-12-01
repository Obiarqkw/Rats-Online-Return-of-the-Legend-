# Independent server foundation

Development API, not the original game's server and not production-ready.
Run `python server/api.py` from the repository root. Tests: `python -m unittest discover -s server -p 'test_*.py'`.
SQLite persists accounts, expiring hashed session tokens, clan membership and messages. Clan messages are accessible only to members. Passwords are salted and hashed with scrypt. No real-money payments.
Endpoints: GET /health, POST /register, POST /login, GET /profile, GET or POST /clans, POST /clans/join, GET or POST /clans/messages. Authenticated endpoints require Authorization: Bearer <token>.
The Godot client is not yet connected. Before Internet deployment add HTTPS, abuse protection, moderation, backups and server-authoritative game state. No fake rankings or tournaments are provided. Do not expose this development HTTP listener directly to the Internet.
