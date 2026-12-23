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

class NetworkTest(unittest.TestCase):
    def test_only_interfaces_with_a_device_are_counted(self) -> None:
        names = ("lo", "made_eth", "made_vpn", "made_bridge")
        table = "header\nheader\n" + "".join(
            f"{name}: 1000 0 0 0 0 0 0 0 500 0 0 0 0 0 0 0\n" for name in names)
        with tempfile.TemporaryDirectory() as directory:
            for name in names:
                Path(directory, name).mkdir()
            Path(directory, "made_eth", "device").mkdir()
            with mock.patch.object(stats, "read", return_value=table), \
                 mock.patch.object(stats, "NET_CLASS", directory, create=True):
                self.assertEqual(stats.network_bytes(), (1000, 500))


if __name__ == "__main__":
    unittest.main()
