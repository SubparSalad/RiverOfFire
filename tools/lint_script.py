#!/usr/bin/env python3
"""Lint the game script in script/.

Checks, for every chapter file (every .md under script/ except README.md and
continuity.md):
  1. It starts with a level-1 heading.
  2. It has a Sources box: a line starting with "> **Sources.**".
  3. Every [S] tag sits on a line that also carries a verse reference
     (for example "Rev 9:1" or "Num 16:31-33").
  4. No tag is followed directly by "(" (Markdown would turn it into a link).
  5. Numbered choices under a "> **CHOICE**" line count 1, 2, 3 without gaps.
  6. Every speaker ("**NAME:**" at the start of a line) is listed in
     script/speakers.txt.
Exits 1 and prints every problem if any check fails.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "script"
SKIP = {"README.md", "continuity.md"}
REF = re.compile(
    r"\b(?:[1-3] ?)?(?:Gen|Exod|Lev|Num|Deut|Josh|Judg|Ruth|Sam|Kgs|Chr|Ezra|Neh|Esth|Job|Pss?|Prov|Eccl|Song|Isa|Jer|Lam|Ezek|Dan|Hos|Joel|Amos|Obad|Jonah|Mic|Nah|Hab|Zeph|Hag|Zech|Mal|Matt|Mark|Luke|John|Acts|Rom|Cor|Gal|Eph|Phil|Col|Thess|Tim|Titus|Phlm|Heb|Jas|Pet|Jude|Rev)\.? \d+(?::\d+)?"
)
SPEAKER = re.compile(r"^(?:> )?\*\*([A-Z0-9][A-Z0-9 '’.\-?&]*?)(?: \([^)]*\))?:\*\*")
CHOICE_ITEM = re.compile(r"^> (\d+)\. ")


def main() -> int:
    speakers_file = ROOT / "speakers.txt"
    allowed = set()
    if speakers_file.exists():
        for line in speakers_file.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                allowed.add(line)
    problems = []
    files = sorted(p for p in ROOT.rglob("*.md") if p.name not in SKIP)
    if not files:
        problems.append("no chapter files found under script/")
    for path in files:
        rel = path.relative_to(ROOT.parent)
        lines = path.read_text(encoding="utf-8").splitlines()
        if not lines or not lines[0].startswith("# "):
            problems.append(f"{rel}:1: chapter must start with a '# ' heading")
        if not any(l.startswith("> **Sources.**") for l in lines):
            problems.append(f"{rel}: missing a '> **Sources.**' box")
        in_choice = False
        expect = 1
        for n, line in enumerate(lines, 1):
            if "[S]" in line and not REF.search(line):
                problems.append(f"{rel}:{n}: [S] tag without a verse reference on the same line")
            if re.search(r"\[[STG]\]\(", line):
                problems.append(f"{rel}:{n}: a tag followed directly by '(' renders as a link")
            if line.startswith("> **CHOICE**"):
                in_choice, expect = True, 1
                continue
            if in_choice:
                m = CHOICE_ITEM.match(line)
                if m:
                    if int(m.group(1)) != expect:
                        problems.append(f"{rel}:{n}: choice numbered {m.group(1)}, expected {expect}")
                    expect = int(m.group(1)) + 1
                elif not line.startswith(">"):
                    if expect == 1:
                        problems.append(f"{rel}:{n}: CHOICE with no numbered options")
                    in_choice = False
            m = SPEAKER.match(line)
            if m and allowed and m.group(1) not in allowed:
                problems.append(f"{rel}:{n}: unknown speaker '{m.group(1)}' (add it to script/speakers.txt if it is real)")
    for p in problems:
        print(p)
    count = len(files)
    words = sum(len(p.read_text(encoding="utf-8").split()) for p in files)
    if problems:
        print(f"FAILED: {len(problems)} problem(s) in {count} chapter files")
        return 1
    print(f"OK: {count} chapter files, {words} words")
    return 0


if __name__ == "__main__":
    sys.exit(main())
