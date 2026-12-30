#!/usr/bin/env python3
"""Check that a finished post-mortem has the essential parts.

Usage: python3 scripts/check_postmortem.py examples/*.md
"""
import re
import sys

REQUIRED = ["Summary", "Impact", "Timeline", "Root cause and contributing factors", "Action items"]


def sections(text):
    parts = re.split(r"^## +(.+?) *$", text, flags=re.M)
    return dict(zip(parts[1::2], parts[2::2]))


def rows(body):
    table = [line for line in body.splitlines() if line.startswith("|")]
    return [[c.strip() for c in line.strip("|").split("|")] for line in table[2:]]


def check(text):
    found = sections(text)
    problems = [f"missing section: {n}" for n in REQUIRED if n not in found]
    problems += [f"empty section: {n}" for n in REQUIRED if n in found and not found[n].strip()]
    if re.search(r"^# .*<.+>", text, flags=re.M):
        problems.append("the title still has a placeholder")
    actions = rows(found.get("Action items", ""))
    if "Action items" in found and not actions:
        problems.append("no action items")
    for row in actions:
        if len(row) < 4 or not row[0] or not row[2]:
            problems.append(f"action without description or owner: {row}")
        elif not re.fullmatch(r"\d{4}-\d{2}-\d{2}", row[3]):
            problems.append(f"action without due date (YYYY-MM-DD): {row[0]}")
    return problems


def main(paths):
    failed = False
    for path in paths:
        with open(path, encoding="utf-8") as handle:
            problems = check(handle.read())
        print(f"{'FAIL' if problems else 'ok  '} {path}")
        for problem in problems:
            print(f"     - {problem}")
        failed = failed or bool(problems)
    return 1 if failed or not paths else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
