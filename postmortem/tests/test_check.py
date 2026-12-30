import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import check_postmortem as cp  # noqa: E402

EXAMPLE = next((ROOT / "examples").glob("*.md")).read_text()


def test_example_is_complete():
    assert cp.check(EXAMPLE) == []


def test_blank_templates_are_rejected():
    for name in ("incident-full", "incident-lightweight", "security-incident"):
        assert cp.check((ROOT / "templates" / f"{name}.md").read_text()), name


def test_templates_have_the_required_sections():
    for name in ("incident-full", "incident-lightweight", "security-incident"):
        found = cp.sections((ROOT / "templates" / f"{name}.md").read_text())
        assert set(cp.REQUIRED) <= set(found), name


def test_missing_section():
    assert "missing section: Impact" in cp.check(EXAMPLE.replace("## Impact", "## Effect"))


def test_action_without_date():
    assert any("due date" in p for p in cp.check(EXAMPLE.replace("| 2026-01-23 |", "| soon |")))


def test_action_without_owner():
    assert any("owner" in p for p in cp.check(EXAMPLE.replace("| checkout team |", "|  |")))


def test_no_files_is_an_error():
    assert cp.main([]) == 1
