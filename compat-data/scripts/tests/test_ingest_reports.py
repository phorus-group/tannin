import copy
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "..", "ingest_reports.py")
DATA = os.path.abspath(os.path.join(HERE, "..", ".."))
with open(os.path.join(HERE, "fixtures", "issues.json"), encoding="utf-8") as f:
    ISSUES = json.load(f)


def issue(number):
    return copy.deepcopy(next(i for i in ISSUES if i["number"] == number))


class IngestTest(unittest.TestCase):
    def setUp(self):
        self.box = tempfile.mkdtemp()
        self.data = os.path.join(self.box, "compat-data")
        os.makedirs(os.path.join(self.data, "reports"))
        os.symlink(os.path.join(DATA, "games"), os.path.join(self.data, "games"))

    def tearDown(self):
        shutil.rmtree(self.box)

    def run_ingest(self, issues):
        path = os.path.join(self.box, "issues.json")
        out = os.path.join(self.box, "result.json")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(issues, f)
        p = subprocess.run([sys.executable, SCRIPT, path, self.data, out], capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        with open(out, encoding="utf-8") as f:
            return json.load(f)

    def lines(self, game):
        path = os.path.join(self.data, "reports", f"{game}.jsonl")
        if not os.path.exists(path):
            return []
        with open(path, encoding="utf-8") as f:
            return [json.loads(l) for l in f if l.strip()]

    def test_form_issue_is_written_with_its_link(self):
        result = self.run_ingest([issue(1707)])
        self.assertEqual([w["number"] for w in result["written"]], [1707])
        [line] = self.lines("beamng-drive")
        self.assertEqual(line["source"], "https://github.com/gauthierpiarrette/highball-db/issues/1707")
        self.assertEqual(line["issue"], 1707)
        self.assertEqual(line["game_id"], "beamng-drive")
        self.assertEqual(line["steam_appid"], "284160")
        self.assertEqual(line["rating"], "5")
        self.assertEqual(line["renderer"], "d3dmetal")
        self.assertEqual(line["date"], issue(1707)["created_at"])
        self.assertNotIn("user", line)

    def test_settings_keep_their_lines(self):
        self.run_ingest([issue(1691)])
        [line] = self.lines("counter-strike-2")
        self.assertEqual(line["settings"].splitlines()[0], "mode d3dmetal, sync msync, Windows win10, scale 96 dpi")
        self.assertEqual(len(line["settings"].splitlines()), 3)
        self.assertEqual(line["version"], "0.10.29")
        self.assertEqual(line["session"], "Played for 160 min through Highball.")

    def test_tannin_form_labels_are_read(self):
        i = issue(1691)
        i["html_url"] = "https://github.com/tannin-app/tannin/issues/3"
        i["body"] = ("### Game or launcher\n\nCounter-Strike 2\n\n### Steam app id\n\n730\n\n### Rating\n\n"
                     "4 Playable with small problems\n\n### Graphics mode\n\ndxmt\n\n### Chip\n\nApple M4\n\n"
                     "### macOS version\n\n27.2.1\n\n### Tannin version\n\n2026.12.1\n\n### Notes\n\n_No response_\n")
        self.run_ingest([i])
        [line] = self.lines("counter-strike-2")
        self.assertEqual((line["steam_appid"], line["rating"], line["renderer"], line["version"], line["notes"]),
                         ("730", "4", "dxmt", "2026.12.1", None))

    def test_unmatched_game_stays_open_with_a_comment(self):
        result = self.run_ingest([issue(1651)])
        self.assertEqual(result["written"], [])
        [entry] = result["no_game"]
        self.assertEqual(entry["number"], 1651)
        self.assertTrue(entry["comment"].startswith(
            'This report was not added because no game file in `compat-data/games` matches "QueensDomain".\n\n'))
        self.assertTrue(entry["comment"].endswith(
            "Edit the issue and add the line `game_id: <id>` with the id of the right game file. "
            "The report is checked again on the next run."))
        self.assertEqual(os.listdir(os.path.join(self.data, "reports")), [])

    def test_several_names_tried_are_joined_with_or(self):
        i = issue(1651)
        i["title"] = "Totally Unknown: Game"
        [entry] = self.run_ingest([i])["no_game"]
        self.assertIn('matches "QueensDomain" or "Totally Unknown: Game" or "Totally Unknown".', entry["comment"])

    def test_game_id_line_in_the_issue_places_it(self):
        i = issue(1651)
        i["body"] += "\n\ngame_id: queens-domain\n"
        self.run_ingest([i])
        [line] = self.lines("queens-domain")
        self.assertEqual(line["resolved_via"], "maintainer")

    def test_issue_already_on_main_is_closed_and_not_written_twice(self):
        self.run_ingest([issue(1707)])
        result = self.run_ingest([issue(1707)])
        self.assertEqual(result["written"], [])
        [entry] = result["close"]
        self.assertEqual(entry["number"], 1707)
        self.assertIn("compat-data/reports/beamng-drive.jsonl", entry["comment"])
        self.assertEqual(len(self.lines("beamng-drive")), 1)

    def test_highball_line_with_the_same_number_is_another_issue(self):
        path = os.path.join(self.data, "reports", "beamng-drive.jsonl")
        with open(path, "w", encoding="utf-8") as f:
            f.write(json.dumps({"issue": 1707, "game_id": "beamng-drive", "ingested_by": "workflow"}) + "\n")
        result = self.run_ingest([issue(1707)])
        self.assertEqual([w["number"] for w in result["written"]], [1707])
        self.assertEqual(len(self.lines("beamng-drive")), 2)

    def test_pull_request_is_skipped(self):
        pull = issue(1691)
        pull["pull_request"] = {"url": "https://api.github.com/repos/o/r/pulls/1691"}
        self.assertEqual(self.run_ingest([pull]), {"written": [], "close": [], "no_game": [], "unlabel": []})

    def test_labelled_issue_that_still_fits_no_game_gets_nothing(self):
        labelled = issue(1651)
        labelled["labels"].append({"name": "report-no-game"})
        self.assertEqual(self.run_ingest([labelled]), {"written": [], "close": [], "no_game": [], "unlabel": []})

    def test_labelled_issue_that_now_fits_a_game_is_added_and_unlabelled(self):
        labelled = issue(1651)
        labelled["labels"].append({"name": "report-no-game"})
        labelled["body"] += "\n\ngame_id: queens-domain\n"
        result = self.run_ingest([labelled])
        self.assertEqual([w["number"] for w in result["written"]], [1651])
        self.assertEqual(result["unlabel"], [1651])
        self.assertEqual(len(self.lines("queens-domain")), 1)


if __name__ == "__main__":
    unittest.main()
