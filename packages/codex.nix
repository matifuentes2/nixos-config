{ lib, pkgs }:

let
  version = "0.177.1";
  sources = {
    aarch64-linux = {
      target = "aarch64-unknown-linux-musl";
      hash = "sha256-BST1HEqKcK99NLIz/mN/t2YoO2qpgD9z1Nm78NjN4wU=";
    };
    x86_64-linux = {
      target = "x86_64-unknown-linux-musl";
      hash = "sha256-rd3aVOSGpB44twB3HUuw2hodUcx3orV9vQ6/sI8Gq/M=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-Gik1FcJ8cghQSCnyfM29/y1nBhxNmviPhIRV6dNkjQI=";
    };
    x86_64-darwin = {
      target = "x86_64-apple-darwin";
      hash = "sha256-Sg/eTLbrqHTPcY/MtJAMdkgAGtUaYYupxekoLqNJWR4=";
    };
  };
  source = sources.${pkgs.stdenv.hostPlatform.system};
in
# Pin the complete upstream package rather than nixpkgs' older Codex release.
# Preserve its layout and signed Darwin binaries, including helper resources.
# Linux core binaries are static; patch the bundled dynamic voice runtime.
pkgs.stdenvNoCC.mkDerivation {
  pname = "codex";
  inherit version;
  src = pkgs.fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-${source.target}.tar.gz";
    inherit (source) hash;
  };
  sourceRoot = ".";
  dontBuild = true;
  dontFixup = pkgs.stdenv.hostPlatform.isDarwin;
  dontStrip = true;
  nativeBuildInputs = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    pkgs.autoPatchelfHook
    pkgs.makeWrapper
  ];
  # The aarch64 archive's bundled ripgrep links dynamically against libgcc_s.
  buildInputs = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    pkgs.alsa-lib
    pkgs.stdenv.cc.cc.lib
  ];
  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -R bin codex-package.json codex-path codex-resources "$out/"
    ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
      wrapProgram "$out/bin/codex" --prefix PATH : ${
        lib.makeBinPath [
          pkgs.ripgrep
          pkgs.bubblewrap
        ]
      }
    ''}
    runHook postInstall
  '';
  meta = {
    description = "OpenAI coding agent (upstream release)";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "codex";
    platforms = [
      "aarch64-linux"
      "x86_64-linux"
      "aarch64-darwin"
      "x86_64-darwin"
    ];
  };
}
