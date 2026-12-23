#!/usr/bin/env python3

# ╭──────────────────────────────────────────────────────────────────────────╮
# │                                                                          │
# │   P R I V A C Y                                                          │
# │   which programs have the camera open · on every open and close          │
# │                                                                          │
# │   github.com/andreumassanet/impasto                                      │
# │                                                                          │
# ╰──────────────────────────────────────────────────────────────────────────╯

"""Print, as a JSON line, the programs holding a camera device open.

Usage: privacy.py

Most programs open /dev/video* themselves rather than through PipeWire, so
the device is watched with inotify and the processes holding it are found in
/proc when that changes; nothing is polled. Programs that probe every camera
(Discord does, every three seconds) open and close each one in a burst, so a
burst is waited out, and /proc is read only when the opens and closes in it
did not cancel. /dev is watched too, so a camera plugged in later gets the
same. Only this user's processes can be read, which leaves out the face unlock, run as root at the
lock screen. PipeWire and WirePlumber are reported as `pipewire`: the program
behind them is a PipeWire stream, which the shell reads itself.
"""

import ctypes
import glob
import json
import os
import select
import signal
import subprocess
import sys

NODES = "/dev"
DEVICES = "/dev/video*"
# How long the device must stay quiet before /proc is read.
SETTLE = 0.25
BROKERS = {"pipewire", "wireplumber"}


def holders(devices):
    found = set()
    for fd_dir in glob.glob("/proc/[0-9]*/fd"):
        try:
            links = [os.readlink(os.path.join(fd_dir, fd)) for fd in os.listdir(fd_dir)]
        except OSError:
            continue
        if not any(link in devices for link in links):
            continue
        pid_dir = os.path.dirname(fd_dir)
        try:
            # The camera effects relay the webcam to whoever reads the virtual
            # camera; that reader is the one to name.
            with open(os.path.join(pid_dir, "cmdline"), "rb") as source:
                if b"camera.py" in source.read():
                    continue
            with open(os.path.join(pid_dir, "comm"), encoding="utf-8") as source:
                name = source.read().strip()
        except OSError:
            continue
        found.add("pipewire" if name in BROKERS else name)
    return sorted(found)


def report(devices, last):
    now = holders(devices)
    if now != last:
        print(json.dumps({"camera": now}), flush=True)
    return now


def die_with_parent():
    """Take inotifywait down with this script when the shell stops it."""
    libc = ctypes.CDLL(None, use_errno=True)
    libc.prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG


def read_burst(stream):
    """Everything inotifywait writes until it has been quiet for SETTLE."""
    data = os.read(stream, 4096)
    if not data:
        return None
    while select.select([stream], [], [], SETTLE)[0]:
        more = os.read(stream, 4096)
        if not more:
            return None
        data += more
    return data


def inotify(events: str, line_format: str, paths: list[str]) -> subprocess.Popen:
    return subprocess.Popen(
        ["inotifywait", "-m", "-q", "-e", events, "--format", line_format, *paths],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        preexec_fn=die_with_parent)


def main():
    # `attrib`: udev opens a new node to the user only after creating it.
    nodes = inotify("create,delete,attrib", "%f", [NODES])
    last = None
    # One turn per set of cameras.
    while True:
        devices = set(glob.glob(DEVICES))
        last = report(devices, last)
        cameras = inotify("open,close", "%w %e", sorted(devices)) if devices else None
        streams = [nodes.stdout.fileno()]
        if cameras:
            streams.append(cameras.stdout.fileno())
        # Opens less closes per device; a probe leaves it as it was.
        held = dict.fromkeys(devices, 0)
        seen = dict(held)
        pending = b""
        while True:
            stream = select.select(streams, [], [])[0][0]
            burst = read_burst(stream)
            if stream == nodes.stdout.fileno():
                if burst is None:
                    return
                if any(line.startswith(b"video") for line in burst.split(b"\n")):
                    break
                continue
            if burst is None:
                # A node it may not read yet: /dev says when that changes.
                streams.remove(stream)
                continue
            *lines, pending = (pending + burst).split(b"\n")
            for line in lines:
                device, _, events = line.decode(errors="replace").partition(" ")
                if device in held:
                    held[device] += 1 if events.startswith("OPEN") else -1
            if held != seen:
                seen = dict(held)
                last = report(devices, last)
        if cameras:
            cameras.terminate()
            cameras.wait()


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        sys.exit(0)
