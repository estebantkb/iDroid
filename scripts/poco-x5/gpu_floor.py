#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""gpu_floor.py [LOG...]: which Vulkan driver gpu-host took, and what the others lack.

Reads gpu-host.log / gpu-probe.log (from the app's files/, see collect-logs.sh) and prints the
driver gpu-host took (it listened), then, per refused driver (Qualcomm's, Turnip, the 1.3
adapter), the features and limits metal2vulkan's floor asked for and did not get. With no
argument it reads the newest work/poco-x5/logs-*/gpu-host.log.
Exit status: 0 when a driver was taken, 1 when every one was refused, 2 when no log was found.
"""
import glob
import os
import re
import sys

# "reims-vgpu: <device>: the device is below the runtime's floor: it lacks <a>; <b>; ..."
# The MTLCreateSystemDefaultDevice line repeats it in parentheses: skipped, it says nothing new.
# The driver gpu-host tries next: its own line names it; the first try is the system's driver.
DRIVER = re.compile(r"libidroid_vulkan: the driver \S*/(?P<lib>[^/\s]+)")
NAMES = {"libvulkan_freedreno.so": "Turnip", "libvulkan_panfrost.so": "PanVK"}
FLOOR = re.compile(r"reims-vgpu: (?P<dev>.+?): the device is below the runtime's floor: it lacks (?P<lacks>.+)$")


def scan(lines):
    """Walks gpu-host's tries in order: yields (driver label, line) for every line.

    A try starts with the system's driver; a driver line (Turnip, PanVK) or the 1.3 adapter's
    line names the next one, and "no graphics device" ends a try.
    """
    current = "system driver"
    for line in lines:
        line = line.rstrip("\n")
        m = DRIVER.search(line)
        if m:
            lib = m.group("lib")
            current = f"{NAMES[lib]} ({lib})" if lib in NAMES else lib
        elif "gpu-host: Vulkan through the 1.3 adapter" in line:
            current = "1.3 adapter"
        yield current, line
        if "gpu-host: no graphics device" in line:
            current = "system driver"


def parse(lines):
    """Device name -> list of what it lacks, the last report of each device winning.

    The 1.3 adapter shows the system's device under the same name: its reports are kept apart
    as "<device> (1.3 adapter)".
    """
    out = {}
    for driver, line in scan(lines):
        if "MTLCreateSystemDefaultDevice" in line:
            continue
        m = FLOOR.search(line)
        if m:
            dev = m.group("dev") + (" (1.3 adapter)" if driver == "1.3 adapter" else "")
            out[dev] = [x.strip() for x in m.group("lacks").split(";") if x.strip()]
    return out


def accepted(lines):
    """The driver gpu-host took (the one it was trying when it listened), or None."""
    taken = None
    for driver, line in scan(lines):
        if "gpu-host: listening on" in line:
            taken = driver
    return taken


def closest(report):
    """The refused driver missing the fewest things, as (device, lacks), or None."""
    if not report:
        return None
    return min(report.items(), key=lambda kv: len(kv[1]))


def newest_log(root):
    logs = sorted(glob.glob(os.path.join(root, "work/poco-x5/logs-*/gpu-host.log")), key=os.path.getmtime)
    return logs[-1:] if logs else []


def main(argv):
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    paths = argv[1:] or newest_log(root)
    if not paths:
        print("gpu_floor: no log; run scripts/poco-x5/collect-logs.sh first", file=sys.stderr)
        return 2
    lines = []
    for p in paths:
        with open(p, errors="replace") as f:
            lines += f.readlines()
    taken = accepted(lines)
    report = parse(lines)
    print(f"Taken: {taken}" if taken else "Taken: none (iOS draws on the CPU)")
    if not report:
        return 0 if taken else 1
    print("Refused:")
    for dev, lacks in sorted(report.items(), key=lambda kv: len(kv[1])):
        print(f"{dev}: lacks {len(lacks)}")
        for x in lacks:
            print(f"  - {x}")
    if taken:
        return 0
    dev, lacks = closest(report)
    print(f"\nClosest: {dev} ({len(lacks)} missing)")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
