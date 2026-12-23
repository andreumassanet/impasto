import sys
import unittest
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parents[1] / "home/.config/quickshell/scripts"))

import weather


def answer(body: str) -> mock.Mock:
    return mock.Mock(returncode=0, stdout=body, stderr="")


class AnswerTest(unittest.TestCase):
    def test_an_unknown_place_is_told_apart(self) -> None:
        for body in ("location not found: not found\n", "Unknown location; please try ~made-up\n"):
            with mock.patch.object(weather.subprocess, "run", return_value=answer(body)):
                with self.assertRaises(weather.PlaceNotFound):
                    weather.fetch("made-up")

    def test_another_error_text_is_not_an_unknown_place(self) -> None:
        for body in ("Sorry, we are running out of queries to the weather service.\n",
                     "<html><body>502 Bad Gateway</body></html>\n"):
            with mock.patch.object(weather.subprocess, "run", return_value=answer(body)):
                with self.assertRaises(RuntimeError):
                    weather.fetch("made-up")


if __name__ == "__main__":
    unittest.main()
