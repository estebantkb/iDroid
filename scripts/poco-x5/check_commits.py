#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""check_commits.py BASE HEAD: every commit in BASE..HEAD says what it did in English and Spanish.

The fork's convention (docs/poco-x5/METODOLOGIA.md, "Commits"): a subject of at most 72
characters in English, then an "EN:" section and an "ES:" section, then the Signed-off-by trailer
(checked by upstream's scripts/check-pr-hygiene.py). Merge commits (upstream syncs) and fixup!/
squash! commits (squashed before merging) are skipped. Exit status 1 when a commit falls short.
"""
import re
import subprocess
import sys

TAG = re.compile(r"^(EN|ES):\s*(.*)$")
TRAILER = re.compile(r"^[A-Za-z-]+: .+<.+>$")
NAMES = {"EN": "English", "ES": "Spanish"}


def section_has_text(lines, i, rest):
    if rest.strip():
        return True
    nxt = lines[i + 1] if i + 1 < len(lines) else ""
    return bool(nxt.strip()) and not TAG.match(nxt) and not TRAILER.match(nxt)


def problems(message):
    """What the message lacks, as short English phrases; [] when it is fine."""
    lines = message.splitlines()
    if not lines or lines[0].startswith(("fixup!", "squash!", "amend!")):
        return []
    out = []
    if len(lines[0]) > 72:
        out.append("subject longer than 72 characters")
    found = set()
    for i, line in enumerate(lines[1:], start=1):
        m = TAG.match(line)
        if m and section_has_text(lines, i, m.group(2)):
            found.add(m.group(1))
    for tag in ("EN", "ES"):
        if tag not in found:
            out.append(f"no '{tag}:' section ({NAMES[tag]})")
    return out


def skipped(message, parents):
    return parents > 1


def commits(base, head):
    shas = subprocess.run(["git", "rev-list", "--reverse", f"{base}..{head}"],
                          check=True, capture_output=True, text=True).stdout.split()
    for sha in shas:
        raw = subprocess.run(["git", "show", "-s", "--format=%P%x00%B", sha],
                             check=True, capture_output=True, text=True).stdout
        parents, body = raw.split("\0", 1)
        yield sha, len(parents.split()), body


def main(argv):
    if len(argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    bad = 0
    for sha, parents, body in commits(argv[1], argv[2]):
        if skipped(body, parents):
            continue
        p = problems(body)
        subject = body.splitlines()[0] if body.strip() else ""
        if p:
            bad += 1
            print(f"{sha[:10]} {subject}\n  - " + "\n  - ".join(p))
    if bad:
        print(f"\n{bad} commit(s) do not follow docs/poco-x5/METODOLOGIA.md (\"Commits\"): "
              "reword them (git rebase -i) with EN: and ES: sections.")
        return 1
    print("commits: ok (EN/ES)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
