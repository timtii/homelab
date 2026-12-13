# ADR 0004: Unprivileged, snapshotted LXC sandbox for AI coding agents

- **Status:** Accepted
- **Date:** 10 December 2026

## Context

I use AI coding agents that execute shell commands, install packages, run Docker and edit
files autonomously, sometimes unattended. Even a well-behaved agent can run a
destructive command by mistake (`rm -rf` in the wrong directory, overwriting configs), and a
prompt injection from a web page or dependency could make it act against me.

Running agents on my laptop or on the Proxmox host would give them access to everything I have.

## Decision

Agents run only inside a **dedicated unprivileged LXC (200)** that has a **clean baseline
snapshot** (`clean-setup`) to roll back to. Snapshots are taken manually with `pct snapshot`.
The agents get no credentials except their own login, and they never push code: I review and
push it myself.

## Why

| Option | Isolation | Reset cost | Overhead |
|---|---|---|---|
| Agent on my laptop | none | reinstall / restore from backup | none |
| Agent on Proxmox host | none, and it's the hypervisor | potentially the whole lab | none |
| Docker container | namespaces; root in container often = root on host | rebuild image | low |
| **Unprivileged LXC + snapshots** | namespaces + UID mapping; container root is not host root | **`pct rollback`, seconds** | low |
| VM + snapshots | separate kernel | rollback, seconds | higher RAM/CPU |

The unprivileged LXC gives a full Linux system (including Docker via nesting) that feels like
a normal dev machine to the agent, while root inside is an unprivileged UID on the host.
LVM-thin snapshots make "undo everything the agent did" a one-command operation.

## Consequences

- An agent mistake costs one rollback, not a rebuild.
- Shared kernel: a kernel exploit could still escape. For untrusted code that I expect to be
  hostile, a VM would be the better choice (see [ADR 0002](0002-lxc-vs-vm.md)).
- Snapshots grow as the container diverges and live on the same disk, so they aren't backups
  and old ones need pruning.
- Any credential given to the agent is reachable by the agent by definition. So the sandbox
  holds only the Claude Code login: no Git tokens, no SSH keys for other machines. Because agents
  can't push, a bad change has to get past my review before it leaves the sandbox.
- With only a baseline snapshot, a rollback also loses every good change made since. More
  frequent snapshots (e.g. before each larger task) would make rollbacks cheaper.
