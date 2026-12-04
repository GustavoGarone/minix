{
  den.aspects.apps.telegram = {
    homeManager = {pkgs, ...}: {
      home.packages = [pkgs.telegram-desktop];
    };
  };
}
