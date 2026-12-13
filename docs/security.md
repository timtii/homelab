# Security

How the homelab is protected and what it is protected *against*. I'm studying cybersecurity, so
I tried to make the security choices deliberate rather than default.

## Principles

1. **No unnecessary inbound exposure.** Administration happens over Tailscale, not through
   port forwards.
2. **Least privilege for guests.** All containers are unprivileged LXCs.
3. **Blast-radius thinking.** Things that face the internet or run code I don't review line by
   line (Minecraft, AI agents) are isolated from things that hold private data (Nextcloud).
4. **Recoverability over perfection.** Being able to undo a change (snapshots, rollbacks) matters
   as much as preventing it, for my own mistakes as well as for attacks.

## Trust zones

```mermaid
flowchart LR
    subgraph semi["Semi-trusted"]
        friends["Friends on the tailnet<br/>(exit node users)"]
        players["Minecraft players<br/>(via playit.gg, paused)"]
        agents["AI coding agents"]
    end
    subgraph trusted["Trusted"]
        me["My devices<br/>(tailnet)"]
    end
    subgraph lab["Homelab"]
        host["Proxmox host<br/>SSH + web UI"]
        exit["Exit node<br/>(on the host)"]
        data["Private data<br/>Nextcloud, media"]
        mc["LXC 120 minecraft"]
        sb["LXC 200 sandbox"]
    end

    me -->|"admin via Tailscale"| host
    friends -->|"internet traffic"| exit
    players -->|"game traffic via<br/>outbound tunnel"| mc
    agents -->|"shell inside container"| sb
```

Each group of users gets its own way in, and the places that run code I don't review line by
line (the Minecraft server, the AI agents) are separate containers without access to the private
data.

## SSH hardening

SSH hardening was one of the first things I did, early in the project. The effective
configuration (`sshd -T`):

- **Key-only login:** `PasswordAuthentication no`, `PubkeyAuthentication yes`. Without a private
  key there is nothing to brute-force.
- Administration over SSH goes through Tailscale (see [remote access](#remote-access-concept)).

## Firewall

UFW was also set up early in the project. It runs on the **Proxmox host** with a default-deny
policy for incoming traffic:

```text
Default: deny (incoming), allow (outgoing), deny (routed)
```

Only explicitly allowed services are reachable on the host; everything else is dropped.

> **Sysadmin note:** Proxmox ships its own firewall (`pve-firewall`, configured at datacenter,
> node and guest level). UFW and `pve-firewall` both write netfilter rules, so using both on the
> host can make rules conflict and debugging hard. Whichever one is used, one tool should own the
> host's rules.

## Remote access concept

| Path | Who | How | Inbound port on router |
|---|---|---|---|
| Admin (Proxmox UI :8006, SSH) | me | Tailscale | none needed |
| Exit node | me + friends | Tailscale | none needed |
| Minecraft (paused) | players | playit.gg outbound tunnel | none needed |
| Nextcloud | *to be added* <!-- TODO(Timur) --> | *to be added* <!-- TODO(Timur) --> | *to be added* <!-- TODO(Timur) --> |

Why Tailscale instead of self-hosted WireGuard: [ADR 0001](decisions/0001-tailscale-over-wireguard.md).

### Tailnet access for friends

Friends are members of my tailnet and use the host as an exit node, so their internet traffic
leaves through my home connection. I only share that with people I trust (see T5 and T6 below).

## Container isolation

- **All four LXCs are unprivileged** (`unprivileged: 1` in every config): container root is
  mapped to a high, unprivileged UID on the host.
- **No VMs.** I use LXCs for everything so far. The trade-off (shared kernel vs. lower
  overhead) is in [ADR 0002](decisions/0002-lxc-vs-vm.md).
- **Docker runs inside unprivileged LXCs** with `nesting=1` instead of on the host, so the
  Proxmox host stays a clean hypervisor. See [ADR 0003](decisions/0003-docker-in-lxc.md).
- The internet-facing Minecraft server has its own LXC and Docker daemon, separate from
  Nextcloud.

## AI agent sandbox

AI coding agents run in a dedicated unprivileged LXC (200) with a clean baseline snapshot to roll
back to. Worst case is a rollback, not a rebuild. The only credential inside is the Claude Code
login: no Git tokens, no SSH keys to other machines, and agents never push. I review and push
their work myself. Details: [ai-sandbox.md](services/ai-sandbox.md) and
[ADR 0004](decisions/0004-unprivileged-sandbox-for-ai-agents.md).

## Threat model

Scope: a single-person homelab with some shared users. I am not defending against a
targeted, well-funded attacker; I'm defending against the realistic stuff. The table lists what
each threat is and how the setup protects against it.

| # | Threat | Likelihood | Impact | How it's mitigated |
|---|---|---|---|---|
| T1 | Internet-wide scanning and brute force against exposed services | high | high | administration over Tailscale, no port forward needed for it; key-only SSH; host firewall with default-deny for incoming traffic |
| T2 | Vulnerable web app (Nextcloud) gets exploited | medium | high | runs in an unprivileged LXC, separate from the host and from the internet-facing Minecraft server; updates <!-- TODO(Timur): how often? --> |
| T3 | Minecraft server compromise (e.g. a Log4Shell-style bug) | low (paused) | medium | own unprivileged LXC and Docker daemon, outbound tunnel instead of a port forward, no private data in it; currently stopped |
| T4 | AI agent runs a destructive or malicious command | medium | medium | unprivileged LXC, clean baseline snapshot to roll back to, no bind mounts, only the Claude Code login inside, agents never push |
| T5 | Friend's device on the tailnet is compromised | low | medium | only people I trust are invited; host services still need credentials, and SSH needs a key |
| T6 | Abuse of exit node attributed to my IP | low | medium | only people I trust |
| T7 | Container escape to the host | low | critical | unprivileged containers (container root is an unprivileged UID on the host), current Proxmox kernel (6.17 series at time of writing); VMs would be the stronger option for hostile code ([ADR 0002](decisions/0002-lxc-vs-vm.md)) |
| T8 | Power loss / services failing silently | **happened** | high | autostart + start order for all production guests ([postmortem](incidents/2026-11-power-loss-containers-not-started.md)); monitoring and a UPS are [next steps](../README.md#next-steps) |
| T9 | Leaking secrets or private info through this repo | medium | medium | gitleaks + PII scan before every commit ([scripts/check-public.sh](../scripts/check-public.sh)); photos and screenshots are reviewed by hand |
