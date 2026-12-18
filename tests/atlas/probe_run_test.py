from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest import mock

from tools import probe_run


class SavedPathTest(unittest.TestCase):
    def test_finds_the_only_account(self):
        with TemporaryDirectory() as tmp:
            account = Path(tmp) / "WTF/Account/123#1"
            (account / "SavedVariables").mkdir(parents=True)
            with mock.patch.object(probe_run, "SRV", Path(tmp)):
                self.assertEqual(probe_run.saved_path(), account / "SavedVariables/!FuncProbe.lua")

    def test_rejects_several_accounts(self):
        with TemporaryDirectory() as tmp:
            for name in ("1#1", "2#1"):
                (Path(tmp) / "WTF/Account" / name / "SavedVariables").mkdir(parents=True)
            with mock.patch.object(probe_run, "SRV", Path(tmp)):
                with self.assertRaises(SystemExit):
                    probe_run.saved_path()


if __name__ == "__main__":
    unittest.main()
