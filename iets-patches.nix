{ fetchpatch, fetchurl }:
[
  (fetchpatch {
    name = "classic: answer completion requests for nix";
    url = "https://github.com/numtide/iets/pull/886.patch";
    hash = "sha256-HNoQ3+WjVYLsZqMt8urwOulV1KZAHL/OrrbTmwfuYI0=";
  })
]
