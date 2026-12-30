import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]


def test_relative_links_point_to_files_that_exist():
    broken = []
    for doc in ROOT.rglob("*.md"):
        for target in re.findall(r"\]\(([^)#\s]+)", doc.read_text(encoding="utf-8")):
            if not target.startswith(("http:", "https:", "mailto:")) and not (doc.parent / target).exists():
                broken.append(f"{doc.relative_to(ROOT)} -> {target}")
    assert broken == []
