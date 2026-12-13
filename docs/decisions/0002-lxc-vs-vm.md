# ADR 0002: LXC containers instead of VMs for services

- **Status:** Accepted
- **Date:** April 2026 (when the first services were set up)

## Context

Proxmox offers two guest types: **KVM virtual machines** (full virtualisation with their own
kernel) and **LXC containers** (OS-level containers sharing the host kernel). The host has a
4-core i3 and 16 GB RAM, so overhead matters. Every service I run is Linux-based.

## Decision

Run all services in **unprivileged LXC containers**. Use a VM only when a workload needs its
own kernel (another OS, kernel modules, or stronger isolation for something untrusted).

## Why

| Criterion | LXC | VM |
|---|---|---|
| RAM overhead | very low; idle containers use only what their processes use | each VM reserves RAM and runs its own kernel |
| Boot time | seconds | tens of seconds |
| Disk | small root FS (8–40 GB in this setup) | full OS image |
| Isolation | shared host kernel; namespaces, cgroups, AppArmor, UID mapping | separate kernel; hardware virtualisation boundary |
| Bind-mounting host storage | simple (`mpX:` lines) | needs NFS/SMB or disk passthrough |
| Snapshots on LVM-thin | yes | yes |

With 16 GB RAM, running four VMs with their own kernels would leave much less for the
actual services. LXC also makes sharing the 2 TB HDD trivial via bind mounts.

## Consequences

- All guests share the host kernel: a kernel vulnerability could allow a container escape.
  Mitigated by using **unprivileged** containers only and keeping the host updated, but
  isolation is weaker than with VMs (see threat T7 in [security.md](../security.md#threat-model)).
- Some workloads are awkward in LXC (Docker needs `nesting`, see [ADR 0003](0003-docker-in-lxc.md);
  some need extra `features` like `keyctl`).
- Current state: four LXCs (one of them paused), zero VMs.
- A VM is the better choice for: anything non-Linux, anything that must load kernel modules, or a
  sandbox for genuinely hostile code.
