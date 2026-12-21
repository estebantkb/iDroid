# SPDX-License-Identifier: GPL-3.0-or-later
"""Tests for same_screen.py: whether two screenshots show the same iOS page."""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

try:
    from PIL import Image, ImageDraw
except ImportError:  # the CI runner may not have Pillow: same_screen.py needs it too
    Image = None

if Image is not None:
    import same_screen


def page(path, color, blocks, hand=0, bar=(0, 0, 0)):
    """A fake 108x240 screenshot: a background, icon blocks, a status bar and a clock hand."""
    im = Image.new("RGB", (108, 240), color)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 107, 11), fill=bar)
    for x, y in blocks:
        d.rectangle((x, y, x + 16, y + 16), fill=(250, 250, 250))
    d.line((60, 100, 60 + hand, 92), fill=(200, 0, 0))
    im.save(path)


@unittest.skipIf(Image is None, "Pillow is not installed")
class SameScreenTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def path(self, name):
        return os.path.join(self.dir.name, name)

    def test_identical_pages_are_the_same(self):
        page(self.path("a.png"), (30, 30, 60), [(10, 40), (40, 40), (70, 40)])
        page(self.path("b.png"), (30, 30, 60), [(10, 40), (40, 40), (70, 40)])
        self.assertTrue(same_screen.same(self.path("a.png"), self.path("b.png")))

    def test_a_moving_clock_hand_and_status_bar_still_match(self):
        page(self.path("a.png"), (30, 30, 60), [(10, 40), (40, 40), (70, 40)], hand=0)
        page(self.path("b.png"), (30, 30, 60), [(10, 40), (40, 40), (70, 40)], hand=8,
             bar=(255, 255, 255))
        self.assertTrue(same_screen.same(self.path("a.png"), self.path("b.png")))

    def test_another_page_differs(self):
        page(self.path("home.png"), (30, 30, 60), [(10, 40), (40, 40), (70, 40), (10, 80)])
        page(self.path("widgets.png"), (10, 10, 10), [(10, 120), (40, 160), (70, 200)])
        self.assertFalse(same_screen.same(self.path("home.png"), self.path("widgets.png")))

    def test_different_sizes_are_compared_scaled(self):
        page(self.path("a.png"), (30, 30, 60), [(10, 40), (40, 40)])
        Image.open(self.path("a.png")).resize((216, 480)).save(self.path("big.png"))
        self.assertTrue(same_screen.same(self.path("a.png"), self.path("big.png")))

    def test_main_exit_codes(self):
        page(self.path("a.png"), (30, 30, 60), [(10, 40)])
        page(self.path("b.png"), (200, 200, 200), [(70, 200)])
        self.assertEqual(same_screen.main([self.path("a.png"), self.path("a.png")]), 0)
        self.assertEqual(same_screen.main([self.path("a.png"), self.path("b.png")]), 1)
        self.assertEqual(same_screen.main([self.path("a.png")]), 2)


if __name__ == "__main__":
    unittest.main()
