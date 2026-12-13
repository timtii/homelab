# Media stack: Jellyfin, Radarr, Sonarr

**Purpose:** a self-hosted media server. Jellyfin streams my media library to TVs, phones
and browsers; Radarr (movies) and Sonarr (TV series) manage and organise the library.

| Component | Image | Role |
|---|---|---|
| Jellyfin | official Jellyfin image | media server and streaming client UI |
| Radarr | linuxserver.io | movie library management |
| Sonarr | linuxserver.io | TV series library management |

The library was imported manually via SCP.

## Where it runs

| | |
|---|---|
| Guest | LXC 100 `docker-lxc` (shared with Nextcloud) |
| Deployment | Docker containers inside the LXC |
| Media | HDD bind mount: host `/mnt/pve/HDD-Speicher/media` → container `/mnt/media` |
| Start at boot | yes, start order 2 (after Pi-hole) |

The Docker LXC gets **one** media mount (`/mnt/media`). Jellyfin reads the library from it, and
Radarr/Sonarr organise files in it. Keeping everything on one file system lets the *arr apps use
hardlinks or instant moves instead of copying gigabytes.

The compose files are not published in this repo.

## Transcoding

The i3-10100 has an Intel UHD 630 iGPU (visible on the host as `CometLake-S GT2 [UHD Graphics 630]`) with **Quick Sync**, which was one of the reasons I chose
this CPU (see [hardware.md](../hardware.md)). Jellyfin can use it for hardware transcoding, but in
an LXC that requires passing `/dev/dri` into the container.

**Current state: not set up.** LXC 100's config has no `/dev/dri` device entry, so Jellyfin
transcodes in software on the CPU. Enabling hardware transcoding is on the
[next steps](../../README.md#next-steps) list. Roughly:

```bash
# on the host: pass the iGPU's render node into the unprivileged LXC (Proxmox 8.2+ syntax)
pct set 100 --dev0 /dev/dri/renderD128,gid=<render-gid-in-container>
# then map /dev/dri/renderD128 into the Jellyfin container and enable QSV in Jellyfin's settings
```

## Access

*To be added.*
<!-- TODO(Timur): LAN only, or also remotely? Only the Proxmox host is on the tailnet, so reaching LXC 100 over Tailscale needs either the host as subnet router or Tailscale inside LXC 100. Which one is it? -->
