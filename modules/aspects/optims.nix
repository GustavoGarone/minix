{
  den.aspects.optims = let
    nix = {
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 15d";
      };
    };
  in {
    nixos = {
      nix =
        nix
        // {
          optimise.automatic = true;
        };

      boot.loader.grub.configurationLimit = 10;
      boot.loader.systemd-boot.configurationLimit = 10;

      zramSwap = {
        enable = true;
        priority = 100;
        memoryPercent = 100; # uncompressed cap, ~1/3 of that in real RAM
      };
      boot.kernel.sysctl = {
        # Recommended for zram
        "vm.swappiness" = 100; # 180 swapped out hot game memory
        "vm.watermark_boost_factor" = 0;
        "vm.page-cluster" = 0;
      };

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
