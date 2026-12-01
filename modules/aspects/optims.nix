{
  den.aspects.optims = let
    nix = {
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 15d";
      };
      settings.auto-optimise-store = true;
    };
  in {
    nixos = {
      inherit nix;
      zramSwap = {
        enable = true;
        priority = 100;
        memoryPercent = 50;
      };
      boot.kernel.sysctl."vm.swappiness" = 100;

      services.earlyoom = {
        enable = true;
        enableNotifications = true;
        freeMemThreshold = 5; # % available RAM (default 10)
        freeSwapThreshold = 5; # % free swap (default 10)
        extraArgs = [
          # Steam client, its helpers, Proton/Wine games (comm is truncated to 15 chars)
          "--prefer"
          "^(steam.*|reaper|pressure-vessel.*|proton.*|wine.*|gamescope.*|.*\\.exe)$"
          # Never kill the compositor (and its Xwayland) or core session daemons
          "--avoid"
          "^(niri|xwayland-satell|Xwayland|systemd|dbus-.*|pipewire.*|wireplumber)$"
        ];
      };

      services.fstrim = {
        enable = true;
        interval = "weekly";
      };

      fileSystems."/".options = ["noatime"];
    };
    homeManager = {
      nix = {inherit (nix) gc;};
    };
  };
}
