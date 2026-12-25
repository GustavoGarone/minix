{den, ...}: {
  den.hosts.x86_64-linux.desktop = {
    gitSigningKey = "A689A86A2F82A235";
    displays = {
      HDMI-A-1 = {
        primary = true;
        refresh = 74.986;
        width = 1920;
        height = 1080;
      };
    };
  };

  den.aspects.desktop = {
    includes = with den.aspects; [
      stylix
      theme-switch
      optims
      utils
      xdg
      gaming

      desktop-environments.niri.with-waybar

      development.git
      development.direnv
      development.julia
      development.postgresql
      editors.helix
      terminals.kitty
      shells.fish

      apps.browsers.zen-browser
      apps.browsers.helium
      apps.discord
      apps.obsidian
      apps.fastfetch
      apps.mpv
      apps.btop
      apps.zellij
      apps.yazi
      apps.proton-vpn
      apps.gsr
      apps.pianoteq
      apps.prismlauncher
      apps.claude-code
      apps.claude-desktop
      apps.antigravity
      apps.antigravity-cli
      apps.griasdi

      services.pipewire
      services.syncthing
      services.sunshine
    ];

    nixos = {
      system.stateVersion = "25.11"; # Did you read the comment?
    };
    homeManager = {
      home.stateVersion = "25.11"; # Please read the comment before changing.
    };
  };
}
