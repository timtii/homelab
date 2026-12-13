# Runbooks

Step-by-step procedures for recurring tasks and incidents, written so that "me at 2 a.m."
can follow them without thinking.

| Runbook | Use when |
|---|---|
| [backup-and-restore.md](backup-and-restore.md) | taking backups, restoring a guest or files |
| [add-a-service.md](add-a-service.md) | deploying something new |
| [updates.md](updates.md) | monthly patching of host, guests, containers |
| [server-is-down.md](server-is-down.md) | services or the host are unreachable |
| [container-has-no-dns.md](container-has-no-dns.md) | a container can ping IPs but not resolve names (real incident) |

Each runbook states its **status**: *in use* (this is what I actually do), or *procedure*
(the documented process, written as a step-by-step reference).

Placeholders: `<ctid>` = container ID (e.g. 120), `<storage>` = Proxmox storage ID.
LAN addresses use the repo-wide placeholder scheme (`10.0.0.0/24`).
