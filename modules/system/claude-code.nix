{ ... }:

{
  # Pin the same upstream release on every host. Checksums come from
  # https://downloads.claude.ai/claude-code-releases/2.1.346/manifest.json.
  nixpkgs.overlays = [
    (final: prev: {
      claude-code = prev.claude-code.override {
        manifest = {
          version = "2.1.346";
          platforms = {
            darwin-arm64.checksum = "65f4f3b6c732e4207d2aec33a56242f7d56174de531c76ac7ac5af402dc62136";
            linux-arm64.checksum = "da5e5a2b886c5d1322ceaeb7f187007f7fb43bed5420e570d8de7f136d2f9efb";
            linux-x64.checksum = "b76dfbed1b73751a5485bb8d44ea15325854909ac82010a77143b6210c220d06";
          };
        };
      };
    })
  ];
}
