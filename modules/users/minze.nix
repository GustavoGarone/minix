{den, ...}: let
  user = "minze";
  cfg = {
    classes = [
      "homeManager"
    ];
  };
in {
  den.aspects.${user} = {
    includes = [
      den.batteries.primary-user
      (den.batteries.user-shell "fish")
      den.aspects.apps.core.gui
      den.aspects.apps.telegram
      den.aspects.services.tailscale
    ];

    nixos = {
      users.users.${user} = {
        isNormalUser = true;
        description = user;
        extraGroups = [
          "user"
          "wheel"
          "networkmanager"
          "gamemode"
        ];
      };
    };

    homeManager = {pkgs, ...}: {
      home.packages = with pkgs; [
        high-tide
        proton-pass
        libreoffice
        foliate
        qbittorrent
        poppler-utils
      ];
      home.sessionVariables = {
        EDITOR = "hx";
      };
    };
  };

  den.hosts.x86_64-linux.laptop.users.${user} = cfg;
  den.hosts.x86_64-linux.desktop.users.${user} = cfg;
}
