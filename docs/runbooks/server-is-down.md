# Runbook: "The server is down"

**Status:** procedure, with checks added from a real outage: after a power loss, two containers
stayed stopped for weeks ([postmortem](../incidents/2026-11-power-loss-containers-not-started.md)).

Work from the outside in. Write down what you find; it becomes the post-mortem.

## 1. What exactly is down?

| Symptom | Likely layer | Go to |
|---|---|---|
| One service unreachable, others fine | that container / app | step 4 |
| All names fail, IPs work | DNS (Pi-hole) | step 5 |
| Everything unreachable remotely, fine at home | Tailscale / internet | step 2 |
| Nothing reachable, even at home | host or network | step 3 |
| Host is up, but some services aren't (e.g. after a reboot or power loss) | guests not started | step 4 |

## 2. Remote access path

```bash
tailscale status                 # from my laptop: is the server node online?
tailscale ping <server-node>
```

If the node is offline but the home internet works, Tailscale on the host may be down. Fix it
from home (LAN) or ask someone at home to power-cycle the server.

The other way round: if the LAN address doesn't answer but you're not at home (e.g. on a phone
hotspot), that's expected. Use the host's Tailscale address.

## 3. Host

From a device in the LAN:

```bash
ping 10.0.0.10                   # host reachable?
ssh <admin-user>@10.0.0.10       # key-based login
```

Not pingable → check physically: power, network cable/link LEDs, monitor output (kernel panic?
stuck at boot?).

On the host:

```bash
uptime; dmesg -T | tail -50
systemctl --failed
journalctl -b -p err --no-pager | tail -50
df -h /; lvs                     # root full? thin pool full (Data% near 100)?
free -h                          # out of memory?
pvesm status                     # is HDD-Speicher mounted / active?
```

A **full LVM-thin pool** puts guests into read-only or I/O error states. Check `lvs` Data%
first if containers act strangely. Old snapshots of the sandbox are a likely culprit.

If the HDD is not mounted, every container with a bind mount from it will fail to start.

## 4. Container / service

```bash
pct list                          # running? (a stopped production guest = check onboot below)
pct start <ctid>; pct status <ctid>
grep -H -E 'onboot|startup' /etc/pve/lxc/*.conf   # every production guest should have onboot: 1
journalctl -u pve-container@<ctid> -n 50  # why it didn't start
pct enter <ctid>
  systemctl --failed
  docker ps -a                     # Docker LXCs: exited containers?
  docker compose logs --tail 100 <service>
```

## 5. DNS

Names fail, IPs work → Pi-hole. `pct status 101`, then see
[container-has-no-dns.md](container-has-no-dns.md). As a stop-gap, point a client at the
router's DNS.

## 6. After the incident

Write three lines into [timeline.md](../timeline.md) or a post-mortem note:
what broke, root cause, what prevents it next time.
