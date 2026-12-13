# Proxmox Homelab

**A home server I specced, assembled from €140 of used parts and run myself:** a Proxmox VE
hypervisor on an Intel i3 that hosts DNS filtering, private cloud storage, a media server, a VPN exit node for
friends, and an isolated sandbox for AI coding agents.

This repo documents how it's built and run: the architecture, the security model and the
decisions behind it, runbooks for routine work, and postmortems for when something broke.

> Author: Timur, studying Computer Science (online) at DHAW (Deutsche Hochschule für angewandte
> Wissenschaften), Potsdam, with a focus on cybersecurity.

> 📷 **Build photos coming soon** (outside and inside of the case).
<!-- TODO(Timur): replace with 1–2 photos from docs/img/ once they're checked for serial numbers / MAC stickers and stripped of metadata. -->

## At a glance

| | |
|---|---|
| **Hardware** | Intel Core i3-10100 · 16 GB DDR4 · 256 GB SSD + 2 TB HDD, built from used parts (~€140) |
| **Hypervisor** | Proxmox VE 9.1 |
| **Guests** | 4 unprivileged LXC containers (3 running, 1 paused), 0 VMs |
| **Services** | Pi-hole · Nextcloud · Jellyfin + Radarr + Sonarr · AI agent sandbox · Minecraft (paused) |
| **Remote access** | Tailscale (exit node for me and friends); admin access needs no port forward |
| **Security** | Key-only SSH, default-deny host firewall (UFW), unprivileged containers, snapshot-and-rollback sandbox, [threat model](docs/security.md#threat-model) |

## If you only have five minutes

1. **[Threat model](docs/security.md#threat-model)**: what I defend against and how each threat is mitigated.
2. **[ADR: Tailscale instead of WireGuard](docs/decisions/0001-tailscale-over-wireguard.md)**: a plan that failed and how I replaced it.
3. **[ADR: sandbox for AI agents](docs/decisions/0004-unprivileged-sandbox-for-ai-agents.md)**: isolating autonomous tools that run shell commands.
4. **[Postmortem: power loss](docs/incidents/2026-11-power-loss-containers-not-started.md)**: two containers stayed down for weeks without anyone noticing. What went wrong and what changed.

## Architecture

```mermaid
flowchart TB
    subgraph hw["Hardware: i3-10100, 16 GB RAM"]
        ssd[("256 GB SSD<br/>Proxmox + LVM-thin")]
        hdd[("2 TB HDD<br/>HDD-Speicher")]
    end

    subgraph pve["Proxmox VE 9.1"]
        ts["Tailscale<br/>exit node"]
        subgraph ct100["LXC 100 docker-lxc"]
            nc["Nextcloud"]
            jf["Jellyfin"]
            arr["Radarr + Sonarr"]
        end
        subgraph ct101["LXC 101 pihole-lxc"]
            ph["Pi-hole DNS"]
        end
        subgraph ct120["LXC 120 minecraft (paused)"]
            mc["Minecraft server"]
            pl["playit agent"]
        end
        subgraph ct200["LXC 200 claude-sandbox"]
            ai["AI coding agents<br/>rollback to clean snapshot"]
        end
    end

    ssd -- "root disks of all LXCs" --- pve
    hdd -- "bind mount: nextcloud-data" --> nc
    hdd -- "bind mount: media" --> jf
    hdd -- "bind mount: media" --> arr
```

All containers sit on one Linux bridge in the home LAN. Remote access goes through Tailscale on
the host. The detailed network diagram is in [docs/network.md](docs/network.md).

## Documentation

| Topic | |
|---|---|
| [Hardware](docs/hardware.md) | Parts, why I chose them, how the disks are split |
| [Network](docs/network.md) | Topology diagram, Pi-hole DNS, Tailscale, DuckDNS, playit.gg |
| [Services](docs/services/README.md) | One page per service: purpose, deployment, notes |
| [Security](docs/security.md) | SSH, firewall, remote-access concept, AI sandbox, **threat model** |
| [Decisions (ADRs)](docs/decisions/README.md) | Tailscale vs WireGuard · LXC vs VM · Docker in LXC · AI sandbox |
| [Runbooks](docs/runbooks/README.md) | Backup & restore · add a service · updates · server down · container has no DNS |
| [Incidents](docs/incidents/README.md) | Blameless postmortems: power loss · sandbox without DNS |
| [Timeline](docs/timeline.md) | The build journey, including what didn't work |

## Tech used

**Virtualisation:** Proxmox VE, LXC (unprivileged), LVM-thin, snapshots, bind mounts
**Containers:** Docker, Docker Compose (inside LXC with nesting)
**Networking:** Linux bridge, Tailscale (WireGuard-based) exit node, DuckDNS dynamic DNS, playit.gg tunnel
**DNS:** Pi-hole
**Applications:** Nextcloud + MariaDB, Jellyfin, Radarr, Sonarr, Minecraft (`itzg/minecraft-server`)
**Security:** OpenSSH hardening, UFW, container isolation, threat modelling, gitleaks secret scanning
**OS:** Debian (containers), Proxmox VE / Debian (host)

## What I learned

- **When a setup is right in theory but doesn't work, analyse the network step by step.** My
  first remote-access setup with plain WireGuard failed because I couldn't get a port forwarded
  on the ISP router (Speedport Smart 4). Switching to Tailscale kept WireGuard's encryption and
  removed the need for any inbound port, which also shrank the attack surface.
  ([ADR 0001](docs/decisions/0001-tailscale-over-wireguard.md))
- **Services can fail silently.** After an accidental power loss the host came back, but two
  containers without autostart stayed down for weeks. Autostart with a start order fixed that;
  monitoring is next. ([postmortem](docs/incidents/2026-11-power-loss-containers-not-started.md))
- **Debug layer by layer.** Things rarely work on the first try. I go link → IP → routing → DNS →
  service and look things up instead of guessing. When a new container could ping `1.1.1.1` but
  not resolve names, that pointed straight at DNS.
  ([postmortem](docs/incidents/2026-12-10-sandbox-no-dns.md))
- **Fix the cause, not only the symptom.** My DNS workaround worked but hid that Pi-hole itself
  was down. Now I check the dependency first.
- **Design for "undo".** AI agents get an unprivileged container with a clean snapshot to roll
  back to and no credentials beyond their own login, so a bad command costs a rollback instead of
  a rebuild. ([ADR 0004](docs/decisions/0004-unprivileged-sandbox-for-ai-agents.md))
- **Keep the hypervisor boring.** Docker runs inside LXCs, never on the Proxmox host.
  ([ADR 0003](docs/decisions/0003-docker-in-lxc.md))

## Next steps

- [ ] **Monitoring and alerting** (e.g. Uptime Kuma), so a stopped service is noticed in minutes,
      not weeks ([why](docs/incidents/2026-11-power-loss-containers-not-started.md))
- [ ] **UPS**, so a short power cut doesn't take the server down
- [ ] **Jellyfin hardware transcoding** with the i3's Quick Sync iGPU (UHD 630)
- [ ] **More self-hosted services** as the need comes up

## About the data in this repo

This is a public repo, so it's sanitised:

- **IP addresses are placeholders.** The LAN is written as `10.0.0.0/24`: router `10.0.0.1`,
  Proxmox host `10.0.0.10`, and guests with a static IP use their container ID as the last octet
  (e.g. LXC 120 → `10.0.0.120`). These are not the real addresses.
- Public IPs, DNS names, Tailscale addresses and tailnet names, MAC addresses and credentials are
  deliberately left out.
- Every commit is checked by [`scripts/check-public.sh`](scripts/check-public.sh):
  [gitleaks](https://github.com/gitleaks/gitleaks) for secrets plus a scan for IPs outside the
  placeholder range, MAC addresses, e-mail addresses, DuckDNS and Tailscale hostnames.
- Every Mermaid diagram is render-checked with [`scripts/validate-mermaid.sh`](scripts/validate-mermaid.sh) (mermaid-cli in Docker).
