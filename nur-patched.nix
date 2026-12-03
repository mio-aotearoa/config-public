{ pkgs, nur }:
pkgs.applyPatches {
  name = "nur-patched";
  src = nur.outPath;
  patches = [
    # NUR PR #1305
    (pkgs.fetchurl {
      name = "Fetch GitHub repositories as tarballs to match lock hashes";
      url = "https://github.com/nix-community/NUR/commit/01a0067aea8687d712a470865fc55e96156f8cd5.patch";
      hash = "sha256-bvbwpcQbBQxbXs2BVhQjVNMX2eNmmOa6s9Hf83LJHEo=";
    })
  ];
}
