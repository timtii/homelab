# Postmortem: power loss, two containers didn't come back

| | |
|---|---|
| **Date** | late November 2026 (power loss) to 11 December 2026 (fixed) |
| **Duration** | about 2–3 weeks, unnoticed for nearly all of it |
| **Severity** | high: DNS filtering and every Docker service were down |
| **Status** | resolved; follow-ups open (monitoring, UPS) |

## Summary

The server lost power when its power cable was pulled by accident. I switched it back on right
away, and the Proxmox host booted normally. But two of the four containers, **LXC 101
`pihole-lxc`** and **LXC 100 `docker-lxc`**, didn't have *start at boot* enabled, so they stayed
stopped. Nothing told me, and I didn't notice for two to three weeks.

## Impact

- **Pi-hole (LXC 101)** down: no DNS filtering, and anything that used Pi-hole as its resolver had
  no DNS. The [sandbox DNS incident](2026-12-10-sandbox-no-dns.md) was most likely one consequence.
- **LXC 100** down, and with it every Docker service inside: **Nextcloud** (with its MariaDB),
  **Jellyfin, Radarr, Sonarr**, and the WordPress site that still ran there at the time (it has
  since been decommissioned, see [timeline](../timeline.md)).
- **No data loss.** The containers' disks were intact; the containers simply weren't running.
- Not affected: the Proxmox host and Tailscale (remote access and exit node), and LXC 120
  `minecraft`, which had `onboot: 1`.

## Timeline

| When | What happened |
|---|---|
| late Nov 2026 | Power cable pulled by accident; the server goes down hard. |
| right after | I power it back on. The host, Tailscale and LXC 120 come back. LXC 100 and 101 stay stopped. Nothing alerts. |
| 10 Dec 2026 | Setting up the new AI sandbox (LXC 200), name resolution fails inside it. I work around it with a public resolver ([separate postmortem](2026-12-10-sandbox-no-dns.md)). The underlying cause stays hidden. |
| 11 Dec 2026 | A read-only snapshot of the host, taken to write this documentation, lists LXC 100 and 101 as **stopped**. |
| 11 Dec 2026 | Both containers started. All Docker services come back on their own thanks to their restart policies. Autostart and a start order configured. |

**Time to detect:** about 2–3 weeks. **Time to fix once noticed:** same day.

## Root cause

LXC 100 and 101 were created without **`onboot: 1`** (*Start at boot*). Proxmox only starts guests
automatically after a host boot if that flag is set. Before the power loss they were running
because they had been started by hand, and a manual start looks exactly the same as an automatic
one until the host reboots.

Contributing factors:

- **No monitoring or alerting.** Nothing checked whether the services were up, so the outage was
  silent.
- **No UPS.** A pulled cable (or a power cut) means an immediate, unclean shutdown.
- **Pi-hole as a single point of failure** for DNS, so one stopped container affected other
  systems.

A side effect that confused me at first: in the host snapshot, `lsblk` didn't show the root disks
of LXC 100 and 101 at all. That looked like missing disks, but `lsblk` only lists *activated*
logical volumes, and the thin volumes of stopped guests can be inactive. `lvs` lists them
regardless, so that's the command to use when checking whether a guest's disk exists.

## Fix

1. Started both containers. Docker's restart policies brought every service back without manual
   steps.
2. Enabled *start at boot* with a **start order**, so DNS comes up before the services that may
   need it:

   | Order | Guest | Config (`/etc/pve/lxc/<id>.conf`) |
   |---|---|---|
   | 1 | LXC 101 `pihole-lxc` | `onboot: 1`, `startup: order=1,up=30` |
   | 2 | LXC 100 `docker-lxc` | `onboot: 1`, `startup: order=2` |

   ```bash
   pct set 101 --onboot 1 --startup order=1,up=30
   pct set 100 --onboot 1 --startup order=2
   grep -H -E 'onboot|startup' /etc/pve/lxc/10[01].conf   # verify
   ```

   In Proxmox, `up=` is the delay *after* a guest has started before the **next** guest in the
   order is started. So `up=30` sits on Pi-hole and gives it 30 seconds to come up before
   `docker-lxc` starts.

## Prevention

| Action | Status |
|---|---|
| `onboot` + start order on LXC 100 and 101 | **done** (11 Dec 2026; checked in the host config on 13 Dec) |
| `--onboot 1` is part of the [add-a-service runbook](../runbooks/add-a-service.md) | done (was already in the runbook, now with a reason) |
| Check `onboot` of every guest in the [server-is-down](../runbooks/server-is-down.md) and [updates](../runbooks/updates.md) runbooks | done |
| **Monitoring and alerting** (e.g. Uptime Kuma) so a stopped service is noticed in minutes, not weeks | next step |
| **UPS** so a short power cut doesn't take the server down at all | next step |
| Fallback DNS so Pi-hole isn't a single point of failure | possible improvement |

## Lessons

- **Services can fail silently.** "The host is up" told me nothing about the services. Without
  monitoring, the only alert was me happening to look.
- **A manual start hides a missing autostart.** Settings that only matter on reboot need to be
  tested by rebooting, before an unplanned reboot tests them for me.
- **Restart policies worked.** Once the containers ran, Docker brought every service back by
  itself. Configuring that properly early on paid off here.
- **Fixing a symptom can hide the cause.** The DNS problem the night before was a visible symptom
  of this outage. I fixed it locally and moved on, so the real problem stayed hidden for another
  day.
