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

    def test_needs_the_data_folder(self):
        with mock.patch.object(probe_run, "SRV", None):
            with self.assertRaises(SystemExit):
                probe_run.saved_path()


class AddonDirTest(unittest.TestCase):
    def test_points_at_the_checkouts_addon(self):
        self.assertEqual(probe_run.addon_dir().parts[-3:], ("Interface", "AddOns", "!FuncProbe"))


if __name__ == "__main__":
    unittest.main()
