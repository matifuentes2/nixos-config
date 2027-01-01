{ ... }:

{
  # Pin the same upstream release on every host. Checksums come from
  # https://downloads.claude.ai/claude-code-releases/2.1.358/manifest.json.
  nixpkgs.overlays = [
    (final: prev: {
      claude-code = prev.claude-code.override {
        manifest = {
          version = "2.1.358";
          platforms = {
            darwin-arm64.checksum = "82c0947e258f28cc8531d6d37fb367f06f2731c9bc06368a54038250c34b8d89";
            linux-arm64.checksum = "8e28298e689f84b8fbe66f09ecf9acade601a50383a2bf4631bb33dd1c21c401";
            linux-x64.checksum = "b4867406bbf4053e627d466a46dde08b509962e4f0cd240deefc08ed440617d5";
          };
        };
      };
    })
  ];
}
