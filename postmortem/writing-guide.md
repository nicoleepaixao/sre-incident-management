# Writing guide

## When to write one

| Severity | Meaning | Template | Due |
|---|---|---|---|
| SEV1 | Service down or data exposed | full or security | draft in 2 working days |
| SEV2 | Major function degraded | full or security | draft in 3 working days |
| SEV3 | Minor impact with workaround | lightweight | 5 working days |
| SEV4 | No customer impact, useful lesson | lightweight | optional |

## Blameless language

| Instead of | Write |
|---|---|
| Someone deployed a bad config | A configuration change reached production without a check that would reject it |
| The engineer forgot to test | No automated test covered this path |
| This should have been obvious | The dashboard did not show the signal |

## Good action items

- One verb and one result that can be checked.
- One owner and one date.
- At least one that helps detect sooner and one that limits the damage, not only prevention.
- Tracked where the team already tracks work.

## Review meeting

1. Read the summary and impact.
2. Walk the timeline and fill the gaps.
3. Discuss causes before actions.
4. Agree owners and dates.
5. Publish where others can find it.
