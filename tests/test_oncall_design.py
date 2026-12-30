"""The schedules and escalation times in Terraform must match what the handbook promises."""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
TF = (ROOT / "pagerduty/terraform/main.tf").read_text(encoding="utf-8")
HANDBOOK = (ROOT / "on-call/handbook.md").read_text(encoding="utf-8")


def block(kind, name):
    start = TF.index(f'resource "{kind}" "{name}"')
    return TF[start:TF.index("\n}\n", start)]


def rotation(name):
    body = block("pagerduty_schedule", name)
    return (re.search(r'rotation_virtual_start\s*=\s*"([^"]+)"', body).group(1),
            re.findall(r'users\["([^"]+)"\]\.id', body))


def delays(name):
    return [int(v) for v in re.findall(r"escalation_delay_in_minutes\s*=\s*(\d+)", block("pagerduty_escalation_policy", name))]


def test_primary_and_secondary_are_never_the_same_person():
    (start_1, first), (start_2, second) = rotation("primary"), rotation("secondary")
    assert start_1 == start_2, "rotations must change at the same moment"
    assert len(first) == len(second)
    assert all(a != b for a, b in zip(first, second))


def test_handbook_states_the_real_escalation_times():
    d1, d2, d3 = delays("p1_p2")
    for minutes in (d1, d1 + d2, d1 + d2 + d3):
        assert f"**{minutes} min:**" in HANDBOOK
    p1, p2 = delays("p3")
    for minutes in (p1, p1 + p2):
        assert f"**{minutes} min:**" in HANDBOOK


def test_incidents_never_resolve_on_their_own():
    assert not re.search(r"auto_resolve_timeout\s*=\s*\d", TF)
