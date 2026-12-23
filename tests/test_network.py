"""scripts/network.py against a stand-in nmcli: python3 -m unittest discover tests

PATH holds nothing but the stub, so the real nmcli cannot be reached.
"""

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parent.parent / "home/.config/quickshell/scripts"
sys.path.insert(0, str(SCRIPTS))
sys.dont_write_bytecode = True

import network  # noqa: E402

# Tables escape `:` and `\` as nmcli does; `-f a,b connection show ID...`
# prints one field a line and escapes nothing.
STUB = r'''
import json, os, sys

folder = os.path.dirname(os.path.abspath(sys.argv[0]))
with open(folder + "/state.json") as handle:
    state = json.load(handle)
arguments = sys.argv[1:]
ask = arguments[:1] == ["--ask"]
if ask:
    arguments = arguments[1:]
stdin = sys.stdin.read() if ask else ""
with open(folder + "/calls.jsonl", "a") as handle:
    handle.write(json.dumps({"argv": sys.argv[1:], "stdin": stdin}) + "\n")

def escape(value):
    return value.replace("\\", "\\\\").replace(":", "\\:")

def save():
    with open(folder + "/state.json", "w") as handle:
        json.dump(state, handle)

profiles = state["profiles"]
if arguments[:2] == ["-t", "-f"] and arguments[3:5] == ["connection", "show"]:
    fields, rest = arguments[2].split(","), arguments[5:]
    if fields[0] == "connection.uuid":
        for profile in profiles:
            if profile["uuid"] in rest:
                print("connection.uuid:" + profile["uuid"])
                print("802-11-wireless.ssid:" + profile["ssid"])
                print()
    else:
        for profile in profiles:
            if "--active" in rest and not profile.get("active"):
                continue
            row = {"UUID": profile["uuid"], "NAME": profile["name"], "TYPE": "802-11-wireless"}
            print(":".join(escape(row[field]) for field in fields))
elif arguments[-3:] == ["device", "wifi", "list"]:
    for ssid in state["range"]:
        print(f" :{escape(ssid)}:70:WPA2")
elif arguments[:3] == ["device", "wifi", "connect"]:
    ssid = arguments[3]
    password = stdin.rstrip("\n") if ask else (arguments[5] if arguments[4:5] == ["password"] else "")
    if not any(profile["ssid"] == ssid for profile in profiles):
        profiles.append({"uuid": "new", "name": ssid, "ssid": ssid})
        save()
    if ssid in state["open"] or password == state["password"]:
        sys.exit(0)
    asked = f"Passwords or encryption keys are required to access the wireless network '{ssid}'."
    if ssid in state["broken"]:
        # Asked once, then a failure that is not about the password.
        print(asked if ask else "")
        print("Error: Connection activation failed: IP configuration could not be reserved.", file=sys.stderr)
        sys.exit(4)
    if ask:
        # Refused: NetworkManager asks again, stdin is spent and nmcli exits.
        print(asked)
        print(asked)
        sys.exit(1)
    print("Error: Connection activation failed: Secrets were required, but not provided.", file=sys.stderr)
    sys.exit(4)
elif arguments[:1] == ["connection"] and arguments[1] in ("down", "delete"):
    kind, value = arguments[2], arguments[3]
    matches = [profile for profile in profiles if profile["uuid" if kind == "uuid" else "name"] == value]
    if not matches:
        sys.exit(10)
    if arguments[1] == "delete":
        profiles.remove(matches[0])
    else:
        matches[0]["active"] = False
    save()
else:
    sys.exit(2)
'''

COLON = r"Cafe: the\back room"


class NetworkTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)
        stub = self.folder / "nmcli"
        stub.write_text(f"#!{sys.executable}\n{STUB}")
        stub.chmod(0o755)
        self.environment = {"PATH": str(self.folder)}
        self.write_state(
            range=[COLON, "Home Net", "Library", "Open Air"],
            open=["Open Air"],
            broken=["Library"],
            password="right pass:word",
            profiles=[{"uuid": "one", "name": "my router", "ssid": "Home Net", "active": True},
                      {"uuid": "two", "name": "work", "ssid": COLON}],
        )

    def write_state(self, **state: object) -> None:
        (self.folder / "state.json").write_text(json.dumps(state))

    def profiles(self) -> list[str]:
        state = json.loads((self.folder / "state.json").read_text())
        return [profile["uuid"] for profile in state["profiles"]]

    def calls(self) -> list[dict]:
        return [json.loads(line) for line in (self.folder / "calls.jsonl").read_text().splitlines()]

    def run_script(self, *arguments: str, stdin: str = "") -> subprocess.CompletedProcess:
        return subprocess.run(
            [sys.executable, "-B", str(SCRIPTS / "network.py"), *arguments],
            input=stdin, capture_output=True, text=True, timeout=20, env=self.environment,
        )

    def test_saved_is_matched_by_ssid_not_profile_name(self) -> None:
        listed = json.loads(self.run_script("list").stdout)
        known = {network["ssid"]: network["known"] for network in listed}
        self.assertEqual(known, {COLON: True, "Home Net": True, "Library": False, "Open Air": False})

    def test_disconnect_and_forget_find_the_profile_by_ssid(self) -> None:
        self.assertEqual(self.run_script("disconnect", "Home Net").returncode, 0)
        self.assertIn(["connection", "down", "uuid", "one"], [call["argv"] for call in self.calls()])
        self.assertEqual(self.run_script("disconnect", "Library").returncode, 1)
        self.assertEqual(self.run_script("forget", COLON).returncode, 0)
        self.assertEqual(self.profiles(), ["one"])

    def test_password_goes_over_stdin_never_in_the_arguments(self) -> None:
        self.write_state(range=["New"], open=[], broken=[], password="right pass:word", profiles=[])
        result = self.run_script("connect", "New", stdin="right pass:word\n")
        self.assertEqual(result.returncode, 0)
        self.assertEqual(self.profiles(), ["new"])
        self.assertNotIn("right pass:word", json.dumps([call["argv"] for call in self.calls()]))
        self.assertIn("right pass:word\n", [call["stdin"] for call in self.calls()])

    def test_open_network_is_not_asked_for_a_password(self) -> None:
        self.assertEqual(self.run_script("connect", "Open Air", stdin="\n").returncode, 0)
        self.assertNotIn("--ask", json.dumps([call["argv"] for call in self.calls()]))

    def test_wrong_password_leaves_no_new_profile(self) -> None:
        self.write_state(range=["New"], open=[], broken=[], password="right",
                         profiles=[{"uuid": "one", "name": "New", "ssid": "Other"}])
        self.assertEqual(self.run_script("connect", "New", stdin="wrong\n").returncode, 2)
        self.assertEqual(self.profiles(), ["one"])

    def test_profile_from_before_the_attempt_is_kept(self) -> None:
        self.assertEqual(self.run_script("connect", "Home Net", stdin="wrong\n").returncode, 2)
        self.assertEqual(self.run_script("connect", COLON).returncode, 2)
        self.assertEqual(self.profiles(), ["one", "two"])

    def test_other_failure_is_not_called_a_wrong_password(self) -> None:
        self.assertEqual(self.run_script("connect", "Library", stdin="guess\n").returncode, 1)
        self.assertEqual(self.profiles(), ["one", "two"])

    def test_timeout_also_removes_the_new_profile(self) -> None:
        run = subprocess.run

        def slow_connect(command: list[str], **options: object) -> subprocess.CompletedProcess:
            result = run(command, **options)
            if "connect" in command:
                raise subprocess.TimeoutExpired(command, 60)
            return result

        with mock.patch.dict(os.environ, self.environment, clear=True), \
                mock.patch.object(network.subprocess, "run", slow_connect):
            self.assertEqual(network.connect("Library", "guess"), 1)
        self.assertEqual(self.profiles(), ["one", "two"])


if __name__ == "__main__":
    unittest.main()
