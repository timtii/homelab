# Minecraft server (paused)

**Status: paused.** The container is stopped and won't start at boot; its disk is kept so the
server can be brought back later.

**Purpose:** a Minecraft Java server, reachable from the internet through a playit.gg tunnel.

## Where it runs

| | |
|---|---|
| Guest | LXC 120 `minecraft`, Debian 12, **unprivileged**, `nesting=1,keyctl=1` (Docker) |
| Resources | 4 cores, 8 GB RAM (+1 GB swap), 20 GB root disk on `local-lvm` |
| Network | static IP (`10.0.0.120` placeholder), explicit gateway and nameserver |
| Start at boot | **disabled** while paused |

It's the largest guest by far, so it gets its own container with its own limits. That way
a busy server can't starve Pi-hole or Nextcloud of CPU and RAM.

## Deployment

Two Docker containers inside the LXC:

| Container | Image | Role |
|---|---|---|
| `vanilla` | `itzg/minecraft-server:latest` | the game server |
| `playit` | `ghcr.io/playit-cloud/playit-agent` | outbound tunnel to playit.gg |

`itzg/minecraft-server` is a widely used image that downloads and configures the server
from environment variables (version, memory, EULA, server properties).

## Exposure

Players connected through **playit.gg**: the agent keeps an outbound connection to playit's
relay, and game traffic comes back through it. That needs no port forward on the router and
doesn't show my home IP to players.

The trade-off: while running, the server *is* reachable from the whole internet, which is why it
has its own unprivileged container with no private data in it.

## Before bringing it back

- **Pin the image version.** `:latest` means a restart can pull a new major version unexpectedly.
- Review the server and Docker settings before it's reachable from the internet again.
- Re-enable start at boot (`pct set 120 --onboot 1`).
- This LXC has an explicit `nameserver` in its config (static IP), so it doesn't depend on DHCP
  for DNS. See [container has no DNS](../runbooks/container-has-no-dns.md).
