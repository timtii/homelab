# Tailscale

**Purpose:** secure remote access to the homelab and an **exit node** for me and my friends.

## Where it runs

Directly on the **Proxmox host** (interface `tailscale0`), not in a container. That way
remote access survives if any guest is broken, which is exactly when I need it most.
During the [power-loss incident](../incidents/2026-11-power-loss-containers-not-started.md) two
containers were down for weeks, but the host and Tailscale came back on their own.

## What it provides

| Feature | Used | Notes |
|---|---|---|
| Remote admin access (Proxmox UI, SSH) | yes | no inbound port forwarding needed |
| Exit node | yes | me and friends route internet traffic through home |
| MagicDNS | yes | the host is reachable by its Tailscale name |
| Subnet router (reach LAN devices) | *to be added* <!-- TODO(Timur): enabled or not? --> | |

Friends are **members of my tailnet** (invited users), not users of a shared node.

## Deployment

Install method: *to be added*.
<!-- TODO(Timur): installed via the official install script / apt repo? Commands used to advertise the exit node (e.g. `tailscale up --advertise-exit-node`) and to enable IP forwarding (sysctl file name). -->

An exit node forwards traffic for other devices, so the host needs IPv4/IPv6 forwarding
enabled (`net.ipv4.ip_forward=1`, `net.ipv6.conf.all.forwarding=1`).

## Why not plain WireGuard

See [ADR 0001](../decisions/0001-tailscale-over-wireguard.md).

## Operational notes

- **Friends on an exit node = their traffic leaves from my public IP.** Whatever they do
  online is attributed to my connection, so I only share it with people I trust.
- Node key expiry: *to be added* <!-- TODO(Timur): key expiry disabled for the server node, or do you re-auth? -->
