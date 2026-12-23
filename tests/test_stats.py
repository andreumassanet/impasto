import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parents[1] / "home/.config/quickshell/scripts"))

import stats


class DisksTest(unittest.TestCase):
    def test_a_mount_point_with_spaces_is_listed(self) -> None:
        output = ("Mounted on 1B-blocks Used Type\n"
                  "/ 100 50 ext4\n"
                  "/run/media/made-up/My Disk  200  20 vfat\n")
        with mock.patch.object(stats.shutil, "which", return_value="df"), \
             mock.patch.object(stats.subprocess, "run", return_value=mock.Mock(stdout=output)):
            targets = [disk["target"] for disk in stats.disks()]
        self.assertEqual(targets, ["/run/media/made-up/My Disk", "/"])


if __name__ == "__main__":
    unittest.main()
