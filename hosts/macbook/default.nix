{
  config,
  homebrew-cask,
  homebrew-core,
  homebrew-notproton,
  lib,
  pkgs,
  username,
  ...
}:

let
  cuaDriver = pkgs.callPackage ../../packages/cua-driver.nix { };
in
{
  imports = [
    ../../modules/system/common.nix
  ];

  networking.hostName = "macbook";
  networking.computerName = "MacBook";

  # Required by user-scoped nix-darwin options and Home Manager.
  system.primaryUser = username;
  users.users.${username}.home = "/Users/${username}";

  # Configure the shell shipped with macOS. User-level zsh configuration lives
  # in modules/home/darwin.nix.
  programs.zsh.enable = true;

  # Fully declarative taps replace Homebrew's mutable Library/Taps directory
  # with a Nix-store symlink. Preserve existing checkouts during the one-time
  # migration before nix-homebrew validates that path.
  system.activationScripts.setup-homebrew.text = lib.mkBefore ''
    taps="/opt/homebrew/Library/Taps"
    backup="/opt/homebrew/Library/Taps.pre-nix-homebrew"

    if [[ -d "$taps" && ! -L "$taps" ]]; then
      if [[ -e "$backup" || -L "$backup" ]]; then
        >&2 echo "error: Cannot preserve existing Homebrew taps because $backup already exists"
        exit 1
      fi

      >&2 echo "preserving existing Homebrew taps in $backup..."
      /bin/mv "$taps" "$backup"
    fi
  '';

  # Remove legacy npm Pi installs so the declarative Home Manager wrapper wins
  # on PATH. Old global installs have existed under both the historical
  # @mariozechner scope and the current @earendil-works scope.
  system.activationScripts.postActivation.text = lib.mkAfter ''
    cleanup_legacy_pi_prefix() {
      local prefix="$1"
      local legacy_bin="$prefix/bin/pi"
      local legacy_target
      local remove_legacy_bin=false
      local legacy_lib

      legacy_target="$(/usr/bin/readlink "$legacy_bin" 2>/dev/null || true)"
      case "$legacy_target" in
        *"@mariozechner/pi-coding-agent"*|*"@earendil-works/pi-coding-agent"*)
          remove_legacy_bin=true
          ;;
      esac

      # npm normally creates a symlink, but also recognize a generated text shim.
      if [[ "$remove_legacy_bin" == false && -f "$legacy_bin" ]] \
        && /usr/bin/grep -aEq \
          '@(mariozechner|earendil-works)/pi-coding-agent' "$legacy_bin"; then
        remove_legacy_bin=true
      fi

      if [[ "$remove_legacy_bin" == true ]]; then
        >&2 echo "removing legacy npm pi shim at $legacy_bin"
        /bin/rm -f "$legacy_bin"
      elif [[ -e "$legacy_bin" || -L "$legacy_bin" ]]; then
        >&2 echo "preserving unrelated executable at $legacy_bin"
      fi

      for legacy_lib in \
        "$prefix/lib/node_modules/@mariozechner/pi-coding-agent" \
        "$prefix/lib/node_modules/@earendil-works/pi-coding-agent"
      do
        if [[ -d "$legacy_lib" ]]; then
          >&2 echo "removing legacy npm pi package at $legacy_lib"
          /bin/rm -rf "$legacy_lib"
        fi
      done
    }

    cleanup_legacy_pi_prefix /opt/homebrew
    for node_prefix in /Users/${username}/.local/share/mise/installs/node/*; do
      [[ -d "$node_prefix" ]] || continue
      cleanup_legacy_pi_prefix "$node_prefix"
    done

    # NotProton is not signed with an Apple Developer ID, so its cask requires
    # clearing the quarantine flag before Gatekeeper lets it open.
    if [[ -d /Applications/NotProton.app ]]; then
      /usr/bin/xattr -dr com.apple.quarantine /Applications/NotProton.app || true
    fi

    # Cua Driver (Pi computer use) only trusts its daemon and Accessibility/
    # Screen Recording grants at /Applications/CuaDriver.app. No Homebrew cask
    # exists, so install the pinned, Developer ID-signed bundle from the store
    # with the same steps as upstream's installer. Grants survive updates
    # because they are bound to the signing identity, not the version.
    cua_app=/Applications/CuaDriver.app
    cua_source=${cuaDriver}/libexec/cua-driver/CuaDriver.app
    cua_installed="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" \
      "$cua_app/Contents/Info.plist" 2>/dev/null || true)"
    if [[ "$cua_installed" != "${cuaDriver.version}" ]] \
      || ! /usr/bin/codesign --verify --deep --strict "$cua_app" 2>/dev/null; then
      >&2 echo "installing CuaDriver.app ${cuaDriver.version}..."
      /usr/bin/pkill -f "$cua_app/Contents/MacOS/cua-driver" 2>/dev/null || true
      /bin/rm -rf "$cua_app.nix-new"
      /usr/bin/ditto "$cua_source" "$cua_app.nix-new"
      if /usr/bin/codesign --verify --deep --strict "$cua_app.nix-new"; then
        /bin/rm -rf "$cua_app"
        /bin/mv "$cua_app.nix-new" "$cua_app"
        /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister \
          -f "$cua_app" || true
      else
        /bin/rm -rf "$cua_app.nix-new"
        >&2 echo "error: CuaDriver.app failed signature verification; keeping the existing copy"
      fi
    fi
  '';

  # nix-homebrew installs the pinned Homebrew distribution. nix-darwin then
  # manages the applications below with Homebrew Bundle.
  nix-homebrew = {
    enable = true;
    user = username;
    autoMigrate = true;
    taps = {
      "homebrew/homebrew-core" = homebrew-core;
      "homebrew/homebrew-cask" = homebrew-cask;
      "notprotonnot/homebrew-notproton" = homebrew-notproton;
    };
    mutableTaps = false;
  };

  homebrew = {
    enable = true;
    enableBashIntegration = false;
    enableZshIntegration = false;
    taps = builtins.attrNames config.nix-homebrew.taps;

    # Activation upgrades realize declared versions instead of silently
    # retaining older application bundles.
    onActivation = {
      autoUpdate = false;
      upgrade = true;
    };
    casks = [
      "betterdisplay"
      "bitwarden"
      "chatgpt"
      "google-chrome"
      "hiddenbar"
      "karabiner-elements"
      "kitty"
      "notprotonnot/notproton/notproton"
      "raycast"
      "rectangle"
      "rustdesk"
      "steam"
      {
        name = "t3-code";
        greedy = true;
      }
      "tailscale-app"
      "whatsapp"
    ];
  };

  # Amphetamine is only distributed through the Mac App Store. Use this module
  # rather than homebrew.masApps: a missing App Store sign-in fails Homebrew
  # Bundle and aborts activation, while this step only reports the error.
  programs.mas = {
    enable = true;
    packages.Amphetamine = 937984704;
  };

  # The tailscale-app cask ships its CLI inside the app bundle without putting
  # it on PATH. Tools such as T3 Code look up `tailscale` on PATH, so expose a
  # wrapper that always matches the installed app's version.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "tailscale" ''
      export TAILSCALE_BE_CLI=1
      exec /Applications/Tailscale.app/Contents/MacOS/Tailscale "$@"
    '')
  ];

  fonts.packages = [ pkgs.jetbrains-mono ];

  # Keep this value when upgrading nix-darwin; it controls compatibility
  # defaults rather than the installed macOS version.
  system.stateVersion = 6;
}
