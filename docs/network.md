# Network

> **Addresses in this repo are placeholders.** The LAN is shown as `10.0.0.0/24`
> (router `10.0.0.1`, Proxmox host `10.0.0.10`). Real addresses, Tailscale IPs,
> the tailnet name and DNS names are intentionally left out.

## Topology

```mermaid
flowchart TB
    internet(("Internet"))
    friends["Friends' devices<br/>(Tailscale clients)"]
    me["My laptop / phone<br/>(Tailscale client)"]
    coord["Tailscale<br/>coordination + DERP relays"]
    playit["playit.gg<br/>tunnel relay"]

    subgraph home["Home network, 10.0.0.0/24"]
        router["ISP router<br/>Speedport Smart 4<br/>10.0.0.1"]
        lan["Other LAN clients"]

        subgraph pve["Proxmox VE host, 10.0.0.10"]
            nic["nic0"] --- vmbr0["vmbr0<br/>Linux bridge"]
            ts["tailscale0<br/>exit node"]
            vmbr0 --- docker["LXC 100 docker-lxc<br/>Docker: Nextcloud,<br/>Jellyfin, Radarr, Sonarr"]
            vmbr0 --- pihole["LXC 101 pihole-lxc<br/>Pi-hole DNS"]
            vmbr0 --- mc["LXC 120 minecraft (paused)<br/>static IP 10.0.0.120"]
            vmbr0 --- sandbox["LXC 200 claude-sandbox<br/>AI agent sandbox, DNS 1.1.1.1"]
        end

        router --- nic
        router --- lan
    end

    internet --- router
    me -. "WireGuard tunnel<br/>(Tailscale)" .- ts
    friends -. "WireGuard tunnel<br/>(Tailscale)" .- ts
    ts -. "control plane" .- coord
    mc -. "outbound tunnel<br/>(while running)" .- playit
    lan -. "DNS queries" .-> pihole
```

Notes on the diagram (solid lines = physical/bridge links, dotted = overlay tunnels and traffic flows):

- Every guest is attached to the same bridge `vmbr0`. Guests are isolated from each other and
  from the host at the container level (unprivileged LXCs, see
  [security.md](security.md#container-isolation)).
- Guests 100, 101 and 200 get their address via **DHCP**; guest 120 has a
  **static** address and an explicit gateway and nameserver in its Proxmox config.
- Remote administration goes through Tailscale, which needs no port forward on the router.
- The *LAN clients → Pi-hole* arrow assumes that the router hands out Pi-hole as DNS server via
  DHCP. That's likely (see the [DNS incident](incidents/2026-12-10-sandbox-no-dns.md)) but not
  verified yet. <!-- TODO(Timur): confirm, or describe how clients actually use Pi-hole. -->

## Addressing

| Device / guest | Placeholder address | Assignment |
|---|---|---|
| Speedport Smart 4 (router, gateway, DHCP) | `10.0.0.1` | static |
| Proxmox host (`vmbr0`) | `10.0.0.10` | static |
| LXC 100 docker-lxc | DHCP | *to be added* <!-- TODO(Timur): DHCP reservation on the router? --> |
| LXC 101 pihole-lxc | DHCP | *to be added* <!-- TODO(Timur): a DNS server needs a fixed address. DHCP reservation? If not, set a static IP. --> |
| LXC 120 minecraft | `10.0.0.120` | static in container config |
| LXC 200 claude-sandbox | DHCP | DNS server set explicitly to `1.1.1.1` |

## DNS: Pi-hole

Pi-hole runs in its own small unprivileged LXC (101: 1 core, 512 MB RAM, 8 GB disk).
It acts as the DNS resolver for the network and blocks ads and trackers at the DNS
level, so it works for every device, including ones where I can't install a blocker.

Keeping DNS in its own container means a broken Docker stack doesn't take name
resolution down with it, and Pi-hole can be updated or restored on its own.

Upstream resolvers and blocklists: *to be added*.
<!-- TODO(Timur): fill in
- Upstream resolvers (e.g. which public resolver, or unbound as a recursive resolver?)
- Which blocklists / roughly how many domains
- Does the router hand out Pi-hole as DNS server via DHCP? Is there a second (fallback) DNS server?
-->

Because everything resolves through one container, Pi-hole is a single point of failure for name
resolution. That's not theoretical: after a power loss Pi-hole stayed down for weeks
([postmortem](incidents/2026-11-power-loss-containers-not-started.md)), and the new AI sandbox
couldn't resolve names ([postmortem](incidents/2026-12-10-sandbox-no-dns.md)). Pi-hole now starts
first at boot.

## Remote access

### Tailscale (current)

The Proxmox host runs Tailscale directly (interface `tailscale0`) and is advertised as an
**exit node**. That gives two things:

1. **Remote administration**: I reach the Proxmox UI, SSH and the services from anywhere
   over the tailnet, without opening an inbound port for it on the router.
2. **Exit node for me and friends**: devices on the tailnet can route all their internet
   traffic through my home connection, e.g. on untrusted public Wi-Fi.

Tailscale is built on WireGuard, but it handles key exchange and NAT traversal through its
coordination server, and falls back to DERP relays when no direct connection is possible.
That's why it worked where my plain WireGuard setup didn't. Full reasoning:
[ADR 0001](decisions/0001-tailscale-over-wireguard.md).

Friends are **members of my tailnet**, and **MagicDNS** is on, so I reach the host by its
Tailscale name.

This also saved me during the [DNS incident](incidents/2026-12-10-sandbox-no-dns.md): on a phone
hotspot the host's LAN address was unreachable, but its Tailscale address worked.

<!-- TODO(Timur): subnet router enabled too, or exit node only? -->

### DuckDNS

DuckDNS provides a free dynamic DNS name that follows the home connection's changing
public IP. A cron job on the Proxmox host runs the update script every 5 minutes.
What the name is used for is *to be added* ([duckdns.md](services/duckdns.md)).
<!-- TODO(Timur): what is the DuckDNS name used for? -->

### playit.gg (Minecraft, paused)

The Minecraft container runs the `playit-agent`, which opens an **outbound** tunnel to
playit.gg. Players connect to a playit.gg address and the traffic is relayed into the
container, so no port forward on the router is needed. The trade-off is that the game
server is reachable from the public internet, which is why it lives in its own container.
The server is paused at the moment (see [minecraft.md](services/minecraft.md)).

## Router constraints

The ISP router is a **Speedport Smart 4**. I couldn't get a port forwarded to the server on it,
so my first remote-access attempt with plain WireGuard was never reachable from outside. I
didn't pin down the exact cause at the time. Tailscale needs no inbound port at all, which is why
it works here (see [ADR 0001](decisions/0001-tailscale-over-wireguard.md)).

## Possible improvements

- Put Pi-hole on a fixed address and add a secondary DNS so one container isn't a single point of
  failure for name resolution.
