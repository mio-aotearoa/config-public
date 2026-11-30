# Windows 11 VM on fw13 (Intel Lunar Lake, SR-IOV GPU passthrough)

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
| `/var/lib/libvirt/qemu/nvram/Windows11_VARS.fd` | UEFI NVRAM (boot entries, Secure Boot vars) | libvirt on first start |
| `/var/lib/libvirt/swtpm/<domain-uuid>/` | TPM 2.0 state for the guest | swtpm on first start |
| `/dev/shm/looking-glass` | 64 MiB framebuffer ring (Looking Glass) | QEMU on start |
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
- `volblocksize=64K` matches the guest's NTFS cluster behaviour and keeps
  TRIM/UNMAP from turning into tiny writes.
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
sysfs, substitutes it into the XML template and calls `virsh define`. Re-running
it (`sudo systemctl restart define-windows-vm`) redefines the domain, which is
the easiest way to pick up XML changes.

## 4. Verify the host-side passthrough plumbing

```bash
# one VF requested on the iGPU?
cat /sys/bus/pci/devices/0000:00:02.0/sriov_numvfs        # -> 1

# the VF itself
lspci -d 8086: -nn | grep -i -E 'vga|display'             # e.g. 00:02.1

# IOMMU actually on
dmesg | grep -i -E 'DMAR|IOMMU enabled'

# kvmfr device present and group-accessible
ls -l /dev/kvmfr*
```

## 5. Install Windows

```bash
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
   looking-glass releases) and enable "start at login". Its shared-memory size
   must match the host, which is 64 MiB in both places: `kvmfr
   static_size_mb=64` and `<shmem size='64'>`.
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
sudo virsh shutdown Windows11       # graceful, via qemu-guest-agent
looking-glass-client
```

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
| Setup: "This PC can't run Windows 11" / TPM missing | TPM device not up. `systemctl status libvirtd`, and confirm the domain XML has `<tpm model='tpm-crb'>` (a stale domain defined before this change needs `sudo systemctl restart define-windows-vm`). |
| Setup sees no disk | Load the `viostor` driver from the virtio-win CD (step 5). |
| Setup never boots from the CD | Press a key at the boot prompt; or `sudo virsh start Windows11 --console` and press a key in the console. |
| ISO silently not attached | The XML is generated at eval time — rebuild after copying the file in. `sudo virsh dumpxml Windows11 \| grep cdrom` to confirm. |
| Looking Glass: black screen / won't connect | `kvmfr` size must be 64 MiB on both sides; `looking-glass-host` must be running in the guest; `/dev/kvmfr0` must exist and be group `kvm-accessible`. |
| No audio from the guest | The `Scream` driver must be installed in the guest; on the host check `systemctl --user status scream-receiver` and `ls -l /dev/shm/scream-ivshmem`. If QEMU recreates the file with different permissions after a VM restart, restart the receiver (`systemctl --user restart scream-receiver`). |
| Host feels sluggish with the VM running | 16 GiB static guest RAM (no ballooning) plus `zfs_arc_max_mib = 70000` in `_nixos/default.nix` is a lot of pinned memory. Lower the guest `<memory>`/`<currentMemory>`. |
| vCPU pinning does nothing sensible | The XML assumes P-cores at `0-3` and E-cores at `4-7`. Verify with `lscpu -e`; adjust the `cputune` block or set `cpuPinning = false`. |

## 10. Knobs in `windows-vm.nix`

| Knob | Effect |
| --- | --- |
| `cpuPinning` | `true` = 4 pinned vCPUs + topology + emulator pinning to E-cores; `false` = 4 unpinned vCPUs. |
| `isoDir`, `windowsIso`, `virtioWinIso` | Where the install media are looked for. |
| `kvmfr static_size_mb=64` + `<shmem size='M'>64</shmem>` | Looking Glass framebuffer size. 64 MiB covers 2880×1920; raise both together for higher resolutions. |
| `<memory>` / `<currentMemory>` | Guest RAM (static; equal values mean no ballooning). |
| `discard='unmap'` on the disk | TRIM pass-through to ZFS — keep it, otherwise the zvol only ever grows. |
| `runAsRoot = true` | QEMU runs as root (needed for the block zvol and `/dev/kvmfr*`). Removing it requires ownership fixes for both. |
