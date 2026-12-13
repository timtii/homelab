# ADR 0003: Run Docker inside unprivileged LXCs, not on the Proxmox host

- **Status:** Accepted
- **Date:** April 2026 (when the first services were set up)

## Context

Several services (Nextcloud, Jellyfin, Radarr, Sonarr, the Minecraft server) are easiest to
deploy as Docker images; Nextcloud and its database are a **Docker Compose** project. Docker has
to run *somewhere*: on the Proxmox host, in a VM, or in an LXC.

## Options

1. **Docker on the Proxmox host.** Not supported by Proxmox. Docker rewrites iptables/nftables
   rules and can collide with Proxmox networking and its firewall, and a misbehaving container
   affects the hypervisor directly.
2. **Docker in a VM.** The cleanest isolation and the officially recommended route, but it
   costs a full kernel and a fixed RAM reservation.
3. **Docker in an unprivileged LXC** with `features: nesting=1` (plus `keyctl=1` where needed).
   Light, and still keeps Docker off the host.

## Decision

Option 3: Docker runs inside **unprivileged LXCs with nesting enabled**:

- LXC 100 `docker-lxc`: Nextcloud and the media stack (`nesting=1`)
- LXC 120 `minecraft`: Minecraft server + playit agent (`nesting=1,keyctl=1`), currently paused
- LXC 200 `claude-sandbox`: Docker for the AI agents (`nesting=1,keyctl=1`), see [ADR 0004](0004-unprivileged-sandbox-for-ai-agents.md)

## Consequences

- The Proxmox host stays a clean hypervisor; I can rebuild a Docker LXC without touching it.
- Separate Docker LXCs for different trust levels: the internet-facing Minecraft server doesn't
  share a Docker daemon with Nextcloud.
- **Not officially supported** by Proxmox, which recommends VMs for Docker. Some Proxmox or
  Docker updates have broken Docker-in-LXC setups in the past (e.g. around AppArmor, cgroups
  or the overlay storage driver), so Docker LXCs need a check after every host upgrade
  (part of the [updates runbook](../runbooks/updates.md)).
- Unprivileged + bind mounts require UID/GID mapping care for the HDD data
  (see [nextcloud.md](../services/nextcloud.md#operational-notes)).
- Docker restart policies make the services come back by themselves once the LXC runs. That
  worked as intended after the [power-loss incident](../incidents/2026-11-power-loss-containers-not-started.md);
  what was missing was the LXC's own autostart.
- `nesting=1` gives the container more access to `/proc` and `/sys` than a plain container. It is
  still unprivileged, but the attack surface is somewhat larger.
