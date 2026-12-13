# Pi-hole

**Purpose:** network-wide DNS resolver with ad and tracker blocking.

## Where it runs

| | |
|---|---|
| Guest | LXC 101 `pihole-lxc`, Debian, **unprivileged** |
| Resources | 1 core, 512 MB RAM (+512 MB swap), 8 GB root disk on `local-lvm` |
| Network | `vmbr0`, address via DHCP |
| Start at boot | yes, **start order 1** with `up=30` (the Docker LXC starts 30 s later), set on 11 Dec 2026 |

Pi-hole needs very little, so it gets a minimal container instead of a VM or a slot in
the Docker stack. Keeping DNS separate means restarting or breaking the Docker LXC
doesn't take the network's name resolution with it.

## Deployment

*To be added.*
<!-- TODO(Timur): how was Pi-hole installed? Official installer (curl | bash) inside the LXC, the Docker image, or a community helper script? Which Pi-hole version (v6 has a new web server and config format)? -->

## Configuration

*To be added.*
<!-- TODO(Timur):
- Upstream DNS servers (and DNSSEC on/off)
- Blocklists used
- Who points clients at Pi-hole: router DHCP option, or per device?
-->

## Operational notes

- **It was down for 2–3 weeks without anyone noticing.** After a power loss in late November
  2026 the container didn't start, because *start at boot* wasn't set. See the
  [postmortem](../incidents/2026-11-power-loss-containers-not-started.md). Now it starts first.
- **Fixed address required.** Clients are configured with Pi-hole's IP, so it must not change.
  The container uses DHCP, which is only safe with a DHCP reservation on the router.
  <!-- TODO(Timur): confirm a reservation exists, or switch to a static IP in the LXC config. -->
- **Single point of failure.** If this container is down and clients have no secondary
  resolver, those clients lose DNS. That is the most likely cause of the
  [sandbox DNS incident](../incidents/2026-12-10-sandbox-no-dns.md).
  <!-- TODO(Timur): is there a fallback DNS server (e.g. a second one handed out by the router)? -->
- Pi-hole's query log is a privacy-sensitive data set (it shows which domains every device
  looks up), which is one more reason it stays on my own hardware.
