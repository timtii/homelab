# Nextcloud

**Purpose:** self-hosted file sync and sharing, a replacement for Google Drive / Dropbox
that keeps my files on my own hardware.

## Where it runs

| | |
|---|---|
| Guest | LXC 100 `docker-lxc`, Debian, **unprivileged**, `nesting=1` (needed for Docker) |
| Resources (whole LXC) | 2 cores, 2 GB RAM (+512 MB swap), 20 GB root disk on `local-lvm` |
| Data | HDD bind mount: host `/mnt/pve/HDD-Speicher/nextcloud-data` → container `/mnt/nextcloud-data` |
| Start at boot | yes, start order 2 (after Pi-hole), set on 11 Dec 2026 |

The application runs from the container's root disk on the SSD; user files sit on the 2 TB HDD.
The data directory is a **bind mount** rather than part of the container disk,
so the data outlives the container: I can rebuild or replace the Docker LXC without touching
the files.

## Deployment

**Docker Compose** inside the Docker LXC (see [ADR 0003](../decisions/0003-docker-in-lxc.md)),
as two containers:

| Container | Role |
|---|---|
| Nextcloud | the application |
| MariaDB 10.11 | its database, in its own container |

The containers have Docker restart policies. When the LXC was started again after the
[power-loss incident](../incidents/2026-11-power-loss-containers-not-started.md), Nextcloud came
back without any manual steps.

Database storage location and caching: *to be added*.
<!-- TODO(Timur): where does the MariaDB data live (Docker volume on the container disk = SSD, or on the HDD)? Redis for file locking/caching: yes or no? -->

## Access

*To be added.*
<!-- TODO(Timur): LAN only, tailnet only, or public via DuckDNS + reverse proxy? HTTPS how? -->

## Operational notes

- **Unprivileged container + bind mount = UID mapping.** In an unprivileged LXC, container
  UID 0 maps to host UID 100000, so files on the host bind mount must be owned by the
  *mapped* UID (e.g. host 100033 for container `www-data` 33), or the container can't write
  to them.
- Back up the database **and** the data directory together; a restore of only one of them
  leaves Nextcloud inconsistent (see the [backup runbook](../runbooks/backup-and-restore.md)).
- Upgrades must go one major version at a time.
