# Windows 11 VM on fw13 (Intel Panther Lake / Arc B390, SR-IOV GPU passthrough)

Everything host-side lives in [`windows-vm.nix`](./windows-vm.nix), which
import-tree auto-loads because it sits in `_nixos/`. Every option there is
gated on `config.microarch == "intel-ultra-xe"` (set in
[`358h.nix`](./358h.nix)), so the whole VM disappears if you change
`microarch` in `modules/options.nix` away from that value.

The VM is **defined** at boot by `systemd.services.define-windows-vm` but never
started automatically — you start it by hand with `virsh start Windows11`.

## Files this VM needs, and who creates them

| Path | Purpose | Created by |
| --- | --- | --- |
| `/dev/zvol/razer/nixos/safe/encrypted/user/win-vm` | guest system disk (sparse 1 TiB) | **you**, once (step 1) |
| `/var/lib/libvirt/images/win11.iso` | Windows 11 install media | **you** (step 2, optional) |
| `/var/lib/libvirt/images/virtio-win.iso` | virtio drivers (viostor/netkvm) | **you** (step 2, optional) |
| `/etc/libvirt/qemu/Windows11.xml` | the defined domain XML | `virsh define` on boot |
| `/run/libvirt/nix-ovmf/edk2-x86_64-code.fd` | UEFI firmware code (OVMF) | NixOS `libvirtd-config.service` |
| `/var/lib/libvirt/qemu/nvram/Windows11_VARS.fd` | UEFI variables, copied once from `edk2-i386-vars.fd` | libvirt on first start |
| `/var/lib/libvirt/qemu/networks/autostart/default.xml` | makes the stock NAT network `default` start with libvirtd | tmpfiles rule |
| `/var/lib/libvirt/swtpm/<domain-uuid>/` | TPM 2.0 state for the guest | swtpm on first start |
| `/dev/shm/looking-glass` | 64 MiB framebuffer ring (Looking Glass) | tmpfiles rule (0666, QEMU resizes it) |
| `/dev/shm/scream-ivshmem` | 2 MiB audio ring (Scream) | tmpfiles rule / QEMU on start |

The zvol is **not** managed by Nix and must exist before the VM can start. The
two `.iso` files are optional: the domain XML is built at eval time, and a
CD-ROM device is only emitted when its ISO actually exists.

## 1. Create the guest disk (ZFS zvol)

One time only, as root:

```bash
sudo zfs create -s -V 1TB -o volblocksize=64K razer/nixos/safe/encrypted/user/win-vm
```

- `-V 1TB` is the *maximum* size; `-s` makes it sparse, so it only occupies
  what Windows actually writes.
- `volblocksize=64K` is a Windows-oriented choice: NTFS clusters are 4 KiB,
  but the extents I/O usually arrives in are around 64 KiB. ZFS's own default
  is 16K, which costs more metadata but is gentler on small random writes —
  either works, 64K favours larger blocks and compression.
- TRIM works because the disk is on a `virtio-scsi` controller with
  `discard='unmap'`, so deleted blocks are returned to the pool.

Verify the device node exists:

```bash
ls -l /dev/zvol/razer/nixos/safe/encrypted/user/win-vm
```

If you already created it earlier, don't recreate it — check with:

```bash
zfs list -t volume -r razer/nixos/safe/encrypted/user
```

To wipe it and start over (this destroys the Windows install):

```bash
sudo virsh destroy Windows11
sudo zfs destroy razer/nixos/safe/encrypted/user/win-vm
# then repeat the zfs create above
```

## 2. Put the install media in place

```bash
sudo mkdir -p /var/lib/libvirt/images
```

- **Windows 11 ISO** — from Microsoft's download page, then:

  ```bash
  sudo install -m 0644 ~/Downloads/Win11_24H2_English_x64.iso /var/lib/libvirt/images/win11.iso
  ```

- **virtio-win ISO** — the official Fedora build:

  ```bash
  sudo curl -L -o /var/lib/libvirt/images/virtio-win.iso \
    https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/stable-virtio/virtio-win.iso
  ```

The filenames must match exactly (`win11.iso`, `virtio-win.iso`); they are
hardcoded as `windowsIso` / `virtioWinIso` in `windows-vm.nix`. Rename in the
module instead if you prefer different names.

Because the ISO devices are decided with `builtins.pathExists` at eval time, you
must **rebuild after adding or removing the files** for the CD-ROMs to appear or
disappear. Both CD-ROMs are attached on the q35 **SATA** bus so Windows Setup
can read them without any virtio driver loaded.

Eval runs on the machine you invoke `nixos-rebuild` from, so build from the
host itself: evaluating this flake elsewhere can't see these files and defines
the domain without the CD-ROMs.

## 3. Build and switch

From the repo root (the flake lives in `nixos/`, and the host attribute is
`nixosConfigurations.fw13` in `nixos/nixos.nix`):

```bash
sudo nixos-rebuild switch --flake ./nixos#fw13
```

Then check that the declarative define worked:

```bash
systemctl status define-windows-vm
sudo virsh list --all          # Windows11 should be listed, shut off
```

The unit is a oneshot that resolves the GPU's SR-IOV virtual function from
sysfs, substitutes it into the XML template and calls `virsh define`. It keeps
the existing domain UUID when redefining the VM. Re-running it
(`sudo systemctl restart define-windows-vm`) picks up XML changes.

## 4. Verify the host-side passthrough plumbing

```bash
# one VF requested on the iGPU? (this GPU exposes 7)
cat /sys/bus/pci/devices/0000:00:02.0/sriov_totalvfs        # -> 7
cat /sys/bus/pci/devices/0000:00:02.0/sriov_numvfs          # -> 1

# the VF itself
lspci -d 8086: -nn | grep -i -E 'vga|display'             # e.g. 00:02.1

# IOMMU actually on
dmesg | grep -i -E 'DMAR|IOMMU enabled'

# shared-memory rings (tmpfiles pre-creates them at boot, QEMU resizes on start)
ls -l /dev/shm/looking-glass /dev/shm/scream-ivshmem
```

## 5. Install Windows

```bash
sudo virsh net-start default     # the guest NIC is on libvirt's NAT network;
                                 # after a reboot the tmpfiles symlink autostarts it
sudo virsh start Windows11
virt-manager            # or: virt-viewer --connect qemu:///system Windows11
```

Then:

1. **Press a key when "Press any key to boot from CD or DVD" appears.** The
   Windows ISO is the first bootable device; without a keypress the firmware
   falls through to the (still empty) virtio disk.
2. At the disk selection step the virtio disk is invisible, because Setup has no
   `viostor` driver yet. Click **Load driver → Browse**, pick the virtio-win
   CD-ROM and select `amd64/w11` (or `amd64/2k19` on older builds of the ISO).
   The 1 TiB disk then appears.
3. Install normally. If Setup complains about TPM 2.0 or Secure Boot, the
   swtpm-backed TPM device is not running — see Troubleshooting.

The QXL + SPICE display exists only so that installation is possible before the
Intel driver is installed in the guest. After the guest driver is in, use
Looking Glass instead.

## 6. Guest-side setup (inside Windows)

1. **Virtio drivers**: run `virtio-win-guest-tools.exe` from the virtio-win
   CD-ROM (installs viostor, netkvm, balloon, qemu-guest-agent, etc.).
2. **Intel graphics driver** for the passed-through Xe3 VF — install the normal
   Intel Arc/Iris driver package so the guest drives the real GPU.
3. **Looking Glass host**: install `looking-glass-host` (from the
   looking-glass releases) and enable "start at login". Configure it for a
   64 MiB ivshmem device — the same number as `<shmem size='M'>64</shmem>` in
   the domain XML. Host side, the ring is the file `/dev/shm/looking-glass`,
   which is what libvirt backs the device with — point the client at it
   explicitly, because Looking Glass B7 otherwise defaults to the kvmfr device.

   Looking Glass's own preferred transport is the `kvmfr` kernel module
   (it lets the client use the GPU's DMA engine instead of copying frames),
   but libvirt only backs the ring with `/dev/kvmfr0` when the domain carries
   a `<qemu:commandline>` block and the device is in libvirt's cgroup ACL.
   This domain has neither, and `kvmfr` is not even in `boot.kernelModules`,
   so the module listed in `windows-vm.nix` does nothing here.
4. **Scream audio**: install the Scream ivshmem audio driver
   (`Scream_ivshmem` package from the scream repo). The guest's audio device is
   the ivshmem ring, not an emulated HD-audio card.
5. Disable display sleep / screensaver in the guest — Looking Glass shows a
   black screen when Windows blanks the display.

Host side, then:

```bash
looking-glass-client -f /dev/shm/looking-glass
systemctl --user status scream-receiver
```

## 7. Day-to-day use

```bash
sudo virsh start Windows11
sudo virsh shutdown Windows11                # ACPI power button, Windows handles it
sudo virsh shutdown --mode agent Windows11   # only after qemu-guest-agent is installed
looking-glass-client -f /dev/shm/looking-glass
```

The domain carries an `org.qemu.guest_agent.0` channel, so once
`virtio-win-guest-tools.exe` has run in the guest the agent mode above and
`virsh domifaddr Windows11 --source agent` both work.

To have it start with the host (not enabled by default):

```bash
sudo virsh autostart Windows11
```

Note: while the guest is running it owns the iGPU VF. The host keeps its own
function of the GPU, but any other VM that wants the VF has to wait.

## 8. Removing the install media after the install

Preferred (immediate, no rebuild):

```bash
sudo virsh change-media Windows11 sdb --eject
sudo virsh change-media Windows11 sdc --eject
```

Or delete/rename the ISOs under `/var/lib/libvirt/images/` and rebuild: the
CD-ROM devices are then left out of the XML entirely.

## 9. Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `define-windows-vm` fails: "no Intel SR-IOV virtual function found" | The iGPU did not expose a VF. Check `cat /sys/bus/pci/devices/0000:00:02.0/sriov_numvfs`; if it is `0`, the udev rule did not fire or the `xe` driver lacks SR-IOV support on your kernel. `dmesg \| grep -i iov` for hints. |
| `virsh define` says the storage file cannot be accessed | The zvol is missing — see step 1. |
| Setup: "This PC can't run Windows 11" / TPM missing | TPM device not up. `systemctl status libvirtd.socket` (the daemon is socket-activated, so `libvirtd.service` reads inactive between commands), and confirm the domain XML has `<tpm model='tpm-crb'>` (a stale domain defined before this change needs `sudo systemctl restart define-windows-vm`). |
| `virsh start` fails: "network 'default' is not active" | The guest NIC is on libvirt's NAT network and libvirt will not start a domain whose network is down. `sudo virsh net-start default`. NixOS ships `default.xml` but no autostart, which the tmpfiles rule above adds. |
| `virsh start` fails with "Cannot access storage file '/run/libvirt/nix-ovmf/...'" | The domain was defined by an older version of the module that pointed at `OVMF_CODE.fd`, which does not exist on current nixpkgs. `sudo systemctl restart define-windows-vm`. |
| Setup sees no disk | Load the `viostor` driver from the virtio-win CD (step 5). |
| Setup never boots from the CD | Press a key at the boot prompt; or `sudo virsh start Windows11 --console` and press a key in the console. |
| ISO silently not attached | The XML is generated at eval time — rebuild after copying the file in. `sudo virsh dumpxml Windows11 \| grep cdrom` to confirm. |
| Looking Glass: black screen / won't connect | Point the client at the ring libvirt created: `looking-glass-client -f /dev/shm/looking-glass` (created 0666 root:kvm by the tmpfiles rule, so no root needed). `looking-glass-host` must be running in the guest with a 64 MiB ivshmem device, and ring sizes are fixed at domain start — restart the VM after changing them. |
| No audio from the guest | The `Scream` driver must be installed in the guest; on the host check `systemctl --user status scream-receiver` and `ls -l /dev/shm/scream-ivshmem`. If QEMU recreates the file with different permissions after a VM restart, restart the receiver (`systemctl --user restart scream-receiver`). |
| Host feels sluggish with the VM running | 16 GiB static guest RAM (no ballooning) plus `zfs_arc_max_mib = 70000` in `_nixos/default.nix` is a lot of pinned memory. Lower the guest `<memory>`/`<currentMemory>`. |
| vCPU pinning does nothing sensible | The XML assumes P-cores at `0-3` and E-cores at `4-7`. On the Core Ultra X7 358H that is right: `lscpu -e` shows four 4.7–4.8 GHz Lion Cove cores (0–3), eight Skymont cores (4–11) and four low-power ones (12–15), no SMT, which is why `<topology … threads='1'/>`. Verify on a different machine; adjust the `cputune` block or set `cpuPinning = false`. |

## 10. Firmware, NVRAM and Secure Boot

The guest boots OVMF from `/run/libvirt/nix-ovmf/edk2-x86_64-code.fd`, the
image named by QEMU's own firmware descriptor
(`share/qemu/firmware/60-edk2-x86_64.json`). Many guides use `OVMF_CODE.fd`
here; that filename does not exist in `/run/libvirt/nix-ovmf` on current
nixpkgs, and a domain pointing at it fails to start.

libvirt can also choose the firmware itself (`<os firmware='efi'>`), which is
normally the recommended mechanism — but not here: it auto-selects the first
matching descriptor, and `50-edk2-x86_64-secure.json` sorts before
`60-edk2-x86_64.json`. The guest would silently get the Secure Boot image with
no keys enrolled, i.e. exactly the failure described below. The explicit
`loader`/`nvram` paths are deliberate.

UEFI variables (boot order, firmware settings) live in
`/var/lib/libvirt/qemu/nvram/Windows11_VARS.fd`, created on first start from
the `edk2-i386-vars.fd` template. Deleting that file resets the guest firmware
to defaults; the next start recreates it.

**Secure Boot is off.** `edk2-i386-vars.fd` ships with no keys enrolled, so
switching `ovmfCode` to `edk2-x86_64-secure-code.fd` and adding
`<smm state='on'/>` to `<features>` makes the firmware reject Microsoft-signed
install media with "Security Violation" until a PK/KEK/db is enrolled.
Microsoft's requirement is UEFI with Secure Boot *capable*, not Secure Boot
enabled, and TPM 2.0 is the hard requirement Setup checks, so this is the
working default. To enable it anyway: boot once into the firmware setup
(`sudo virsh start Windows11 --console`, press `Esc` at the splash), enrol the
Microsoft keys, delete the varstore file, then switch to the secboot image.

## 11. Knobs in `windows-vm.nix`

| Knob | Effect |
| --- | --- |
| `cpuPinning` | `true` = 4 pinned vCPUs + topology + emulator pinning to E-cores; `false` = 4 unpinned vCPUs. |
| `enableIvshmem` | Enables the Looking Glass and Scream shared-memory devices. It is temporarily `false` for the current QEMU/VFIO crash test; set it to `true` to restore them. |
| `isoDir`, `windowsIso`, `virtioWinIso` | Where the install media are looked for. |
| `<shmem size='M'>64</shmem>` | Looking Glass framebuffer size. Its rule is width × height × 4 × 2 + 10 MiB rounded up to a power of two: 2560×1440 → 64, and 2880×1920 → 54 → 64. HDR needs double. Raise it and the guest's `looking-glass-host` size together, then restart the domain — and delete `/dev/shm/looking-glass` first, so QEMU rewrites it at the new size (the tmpfiles rule recreates it on the next boot). |
| `ovmfCode`, `ovmfVarsTemplate`, `nvramFile` | Firmware image, varstore template and where the persistent UEFI variables live. Point `ovmfCode` at `edk2-x86_64-secure-code.fd` (plus `<smm state='on'/>`) only after enrolling Secure Boot keys — see section 10. |
| `<memory>` / `<currentMemory>` | Guest RAM (static; equal values mean no ballooning). |
| `discard='unmap'` on the disk | TRIM pass-through to ZFS — keep it, otherwise the zvol only ever grows. |
| `kvmfr`, `static_size_mb` | Looking Glass's DMA transport. Inert as configured: the module is not in `boot.kernelModules`, so `/dev/kvmfr0` never exists and the domain uses `/dev/shm/looking-glass` (section 6.3). |
| `runAsRoot = true` | QEMU runs as root, which is what lets it open the root-owned block zvol (and create the ivshmem rings in `/dev/shm` as the right user). Removing it requires giving the `qemu` user access to both. |
