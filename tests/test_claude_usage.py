import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parents[1] / "home/.config/quickshell/scripts"))

import claude_usage


def reply_line(message_id: str, request_id: str) -> str:
    return json.dumps({
        "type": "assistant",
        "timestamp": "2026-01-01T10:00:00.000Z",
        "requestId": request_id,
        "message": {"id": message_id, "usage": {"input_tokens": 10, "output_tokens": 5}},
    }) + "\n"


def totals(entry: dict) -> list[int]:
    return [sum(column) for column in zip(*entry["buckets"].values())]


class ScanTest(unittest.TestCase):
    def setUp(self) -> None:
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.transcript = Path(directory.name) / "made-up.jsonl"

    def append(self, text: str) -> None:
        with self.transcript.open("a") as handle:
            handle.write(text)

    def test_a_reply_written_over_several_lines_counts_once(self) -> None:
        self.append(reply_line("msg_a", "req_a") * 3 + reply_line("msg_b", "req_b"))
        self.assertEqual(totals(claude_usage.scan(self.transcript, {})), [30, 2])

    def test_a_reply_split_between_two_scans_counts_once(self) -> None:
        self.append(reply_line("msg_a", "req_a"))
        entry = claude_usage.scan(self.transcript, {})
        self.append(reply_line("msg_a", "req_a"))
        entry = claude_usage.scan(self.transcript, json.loads(json.dumps(entry)))
        self.assertEqual(totals(entry), [15, 1])

    def test_a_line_read_half_written_is_counted_when_complete(self) -> None:
        line = reply_line("msg_a", "req_a")
        self.append(line[:-20])
        entry = claude_usage.scan(self.transcript, {})
        self.assertEqual(entry["buckets"], {})
        self.append(line[-20:])
        self.assertEqual(totals(claude_usage.scan(self.transcript, entry)), [15, 1])


class TokenTest(unittest.TestCase):
    def test_the_token_is_never_on_a_command_line(self) -> None:
        refused = mock.Mock(returncode=1, stdout="")
        with mock.patch.object(claude_usage.subprocess, "run", return_value=refused) as run:
            claude_usage.from_usage("made-up-token")
            claude_usage.from_headers("made-up-token")
        self.assertEqual(run.call_count, 2)
        for call in run.call_args_list:
            command = call.args[0]
            self.assertNotIn("made-up-token", " ".join(command))
            self.assertEqual(command[command.index("@-") - 1], "-H")
            self.assertEqual(call.kwargs["input"], "authorization: Bearer made-up-token\n")


if __name__ == "__main__":
    unittest.main()
