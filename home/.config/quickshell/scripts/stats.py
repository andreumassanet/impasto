#!/usr/bin/env python3

# ╭──────────────────────────────────────────────────────────────────────────╮
# │                                                                          │
# │   S T A T S                                                              │
# │   one snapshot of what the machine is doing                              │
# │                                                                          │
# │   github.com/andreumassanet/impasto                                      │
# │                                                                          │
# ╰──────────────────────────────────────────────────────────────────────────╯

"""CPU, memory, disk, network and temperature from /proc and /sys.

Read from the kernel directly, so there is no locale- or version-dependent
output to parse. CPU and network are rates and need two samples.

`stats.py` prints one reading and exits. `stats.py watch <seconds>` stays
resident and prints a line per interval, so the shell can keep a history
without paying Python's start-up on every tick. The sampling interval is set
here either way, not by however often the caller happens to ask.
"""

import fcntl
import functools
import glob
import json
import os
import re
import shutil
import socket
import struct
import subprocess
import sys
import time

SAMPLE_WINDOW = 0.25
NET_CLASS = "/sys/class/net"
HWMON = "/sys/class/hwmon/hwmon*"
# The drivers that report the processor itself.
CPU_SENSORS = {"coretemp", "k10temp", "zenpower", "cpu_thermal"}

# While watching, disks and sensors are re-read only every SLOW_EVERY
# intervals: they cost about 16 ms and 4 ms, against 0.1 ms for all the rates
# together, and they barely change.
SLOW_EVERY = 10


def read(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read()
    except OSError:
        return ""


def cpu_times():
    """Busy and total jiffies for the package and for each core."""
    entries = []
    for line in read("/proc/stat").splitlines():
        if not line.startswith("cpu"):
            break
        fields = line.split()
        values = [int(value) for value in fields[1:]]
        if len(values) < 4:
            continue
        idle = values[3] + (values[4] if len(values) > 4 else 0)
        total = sum(values)
        entries.append((total - idle, total))
    return entries


def network_bytes():
    received = transmitted = 0
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, _, rest = line.partition(":")
        name = name.strip()
        # Only hardware: a VPN or a bridge carries traffic a real interface
        # already counts, and loopback never leaves the machine.
        if not os.path.exists(os.path.join(NET_CLASS, name, "device")):
            continue
        fields = rest.split()
        if len(fields) >= 9:
            received += int(fields[0])
            transmitted += int(fields[8])
    return received, transmitted


def address():
    """The IPv4 address the default route leaves by, or "" when offline."""
    for line in read("/proc/net/route").splitlines()[1:]:
        fields = line.split()
        if len(fields) > 1 and fields[1] == "00000000":
            name = fields[0]
            try:
                with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
                    # SIOCGIFADDR: the address, without parsing `ip`.
                    packed = fcntl.ioctl(probe.fileno(), 0x8915,
                                         struct.pack("256s", name[:15].encode()))
                return socket.inet_ntoa(packed[20:24])
            except OSError:
                return ""
    return ""


def memory():
    values = {}
    for line in read("/proc/meminfo").splitlines():
        key, _, rest = line.partition(":")
        parts = rest.split()
        if parts:
            values[key] = int(parts[0]) * 1024

    total = values.get("MemTotal", 0)
    available = values.get("MemAvailable", 0)
    swap_total = values.get("SwapTotal", 0)
    swap_free = values.get("SwapFree", 0)
    return {
        "total": total,
        # Total minus available, not minus free: cache and buffers are
        # reclaimable and should not count as used.
        "used": total - available,
        "swapTotal": swap_total,
        "swapUsed": swap_total - swap_free,
    }


def mounted_from():
    """The device behind every mount point."""
    devices = {}
    for line in read("/proc/self/mounts").splitlines():
        fields = line.split()
        if len(fields) > 1:
            # A space in a path is written \040.
            target = re.sub(r"\\([0-7]{3})", lambda code: chr(int(code[1], 8)), fields[1])
            devices[target] = fields[0]
    return devices


def disks():
    if not shutil.which("df"):
        return []
    try:
        result = subprocess.run(
            ["df", "-B1", "--output=size,used,avail,fstype,target"],
            capture_output=True, text=True, timeout=10,
        )
    except (OSError, subprocess.SubprocessError):
        return []

    skip = {"tmpfs", "devtmpfs", "squashfs", "overlay", "efivarfs", "ramfs",
            "iso9660", "udf", "erofs"}
    devices = mounted_from()
    entries = {}
    for line in result.stdout.splitlines()[1:]:
        # The mount point last, since it can hold spaces.
        fields = line.split(None, 4)
        if len(fields) < 5:
            continue
        size, used, available, fstype, target = fields
        if fstype in skip or not size.isdigit() or int(size) == 0 or not used.isdigit():
            continue
        # An AppImage mounts itself, always full.
        if target.startswith("/tmp/.mount_"):
            continue
        # Every btrfs subvolume reports the whole disk: one line a device,
        # under its shortest path.
        device = devices.get(target, target)
        if device in entries and len(entries[device]["target"]) <= len(target):
            continue
        entries[device] = {"target": target, "total": int(size), "used": int(used),
                           "available": int(available) if available.isdigit() else 0}
    return sorted(entries.values(), key=lambda entry: -entry["total"])


def temperature():
    """The hottest sensor that reports a plausible CPU temperature.

    Only the processor's own driver is read where there is one, since some of
    the others take tens of milliseconds to answer; else every sensor.
    """
    chips = {path: read(os.path.join(path, "name")).strip() for path in glob.glob(HWMON)}
    processor = [path for path, name in chips.items() if name in CPU_SENSORS]
    best = None
    for chip in processor or chips:
        for path in glob.glob(os.path.join(chip, "temp*_input")):
            raw = read(path).strip()
            if not raw.isdigit():
                continue
            celsius = int(raw) / 1000
            if not 5 < celsius < 125:
                continue
            label = read(path.replace("_input", "_label")).strip()
            if best is None or celsius > best["celsius"]:
                best = {"celsius": round(celsius, 1), "label": label or chips[chip]}
    return best


@functools.cache
def cpu_model() -> str:
    """The processor's name, read once: it cannot change while running."""
    for line in read("/proc/cpuinfo").splitlines():
        if line.startswith("model name"):
            return line.partition(":")[2].strip()
    return ""


def counters():
    """The raw totals a rate is the difference of, and when they were read."""
    return (time.monotonic(), cpu_times(), network_bytes())


def slow_readings():
    """The parts worth re-reading rarely: what is mounted, how hot it is, and
    the address."""
    return {"disks": disks(), "temperature": temperature(), "address": address()}


def report(before, after, slow=None):
    """One reading, with every rate measured across the two samples given."""
    if slow is None:
        slow = slow_readings()
    span = max(1e-6, after[0] - before[0])
    first_cpu, first_net = before[1], before[2]
    second_cpu, second_net = after[1], after[2]

    usages = []
    for (busy_a, total_a), (busy_b, total_b) in zip(first_cpu, second_cpu):
        jiffies = total_b - total_a
        usages.append(round((busy_b - busy_a) / jiffies * 100, 1) if jiffies > 0 else 0.0)

    load = read("/proc/loadavg").split()[:3]
    uptime = read("/proc/uptime").split()
    return {
        "cpu": {
            "total": usages[0] if usages else 0.0,
            "cores": usages[1:],
            "model": cpu_model(),
            "load": [float(value) for value in load] if len(load) == 3 else [0, 0, 0],
        },
        "memory": memory(),
        "disks": slow["disks"],
        "network": {
            "down": max(0, int((second_net[0] - first_net[0]) / span)),
            "up": max(0, int((second_net[1] - first_net[1]) / span)),
            "address": slow["address"],
        },
        "temperature": slow["temperature"],
        "uptime": int(float(uptime[0])) if uptime else 0,
    }


def idle_counter(card):
    """(milliseconds the main engine has slept, unit-free) for Intel, or None."""
    for path in ("device/tile0/gt0/gtidle/idle_residency_ms", "gt/gt0/rc6_residency_ms"):
        value = read(f"{card}/{path}").strip()
        if value.isdigit():
            return int(value)
    return None


def graphics(before, span):
    """The load of each graphics card, and the counters for the next turn.

    A card that is powered down is reported asleep and not asked: the question
    would wake it. `load` is None for one that does not say.
    """
    cards, counters_now = [], {}
    nvidia = []
    for card in sorted(glob.glob("/sys/class/drm/card[0-9]*")):
        if "-" in os.path.basename(card):
            continue
        vendor = read(f"{card}/device/vendor").strip()
        if not vendor:
            continue
        asleep = read(f"{card}/device/power/runtime_status").strip() == "suspended"
        entry = {"id": os.path.basename(card), "asleep": asleep, "load": None}
        if asleep:
            pass
        elif vendor == "0x1002":
            busy = read(f"{card}/device/gpu_busy_percent").strip()
            entry["load"] = float(busy) if busy.isdigit() else None
        elif vendor == "0x8086":
            idle = idle_counter(card)
            if idle is not None:
                counters_now[card] = idle
                entry["load"] = 0.0
                if card in before and span > 0:
                    slept = (idle - before[card]) / (span * 1000)
                    entry["load"] = round(max(0.0, min(1.0, 1 - slept)) * 100, 1)
        elif vendor == "0x10de":
            nvidia.append(entry)
        cards.append(entry)
    if nvidia and shutil.which("nvidia-smi"):
        try:
            answer = subprocess.run(
                ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"],
                capture_output=True, text=True, timeout=5).stdout.split()
        except (OSError, subprocess.SubprocessError):
            answer = []
        for entry, load in zip(nvidia, answer):
            entry["load"] = float(load) if load.isdigit() else None
    return cards, counters_now


def failed_units():
    """The services that failed, the machine's and the session's."""
    names = []
    for scope in ([], ["--user"]):
        try:
            answer = subprocess.run(
                ["systemctl", *scope, "list-units", "--failed", "--plain", "--no-legend", "--full"],
                capture_output=True, text=True, timeout=5).stdout
        except (OSError, subprocess.SubprocessError):
            continue
        names += [line.split()[0] for line in answer.splitlines() if line.split()]
    return names


def watch_details(interval):
    """What only the open panel shows, one line per interval."""
    (cards, before), last = graphics({}, 0), time.monotonic()
    # Said at once, so the panel opens with its tiles in place.
    print(json.dumps({"graphics": cards, "failed": []}), flush=True)
    failed = failed_units()
    # The first load needs two samples, close together so it is not waited for.
    wait = SAMPLE_WINDOW
    while True:
        time.sleep(wait)
        now = time.monotonic()
        cards, before = graphics(before, now - last)
        last = now
        print(json.dumps({"graphics": cards, "failed": failed}), flush=True)
        wait = interval


def snapshot():
    """A single reading, for a caller that wants one and then goes away."""
    before = counters()
    time.sleep(SAMPLE_WINDOW)
    return report(before, counters())


def watch(interval):
    """One line per interval, forever. The reader decides when to stop."""
    before = counters()
    slow = slow_readings()
    tick = 0
    while True:
        time.sleep(interval)
        after = counters()
        tick += 1
        if tick % SLOW_EVERY == 0:
            slow = slow_readings()
        print(json.dumps(report(before, after, slow)), flush=True)
        before = after


if __name__ == "__main__":
    try:
        if len(sys.argv) > 1 and sys.argv[1] == "watch":
            watch(float(sys.argv[2]) if len(sys.argv) > 2 else 3.0)
        elif len(sys.argv) > 1 and sys.argv[1] == "details":
            watch_details(float(sys.argv[2]) if len(sys.argv) > 2 else 3.0)
        else:
            print(json.dumps(snapshot()))
    except (KeyboardInterrupt, BrokenPipeError):
        # The reader closed the pipe.
        pass
    except Exception as error:  # a stats panel must never take the shell down
        sys.stderr.write(f"stats failed: {error}\n")
        print(json.dumps({}))
