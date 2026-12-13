# Timeline: the build journey

How the homelab grew, including the parts that didn't work.

## Why build a home server

Two reasons. First, **hands-on experience**: I study computer science with a focus on
cybersecurity, and running real systems teaches things a lecture can't. Second, **privacy**: I
want to host my own services instead of depending on big cloud providers.

## April 2026: hardware, Proxmox, first services

All in the same month:

- **Hardware.** Bought all parts used on Kleinanzeigen, about €140 in total: Intel i3-10100,
  16 GB DDR4, 256 GB SSD, 2 TB HDD. Assembled it myself; the build and first boot went smoothly.
  See [hardware.md](hardware.md).
- **Proxmox VE** on the SSD (LVM: root, swap, LVM-thin `local-lvm` for guests); the 2 TB HDD
  added as storage `HDD-Speicher` for bulk data. The host runs Proxmox VE 9.1 today.
  <!-- TODO(Timur): which version did you install in April, and have you upgraded since? -->
- **First services:**
  - Pi-hole in its own LXC: network-wide DNS filtering.
  - Docker LXC with Nextcloud (+ MariaDB) and the media stack (Jellyfin, Radarr, Sonarr), data on
    the HDD via bind mounts.
  - A WordPress site for a small local business.

## Early in the project: hardening

- SSH hardening (key-only login) and UFW on the host (default-deny for incoming traffic) were
  among the first things I set up. See [security.md](security.md).
  <!-- TODO(Timur): month -->

## Later in 2026: remote access, take 1: WireGuard (abandoned)

- Tried a self-hosted WireGuard server.
- I couldn't get a port forwarded on the ISP router (Speedport Smart 4), so the server was never
  reachable from outside.
- Abandoned it. See [ADR 0001](decisions/0001-tailscale-over-wireguard.md).
  <!-- TODO(Timur): month -->

## Remote access, take 2: Tailscale

- Installed Tailscale on the Proxmox host and made it an **exit node** for me and friends, who
  are members of my tailnet. Tailscale needs no inbound port, so the router problem didn't matter
  any more.
  <!-- TODO(Timur): month; and did DuckDNS come with WireGuard or later? -->

## Minecraft server

- LXC 120 with `itzg/minecraft-server` and a playit.gg tunnel agent, so no port forwarding was
  needed. **Paused** as of December 2026 (container stopped, disk kept).
  <!-- TODO(Timur): month it was set up -->

## Late November 2026: power loss (incident)

- The power cable was pulled by accident. The host came back right away, but the Pi-hole and
  Docker LXCs had no autostart and stayed down for 2–3 weeks without me noticing.
  [Postmortem](incidents/2026-11-power-loss-containers-not-started.md).

## 10 December 2026: AI agent sandbox

- Unprivileged LXC 200 for AI coding agents, with a clean baseline snapshot to roll back to.
  See [ADR 0004](decisions/0004-unprivileged-sandbox-for-ai-agents.md).
- The same evening the new container couldn't resolve names: the second incident, most likely a
  consequence of the first. [Postmortem](incidents/2026-12-10-sandbox-no-dns.md).

## 11 December 2026: recovery and clean-up

- Found the stopped containers, started them, and set autostart with a start order (Pi-hole
  first). All Docker services came back on their own.
- **Decommissioned the WordPress site** (no longer needed): removed its containers, network,
  volumes, the compose folder and a plaintext credentials file.
- Minecraft paused.

## Now and next

**Current state:** Pi-hole, Nextcloud, the media stack and the AI sandbox are running; Minecraft
is paused. The next steps are listed in the [README](../README.md#next-steps).
