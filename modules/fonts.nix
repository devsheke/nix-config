{ pkgs, ... }: {
  fonts = {
    packages = with pkgs; [
      noto-fonts
      nerd-fonts.geist-mono
      nerd-fonts.overpass
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      inter
      nerd-fonts.jetbrains-mono
      font-awesome
    ];

    fontconfig = {
      defaultFonts = {
        sansSerif = [
          "Inter"
          "Noto Sans"
        ];
        monospace = [ "JetBrainsMono NFP" ];
      };
    };
  };
}
