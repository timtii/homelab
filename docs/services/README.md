# Services

Each file covers purpose, where it runs, how it's deployed, and operational notes.

| Service | Runs in | Status | Exposure | Doc |
|---|---|---|---|---|
| Pi-hole | LXC 101 `pihole-lxc` | running, starts at boot (order 1) | LAN | [pihole.md](pihole.md) |
| Nextcloud + MariaDB | LXC 100 `docker-lxc` (Docker Compose) | running, starts at boot (order 2) | *to be added* <!-- TODO(Timur): LAN only, tailnet, or public? --> | [nextcloud.md](nextcloud.md) |
| Jellyfin, Radarr, Sonarr | LXC 100 `docker-lxc` (Docker) | running, starts at boot (order 2) | LAN <!-- TODO(Timur): also remote? --> | [media-stack.md](media-stack.md) |
| Tailscale (exit node) | Proxmox host | running | tailnet | [tailscale.md](tailscale.md) |
| DuckDNS updater | Proxmox host (cron, every 5 min) | running | public DNS name | [duckdns.md](duckdns.md) |
| AI agent sandbox | LXC 200 `claude-sandbox` | running | none inbound | [ai-sandbox.md](ai-sandbox.md) |
| Minecraft server | LXC 120 `minecraft` (Docker) | **paused** (stopped, no autostart, disk kept) | was public via playit.gg | [minecraft.md](minecraft.md) |

Jellyfin, Radarr and Sonarr share one file because they serve one purpose and use the same
media mount.

A WordPress site for a small local business also ran in LXC 100 until it was decommissioned in
December 2026 (see [timeline](../timeline.md)).

After the [power-loss incident](../incidents/2026-11-power-loss-containers-not-started.md), every
production guest starts at boot, Pi-hole first.
