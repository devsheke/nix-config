{
  lib,
  pkgs,
  vars,
  ...
}:
let
  sharedPackages = import ../../modules/packages { inherit pkgs; };
in
{
  imports = [
    ./hardware-configuration.nix
    ./home-manager.nix

    (import ../../modules/fonts.nix { inherit pkgs; })
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "chatgpt";
  programs.nix-ld.enable = true;

  networking = {
    hostName = "sangvert";
    networkmanager.enable = true;
  };

  time.timeZone = "Asia/Kolkata";

  programs.zsh.enable = true;
  users.users.${vars.user} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    shell = pkgs.zsh;
  };

  hardware.graphics.enable = true;
  programs.firefox.enable = true;
  programs.labwc.enable = true;
  services = {
    xserver.enable = true;
    displayManager = {
      defaultSession = "labwc";
      sddm = {
        enable = true;
        settings.General.GreeterEnvironment = "QT_QUICK_BACKEND=software";
      };
    };
    qemuGuest.enable = true;
    spice-vdagentd.enable = true;
  };

  environment.systemPackages = sharedPackages.defaults ++ [ pkgs.bubblewrap ];
  environment.sessionVariables.TERMINAL = "ghostty";
  environment.etc = {
    "xdg/labwc/environment".text = ''
      WLR_RENDERER=pixman
    '';
    "xdg/labwc/autostart".text = ''
      ${pkgs.spice-vdagent}/bin/spice-vdagent &
    '';
  };

  system.stateVersion = "26.05";
}
