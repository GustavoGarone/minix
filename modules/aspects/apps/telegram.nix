{inputs, ...}: {
  den.aspects.apps.telegram = {
    homeManager = {pkgs, ...}: let
      unstable = import inputs.nixpkgs-unstable {
        system = pkgs.stdenv.hostPlatform.system;
      };
    in {
      # From unstable: on 26.05, tg_owt is built against ffmpeg_6 headers but
      # Telegram links ffmpeg 8, so video calls abort in libavcodec
      # (h264_picture.c assertion). Unstable uses one ffmpeg for both.
      home.packages = [unstable.telegram-desktop];
    };
  };
}
