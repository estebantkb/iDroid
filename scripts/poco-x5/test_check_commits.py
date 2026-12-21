# SPDX-License-Identifier: GPL-3.0-or-later
"""Tests for check_commits.py: run with  python3 -I scripts/poco-x5/test_check_commits.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_commits  # noqa: E402

GOOD = """gpu: pin the hottest frame threads on 2 P-core SoCs

EN: gpu-host pins reims-vgpu.wind and m2v-submit to the A78 cores.

ES: gpu-host fija reims-vgpu.wind y m2v-submit en los núcleos A78.

Signed-off-by: Esteban <e@example.com>
"""


class SpanishTest(unittest.TestCase):
    def test_en_and_es_sections_pass(self):
        self.assertEqual(check_commits.problems(GOOD), [])

    def test_english_only_lacks_es(self):
        msg = "gpu: fix\n\nEN: fixes it.\n\nSigned-off-by: A <a@b>\n"
        self.assertEqual(check_commits.problems(msg), ["no 'ES:' section (Spanish)"])

    def test_spanish_only_lacks_en(self):
        msg = "gpu: fix\n\nES: lo arregla.\n\nSigned-off-by: A <a@b>\n"
        self.assertEqual(check_commits.problems(msg), ["no 'EN:' section (English)"])

    def test_empty_section_does_not_count(self):
        msg = "gpu: fix\n\nEN: fixes it.\n\nES:\n\nSigned-off-by: A <a@b>\n"
        self.assertEqual(check_commits.problems(msg), ["no 'ES:' section (Spanish)"])

    def test_section_text_may_start_on_the_next_line(self):
        msg = "gpu: fix\n\nEN:\n- fixes it\n\nES:\n- lo arregla\n\nSigned-off-by: A <a@b>\n"
        self.assertEqual(check_commits.problems(msg), [])

    def test_subject_too_long(self):
        msg = "gpu: " + "x" * 80 + "\n\nEN: a\n\nES: b\n"
        self.assertEqual(check_commits.problems(msg), ["subject longer than 72 characters"])

    def test_fixup_commits_are_skipped(self):
        self.assertEqual(check_commits.problems("fixup! gpu: fix\n"), [])


class MergeTest(unittest.TestCase):
    def test_merge_commits_are_skipped(self):
        self.assertTrue(check_commits.skipped("Merge remote-tracking branch 'upstream/main' into dev\n", parents=2))
        self.assertFalse(check_commits.skipped(GOOD, parents=1))


if __name__ == "__main__":
    unittest.main()
