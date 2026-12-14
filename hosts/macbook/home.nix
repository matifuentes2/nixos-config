{
  config,
  lib,
  pkgs,
  username,
  ...
}:

{
  imports = [
    ../../modules/home/common.nix
    ../../modules/home/darwin.nix
  ];

  home.username = username;
  home.homeDirectory = "/Users/${username}";

  # This is the first Home Manager version used for this macOS host.
  home.stateVersion = "25.11";

  home.shellAliases.rebuild = "sudo darwin-rebuild switch --flake ~/nixos-config#macbook";

  # Karabiner-Elements 17 warns when karabiner.json is not writable and does not
  # reload a symlinked file, so install a regular copy instead of a store link.
  # The tracked file wins on every activation; settings changed in the app are
  # kept once as karabiner.json.backup so they can be ported to the repository.
  home.activation.installKarabinerConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    karabiner_source=${./karabiner/karabiner.json}
    karabiner_target="$HOME/.config/karabiner/karabiner.json"
    if [[ -L "$karabiner_target" ]] || ! cmp -s "$karabiner_source" "$karabiner_target"; then
      if [[ -f "$karabiner_target" && ! -L "$karabiner_target" ]]; then
        run cp -p "$karabiner_target" "$karabiner_target.backup"
      fi
      run mkdir -p "$HOME/.config/karabiner"
      # Rename into place so Karabiner never reads a partially written file.
      run install -m 600 "$karabiner_source" "$karabiner_target.nix-new"
      run mv -f "$karabiner_target.nix-new" "$karabiner_target"
    fi
  '';

  # Authenticate GitHub HTTPS remotes with the GitHub CLI login. The token stays
  # in the macOS keychain; a fresh install only needs `gh auth login` once.
  home.packages = [ pkgs.gh ];
  programs.git = {
    enable = true;
    settings.credential =
      lib.genAttrs
        [
          "https://github.com"
          "https://gist.github.com"
        ]
        (_: {
          # The empty entry clears the system-wide osxkeychain helper.
          helper = [
            ""
            "!${lib.getExe pkgs.gh} auth git-credential"
          ];
        });
  };

  home.file = {
    # Karabiner-Elements is installed by nix-darwin's Homebrew module. Keep its
    # imported complex-modification rule reproducible; the activation step below
    # installs the active configuration.
    ".config/karabiner/assets/complex_modifications/1698155918.json".source =
      ./karabiner/assets/complex_modifications/1698155918.json;

    # Kitty is installed as a Homebrew cask, while Home Manager owns its
    # configuration and background image.
    ".config/kitty/background.jpg".source = ./kitty/background.jpg;
    # Replace the pre-existing dotfiles symlink during the first activation.
    ".config/kitty/kitty.conf".force = true;
    ".config/kitty/kitty.conf".text =
      builtins.replaceStrings
        [ "@backgroundImage@" ]
        [ "${config.home.homeDirectory}/.config/kitty/background.jpg" ]
        (builtins.readFile ./kitty/kitty.conf);
  };
}
