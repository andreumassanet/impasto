import json
import os
import select
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).parents[1] / "home/.config/quickshell/scripts"

# The script itself, with a made-up directory standing in for /dev.
RUN = """
import sys
sys.path.insert(0, sys.argv[1])
import privacy
privacy.NODES, privacy.DEVICES = sys.argv[2], sys.argv[2] + "/video*"
privacy.main()
"""


@unittest.skipUnless(shutil.which("inotifywait"), "inotifywait is not installed")
class HotplugTest(unittest.TestCase):
    def test_a_camera_plugged_in_later_is_watched(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            script = subprocess.Popen(
                [sys.executable, "-B", "-c", RUN, str(SCRIPTS), directory], stdout=subprocess.PIPE)
            self.addCleanup(script.wait)
            self.addCleanup(script.kill)

            def holders(wait_s: float) -> list[str] | None:
                if not select.select([script.stdout], [], [], wait_s)[0]:
                    return None
                data = os.read(script.stdout.fileno(), 4096)
                return json.loads(data.splitlines()[-1])["camera"] if data else None

            self.assertEqual(holders(5), [])
            time.sleep(0.5)
            node = Path(directory, "video9")
            node.touch()
            time.sleep(1)
            with node.open():
                self.assertEqual(len(holders(5) or []), 1)
            self.assertEqual(holders(5), [])
            # Unplugged while held, then plugged in again.
            with node.open():
                self.assertEqual(len(holders(5) or []), 1)
                node.unlink()
                self.assertEqual(holders(5), [])
            node.touch()
            time.sleep(1)
            with node.open():
                self.assertEqual(len(holders(5) or []), 1)


if __name__ == "__main__":
    unittest.main()
