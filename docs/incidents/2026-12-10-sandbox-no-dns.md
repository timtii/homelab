# Postmortem: AI sandbox has no DNS

| | |
|---|---|
| **Date** | 10 December 2026 |
| **Duration** | one evening |
| **Severity** | low: only the new, not yet used sandbox container was affected |
| **Status** | resolved (symptom); likely root cause fixed 11 Dec 2026 |

## Summary

While setting up the new AI agent sandbox, **LXC 200 `claude-sandbox`**, package installs hung.
The container had a working network connection but couldn't resolve any names. Setting an
explicit public nameserver on the container fixed it. The most likely root cause, found the next
day, was that **Pi-hole had been down since a power loss** two to three weeks earlier.

## Impact

- LXC 200 couldn't install packages or reach anything by name until the fix.
- No other guest was affected *by this fix*. The underlying Pi-hole outage had a much bigger
  impact; that's covered in the [power-loss postmortem](2026-11-power-loss-containers-not-started.md).

## Timeline (10 Dec 2026)

| Step | What I saw / did |
|---|---|
| 1 | `apt` hangs at `Connecting to archive.ubuntu.com`. |
| 2 | Layer by layer: `ping 1.1.1.1` **works**, so the link, IP address and routing to the internet are fine. |
| 3 | Name lookups fail: `Temporary failure in name resolution`. So the problem is DNS, not the network. |
| 4 | Set an explicit nameserver for the container: `pct set 200 --nameserver 1.1.1.1`. |
| 5 | Name resolution works; setup continues. |
| next day | The host snapshot shows Pi-hole (LXC 101) stopped since the power loss. |

## Root cause

**Likely:** the container got its DNS server via DHCP on `vmbr0`, that DNS server was Pi-hole, and
Pi-hole was down. The container had a network path to everything except a working resolver.

This is *likely* rather than *confirmed* because I didn't capture `/etc/resolv.conf` inside the
container before applying the fix. Still open:

- confirm that the router's DHCP hands out Pi-hole as DNS server;
- if it does, find out why other LAN devices didn't obviously lose DNS during those weeks (e.g. a
  secondary DNS server handed out by the router).

## Fix

```bash
pct set 200 --nameserver 1.1.1.1
```

The sandbox now uses Cloudflare's public resolver directly. That's a deliberate trade-off: the
sandbox doesn't depend on Pi-hole anymore, but its lookups aren't filtered by Pi-hole either.

## Prevention

- The real cause, Pi-hole not starting after a reboot, is fixed with autostart and a start order
  (see the [power-loss postmortem](2026-11-power-loss-containers-not-started.md#fix)).
- The [container-has-no-dns runbook](../runbooks/container-has-no-dns.md) now starts with *"is the
  resolver itself up?"* before changing container settings.
- Monitoring (next step) would have shown Pi-hole as down long before this.

## Same night, unrelated: SSH "didn't work"

Later that night, SSH to the server's LAN address failed. The cause was simple: I was on a phone
hotspot, not on my home network, so the LAN address wasn't reachable from where I was. Connecting
to the host's **Tailscale** address instead worked straight away. That is exactly what the
Tailscale setup is for.

## Lessons

- **Debug layer by layer.** Link → IP → routing → DNS → service. `ping` to an IP succeeding while
  names fail points straight at DNS and saves time on everything below it.
- **Ask why the resolver is broken, not just how to avoid it.** Switching to `1.1.1.1` was a
  valid workaround, but it hid that Pi-hole was down. The next time a dependency fails, I check the
  dependency first.
- **Know which network you're on.** A LAN address only works from the LAN; the tailnet address
  works from anywhere.
