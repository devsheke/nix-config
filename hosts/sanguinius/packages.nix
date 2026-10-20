{
  pkgs,
  inputs,
  lib,
  ...
}:
let
  apps = import ../../modules/packages pkgs;
  chatgpt = pkgs.callPackage ./chatgpt.nix { };
  helium = pkgs.callPackage ./helium.nix { };
  system = pkgs.stdenv.hostPlatform.system;
  GPUOffloadApp =
    pkg: desktopName:
    let

      patchDesktop =
        pkg: appName: from: to:
        lib.hiPrio (
          pkgs.runCommand "$patched-desktop-entry-for-${appName}" { } ''
            ${pkgs.coreutils}/bin/mkdir -p $out/share/applications
            ${pkgs.gnused}/bin/sed 's#${from}#${to}#g' < ${pkg}/share/applications/${appName}.desktop > $out/share/applications/${appName}.desktop
          ''
        );
    in
    (patchDesktop pkg desktopName "^Exec=" "Exec=nvidia-offload ");

  overlayPkgs = with inputs; [
    matugen.packages.${system}.default
    spotifast.packages."${system}".default
  ];

  qtPkgs = with pkgs; [
    adwaita-qt6
    libsForQt5.qt5ct
    kdePackages.qt6ct
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
  ];

  gpuOffloadPkgs = builtins.map (pkg': GPUOffloadApp pkg'.pkg pkg'.name) [
    {
      pkg = pkgs.steam;
      name = "steam";
    }
    {
      pkg = pkgs.heroic;
      name = "com.heroicgameslauncher.hgl";
    }
  ];

  pkgs' = with pkgs; [
    antigravity-cli
    bubblewrap
    brave
    brightnessctl
    celluloid
    chatgpt
    discord
    fastfetch
    grimblast
    guestfs-tools
    helium
    heroic
    hyprlock
    hyprshutdown
    keepassxc
    libinput-gestures
    looking-glass-client
    mpv
    meshlab
    networkmanagerapplet
    obsidian
    onlyoffice-desktopeditors
    openvpn
    pavucontrol
    polkit_gnome
    qbittorrent
    readest
    satty
    seahorse
    spotify
    swaybg
    swaynotificationcenter
    tigervnc
    kdePackages.dolphin
    virtiofsd
    wl-clipboard
    waybar
    xarchiver
    mkcert
    nssTools
  ];
in
{
  programs.direnv = {
    enable = true;
    loadInNixShell = true;
    nix-direnv.enable = true;
  };

  programs.uwsm.enable = true;
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  programs.nix-ld.enable = true;

  programs.xfconf.enable = true;

  programs.zsh.enable = true;

  environment.systemPackages =
    with apps;
    defaults ++ devTools ++ overlayPkgs ++ gpuOffloadPkgs ++ pkgs' ++ qtPkgs;
  # ++ (with pkgs; [
  #   antigravity-cli
  #   bubblewrap
  #   brave
  #   brightnessctl
  #   celluloid
  #   chatgpt
  #   discord
  #   fastfetch
  #   grimblast
  #   guestfs-tools
  #   helium
  #   heroic
  #   hyprlock
  #   hyprshutdown
  #   keepassxc
  #   libinput-gestures
  #   looking-glass-client
  #   mpv
  #   meshlab
  #   networkmanagerapplet
  #   obsidian
  #   onlyoffice-desktopeditors
  #   openvpn
  #   pavucontrol
  #   polkit_gnome
  #   qbittorrent
  #   readest
  #   satty
  #   seahorse
  #   spotify
  #   swaybg
  #   swaynotificationcenter
  #   tigervnc
  #   kdePackages.dolphin
  #   virtiofsd
  #   wl-clipboard
  #   waybar
  #   xarchiver
  #   mkcert
  #   nssTools
  #   (GPUOffloadApp pkgs.steam "steam")
  #   (GPUOffloadApp pkgs.heroic "com.heroicgameslauncher.hgl")
  # ])
  # ++ (with pkgs; [
  #   inputs.matugen.packages.${system}.default
  #   inputs.spotifast.packages."${stdenv.hostPlatform.system}".default
  #   inputs.zen-browser.packages.${stdenv.hostPlatform.system}.default
  # ]);

  programs.localsend.enable = true;
  programs.steam.enable = true;
  # Optional: explicitly enable firewall opening (default is true)
  # programs.localsend.openFirewall = true;
}
