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

    programs.fuzzel = {
      enable = true;
      settings = {
        main.terminal = "ghostty -e";
        colors = {
          background = "191724ff";
          text = "e0def4ff";
          prompt = "c4a7e7ff";
          input = "e0def4ff";
          match = "eb6f92ff";
          selection = "403d52ff";
          selection-text = "e0def4ff";
          selection-match = "eb6f92ff";
          counter = "908caaff";
          border = "c4a7e7ff";
        };
      };
    };

    xdg.configFile."labwc/rc.xml".text = ''
      <?xml version="1.0"?>
      <labwc_config>
        <keyboard>
          <default />
          <keybind key="W-space">
            <action name="Execute" command="fuzzel" />
          </keybind>
        </keyboard>
      </labwc_config>
    '';

    gtk = {
      enable = true;
      colorScheme = "dark";
    };
  };
}
