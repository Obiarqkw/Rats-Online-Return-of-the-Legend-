import tempfile
import unittest
from pathlib import Path
from api import Store, Problem

class ServerTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.store=Store(str(Path(self.temp.name)/"test.db"))

    def test_account_and_clans(self):
        a=self.store.register("Gray Rat","a-secure-pass")["id"]
        b=self.store.register("Angel Rat","b-secure-pass")["id"]
        with self.assertRaises(Problem):
            self.store.login("Gray Rat","incorrect")
        token=self.store.login("Gray Rat","a-secure-pass")["token"]
        self.assertEqual(self.store.authenticate(token),a)
        with self.assertRaises(Problem):
            self.store.authenticate("fake")
        c=self.store.create_clan(a,"Cheese Club")["id"]
        with self.assertRaises(Problem):
            self.store.messages(b)
        self.store.join(b,c)
        self.store.messages(a,"Hello")
        self.assertEqual(self.store.messages(b)[0]["body"],"Hello")
        self.assertEqual(self.store.profile(b)["clan_id"],c)
        with self.assertRaises(Problem):
            self.store.create_clan(b,"Another")
        with self.assertRaises(Problem):
            self.store.register("gray rat","different-password")

if __name__=="__main__":
    unittest.main()
