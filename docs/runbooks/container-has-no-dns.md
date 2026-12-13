# Runbook: Container has no DNS

**Status:** in use. This happened to me on 10 Dec 2026 in the AI sandbox (LXC 200); the fix below
is what solved it. Full story: [postmortem](../incidents/2026-12-10-sandbox-no-dns.md).

## Symptom

Inside an LXC:

- `ping 1.1.1.1` (an IP on the internet) works, so link, IP and routing are fine,
- but `apt update`, `docker pull` or `ping debian.org` fail. What I saw:
  - `apt` hanging at `Connecting to archive.ubuntu.com`
  - lookups failing with `Temporary failure in name resolution`

## Diagnosis

**First: is the resolver itself up?** In my case the container was fine and the DNS server it
got (most likely Pi-hole) was down. Check that before changing anything in the container:

```bash
pct status 101                         # Pi-hole container running?
pct list                               # any other guest unexpectedly stopped?
```

Then look at the container:

```bash
pct enter <ctid>
cat /etc/resolv.conf          # which nameserver does the container use? Empty?
ip route                      # default route present?
getent hosts debian.org       # resolves?
```

```bash
# on the host
pct config <ctid> | grep -E 'nameserver|searchdomain|net0'
cat /etc/resolv.conf
```

How Proxmox sets DNS for a container: if the container config has **no** `nameserver` /
`searchdomain`, Proxmox copies the **host's** DNS settings into the container at start. If the
container uses **DHCP**, the DHCP client in the container may replace that with the DNS server the
router hands out (depends on the distribution's network setup). So a container can end up with
the host's resolver or the router's choice, and either may not work from inside the container.

Possible root causes to check:

- The host's `/etc/resolv.conf` points to a resolver that is only reachable *from the host*. For
  example, Tailscale's MagicDNS can rewrite the host's resolv.conf to `100.100.100.100`, which the
  container can't reach.
- `/etc/resolv.conf` inside the container is empty or a dangling symlink (e.g. to systemd-resolved).
- The configured resolver (Pi-hole) is down or has changed its IP. **This was most likely my
  case:** Pi-hole had been stopped since a power loss weeks earlier
  ([postmortem](../incidents/2026-11-power-loss-containers-not-started.md)).

## Fix

If the resolver is down, start it (and check why it was down). If the container should use a
specific resolver regardless, set the nameserver explicitly in the container config:

```bash
pct set <ctid> --nameserver <dns-ip>     # for the sandbox I used: pct set 200 --nameserver 1.1.1.1
pct reboot <ctid>
pct exec <ctid> -- cat /etc/resolv.conf  # now shows the configured server
pct exec <ctid> -- getent hosts debian.org
```

Same in the GUI: *Container → DNS → DNS servers*.

## Prevention

- Pi-hole starts first at boot (`onboot: 1`, start order 1), so it doesn't stay down after a
  reboot again.
- Every container with a **static IP** also gets an explicit `--nameserver` (now part of
  [add-a-service.md](add-a-service.md)).
- Monitoring for Pi-hole (next step) would turn "a container has no DNS" into an alert about the
  actual cause.
- Decide deliberately whether containers use the router or Pi-hole: using Pi-hole gives
  filtering but makes Pi-hole a dependency of every container.
