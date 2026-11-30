{ modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/sangvert-root";
      fsType = "ext4";
    };
    "/boot" = {
      device = "/dev/disk/by-label/SV-EFI";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
  };
}
