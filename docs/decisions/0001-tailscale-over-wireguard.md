# ADR 0001: Tailscale instead of self-hosted WireGuard

- **Status:** Accepted (replaces an abandoned WireGuard setup)
- **Date:** 2026, after the initial build in April <!-- TODO(Timur): month -->

## Context

I needed remote access to the homelab (Proxmox UI, SSH, services) from outside, and I wanted
to give a few friends a VPN exit node through my home connection.

My first attempt was a **self-hosted WireGuard** server. A classic WireGuard setup needs the
server to be reachable from the internet: a UDP port forwarded on the router to the server,
and a stable address (e.g. dynamic DNS) for clients to connect to.

The ISP router, a **Speedport Smart 4**, got in the way: I couldn't get a port opened and
forwarded to the server, so the WireGuard server was never reachable from outside.

I didn't find out at the time *why* the forward didn't work. Typical causes for this on German
ISP routers are a firmware that doesn't offer the needed forwarding, or a connection without its
own public IPv4 address (DS-Lite / carrier-grade NAT), where a forward on the home router can't
help at all. In hindsight, checking the WAN address on the router against the address the
internet sees would have told the two apart.

## Decision

Use **Tailscale**, installed on the Proxmox host and advertised as an **exit node**.

## Why

| Criterion | Self-hosted WireGuard | Tailscale |
|---|---|---|
| Needs inbound port forward on the router | yes | no; both sides connect outbound, NAT traversal, DERP relay as fallback |
| Works behind restrictive router / CGNAT | no / difficult | yes |
| Key distribution for friends | manual: generate configs, send keys | invite via login; keys managed for me |
| Access control | firewall rules on the server | ACLs / grants in a central policy |
| Data plane | WireGuard | WireGuard (same crypto) |
| Dependency on a third party | none | Tailscale's coordination server (control plane only) |

Tailscale keeps the part I cared about (WireGuard encryption between my devices) and solves
the part that was blocking me (reachability through the router).

### How Tailscale gets through without a port forward

1. **Outbound only.** Every node opens an outbound connection to Tailscale's coordination server,
   which distributes public keys and each node's possible addresses. Routers allow outbound
   connections and their replies by default, so nothing has to be opened.
2. **NAT traversal.** Two nodes that want to talk send UDP packets to each other at the same time.
   Each router sees an outgoing packet first and then lets the "reply" from the other side in
   (UDP hole punching). If that works, the WireGuard tunnel runs **directly** between the devices.
3. **DERP relays as fallback.** If no direct path is possible (e.g. both sides behind strict NAT),
   traffic goes through Tailscale's DERP relay servers over HTTPS. It's still end-to-end
   encrypted with WireGuard; the relay only forwards packets it can't read. It's slower, but it
   always works.

That covers both possible causes above: whatever the router or the ISP's NAT does, Tailscale
doesn't need anything from it except outbound internet access.

## Consequences

- No inbound port is needed for remote access, so the router's attack surface goes down.
- I depend on Tailscale's coordination service and on the security of my Tailscale account,
  which controls who can join the tailnet.
- Friends' internet traffic exits from my public IP (see [tailscale.md](../services/tailscale.md)).
- What I learned about WireGuard (keys, AllowedIPs, endpoints, NAT) still applies, because
  Tailscale uses the same protocol.
- Possible future option: Headscale (self-hosted control server) if I want to drop the
  third-party dependency.

## What I learned

When a setup is right in theory but doesn't work, the problem may be in the network path, not in
my config. The next time, I'll analyse that path step by step (what does the router see, what
does the internet see, does a packet arrive at all) instead of guessing.
