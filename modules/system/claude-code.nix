{ ... }:

{
  # Pin the same upstream release on every host. Checksums come from
  # https://downloads.claude.ai/claude-code-releases/2.1.337/manifest.json.
  nixpkgs.overlays = [
    (final: prev: {
      claude-code = prev.claude-code.override {
        manifest = {
          version = "2.1.337";
          platforms = {
            darwin-arm64.checksum = "75b51a9f6ec341865954479a8ea2096e4831222816712b51bb32ace1ee45657f";
            linux-arm64.checksum = "1159d8c5981163c3c988f8f543f0314ae2decee19d9c97926bad203ce93fb5ca";
            linux-x64.checksum = "e102f5752019657477a0f39f9c8eed2bab7bf99e6adbbe4be10f939a8990e282";
          };
        };
      };
    })
  ];
}
