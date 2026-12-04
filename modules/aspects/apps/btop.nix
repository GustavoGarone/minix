{
  den.aspects.apps.btop = {
    homeManager = {pkgs, ...}: {
      programs.btop = {
        enable = true;
        # btop dlopen()s libnvidia-ml, which lives in /run/opengl-driver/lib
        package = pkgs.symlinkJoin {
          name = "btop-with-gpu";
          paths = [pkgs.btop];
          nativeBuildInputs = [pkgs.makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/btop \
              --suffix LD_LIBRARY_PATH : /run/opengl-driver/lib
          '';
        };
        settings = {
          vim_keys = true;
          proc_left = true;
        };
      };
    };
  };
}
