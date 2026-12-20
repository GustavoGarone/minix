{
  den.aspects.gaming = {
    nixos = {pkgs, ...}: {
      environment.systemPackages = with pkgs; [
        mangohud
        (heroic.override {
          extraPkgs = pkgs':
            with pkgs'; [
              gamescope
              gamemode
            ];
        })
        protonup-rs
        r2modman
      ];

      programs.steam = {
        enable = true;
        protontricks.enable = true;
        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = true;
        localNetworkGameTransfers.openFirewall = true;
        gamescopeSession.enable = true;
        extraPackages = with pkgs; [
          gamemode
        ];
        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];
      };

      programs.gamemode = {
        enable = true;
        settings.general.renice = 10; # game beats background apps for CPU
      };
      programs.gamescope.enable = true;

      # Latency-aware scheduler, favors game threads on a saturated CPU
      services.scx-loader = {
        enable = true;
        config.default_sched = "scx_lavd";
      };

      # Proton uses ntsync automatically when /dev/ntsync exists
      boot.kernelModules = ["ntsync"];
      services.udev.extraRules = ''
        KERNEL=="ntsync", TAG+="uaccess"
      '';
    };
  };
}
