#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""same_screen.py BEFORE.png AFTER.png: whether two screenshots show the same iOS page.

bench-gpu.sh takes one as the drags start and one as they end: the drags go to the next page and
back, so a run whose drags all took ends where it began. One that missed a drag ends a page off
(on the one-page Home Screen, in Today View), and its numbers are another screen's.
Both are reduced to small greyscale pictures, the status bar left out (its clock and battery
change), and compared pixel by pixel: a moving clock hand changes a few, another page most.
Exit 0: the same page; 1: another; 2: usage. Needs Pillow.
"""
import sys

from PIL import Image, ImageChops, ImageStat

SIZE = (54, 120)  # a tenth or less of a phone screen, keeping its shape
STATUS_BAR = 0.05  # the top twentieth: the clock, signal and battery
THRESHOLD = 12.0  # mean absolute difference, 0-255: a clock hand is ~1, another page 30 or more


def small(path):
    im = Image.open(path).convert("L")
    w, h = im.size
    return im.crop((0, int(h * STATUS_BAR), w, h)).resize(SIZE)


def difference(before, after):
    return ImageStat.Stat(ImageChops.difference(small(before), small(after))).mean[0]


def same(before, after):
    return difference(before, after) < THRESHOLD


def main(argv):
    if len(argv) != 2:
        print(__doc__.strip().splitlines()[0], file=sys.stderr)
        return 2
    d = difference(argv[0], argv[1])
    ok = d < THRESHOLD
    print(f"{'same page' if ok else 'ANOTHER PAGE'} (difference {d:.1f}, threshold {THRESHOLD})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
