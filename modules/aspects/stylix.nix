{inputs, ...}: let
  # Stylix's own input: nixpkgs' base16-schemes predates the light Everforest
  # variants.
  scheme = name: "${inputs.stylix.inputs.tinted-schemes}/base16/${name}.yaml";
in {
  den.aspects.stylix = {
    nixos = {pkgs, ...}: {
      imports = [inputs.stylix.nixosModules.stylix];

      stylix = {
        enable = true;
        base16Scheme = scheme "chalk";
        polarity = "dark";

        icons = {
          enable = true;
          package = pkgs.adwaita-icon-theme;
          dark = "Adwaita";
          light = "Adwaita";
        };

        cursor = {
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Classic";
          size = 14;
        };

        fonts = {
          sizes.popups = 10;
          sansSerif = {
            package = pkgs.texlivePackages.nunito;
            name = "Nunito";
          };
          monospace = {
            package = pkgs.nerd-fonts.victor-mono;
            name = "VictorMono NF";
          };
        };
      };
    };

    homeManager = {lib, ...}: {
      stylix = {
        enable = true;
        fonts.sizes.desktop = 10;
        targets = {
          waybar = {
            font = "sansSerif";
            fonts.override.sansSerif.name = "Nunito, JetBrainsMono Nerd Font Propo";
            addCss = false;
          };
          cava.rainbow.enable = true;
          kitty.opacity.override.terminal = 0.95;
          wofi.fonts.override.monospace.name = "Nunito";
          obsidian.fonts.override.sizes.applications = 14;
          helix.opacity.override.terminal = 0;
          gtk.extraCss = "*{border-radius:0px;}";
        };
      };

      # Used by theme-switch.nix.
      specialisation.light.configuration = {config, ...}: {
        stylix = {
          polarity = "light";
          base16Scheme = scheme "everforest-light-soft";
          # Same hues, with text and accents darkened to at least 4.5:1
          # contrast; the scheme's own sit around 2.5:1.
          override = {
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
