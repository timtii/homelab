# Architecture Decision Records

Short records of the decisions that shaped this homelab: the context, what I chose, and what
it cost. Format: a lightweight version of Michael Nygard's ADR template.

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-tailscale-over-wireguard.md) | Tailscale instead of self-hosted WireGuard for remote access | Accepted |
| [0002](0002-lxc-vs-vm.md) | LXC containers instead of VMs for services | Accepted |
| [0003](0003-docker-in-lxc.md) | Run Docker inside unprivileged LXCs, not on the host | Accepted |
| [0004](0004-unprivileged-sandbox-for-ai-agents.md) | Unprivileged, snapshotted LXC sandbox for AI coding agents | Accepted |
