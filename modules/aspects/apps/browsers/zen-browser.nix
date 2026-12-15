{
  inputs,
  system,
  ...
}: {
  den.aspects.apps.browsers.zen-browser = {
    homeManager = {config, ...}: let
      zen-browser = inputs.zen-browser.packages.${system}.beta;
      profile = config.programs.zen-browser.profiles.minze;
      mkExtensionSettings = builtins.mapAttrs (_: pluginId: {
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginId}/latest.xpi";
        installation_mode = "force_installed";
      });

      extensions = mkExtensionSettings {
        "addon@darkreader.org" = "darkreader";
        "78272b6fa58f4a1abaac99321d503a20@proton.me" = "proton-pass";
        "uBlock0@raymondhill.net" = "ublock-origin";
        "com.program1519.youtube.removeborder@example.com" = "youtube-remove-border-radius";
        "myallychou@gmail.com" = "youtube-recommended-videos"; # Unhook
        "jobcentertycoon@gmail.com" = "cookie-auto-decline";
      };
    in {
      imports = [inputs.zen-browser.homeModules.beta];
      stylix.targets.zen-browser.profileNames = ["minze"];

      programs.zen-browser = {
        enable = true;

        setAsDefaultBrowser = true;
        enablePrivateDesktopEntry = true;

        profiles.minze = rec {
          mods = let
            zenMods = {
              betterUnloadedTabs = "f7c71d9a-bce2-420f-ae44-a64bd92975ab";
              floatingStatusBar = "906c6915-5677-48ff-9bfc-096a02a72379";
              cleanedURLBar = "a5f6a231-e3c8-4ce8-8a8e-3e93efd6adec";
              noHighlightSplit = "f50841b2-5e4a-4534-985d-b7f7b96088c2";
            };
          in [
            zenMods.betterUnloadedTabs
            zenMods.cleanedURLBar
            zenMods.floatingStatusBar
            zenMods.noHighlightSplit
          ];

          settings = {
            "media.videocontrols.picture-in-picture.video-toggle.enabled" = false;
            "browser.tabs.hoverPreview.enabled" = true;
            "media.hardware-video-decoding.force-enabled" = true;
            "media.ffmpeg.vaapi.enabled" = true;
            "media.av1.enabled" = false;

            "zen.urlbar.behavior" = "float";
            "zen.workspaces.separate-essentials" = false;
            "zen.tabs.vertical.right-side" = true;
            "zen.welcome-screen.seen" = true;

            # DoH via Cloudflare
            "network.trr.mode" = 2;
            "network.trr.uri" = "https://cloudflare-dns.com/dns-query";
          };

          containersForce = true;
          containers = {
            personal = {
              color = "blue";
              icon = "circle";
              id = 1;
            };
            usp = {
              color = "yellow";
              icon = "circle";
              id = 2;
            };
            imejr = {
              color = "toolbar";
              icon = "circle";
              id = 3;
            };
          };

          spacesForce = true;
          spaces = {
            Web = {
              position = 1000;
              icon = "🌐";
              container = containers.personal.id;
            };
            Estudo = {
              position = 1001;
              icon = "📖";
              container = containers.usp.id;
            };
            Website = {
              position = 1002;
              icon = "⚖️";
              container = containers.personal.id;
            };
            ImeJR = {
              position = 1003;
              icon = "🧊";
              container = containers.imejr.id;
            };
            Drelling = {
              position = 1004;
              icon = "🍧";
              container = containers.personal.id;
            };
          };

          pinsForce = true;
          pins = {
            "WhatsApp" = {
              url = "https://web.whatsapp.com/";
              workspace = profile.spaces.Web.id;
              isEssential = true;
              position = 100;
            };
            "GitHub" = {
              url = "https://github.com/GustavoGarone";
              workspace = profile.spaces.Web.id;
              isEssential = true;
              position = 101;
            };
            "Proton" = {
              workspace = profile.spaces.Web.id;
              isGroup = true;
              isFolderCollapsed = true;
              editedTitle = true;
              position = 201;
            };
            "Proton Pass" = {
              url = "https://pass.proton.me/";
              workspace = profile.spaces.Web.id;
              position = 202;
              folderParentId = profile.pins.Proton.id;
            };
            "Proton Mail" = {
              url = "https://mail.proton.me/";
              workspace = profile.spaces.Web.id;
              position = 203;
              folderParentId = profile.pins.Proton.id;
            };
            "Proton Calendar" = {
              url = "https://calendar.proton.me/";
              workspace = profile.spaces.Web.id;
              position = 204;
              folderParentId = profile.pins.Proton.id;
            };
            "Gmail" = {
              url = "https://mail.google.com/mail/";
              workspace = profile.spaces.Web.id;
              position = 205;
            };
            "Emailusp" = {
              url = "https://mail.google.com/mail/";
              workspace = profile.spaces.Estudo.id;
              position = 206;
            };
            "E-Disciplinas" = {
              url = "https://edisciplinas.usp.br/";
              workspace = profile.spaces.Estudo.id;
              position = 207;
            };
            "Alexandre Langaro" = {
              url = "https://alexandrelangaro.com/";
              workspace = profile.spaces.Website.id;
              position = 208;
            };
            "EmailJr" = {
              url = "https://mail.google.com/mail/";
              workspace = profile.spaces.ImeJR.id;
              position = 209;
            };
            "imood" = {
              url = "https://www.imood.com/dashboard";
              workspace = profile.spaces.Drelling.id;
              position = 210;
            };
          };
        };

        policies = {
          DisablePocket = true;
          DisableTelemetry = true;
          NoDefaultBookmarks = true;
          DontCheckDefaultBrowser = true;
          OfferToSaveLogins = false;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          AutofillCreditCartEnabled = false;
          AutofillAddressEnabled = false;
          ExtensionSettings = extensions;
          EnableTrackingProtection = {
            Value = true;
            Locked = true;
            Cryptomining = true;
            Fingerprinting = true;
          };
        };
      };

      xdg.mimeApps = let
        value = zen-browser.meta.desktopFileName;
        associations = builtins.listToAttrs (map (name: {inherit name value;}) [
          "application/x-extension-shtml"
          "application/x-extension-xhtml"
          "application/x-extension-html"
          "application/x-extension-xht"
          "application/x-extension-htm"
          "x-scheme-handler/unknown"
          "x-scheme-handler/mailto"
          "x-scheme-handler/chrome"
          "x-scheme-handler/about"
          "x-scheme-handler/https"
          "x-scheme-handler/http"
          "application/xhtml+xml"
          "application/json"
          "text/plain"
          "text/html"
        ]);
      in {
        associations.added = associations;
        defaultApplications = associations;
      };
    };
  };
}
