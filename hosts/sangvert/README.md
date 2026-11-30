# Install `sangvert` in libvirt

## Create the VM

On the libvirt host, set `iso` to the absolute path of a NixOS 26.05 minimal
x86_64 ISO readable by QEMU. Use a fresh disk image for `sangvert`.

```sh
iso=/path/to/nixos-minimal-26.05-x86_64-linux.iso

virt-install \
  --connect qemu:///system \
  --name sangvert \
  --virt-type kvm \
  --machine q35 \
  --vcpus 8 \
  --memory 8192 \
  --disk path=/var/lib/libvirt/images/sangvert.qcow2,size=128,format=qcow2,bus=virtio \
  --network network=default,model=virtio \
  --boot uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=no \
  --graphics spice,listen=none,gl.enable=no \
  --video virtio,model.acceleration.accel3d=no \
  --input tablet,bus=usb \
  --channel unix,target.type=virtio,target.name=org.qemu.guest_agent.0 \
  --channel spicevmc,target.type=virtio,target.name=com.redhat.spice.0 \
  --tpm none \
  --osinfo linux2024 \
  --cdrom "$iso" \
  --noautoconsole
```

Open the guest console in virt-manager. The VM uses 2D VirtIO video with CPU
rendering and a local SPICE connection.

## Install NixOS

In the live guest, run `lsblk` to confirm `/dev/vda` is the new, empty 128 GiB
VirtIO disk. The following commands partition and format that disk.

```sh
sudo parted --script /dev/vda \
  mklabel gpt \
  mkpart ESP fat32 1MiB 1025MiB \
  set 1 esp on \
  mkpart root ext4 1025MiB 100%
sudo udevadm settle
sudo mkfs.fat -F 32 -n SV-EFI /dev/vda1
sudo mkfs.ext4 -L sangvert-root /dev/vda2
sudo mount /dev/disk/by-label/sangvert-root /mnt
sudo mkdir -p /mnt/boot
sudo mount -o umask=0077 /dev/disk/by-label/SV-EFI /mnt/boot
sudo nixos-generate-config --root /mnt --show-hardware-config
```

Put a checkout of this flake containing `hosts/sangvert` in `/mnt/etc/nixos`.
The checked-in hardware configuration uses the labels created above.

```sh
sudo nixos-install --root /mnt --no-root-passwd --flake 'path:/mnt/etc/nixos#sangvert'
sudo nixos-enter --root /mnt -c 'passwd sheke'
sudo reboot
```

If the guest powers off after installation, start it again in virt-manager.
Eject the ISO if the firmware returns to the installer. Sign in as `sheke` and
press **Super+Enter** to open Ghostty or **Super+Space** to open Fuzzel. From the
libvirt host, check guest networking and guest-agent shutdown with `virsh`.

```sh
virsh --connect qemu:///system domifaddr sangvert --source agent
virsh --connect qemu:///system shutdown sangvert --mode agent
```

Clipboard sharing and automatic resizing depend on the SPICE client and the
guest session. The pinned SPICE agent supplies X11 integration in Labwc through
Xwayland.
