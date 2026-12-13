# Runbook: Updates

**Status:** procedure. <!-- TODO(Timur): how often do you actually update (weekly / monthly / when you remember)? Any automation (unattended-upgrades in guests)? -->

## Order

Guests first, host last (host updates may need a reboot that takes everything down).

## 0. Before

```bash
# a fresh backup, or at least a snapshot, of anything important
pct snapshot <ctid> pre-update-$(date +%Y%m%d)
```

## 1. Containers (each LXC)

```bash
pct exec <ctid> -- bash -c 'apt update && apt full-upgrade -y && apt autoremove -y'
```

Loop over all running containers:

```bash
for id in $(pct list | awk 'NR>1 && $2=="running" {print $1}'); do
  echo "== CT $id"; pct exec "$id" -- bash -c 'apt update && apt full-upgrade -y'
done
```

## 2. Docker services (inside Docker LXCs)

```bash
cd /opt/<stack>
docker compose pull
docker compose up -d
docker image prune -f
```

Read the release notes for major versions first: Nextcloud must be upgraded one major at a
time, and Pi-hole v5 → v6 changed its config format.

## 3. Pi-hole

```bash
pct exec 101 -- pihole -up            # if installed natively
```

## 4. Proxmox host

```bash
apt update
apt list --upgradable          # look for pve-kernel / proxmox-ve before applying
apt full-upgrade               # never plain "apt upgrade" on Proxmox
# reboot if a new kernel was installed
pveversion -v | head -3
```

Major Proxmox upgrades (e.g. 8 → 9) follow the official upgrade guide and the
`pve8to9` checker, not this runbook.

## 5. After

- [ ] All guests with `onboot: 1` came back (`pct list`), and every production guest *has*
      `onboot: 1` (`grep -H onboot /etc/pve/lxc/*.conf`). A host reboot is the only test of it.
- [ ] Docker still starts inside each Docker LXC and containers are healthy (`docker ps`).
      Docker-in-LXC is the part most likely to break after a host upgrade.
- [ ] DNS works from a LAN client
- [ ] Tailscale up (`tailscale status`)
- [ ] Delete pre-update snapshots after a few days
