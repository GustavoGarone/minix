{inputs, ...}: {
  # CLI (`agy`). It writes to ~/.gemini/antigravity-cli/settings.json at runtime,
  # so that file must stay mutable: don't manage it with Home Manager.
  den.aspects.apps.antigravity-cli.homeManager = {pkgs, ...}: {
    home.packages = [
      inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-cli
    ];
  };

  # Standalone desktop app, not the IDE (that one is google-antigravity-ide).
  den.aspects.apps.antigravity.homeManager = {pkgs, ...}: {
    home.packages = [
      (inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity.override {
        # Browser the agent drives. The default is Google Chrome opened on the
        # user's own profile; give it a Chromium without that instead.
        browserPkg = pkgs.chromium;
        useUserProfile = false;
      })
    ];
  };
}
