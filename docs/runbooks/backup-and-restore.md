# Runbook: Backup and restore

**Status:** procedure. How backups and restores are done on this host with Proxmox's built-in
tools.

## What needs protecting

| Data | Where | How to back it up |
|---|---|---|
| Guest root disks (OS, configs, app databases) | `local-lvm` (SSD) | vzdump (scheduled job) |
| Nextcloud files | `HDD-Speicher/nextcloud-data` | separate file-level backup, together with the database dump |
| Media library | `HDD-Speicher/media` | *to be added* <!-- TODO(Timur): back up, or deliberately not (re-obtainable)? --> |
| Host config (`/etc/pve`, network, sshd, UFW) | SSD | not covered by vzdump; copy `/etc` |

**Bind mounts are never included in vzdump backups of a container** (only storage-backed
volumes are). The data on the HDD needs its own backup.

**Snapshots are not backups.** They live on the same disk as the original.

**Target:** 3-2-1: three copies, two media, one off-site.
The HDD is the only bulk storage in the server, so a backup on that HDD protects against
mistakes, not against disk failure. Only a copy off the device covers that.

## Back up a guest (manual)

```bash
# on the Proxmox host, snapshot mode = no downtime for the container
vzdump <ctid> --storage HDD-Speicher --mode snapshot --compress zstd --notes-template '{{guestname}} manual'

# list backups
pvesm list HDD-Speicher --content backup
```

This needs the content type *VZDump backup file* enabled on the `HDD-Speicher` storage
(*Datacenter → Storage → Edit → Content*).

Scheduled: *Datacenter → Backup → Add* (storage, schedule, retention such as `keep-daily=7,keep-weekly=4`).
Check what exists with `cat /etc/pve/jobs.cfg` (scheduled backup jobs) and
`pvesm list HDD-Speicher --content backup` (existing archives).

## Restore a guest

```bash
# 1. stop and (if replacing) note the current config
pct stop <ctid>
pct config <ctid> > /root/ct<ctid>-before-restore.conf

# 2. restore over the existing ID (destroys current disk!) or to a new ID to compare first
pct restore <new-ctid> /mnt/pve/HDD-Speicher/dump/vzdump-lxc-<ctid>-<date>.tar.zst --storage local-lvm

# 3. re-check bind mounts (mpX lines) and network in the restored config, then start
pct config <new-ctid>
pct start <new-ctid>
```

Restoring to a **new ID** first is safer: verify, then swap.
If the restored container uses the same static IP as the original, don't run both at once.

## Restore a single file

```bash
# list and extract from a backup archive without restoring the whole guest
tar --use-compress-program=unzstd -tf <backup>.tar.zst | grep <path>
tar --use-compress-program=unzstd -xf <backup>.tar.zst -C /tmp/restore ./<path>
```

## Test restores

An untested backup is a hope, not a backup. Restore one guest to a spare ID regularly (e.g.
monthly), check that the service starts, then delete the test guest.
