# frontend

Static single-page application for `sre-vacation-panel` — schedule visibility, coverage gap alerts, and handoff acknowledgment.

## What it shows

- **Squad calendar view**: overlays on-call schedule and approved vacations on the same timeline, so a gap is visually obvious before it's even flagged by the backend.
- **Coverage gap banner**: any upcoming gap (next 14 days) for the viewer's squad is surfaced prominently, not buried in a report — this is the platform's core alert, so it gets primary visual real estate.
- **Handoff log**: outgoing/incoming engineer, context notes, acknowledgment status.

## Hosting

- **S3** bucket (private, no public access) as the origin.
- **CloudFront** distribution with **Origin Access Control (OAC)** — the bucket is not reachable directly, only through CloudFront.
- **Route 53** for the custom domain, **ACM** for the TLS certificate.
- Access logs enabled on the CloudFront distribution, shipped to a dedicated logging bucket (not the same bucket serving the app, to avoid write amplification back into the origin's own access pattern).

## Why a static SPA, not server-rendered

The frontend has no need for server-side rendering (no SEO requirement — this is an internal tool behind auth) and every meaningful piece of data (schedules, gaps, handoffs) is already served by the API. A static SPA served from CloudFront/S3 has effectively zero hosting cost at this traffic scale and no server to patch or scale.

## Status

🚧 Architecture defined. Application code not yet written — see root README status table.
