{
  config,
  lib,
  pkgs,
  ...
}:

let
  cpuPinning = true;
  # Temporarily disable both ivshmem devices while diagnosing the QEMU/VFIO
  # crash. Set this back to true to restore Looking Glass and Scream devices.
  enableIvshmem = false;
  # Temporarily disable Hyper-V CPU enlightenments to diagnose Intel VF Code 43.
  enableHypervEnlightenments = false;

  # =======================================================================
  # UEFI firmware.
  # =======================================================================
  # NixOS symlinks the images that QEMU's own firmware descriptors reference
  # into /run/libvirt/nix-ovmf, so the names here are edk2-*: there is no
  # OVMF_CODE.fd in that directory on current nixpkgs, and a domain that points
  # at it fails to start ("Cannot access storage file").
  #
  # Secure Boot uses the matching secure OVMF code image and SMM. The
  # persistent varstore is retained; enroll the factory default keys in UEFI
  # setup before booting the Windows installer (see ./windows-vm.md).
  ovmfDir = "/run/libvirt/nix-ovmf";
  ovmfCode = "${ovmfDir}/edk2-x86_64-secure-code.fd";
  ovmfVarsTemplate = "${ovmfDir}/edk2-i386-vars.fd";

  # Persistent UEFI variables next to the rest of libvirt's state, so boot
  # entries and firmware settings survive a host reboot. libvirt copies the
  # template above when the domain starts for the first time.
  nvramFile = "/var/lib/libvirt/qemu/nvram/Windows11_VARS.fd";

  # =======================================================================
  # Install media. These pure config switches decide which CD-ROMs appear;
  # they do not inspect the host filesystem during flake evaluation.
  # =======================================================================
  isoDir = "/var/lib/libvirt/images";
  windowsIso = "${isoDir}/win11.iso";
  virtioWinIso = "${isoDir}/virtio-win.iso";
  attachWindowsIso = true;
  attachVirtioWinIso = true;

  # Both CD-ROMs sit on the q35 SATA controller on purpose: Windows Setup can
  # read them before any virtio driver is loaded, which is what makes it
  # possible to install viostor from the virtio-win disc. Their target names
  # (sdb/sdc) must not collide with the virtio-scsi disk, which is sda.
  sataCdrom =
    enabled: dev: iso:
    lib.optionalString enabled ''
      <disk type='file' device='cdrom'>
        <driver name='qemu' type='raw'/>
        <source file='${iso}'/>
        <target dev='${dev}' bus='sata'/>
        <readonly/>
      </disk>
    '';

  # Resolve the GPU's SR-IOV virtual function from sysfs at boot and print it as
  # "domain bus slot function", so the passthrough does not depend on a
  # hardcoded PCI address surviving a re-enumeration (see ./windows-vm.md).
  findGpuVf = pkgs.writeShellScript "find-intel-gpu-vf" ''
    for dev in /sys/bus/pci/devices/*; do
      # Only virtual functions, i.e. children of an SR-IOV capable parent.
      [ -e "$dev/physfn" ] || continue
      [ "$(cat "$dev/vendor" 2>/dev/null)" = "0x8086" ] || continue
      case "$(cat "$dev/class" 2>/dev/null)" in
        0x03*) ;; # display controller
        *) continue ;;
      esac
      bdf="''${dev##*/}"   # 0000:00:02.1
      dom="''${bdf%%:*}"   # 0000
      rest="''${bdf#*:}"   # 00:02.1
      bus="''${rest%%:*}"  # 00
      rest="''${rest#*:}"  # 02.1
      slot="''${rest%%.*}" # 02
      func="''${rest#*.}"  # 1
      printf '%s %s %s %s\n' "$dom" "$bus" "$slot" "$func"
      exit 0
    done
  '';
in
{
  # =======================================================================
  # High-Performance Windows VM Configuration (Intel Panther Lake / Arc B390)
  # Hypervisor: QEMU/KVM
  # GPU: Intel Xe3 SR-IOV
  # Display/Audio: Looking Glass & Scream
  # =======================================================================
  #
  # Host/guest setup walkthrough: ./windows-vm.md
  #
  # MANUALLY CREATE THE SPARSE 1TB ZVOL FIRST:
  # sudo zfs create -s -V 1TB -o volblocksize=64K razer/nixos/safe/encrypted/user/win-vm
  #
  # Note: The `-s` flag enables Thin Provisioning (Sparse). The XML below passes
  # TRIM/UNMAP commands to ZFS via `virtio-scsi` and `discard='unmap'`, returning
  # freed space automatically back to your `razer` pool!
  # =======================================================================

  # Permit only the libvirt bridge's local DHCP and DNS services through
  # the host firewall. Without these, guests can send DHCP Discover packets
  # but receive no offer and fall back to a 169.254.x.x address.
  networking.firewall.interfaces.virbr0 = lib.mkIf (config.microarch == "intel-ultra-xe") {
    allowedUDPPorts = [
      53
      67
    ];
    allowedTCPPorts = [ 53 ];
  };

  virtualisation.libvirtd = lib.mkIf (config.microarch == "intel-ultra-xe") {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = true;
      swtpm.enable = true;
    };
  };

  environment.systemPackages =
    with pkgs;
    lib.mkIf (config.microarch == "intel-ultra-xe") [
      virt-manager
      virt-viewer
      looking-glass-client
      scream # Audio receiver for PipeWire
    ];

  boot.kernelParams = lib.mkIf (config.microarch == "intel-ultra-xe") [
    "intel_iommu=on"
    "iommu=pt"
    # "xe.force_probe=*" # Uncomment if required for Lunar Lake Xe3 on your current kernel
  ];

  boot.kernelModules = lib.mkIf (config.microarch == "intel-ultra-xe") [
    "kvm-intel"
    "vfio_pci"
    "vfio_iommu_type1"
    # vfio_virqfd is no longer a separate module on current kernels (merged into
    # the vfio core), so it is intentionally not listed here.
  ];

  boot.extraModulePackages =
    with config.boot.kernelPackages;
    lib.mkIf (config.microarch == "intel-ultra-xe") [
      # Looking Glass's preferred transport (DMA instead of a CPU copy), but
      # inert as written: kvmfr is not in boot.kernelModules, so /dev/kvmfr0
      # never appears, and the domain below uses the plain /dev/shm ring.
      # Wiring it up needs a <qemu:commandline> block; see ./windows-vm.md.
      kvmfr
    ];

  boot.extraModprobeConfig = lib.mkIf (config.microarch == "intel-ultra-xe") ''
    options kvmfr static_size_mb=64
  '';

  services.udev.extraRules = lib.mkIf (config.microarch == "intel-ultra-xe") ''
    SUBSYSTEM=="kvmfr", OWNER="root", GROUP="kvm", MODE="0660"

    # Automatically create 1 Virtual Function (vGPU) for the Intel GPU at boot
    ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x8086", ATTR{class}=="0x030000", ATTR{sriov_numvfs}="1"
  '';

  systemd.tmpfiles.rules = lib.mkIf (config.microarch == "intel-ultra-xe") [
    "f /dev/shm/scream-ivshmem 0666 root kvm -"
    # QEMU runs as root here, so it would create the Looking Glass ring with
    # 0600 root:root and a desktop user could not open it. Pre-create the file
    # (QEMU reuses and resizes it) so looking-glass-client works unprivileged.
    "f /dev/shm/looking-glass 0666 root kvm -"
    # Where libvirt keeps the domain's UEFI varstore.
    "d /var/lib/libvirt/qemu/nvram 0755 root root -"
    # NixOS copies libvirt's stock default NAT network into place but never
    # autostarts it, and a domain whose NIC sits on 'default' refuses to
    # start while that network is inactive ("network 'default' is not
    # active"). libvirt's autostart is just this symlink.
    "L+ /var/lib/libvirt/qemu/networks/autostart/default.xml - - - - ../default.xml"
  ];

  systemd.user.services.scream-receiver = lib.mkIf (config.microarch == "intel-ultra-xe") {
    description = "Scream IVSHMEM Audio Receiver";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.scream}/bin/scream -m /dev/shm/scream-ivshmem";
      Restart = "always";
      RestartSec = "5";
    };
  };

  # =======================================================================
  # Fully Declarative Libvirt XML Injection
  # =======================================================================
  systemd.services.define-windows-vm = lib.mkIf (config.microarch == "intel-ultra-xe") {
    description = "Declaratively define the Windows VM in Libvirt";
    wantedBy = [ "multi-user.target" ];
    after = [ "libvirtd.service" ];
    requires = [ "libvirtd.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -euo pipefail

      vf=$(${findGpuVf})
      if [ -z "$vf" ]; then
        echo "define-windows-vm: no Intel SR-IOV virtual function found." >&2
        echo "Check: cat /sys/bus/pci/devices/0000:00:02.0/sriov_numvfs" >&2
        exit 1
      fi
      set -- $vf

      template=${pkgs.writeText "windows-vm.xml" ''
        <domain type='kvm'>
          <name>Windows11</name>
          <memory unit='GiB'>16</memory>
          <currentMemory unit='GiB'>16</currentMemory>
          
          ${
            if cpuPinning then
              ''
                <vcpu placement='static'>4</vcpu>
                <cputune>
                  <vcpupin vcpu="0" cpuset="0"/>
                  <vcpupin vcpu="1" cpuset="1"/>
                  <vcpupin vcpu="2" cpuset="2"/>
                  <vcpupin vcpu="3" cpuset="3"/>
                  <!-- Offload QEMU emulator overhead to Skymont E-cores -->
                  <emulatorpin cpuset="4-7"/>
                </cputune>
              ''
            else
              ''
                <vcpu>4</vcpu>
              ''
          }
          
          <os>
            <type arch='x86_64' machine='q35'>hvm</type>
            <loader readonly='yes' secure='yes' type='pflash'>${ovmfCode}</loader>
            <nvram template='${ovmfVarsTemplate}'>${nvramFile}</nvram>
          </os>
          
          <features>
            <acpi/>
            <smm state='on'/>
            <apic/>
            ${lib.optionalString enableHypervEnlightenments ''
              <hyperv mode='custom'>
                <relaxed state='on'/>
                <vapic state='on'/>
                <spinlocks state='on' retries='8191'/>
                <vpindex state='on'/>
                <runtime state='on'/>
                <synic state='on'/>
                <stimer state='on'>
                  <direct state='on'/>
                </stimer>
                <reset state='on'/>
                <vendor_id state='on' value='1234567890ab'/>
                <frequencies state='on'/>
                <tlbflush state='on'/>
                <ipi state='on'/>
              </hyperv>
            ''}
            <kvm>
              <hidden state='on'/>
            </kvm>
          </features>
          
          <cpu mode='host-passthrough' check='none' migratable='on'>
            ${if cpuPinning then "<topology sockets='1' dies='1' cores='4' threads='1'/>" else ""}
            <cache mode='passthrough'/>
          </cpu>
          
          <clock offset='localtime'>
            <timer name='rtc' tickpolicy='catchup'/>
            <timer name='pit' tickpolicy='delay'/>
            <timer name='hpet' present='no'/>
            <timer name='hypervclock' present='yes'/>
          </clock>
          
          <devices>
            <emulator>/run/current-system/sw/bin/qemu-system-x86_64</emulator>
            
            <!-- VirtIO SCSI Controller for thin provisioning / TRIM pass-through -->
            <controller type='scsi' index='0' model='virtio-scsi'/>

            <!-- Install media on SATA: readable by Windows Setup without a virtio driver -->
            ${sataCdrom attachWindowsIso "sdb" windowsIso}
            ${sataCdrom attachVirtioWinIso "sdc" virtioWinIso}
            
            <!-- Sparse ZVOL Disk with TRIM support (discard='unmap') -->
            <disk type='block' device='disk'>
              <driver name='qemu' type='raw' cache='none' io='native' discard='unmap'/>
              <source dev='/dev/zvol/razer/nixos/safe/encrypted/user/win-vm'/>
              <target dev='sda' bus='scsi'/>
              <address type='drive' controller='0' bus='0' target='0' unit='0'/>
            </disk>
            
            <!-- Default Network -->
            <interface type='network'>
              <mac address='52:54:00:11:22:33'/>
              <source network='default'/>
              <model type='virtio'/>
            </interface>

            <!-- Intel SR-IOV Passthrough (VF address resolved from sysfs at boot) -->
            <hostdev mode='subsystem' type='pci' managed='yes'>
              <source>
                <address domain='@VF_DOMAIN@' bus='@VF_BUS@' slot='@VF_SLOT@' function='@VF_FUNCTION@'/>
              </source>
            </hostdev>

            <!-- TPM 2.0 emulator (swtpm); Windows 11 Setup requires it -->
            <tpm model='tpm-crb'>
              <backend type='emulator' version='2.0'/>
            </tpm>

            <!-- qemu-guest-agent channel (agent is installed by the virtio-win
                 guest tools): enables agent-mode shutdown and guest IP lookup -->
            <channel type='unix'>
              <source mode='bind'/>
              <target type='virtio' name='org.qemu.guest_agent.0'/>
            </channel>

            ${lib.optionalString enableIvshmem ''
              <!-- Looking Glass Shared Memory -->
              <shmem name='looking-glass'>
                <model type='ivshmem-plain'/>
                <size unit='M'>64</size>
              </shmem>

              <!-- Scream Audio Shared Memory -->
              <shmem name='scream-ivshmem'>
                <model type='ivshmem-plain'/>
                <size unit='M'>2</size>
              </shmem>
            ''}

            <!-- Inputs -->
            <input type='tablet' bus='usb'/>
            <input type='keyboard' bus='usb'/>
            <input type='mouse' bus='ps2'/>

            <!-- Basic virtual display just for initial OS installation -->
            <graphics type='spice' autoport='yes'>
              <listen type='address'/>
              <image compression='off'/>
            </graphics>
            <video>
              <model type='qxl' ram='65536' vram='65536' vgamem='16384' heads='1' primary='yes'/>
            </video>
          </devices>
        </domain>
      ''}

      sed \
        -e "s/@VF_DOMAIN@/0x$1/" \
        -e "s/@VF_BUS@/0x$2/" \
        -e "s/@VF_SLOT@/0x$3/" \
        -e "s/@VF_FUNCTION@/0x$4/" \
        "$template" > /run/windows-vm.xml

      # Keep the UUID libvirt assigned on the first definition. Without it,
      # redefining this named domain is rejected as a UUID/name conflict.
      if uuid=$(${pkgs.libvirt}/bin/virsh domuuid Windows11 2>/dev/null); then
        sed -i "/<name>Windows11<\\/name>/a\\          <uuid>$uuid</uuid>" /run/windows-vm.xml
      fi

      ${pkgs.libvirt}/bin/virsh define /run/windows-vm.xml
      rm -f /run/windows-vm.xml
    '';
  };
}
