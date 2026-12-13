# Hardware

I chose the parts, assembled the machine and set it up from bare metal myself.
The goal was a low-power box that runs many small services 24/7, not a workstation.

**All parts were bought used** (on Kleinanzeigen, a German classifieds site), and the whole
server cost **about €140**. I built it in April 2026; assembly and first boot went without
problems.

## Parts list

| Component | Part | Verified on the host | Why this part |
|---|---|---|---|
| CPU | Intel Core i3-10100 (4 cores / 8 threads, 3.6 GHz base) | yes (`lscpu`) | best price/performance I could find locally; low power draw (electricity is expensive in Germany); Intel Quick Sync for Jellyfin transcoding |
| RAM | 16 GB DDR4 as 2 × 8 GB DIMMs, 2667 MT/s | yes (`dmidecode`) | bought used; two modules run in dual-channel mode |
| System SSD | SanDisk SD9SB8W-256G, 256 GB, SATA | yes (`lsblk`: `sda`, 238.5 GiB, non-rotational) | bought used; holds the OS and the container root disks |
| Data HDD | Seagate ST32000644NS, 2 TB, SATA | yes (`lsblk`: `sdb`, 1.8 TiB, rotational) | cheap capacity for bulk data (media, Nextcloud files) |
| Mainboard | MSI H510M-A PRO (MS-7D22) | yes (`dmidecode`) | bought used |
| PSU | *to be added* <!-- TODO(Timur): model / wattage / efficiency rating --> | no | bought used |
| Case & cooling | *to be added* <!-- TODO(Timur): case, CPU cooler (boxed?) --> | no | bought used |
| Network | Onboard Intel I219-V Gigabit Ethernet, wired to the router | yes (`lspci`) | onboard, no extra card needed |
| Graphics | Intel UHD Graphics 630 (CPU iGPU) | yes (`lspci`) | no graphics card needed; Quick Sync for transcoding |
| UPS | **none** | n/a | see "Known limitations" |

PSU, case and cooler will be added later; they don't show up in any host command.

## How the hardware is used

```text
sda  256 GB SSD  (fast, small)                 sdb  2 TB HDD  (slow, big)
├─ EFI system partition (1 GB)                 └─ one partition, mounted at
└─ LVM volume group "pve"                          /mnt/pve/HDD-Speicher
   ├─ root   ~69 GB  Proxmox OS, ISOs/templates    (Proxmox storage "HDD-Speicher")
   ├─ swap     8 GB                                ├─ nextcloud-data/  → bind-mounted into the Docker LXC
   └─ data  ~141 GB  LVM-thin "local-lvm"          └─ media/           → bind-mounted into the Docker LXC
                     → root disks of all LXCs
```

The layout puts container root file systems (OS, packages, databases) live
on the SSD where random I/O is fast, while large, mostly sequential data (media
library, Nextcloud files) lives on the HDD. LVM-thin also gives cheap snapshots for
the container root disks, which the AI sandbox relies on
(see [ADR 0004](decisions/0004-unprivileged-sandbox-for-ai-agents.md)).

The HDD's partition is formatted **ext4** and mounted at `/mnt/pve/HDD-Speicher`.

## Sizing (snapshot at time of writing)

| Resource | Total | In use |
|---|---|---|
| RAM | 15 GiB usable | ~5.5 GiB used, ~6 GiB page cache |
| Root FS | 68 GB | 14 % |
| HDD | 1.8 TB | 5 % (84 GB) |
| Thin pool | ~141 GB | 60 GB provisioned as root disks of the two running guests (20 GB + 40 GB), thin-allocated |

At snapshot time only two guests were running (Minecraft and the AI sandbox), so these
numbers are a lower bound. RAM is the tightest resource on paper. The configured memory limits
of all four containers add up to **16.5 GB** (Docker LXC 2 GB, Pi-hole 0.5 GB, Minecraft 8 GB,
AI sandbox 6 GB), slightly more than the 16 GB installed. LXC limits are ceilings, not
reservations, so this only becomes a problem if every guest uses its full limit at once. With
Minecraft paused, the running guests' limits add up to 8.5 GB.

## Known limitations

- **Single data disk.** The 2 TB HDD has no mirror, so copies of its data have to live on
  another device (see [backup runbook](runbooks/backup-and-restore.md)).
- **Single NIC.** Management, guests and Tailscale exit-node traffic share one link.
- **No ECC RAM.** Accepted for a homelab.
- **No UPS.** A power cut or a pulled cable means an immediate, unclean shutdown. That
  happened in November 2026 and led to the
  [power-loss incident](incidents/2026-11-power-loss-containers-not-started.md). A UPS is on the
  [next steps](../README.md#next-steps) list.

## Build photos

> 📷 **Photos coming soon:** the outside and the inside of the case.

<!-- TODO(Timur): put the photos in docs/img/ and replace the placeholder above. Before committing:
check for serial numbers and MAC stickers, and strip all metadata (e.g. `exiftool -all= docs/img/*.jpg`). -->
