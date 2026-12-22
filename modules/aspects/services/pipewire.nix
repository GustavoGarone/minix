{
  den.aspects.services.pipewire = {
    nixos = {
      security.rtkit.enable = true;

      # Let the device follow the source rate instead of resampling everything
      # to 48 kHz. It only switches while the device is idle.
      services.pipewire.extraConfig.pipewire."10-allowed-rates" = {
        "context.properties"."default.clock.allowed-rates" = [
          44100
          48000
          88200
          96000
          176400
          192000
        ];
      };
    };
  };
}
