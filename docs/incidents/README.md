# Incidents

Blameless postmortems of things that went wrong. Each one has the same structure: summary,
impact, timeline, root cause, fix, prevention, lessons. The point is to change the system, not to
assign blame (and in a one-person homelab, the person to blame would be me anyway).

| Date | Incident | Duration | Severity |
|---|---|---|---|
| late Nov – 11 Dec 2026 | [Power loss: two containers didn't come back](2026-11-power-loss-containers-not-started.md) | 2–3 weeks unnoticed | high (most services down) |
| 10 Dec 2026 | [AI sandbox has no DNS](2026-12-10-sandbox-no-dns.md) | one evening | low (one new container) |

The two are connected: the DNS failure was most likely a symptom of the first incident, and I
only fixed the symptom at the time.

Severity scale used here: **high** = several services or private data affected, **medium** = one
service down for users, **low** = only affects me / a non-production guest.
