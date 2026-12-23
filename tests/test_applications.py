import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parents[1] / "home/.config/quickshell/scripts"))

import applications

ENTRY = "[Desktop Entry]\nType=Application\nName=Made Up\nExec=made-up\n"


class OverrideTest(unittest.TestCase):
    def test_a_hidden_override_hides_the_system_entry(self) -> None:
        for flag in ("Hidden", "NoDisplay"):
            with self.subTest(flag=flag), tempfile.TemporaryDirectory() as directory:
                user, system = Path(directory, "user"), Path(directory, "system")
                for folder, text in ((user, f"{ENTRY}{flag}=true\n"), (system, ENTRY)):
                    folder.mkdir()
                    (folder / "made-up.desktop").write_text(text)
                with mock.patch.object(applications, "APPLICATION_DIRS", [str(user), str(system)]):
                    self.assertEqual(applications.list_applications(), [])


if __name__ == "__main__":
    unittest.main()
