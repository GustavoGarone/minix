{
  inputs,
  den,
  ...
}: let
  # Public key of the jetls-nix Cachix cache (JETLS and jlfmt). Set to null to
  # stop using the cache (both are then built locally).
  jetlsCacheKey = "jetls-nix.cachix.org-1:NV1wdLix0eRK1BXK+kslibtvBJqKc4DQ7RBcMHByIgs=";
  # JETLS, jlfmt and Julia built from the nixpkgs pin matching this system's
  # NixOS release, so they come from the cache.
  juliaPkgs = pkgs: inputs.jetls-nix.lib.packagesFor pkgs;
in {
  den.aspects.development.julia = {
    includes = [
      den.aspects.development.julia.jetls # comment out to disable JETLS
    ];

    nixos = {lib, ...}: {
      nix.settings = lib.mkIf (jetlsCacheKey != null) {
        substituters = ["https://jetls-nix.cachix.org"];
        trusted-public-keys = [jetlsCacheKey];
      };
    };

    homeManager = {
      pkgs,
      lib,
      config,
      ...
    }: {
      # The exact Julia JETLS (Helix) runs on: nixpkgs' julia-bin, the official
      # upstream binaries, as a normal julia install. They ship their full set
      # of compiler support libraries (libgfortran, libquadmath, libstdc++, ...)
      # laid out as Julia's BinaryBuilder artifacts (JLLs) expect, so packages
      # like Distributions/SpecialFunctions work without per-library fixes.
      # nixpkgs' source-built `julia` doesn't: its GCC 14 libgfortran no longer
      # pulls in libquadmath, so OpenSpecFun_jll fails to load.
      #
      # Sharing one build with JETLS also shares ~/.julia/compiled: package
      # caches are keyed by the exact Julia build, so packages compile once.
      home.packages = [(juliaPkgs pkgs).julia];

      programs.helix.languages.language = [
        {
          name = "julia";
          # Always replaces the built-in LanguageServer.jl entry, which hangs on
          # Julia 1.12+: JETLS if its aspect is included, otherwise no server.
          language-servers =
            lib.optional (config.programs.helix.languages.language-server ? jetls) "jetls";
          auto-format = true;
          formatter.command = lib.getExe (juliaPkgs pkgs).jlfmt;
        }
      ];
    };

    jetls.homeManager = {
      pkgs,
      lib,
      ...
    }: {
      programs.helix.languages.language-server.jetls = {
        command = lib.getExe (juliaPkgs pkgs).jetls;
        args = ["serve"];
        # Helix's default is 20s. JETLS loads the project's environment
        # (e.g. Plots) during `initialize`, which took ~35s on a cold start;
        # past the timeout Helix drops the server.
        timeout = 120;
      };
    };
  };
}
