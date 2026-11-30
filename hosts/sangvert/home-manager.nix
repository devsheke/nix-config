{ pkgs, vars, ... }:
let
  homeModules = ../../modules/packages/home-manager;
  chatgpt = pkgs.callPackage ../../modules/packages/chatgpt.nix { };
in
{
  home-manager.users.${vars.user} = {
    imports = [
      (homeModules + "/ghostty.nix")
      (homeModules + "/git.nix")
      (homeModules + "/nvim.nix")
      (homeModules + "/shell.nix")
      (homeModules + "/tmux.nix")
    ];

    home = {
      username = vars.user;
      homeDirectory = "/home/${vars.user}";
      stateVersion = "26.05";
      packages = [ chatgpt ];
    };

    gtk = {
      enable = true;
      colorScheme = "dark";
    };
  };
}
