# Runbook: Add a new service

**Status:** procedure (target process), matches how the existing services are laid out.

## 1. Decide where it runs

```text
Needs its own kernel / not Linux / hostile code?   → VM
Internet-facing or different trust level?          → its own unprivileged LXC
Packaged as Docker image, same trust level?        → existing Docker LXC (100)
Tiny single-purpose daemon (like Pi-hole)?         → small dedicated LXC
```

See [ADR 0002](../decisions/0002-lxc-vs-vm.md) and [ADR 0003](../decisions/0003-docker-in-lxc.md).

## 2a. New LXC

```bash
# download/refresh template list
pveam update && pveam available --section system | grep debian

pct create <ctid> local:vztmpl/<debian-template>.tar.zst \
  --hostname <name> --unprivileged 1 \
  --cores 1 --memory 512 --swap 512 \
  --rootfs local-lvm:8 \
  --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --features nesting=1 \
  --onboot 1        # don't skip: without it the guest stays down after a reboot (see incidents/)
# optional: --startup order=<n>  (dependencies such as Pi-hole start first)
# add --nameserver <dns-ip> if the container uses a static IP (see container-has-no-dns.md)
pct start <ctid>
```

Inside: `apt update && apt full-upgrade`, create a non-root user, install the service.

## 2b. Docker service in the Docker LXC

1. Create `/opt/<service>/compose.yaml` (or add to the existing stack).
2. Secrets go in `/opt/<service>/.env` (permissions `600`), never in the compose file.
3. Pin image versions (not `:latest`) so updates are deliberate.
4. Data volumes go under the HDD bind mount if large, on the container disk if small/hot.
5. `docker compose up -d` and check `docker compose logs -f`.

## 3. Storage from the HDD (if needed)

```bash
mkdir -p /mnt/pve/HDD-Speicher/<service>
# unprivileged CT: container UID N = host UID 100000+N
chown 100000:100000 /mnt/pve/HDD-Speicher/<service>      # adjust to the service's UID
pct set <ctid> -mp<N> /mnt/pve/HDD-Speicher/<service>,mp=/mnt/<service>
```

## 4. Network and access

- LAN only? Done. Remote? Reach it over Tailscale; **don't** add a router port forward.
- Need a fixed address? DHCP reservation on the router, or a static IP + nameserver in the CT config.
- Add a local DNS record in Pi-hole if useful.

## 5. Finish

- [ ] Check `onboot: 1` is set (`pct config <ctid> | grep onboot`)
- [ ] Add the guest to the scheduled backup job
- [ ] Add a service doc in `docs/services/` and update the table in `docs/services/README.md`
- [ ] Update the network diagram in `docs/network.md`
- [ ] Run `scripts/check-public.sh` before committing the docs
