{
  den.aspects.services.tailscale = {
    nixos = {
      services.tailscale.enable = true;
    };

    homeManager = {pkgs, ...}: {
      programs.ssh.extraConfig = ''
        Host marcio-pintudo
          HostName homelab
          Port 2173
          User goog
      '';
    };
  };
}
