#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""gpu_floor.py [LOG...]: what each Vulkan driver still lacks for metal2vulkan's floor.

Reads gpu-probe.log / gpu-host.log (from the app's files/, see collect-logs.sh) and prints,
per driver (Qualcomm's, Turnip, the 1.3 adapter), the features and limits the runtime asked
for and did not get. With no argument it reads the newest work/poco-x5/logs-*/gpu-probe.log.
Exit status: 0 when no driver was refused, 1 when one was, 2 when no log was found.
"""
import glob
import os
import re
import sys

# "reims-vgpu: <device>: the device is below the runtime's floor: it lacks <a>; <b>; ..."
# The MTLCreateSystemDefaultDevice line repeats it in parentheses: skipped, it says nothing new.
FLOOR = re.compile(r"reims-vgpu: (?P<dev>.+?): the device is below the runtime's floor: it lacks (?P<lacks>.+)$")


def parse(lines):
    """Device name -> list of what it lacks, the last report of each device winning."""
    out = {}
    for line in lines:
        line = line.rstrip("\n")
        if "MTLCreateSystemDefaultDevice" in line:
            continue
        m = FLOOR.search(line)
        if m:
            out[m.group("dev")] = [x.strip() for x in m.group("lacks").split(";") if x.strip()]
    return out


def closest(report):
    """The refused driver missing the fewest things, as (device, lacks), or None."""
    if not report:
        return None
    return min(report.items(), key=lambda kv: len(kv[1]))


def newest_log(root):
    logs = sorted(glob.glob(os.path.join(root, "work/poco-x5/logs-*/gpu-probe.log")))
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
    report = parse(lines)
    if not report:
        print("No driver refused by the runtime's floor.")
        return 0
    for dev, lacks in sorted(report.items(), key=lambda kv: len(kv[1])):
        print(f"{dev}: lacks {len(lacks)}")
        for x in lacks:
            print(f"  - {x}")
    dev, lacks = closest(report)
    print(f"\nClosest: {dev} ({len(lacks)} missing)")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
