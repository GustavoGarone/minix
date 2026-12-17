{inputs, ...}: {
  den.aspects.apps.browsers.helium = {
    # NixOS module rather than the Home Manager one: it writes policies to
    # /etc/chromium/policies/managed, which Chromium reads reliably; user-level
    # policy files (what the HM module writes) are often ignored.
    nixos = {
      imports = [inputs.helium.nixosModules.default];
      programs.helium = {
        enable = true;
        policies = {
          # IDs from the Chrome Web Store. No update URL: Chromium falls back to
          # the store's default, which Helium routes through its own proxy.
          # uBlock Origin is not listed: Helium ships it built in as a
          # component extension, and the store no longer serves the MV2 build.
          ExtensionInstallForcelist = [
            "fcoeoabgfenejglbffodgkkbkcdhcgfn" # Claude
          ];

          # DoH via Cloudflare. "secure" rather than "automatic": automatic
          # silently falls back to the system resolver when Chromium can't
          # parse the host config (nsswitch has mymachines/myhostname here).
          DnsOverHttpsMode = "secure";
          DnsOverHttpsTemplates = "https://cloudflare-dns.com/dns-query";
        };
      };
    };
  };
}
