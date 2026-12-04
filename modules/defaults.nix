{den, ...}: {
  # https://github.com/denful/den/issues/694
  den.schema.host.includes = [den.batteries.user-aspects];

  den.default = {
    includes = [
      # including the `host-aspects` batteries will
      # forward any `homeManager` key from the host
      # to the user.
      # https://den.denful.dev/reference/batteries/#denbatterieshost-aspects
      den.batteries.host-aspects
    ];

    nixos = {host}: {
      nixpkgs.config.allowUnfree = true;

      networking.hostName = host.hostName;

      time.timeZone = "America/Sao_Paulo";

      programs.gnupg.agent.enable = true;

      services.xserver.xkb.layout = host.keyboardLayout;
      console.useXkbConfig = true;

      i18n.defaultLocale = "en_US.UTF-8";
      i18n.extraLocaleSettings = {
        LC_ADDRESS = "pt_BR.UTF-8";
        LC_IDENTIFICATION = "pt_BR.UTF-8";
        LC_MEASUREMENT = "pt_BR.UTF-8";
        LC_MONETARY = "pt_BR.UTF-8";
        LC_NAME = "pt_BR.UTF-8";
        LC_NUMERIC = "pt_BR.UTF-8";
        LC_PAPER = "pt_BR.UTF-8";
        LC_TELEPHONE = "pt_BR.UTF-8";
        LC_TIME = "pt_BR.UTF-8";
      };

      nix.settings.experimental-features = ["nix-command" "flakes"];
    };
  };
}
