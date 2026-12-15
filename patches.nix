{ fetchpatch, fetchurl }:
[
  (fetchpatch {
    name = "nixos/bash: Reset title bar only for interactive shells";
    url = "https://github.com/NixOS/nixpkgs/pull/521688.patch";
    hash = "sha256-sD9sjD+GVoAjMe6gQjJ18Z4pYvWi2xjTdukaQBSm/Ao=";
  })
  /*
    (fetchpatch {
      name = "nixos/security/wrappers: avoid linux-headers in closure";
      url = "https://github.com/NixOS/nixpkgs/pull/532581.patch";
      hash = "sha256-Tf3Lz9iQGqVVkviGg3FF2UyNVig8vhcYrMG+tIT2zA0=";
    })
  */
  (fetchpatch {
    name = "grub-module-keep-booted-system-entry-option.patch";
    url = "https://github.com/NixOS/nixpkgs/pull/487895.patch";
    hash = "sha256-q4vOJ2BcNa+K0uWvhzuFvmOV7eVyWnKvD/CY3cGh5XI=";
  })
  /*
    (fetchpatch {
      name = "isabelle: 2025-2 -> 2026";
      url = "https://github.com/NixOS/nixpkgs/pull/596822.diff";
      hash = "sha256-K5JP4vQOghGyqdcsTxQVrv+X5iIWaEYwOVDmX0CIuVo=";
    })
  */
]
