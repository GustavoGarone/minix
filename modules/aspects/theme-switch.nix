# Runtime light/dark switching. Both themes are built on every rebuild: dark is
# the regular Home Manager config, light a specialisation of it. `theme-switch`
# activates one or the other, so switching needs neither a rebuild nor root.
{
  den.aspects.theme-switch = {
    nixos = {
      config,
      lib,
      pkgs,
      utils,
      ...
    }: let
      theme-switch = pkgs.writeShellApplication {
        name = "theme-switch";
        runtimeInputs = [
          config.nix.package
          config.systemd.package
          pkgs.awww
          pkgs.coreutils
          pkgs.jq
          pkgs.libnotify
          pkgs.procps
          pkgs.util-linux
          pkgs.waypaper
        ];
        text = builtins.readFile ./theme-switch.sh;
      };
      users = config.home-manager.users;
    in {
      environment.systemPackages = [theme-switch];

      # An active light generation has no link back to dark, so both are exposed
      # here. This also keeps them from being garbage collected.
      environment.etc =
        lib.concatMapAttrs (name: hm: {
          "theme-switch/${name}/dark".source = hm.home.activationPackage;
          "theme-switch/${name}/light".source =
            hm.specialisation.light.configuration.home.activationPackage;
        })
        users;

      # Boot and rebuilds always activate dark; go back to the saved theme.
      # The leading "-" keeps a failure here from failing the whole unit.
      systemd.services = lib.mapAttrs' (name: _:
        lib.nameValuePair "home-manager-${utils.escapeSystemdPath name}" {
          serviceConfig.ExecStartPost = "-${lib.getExe theme-switch} restore";
        })
      users;
    };

    homeManager = {lib, ...}: {
      specialisation.light.configuration = {config, ...}: {
        stylix = {
          polarity = "light";
          # Everforest Light (soft) backgrounds and hues, with text and accents
          # darkened to at least 4.5:1 contrast; upstream's sit around 2.5:1.
          base16Scheme = {
            scheme = "Everforest Light Contrast";
            slug = "everforest-light-contrast";
            author = "Based on Everforest by Sainnhe Park";
            base00 = "f3ead3";
            base01 = "eae4ca";
            base02 = "ddd8be";
            base03 = "626e60";
            base04 = "55636b";
            base05 = "3a464c";
            base06 = "2d353b";
            base07 = "232a2e";
            base08 = "b83a34";
            base09 = "a44c0d";
            base0A = "82600b";
            base0B = "606c09";
            base0C = "247255";
            base0D = "2a6c90";
            base0E = "9a4682";
            base0F = "7a5c46";
          };
        };

        programs.kitty = {
          # Thicker glyphs: thin fonts look washed out dark-on-light.
          settings.text_composition_strategy = "1.7 30";
          # Stylix's bright black is almost the background colour, and its
          # selection almost the text colour.
          extraConfig = lib.mkAfter ''
            color8 ${config.lib.stylix.colors.withHashtag.base03}
            selection_background ${config.lib.stylix.colors.withHashtag.base02}
          '';
        };
      };
    };
  };
}
