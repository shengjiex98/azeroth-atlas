import base64
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
import sys
import unittest
from unittest import mock

from tools import journey_summary


def summary(name, exported):
    header = f"H|1|{name}|Realm|Human|Warrior|Alliance|7|{exported}|x\nrest"
    return "RSJ1." + base64.urlsafe_b64encode(header.encode()).decode()


def run(*args):
    out = StringIO()
    with mock.patch.object(sys, "argv", ["journey_summary.py", *args]), redirect_stdout(out):
        journey_summary.main()
    return out.getvalue().strip()


class JourneySummaryTest(unittest.TestCase):
    def setUp(self):
        self.tmp = TemporaryDirectory()
        self.old, self.new = summary("Old", 100), summary("New", 200)
        self.path = Path(self.tmp.name) / "Rosetta.lua"
        self.path.write_text(
            'RosettaDB = { ["characters"] = {\n'
            f'  ["Old-Realm"] = {{ ["summary"] = "{self.old}" }},\n'
            f'  ["New-Realm"] = {{ ["summary"] = "{self.new}" }},\n'
            '} }\n')

    def tearDown(self):
        self.tmp.cleanup()

    def test_exported_at_reads_the_header(self):
        self.assertEqual(journey_summary.exported_at(self.new), 200)

    def test_latest_picks_the_newest_export(self):
        self.assertEqual(run(str(self.path), "--latest"), self.new)

    def test_name_prefix_finds_a_character(self):
        self.assertEqual(run(str(self.path), "old"), self.old)


if __name__ == "__main__":
    unittest.main()
