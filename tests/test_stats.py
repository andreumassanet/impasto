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

def sensor(directory: str, chip: str, name: str, millidegrees: int) -> None:
    path = Path(directory, chip)
    path.mkdir()
    (path / "name").write_text(f"{name}\n")
    (path / "temp1_input").write_text(f"{millidegrees}\n")


class TemperatureTest(unittest.TestCase):
    def reading(self, *chips: tuple[str, int]) -> tuple[dict | None, list[str]]:
        opened: list[str] = []
        real_read = stats.read

        def spy(path: str) -> str:
            opened.append(path)
            return real_read(path)

        with tempfile.TemporaryDirectory() as directory:
            for index, (name, millidegrees) in enumerate(chips):
                sensor(directory, f"hwmon{index}", name, millidegrees)
            with mock.patch.object(stats, "HWMON", f"{directory}/hwmon*", create=True), \
                 mock.patch.object(stats, "read", spy):
                best = stats.temperature()
        return best, [path for path in opened if path.endswith("_input")]

    def test_only_the_processor_is_read_where_a_driver_names_it(self) -> None:
        best, inputs = self.reading(("made_controller", 90000), ("coretemp", 50000))
        self.assertEqual(best, {"celsius": 50.0, "label": "coretemp"})
        self.assertEqual(len(inputs), 1)

    def test_every_sensor_is_read_where_none_does(self) -> None:
        best, inputs = self.reading(("made_controller", 40000), ("made_board", 60000))
        self.assertEqual(best, {"celsius": 60.0, "label": "made_board"})
        self.assertEqual(len(inputs), 2)


class ModelTest(unittest.TestCase):
    def test_the_processor_is_named_from_one_read(self) -> None:
        opened: list[str] = []

        def fake(path: str) -> str:
            opened.append(path)
            return "model name : Made Up CPU\n" if path == "/proc/cpuinfo" else ""

        slow = {"disks": [], "temperature": None, "route": {}}
        sample = (0.0, [], (0, 0))
        with mock.patch.object(stats, "read", fake):
            for _ in range(3):
                self.assertEqual(stats.report(sample, sample, slow)["cpu"]["model"], "Made Up CPU")
        self.assertEqual(opened.count("/proc/cpuinfo"), 1)


if __name__ == "__main__":
    unittest.main()
