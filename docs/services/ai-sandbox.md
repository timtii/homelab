# AI coding agent sandbox

**Purpose:** an isolated place where AI coding agents can run commands, install packages and
use Docker on their own, without being able to damage the rest of the homelab.

## Where it runs

| | |
|---|---|
| Guest | LXC 200 `claude-sandbox`, **unprivileged** |
| Resources | 4 cores, 6 GB RAM, 1 GB swap |
| Root disk | 40 GB on `local-lvm` (LVM-thin, so snapshots are cheap) |
| Features | `nesting=1,keyctl=1` (needed for Docker inside the container) |
| Network | DHCP on `vmbr0`, nameserver `1.1.1.1` (since the [DNS incident](../incidents/2026-12-10-sandbox-no-dns.md)) |
| Inside | a non-root user with Docker; Claude Code installed in that user's home (no system-wide install) |
| Bind mounts | none (verified with `pct config 200`) |
| Set up | 10 Dec 2026 |

## Why this design

Coding agents run shell commands that I don't read one by one in advance. The sandbox is
built so that the worst case is "roll back a snapshot", not "rebuild the server":

1. **Unprivileged LXC.** Root inside the container maps to an unprivileged UID on the host.
   A container escape lands as a nobody user, not as host root.
2. **A clean snapshot to roll back to.** LVM-thin snapshots take seconds. If an agent deletes the
   wrong thing or breaks the environment, `pct rollback` restores the clean state.
3. **No access to the real data.** No bind mounts: the HDD with Nextcloud files and media isn't
   mounted in the sandbox.
4. **Minimal credentials.** The only credential inside is the Claude Code login. There are **no**
   Git tokens and no SSH keys for other machines. Agents never push: I review their work and push
   it myself, from outside the sandbox.

Full reasoning: [ADR 0004](../decisions/0004-unprivileged-sandbox-for-ai-agents.md).

## Snapshots

Snapshots are taken **manually** with `pct snapshot`. Right now there is one: **`clean-setup`**,
the freshly set-up container.

```bash
# on the Proxmox host
pct snapshot 200 <name>               # e.g. before a risky task
pct listsnapshot 200

# if something went wrong
pct stop 200
pct rollback 200 clean-setup --start

# housekeeping: snapshots consume thin-pool space as the container diverges
pct delsnapshot 200 <old-snapshot-name>
```

## Limitations

- **A snapshot is not a backup:** it lives on the same thin pool and disk.
- **Rolling back loses the agent's work** since the snapshot. Work worth keeping has to leave the
  sandbox first (reviewed and pushed by me).
