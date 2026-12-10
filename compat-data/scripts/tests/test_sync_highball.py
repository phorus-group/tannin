import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "..", "sync_highball.py")


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], check=True, capture_output=True, text=True).stdout.strip()


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def game(**fields):
    return json.dumps(fields, indent=2, ensure_ascii=False) + "\n"


class SyncTest(unittest.TestCase):
    def setUp(self):
        self.box = tempfile.mkdtemp()
        self.hb = os.path.join(self.box, "highball-db")
        self.data = os.path.join(self.box, "compat-data")
        os.makedirs(self.hb)
        git(self.hb, "init", "-q")
        git(self.hb, "config", "user.email", "test@example.invalid")
        git(self.hb, "config", "user.name", "test")
        write(f"{self.hb}/db/games/alpha.json", game(id="alpha", status="community", notes="Old note.", provenance="highball-db#1"))
        write(f"{self.hb}/db/games/gone.json", game(id="gone", status="community", provenance="highball-db#2"))
        write(f"{self.hb}/db/games/kept.json", game(id="kept", status="community", notes="Old.", provenance="highball-db#3"))
        write(f"{self.hb}/db/reports/alpha.jsonl", json.dumps({"issue": 1, "game_id": "alpha", "rating": "4"}) + "\n")
        write(f"{self.hb}/db/derived/x.json", "{}\n")
        git(self.hb, "add", "-A")
        git(self.hb, "commit", "-q", "-m", "base")
        self.base = git(self.hb, "rev-parse", "HEAD")

        write(f"{self.data}/games/alpha.json", game(id="alpha", status="community", notes="Tannin note.", provenance="highball-db#1"))
        write(f"{self.data}/games/gone.json", game(id="gone", status="community", provenance="highball-db#2"))
        write(f"{self.data}/games/kept.json", game(id="kept", status="community", notes="Tannin.", provenance="highball-db#3"))
        tannin_line = {"issue": 1, "source": "https://github.com/phorus-group/tannin/issues/1", "game_id": "alpha"}
        write(f"{self.data}/reports/alpha.jsonl",
              json.dumps({"issue": 1, "game_id": "alpha", "rating": "4"}) + "\n" + json.dumps(tannin_line) + "\n")
        write(f"{self.data}/highball-db-commit.txt", self.base + "\n")

        write(f"{self.hb}/db/games/alpha.json", game(id="alpha", status="verified-local", notes="New note.", provenance="highball-db#1"))
        os.remove(f"{self.hb}/db/games/gone.json")
        os.remove(f"{self.hb}/db/games/kept.json")
        write(f"{self.hb}/db/games/beta.json", '{"id": "beta", "status": "community", "provenance": "highball-db#5"}\n')
        write(f"{self.hb}/db/reports/alpha.jsonl",
              json.dumps({"issue": 1, "game_id": "alpha", "rating": "5"}) + "\n" + json.dumps({"issue": 7, "game_id": "alpha"}) + "\n")
        write(f"{self.hb}/db/reports/beta.jsonl", json.dumps({"issue": 8, "game_id": "beta"}) + "\n")
        write(f"{self.hb}/db/derived/y.json", "{}\n")
        git(self.hb, "add", "-A")
        git(self.hb, "commit", "-q", "-m", "next")
        self.head = git(self.hb, "rev-parse", "HEAD")

    def tearDown(self):
        shutil.rmtree(self.box)

    def sync(self):
        p = subprocess.run([sys.executable, SCRIPT, self.hb, self.data], capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return p.stdout

    def read(self, path):
        with open(os.path.join(self.data, path), encoding="utf-8") as f:
            return f.read()

    def test_changed_field_is_taken_and_both_changed_keeps_ours(self):
        out = self.sync()
        alpha = json.loads(self.read("games/alpha.json"))
        self.assertEqual(alpha["status"], "verified-local")
        self.assertEqual(alpha["notes"], "Tannin note.")
        self.assertIn("alpha.json notes: kept Tannin's value over highball-db\n", out)

    def test_new_game_file_is_copied_as_it_is(self):
        self.sync()
        self.assertEqual(self.read("games/beta.json"), '{"id": "beta", "status": "community", "provenance": "highball-db#5"}\n')

    def test_deleted_game_file_goes_only_when_unchanged_here(self):
        out = self.sync()
        self.assertFalse(os.path.exists(os.path.join(self.data, "games/gone.json")))
        self.assertTrue(os.path.exists(os.path.join(self.data, "games/kept.json")))
        self.assertIn("kept.json: deleted in highball-db, kept Tannin's changed file\n", out)

    def test_report_lines_are_merged_by_highball_issue(self):
        self.sync()
        lines = [json.loads(l) for l in self.read("reports/alpha.jsonl").splitlines()]
        self.assertEqual(lines[0], {"issue": 1, "game_id": "alpha", "rating": "5"})
        self.assertEqual(lines[1]["source"], "https://github.com/phorus-group/tannin/issues/1")
        self.assertEqual(lines[2], {"issue": 7, "game_id": "alpha"})
        self.assertEqual(len(lines), 3)
        self.assertEqual(self.read("reports/beta.jsonl"), json.dumps({"issue": 8, "game_id": "beta"}) + "\n")

    def test_nothing_from_derived_and_the_commit_moves(self):
        self.sync()
        for root, _, files in os.walk(self.data):
            self.assertNotIn("derived", root)
            self.assertNotIn("y.json", files)
        self.assertEqual(self.read("highball-db-commit.txt").strip(), self.head)

    def test_second_run_changes_nothing(self):
        self.sync()
        before = {p: self.read(p) for p in ("games/alpha.json", "reports/alpha.jsonl", "games/beta.json")}
        self.sync()
        self.assertEqual(before, {p: self.read(p) for p in before})


if __name__ == "__main__":
    unittest.main()
