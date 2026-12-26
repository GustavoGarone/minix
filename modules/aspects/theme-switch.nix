# Runtime light/dark switching. Both themes are built on every rebuild: dark is
# the regular Home Manager config, light a specialisation of it (stylix.nix).
# `theme-switch` activates one or the other, so switching needs neither a
# rebuild nor root.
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
  };
}
