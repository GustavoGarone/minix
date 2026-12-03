{lib, ...}: {
  den.aspects.terminals.kitty = {host}: {
    homeManager = {pkgs, ...}: {
      # ctrl+shift+i: renderiza as fórmulas LaTeX visíveis numa janela flutuante.
      # O latex é chamado pelo caminho no store; nada entra no PATH.
      xdg.configFile."kitty/latex_view.py".source = pkgs.replaceVars ./kitty-latex.py {
        texbin = "${pkgs.texliveSmall.withPackages (ps: [ps.dvipng])}/bin";
      };

      programs.kitty = {
        enable = true;
        keybindings."kitty_mod+i" = "kitten latex_view.py";
        settings = {
          enable_audio_bell = false;
          cursor_shape = "block";
          cursor_shape_unfocused = "hollow";
          cursor_beam_thickness = 2;
          cursor_trail = 1;
          cursor_trail_decay = "0.1 0.4";
          cursor_trail_start_threshold = 0;
          cursor_blink_interval = 0;

          window_padding_width = 4;

          remember_window_size = true;
          resize_in_steps = true;

          shell = host.shell;
        };
        font = {
          size = lib.mkForce 10.0;
        };

        shellIntegration = {
          enableFishIntegration = true;
          mode = "no-cursor";
        };
      };
    };
  };
}
