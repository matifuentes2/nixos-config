{ ... }:

{
  # Pin the same upstream release on every host. Checksums come from
  # https://downloads.claude.ai/claude-code-releases/2.1.333/manifest.json.
  nixpkgs.overlays = [
    (final: prev: {
      claude-code = prev.claude-code.override {
        manifest = {
          version = "2.1.333";
          platforms = {
            darwin-arm64.checksum = "f6e6e83714cb7d73c65e2235e1df6a008f44e4668b3cfecc1dea9631c8159d12";
            linux-arm64.checksum = "98fbb6645712107686cffc5813b1cf9048611ebf5b7dcc2fe843cebf95ff75b2";
            linux-x64.checksum = "d8b4eb85b7df544a72d690779048ec5eff60c1475f00cdd4f73d0c473634967b";
          };
        };
      };
    })
  ];
}
