{
  __findFile,
  inputs,
  ...
}: {
  den.aspects.apps.discord = {host, ...}: {
    includes = [(<den/unfree> ["discord"])];

    homeManager = {
      imports = [inputs.nixcord.homeModules.nixcord];

      # Stylix misses many of Discord's current colour variables. They keep the
      # value of the mode Discord itself is in, e.g. white text on a light theme.
      stylix.targets.nixcord.extraCss = builtins.readFile ./discord.css;

      programs.nixcord = {
        enable = true;
        # The official client (discord.electron.enable) is off by default
        vesktop = {
          enable = true;
          # Keeps vesktop identical to nixpkgs' (cached) instead of rebuilding it
          useSystemVencord = false;
        };

        config = {
          plugins = {
            alwaysTrust.enable = true;
            anonymiseFileNames.enable = true;
            betterUploadButton.enable = true;
            blurNsfw.enable = true;
            clearUrls.enable = true;
            copyEmojiMarkdown.enable = true;
            crashHandler.enable = true;
            fakeNitro.enable = true;
            fixYoutubeEmbeds.enable = true;
            friendInvites.enable = true;
            gifPaste.enable = true;
            mentionAvatars.enable = true;
            messageClickActions.enable = true;
            messageLinkEmbeds.enable = true;
            noF1.enable = true;
            noTypingAnimation.enable = true;
            openInApp.enable = true;
            pictureInPicture.enable = true;
            pinDms.enable = true;
            typingTweaks.enable = true;
            validReply.enable = true;
            validUser.enable = true;
            voiceDownload.enable = true;
            volumeBooster.enable = true;
            whoReacted.enable = true;
            youtubeAdblock.enable = true;
          };
        };
      };
    };
  };
}
