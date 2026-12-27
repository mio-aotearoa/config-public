{ lib, pkgs, ... }:
let
  baseCxxFlags = "-nostdinc++ -isystem /nix/store/qj9nhzi2wzn78dxp436h6xphn4xip836-bootstrapLibs/include/c++/v1";
  withCxxFlags =
    fixCxxFlags: p:
    if fixCxxFlags == "" then
      p
    else
      p.overrideAttrs (
        old:
        if old ? NIX_CFLAGS_COMPILE then
          {
            NIX_CFLAGS_COMPILE =
              (if builtins.isString old.NIX_CFLAGS_COMPILE then old.NIX_CFLAGS_COMPILE else "")
              + " ${fixCxxFlags}";
          }
        else if (old.env or { }) ? NIX_CFLAGS_COMPILE then
          {
            env = old.env // {
              NIX_CFLAGS_COMPILE =
                (if builtins.isString old.env.NIX_CFLAGS_COMPILE then old.env.NIX_CFLAGS_COMPILE else "")
                + " ${fixCxxFlags}";
            };
          }
        else
          {
            NIX_CFLAGS_COMPILE = " ${fixCxxFlags}";
          }
      );
  appendCflags =
    flags: p:
    p.overrideAttrs (
      old:
      let
        oldEnv = old.env or { };
        cur =
          if oldEnv ? NIX_CFLAGS_COMPILE then oldEnv.NIX_CFLAGS_COMPILE else (old.NIX_CFLAGS_COMPILE or "");
        next = (if builtins.isString cur then cur else "") + " ${flags}";
      in
      if (old.__structuredAttrs or false) || (oldEnv ? NIX_CFLAGS_COMPILE) then
        {
          env = oldEnv // {
            NIX_CFLAGS_COMPILE = next;
          };
        }
      else
        {
          NIX_CFLAGS_COMPILE = next;
        }
    );
in
{
  system.configurationRevision = lib.mkForce "unknown";

  nixpkgs.overlays = [
    (
      final: prev:
      let
        isBoot0 = (prev.stdenv.name or "") == "stdenv-freebsd-boot-0";
        fixCxxFlags = if isBoot0 then baseCxxFlags else "";
        fbsdTarget = "${prev.stdenv.hostPlatform.config}${toString prev.freebsd.versionData.major}.${toString prev.freebsd.versionData.minor}";
        gfortranInner = prev.gfortran.cc.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            sed -i 's/^  fbsd_major=.*/  fbsd_major=15/' gcc/config.gcc
            sed -i '/#include <term.h>/d' libsanitizer/sanitizer_common/sanitizer_platform_limits_freebsd.cpp
          '';
          configureFlags =
            (map (
              f: if builtins.isString f && f == "--enable-default-pie" then "--disable-default-pie" else f
            ) (old.configureFlags or [ ]))
            ++ [ "--with-as=${prev.binutils-unwrapped}/bin/as" ];
        });
        procpsProvider =
          (appendCflags "-D__BSD_VISIBLE=1 -D__XSI_VISIBLE=1 -D__POSIX_VISIBLE=200809L" prev.unixtools.watch.provider)
          .overrideAttrs
            (old: {
              postPatch = (old.postPatch or "") + ''
                sed -i '/#include <unistd.h>/a #include <sys/stat.h>' src/watch.c
              '';
            });
        procpsWatch = prev.runCommand "watch-procps-4.0.6" { meta = prev.unixtools.watch.meta or { }; } ''
          mkdir -p $out/bin
          ln -s ${procpsProvider}/bin/watch $out/bin/watch
        '';
        fixedProcps = prev.buildEnv {
          pname = "procps";
          version = prev.unixtools.procps.version or "1003.1-2008";
          paths = [
            prev.unixtools.ps
            prev.unixtools.sysctl
            prev.unixtools.top
            procpsWatch
          ];
        };
      in
      {
        tzdata = prev.tzdata.overrideAttrs (_: {
          doCheck = false;
        });
        mpfr = prev.mpfr.overrideAttrs (_: {
          doCheck = false;
        });
        epoll-shim = prev.epoll-shim.overrideAttrs (_: {
          doCheck = false;
        });
        zvbi = prev.zvbi.overrideAttrs (_: {
          doCheck = false;
        });
        libuv = prev.libuv.overrideAttrs (_: {
          doCheck = false;
        });
        libffi = prev.libffi.overrideAttrs (_: {
          doCheck = false;
        });

        # FreeBSD 15.1 spawn.h now declares posix_spawn_file_actions_addchdir,
        # but gnulib's configure check misses it and emits a conflicting one.
        gnum4 = prev.gnum4.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [
            "ac_cv_func_posix_spawn_file_actions_addchdir=yes"
          ];
        });
        gettext = prev.gettext.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [
            "ac_cv_func_posix_spawn_file_actions_addchdir=yes"
          ];
        });
        bison = prev.bison.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [
            "ac_cv_func_posix_spawn_file_actions_addchdir=yes"
          ];
        });

        # Keep clang from picking up the base system's libc++ headers
        # alongside the Nix-provided libc++ used by the bootstrap toolchain.
        nghttp2 = prev.nghttp2.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [ "ax_cv_cxx_compile_cxx20=yes" ];
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} -std=c++20 ${fixCxxFlags}\"\n";
        });
        mpdecimal = prev.mpdecimal.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        dejagnu = prev.dejagnu.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        groff = prev.groff.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        zstd = prev.zstd.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        gtest = prev.gtest.overrideAttrs (old: {
          NIX_CFLAGS_COMPILE = (old.NIX_CFLAGS_COMPILE or "") + " ${fixCxxFlags}";
        });
        llvmPackages_21 = prev.llvmPackages_21.overrideScope (
          llvmFinal: llvmPrev: {
            libllvm = withCxxFlags fixCxxFlags llvmPrev.libllvm;
            tblgen = withCxxFlags fixCxxFlags llvmPrev.tblgen;
            libclang = withCxxFlags fixCxxFlags llvmPrev.libclang;
            lld = withCxxFlags fixCxxFlags llvmPrev.lld;
            clang-tools = withCxxFlags fixCxxFlags llvmPrev.clang-tools;
            bolt = withCxxFlags fixCxxFlags llvmPrev.bolt;
            mlir = withCxxFlags fixCxxFlags llvmPrev.mlir;
            compiler-rt = withCxxFlags fixCxxFlags llvmPrev.compiler-rt;
            libcxx = withCxxFlags fixCxxFlags llvmPrev.libcxx;
            libcxxabi = withCxxFlags fixCxxFlags llvmPrev.libcxxabi;
            libunwind = withCxxFlags fixCxxFlags llvmPrev.libunwind;
            openmp = withCxxFlags fixCxxFlags llvmPrev.openmp;
            libclc = (withCxxFlags fixCxxFlags llvmPrev.libclc).overrideAttrs (old: {
              cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY" ];
            });
          }
        );
        llvmPackages = final.llvmPackages_21;
        ninja = prev.ninja.overrideAttrs (old: {
          NIX_CFLAGS_COMPILE = (old.NIX_CFLAGS_COMPILE or "") + " ${fixCxxFlags}";
        });
        re2c = prev.re2c.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        cmake = prev.cmake.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        python314 = prev.python314.override {
          packageOverrides = pyFinal: pyPrev: {
            pybind11 = pyPrev.pybind11.overrideAttrs (_: {
              doCheck = false;
              doInstallCheck = false;
            });
            pillow = pyPrev.pillow.overrideAttrs (_: {
              doCheck = false;
              doInstallCheck = false;
              pythonImportsCheck = [ ];
            });
            greenlet = pyPrev.greenlet.overrideAttrs (old: {
              preBuild = (old.preBuild or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
            });
            "uv-build" = appendCflags "-D__XSI_VISIBLE=1 -D__BSD_VISIBLE=1" pyPrev."uv-build";
            "skia-pathops" = pyPrev."skia-pathops".overrideAttrs (_: {
              pythonImportsCheck = [ ];
              doCheck = false;
              doInstallCheck = false;
            });
            fonttools = pyPrev.fonttools.overrideAttrs (_: {
              pythonImportsCheck = [ ];
              doCheck = false;
              doInstallCheck = false;
            });
            pyopenssl = pyPrev.pyopenssl.overrideAttrs (_: {
              doCheck = false;
              doInstallCheck = false;
            });
            uvloop = pyPrev.uvloop.overrideAttrs (_: {
              doCheck = false;
              doInstallCheck = false;
            });
            trio = pyPrev.trio.overrideAttrs (_: {
              doCheck = false;
              doInstallCheck = false;
            });
          };
        };
        cmakeMinimal = prev.cmakeMinimal.overrideAttrs (old: {
          preConfigure =
            (old.preConfigure or "") + "\n" + "export CXXFLAGS=\"\${CXXFLAGS:-} ${fixCxxFlags}\"\n";
        });
        # Temporary FreeBSD/NixBSD build fixes for remaining packages.
        usbutils = final.writeShellScriptBin "lsusb" ''echo "usbutils is not supported on FreeBSD"'';
        umockdev = prev.umockdev.overrideAttrs (_: {
          doCheck = false;
        });
        freeglut = prev.freeglut.overrideAttrs (_: {
          postPatch = ''
            grep -rl 'define HAVE_USB_JS' src | xargs -r sed -i '/define HAVE_USB_JS/d'
            sed -i '284a #endif' src/x11/fg_joystick_x11.c
            sed -i '/^static int fghJoystickInitializeHID/i #ifdef HAVE_USB_JS' src/x11/fg_joystick_x11.c
          '';
        });
        icu78 = prev.icu78.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [ "--disable-extras" ];
        });
        icu = final.icu78;
        onetbb = prev.onetbb.overrideAttrs (_: {
          doCheck = false;
        });
        fish = prev.fish.overrideAttrs (_: {
          doCheck = false;
        });
        dconf = prev.dconf.overrideAttrs (_: {
          doCheck = false;
        });
        harfbuzz = prev.harfbuzz.overrideAttrs (_: {
          doCheck = false;
        });
        libxklavier = prev.libxklavier.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            sed -i '/xkl_engine_VOID__FLAGS_INT_BOOLEAN/d' libxklavier/libxklavier.public
          '';
        });
        libgtop = prev.libgtop.overrideAttrs (old: {
          env = (old.env or { }) // {
            msginfo_cv_needs = "nothing";
          };
          postPatch = (old.postPatch or "") + ''
            echo 'LS0tIHN5c2RlcHMvZnJlZWJzZC9wcm9jbWFwLmMub3JpZworKysgc3lzZGVwcy9mcmVlYnNkL3Byb2NtYXAuYwpAQCAtMjAsMTIgKzIwLDMyIEBACiAqLwogCiAjaW5jbHVkZSA8Y29uZmlnLmg+CisKKy8qCisgKiBGcmVlQlNELTE2IHNwZWNpZmljIHN0dWZmIHRoYXQgc2hvdWxkbid0IGh1cnQgZWFybGllciBGcmVlQlNEOgorICoKKyAqIE5lZWQgc3lzL2V2ZW50LmggZWFybHkgd2l0aCBfS0VSTkVMLCBiZWZvcmUgZ2xpYnRvcC9wcm9jbWFwLmguCisgKiBUaGlzIGdldHMgdXMgbWFjcm9zIGZvciBzb21lIGlubGluZSB2bm9kZSBmdW5jdGlvbnMgdGhhdCBjcm9wIHVwCisgKiB3aXRoIF9LRVJORUwgbGF0ZXIuCisgKgorICogQWZ0ZXIgdGhhdCwgd2UgbmVlZCB0byBuZXV0ZXIgTVBBU1MgYnkgaW5jbHVkaW5nIGthc3NlcnQuaC4gIExhc3QsCisgKiBhIGJvb2xlYW5fdCBjb25mbGljdCBhcHBlYXJzIChzeXMvdHlwZXMuaCB2cyB2bS92bS5oKSwgc28gd2hhY2sgaXQgYXMgd2VsbC4KKyAqLworI2RlZmluZSBfS0VSTkVMCisjaW5jbHVkZSA8c3lzL3R5cGVzLmg+CisjaW5jbHVkZSA8c3lzL2V2ZW50Lmg+CisjaW5jbHVkZSA8c3lzL2thc3NlcnQuaD4KKyN1bmRlZiBfS0VSTkVMCisjZGVmaW5lIEhBVkVfQk9PTEVBTiAvKiB1bnRpbCB2bS92bS5oIGlzIGNsZWFuZWQtdXAgKi8KKwogI2luY2x1ZGUgPGdsaWJ0b3AuaD4KICNpbmNsdWRlIDxnbGlidG9wL2Vycm9yLmg+CiAjaW5jbHVkZSA8Z2xpYnRvcC9wcm9jbWFwLmg+CiAKICNpbmNsdWRlIDxnbGlidG9wX3N1aWQuaD4KIAorI2luY2x1ZGUgPHN0ZGJvb2wuaD4KKwogI2luY2x1ZGUgPGt2bS5oPgogI2luY2x1ZGUgPHN5cy9wYXJhbS5oPgogI2luY2x1ZGUgPHN5cy9wcm9jLmg+CkBAIC00Myw2ICs2Myw3IEBACiAjZGVmaW5lIF9XQU5UX0ZJTEUKICNpbmNsdWRlIDxzeXMvZmlsZS5oPgogI3VuZGVmIF9XQU5UX0ZJTEUKKyNpbmNsdWRlIDxzeXMvc3lzdG0uaD4gLyogZWFybHkgYW5kIHdpdGhvdXQgX0tFUk5FTCwgZm9yIEZyZWVCU0QgMTYgKi8KICNlbHNlCiAjZGVmaW5lIF9LRVJORUwKICNpbmNsdWRlIDxzeXMvZmlsZS5oPgpAQCAtNTEsMTIgKzcyLDE0IEBACiAjZGVmaW5lIF9LRVJORUwKICNpbmNsdWRlIDxzeXMvbW91bnQuaD4KICNpbmNsdWRlIDx1ZnMvdWZzL3F1b3RhLmg+Ci0jaW5jbHVkZSA8dWZzL3Vmcy9pbm9kZS5oPgorI2luY2x1ZGUgPHVmcy91ZnMvZXh0YXR0ci5oPgorI2luY2x1ZGUgPHVmcy91ZnMvdWZzbW91bnQuaD4KICNpbmNsdWRlIDxmcy9kZXZmcy9kZXZmcy5oPgogI2lmIChfX0ZyZWVCU0RfdmVyc2lvbiA+PSA2MDAwMDYpIHx8IGRlZmluZWQoX19GcmVlQlNEX2tlcm5lbF9fKQogI2luY2x1ZGUgPGZzL2RldmZzL2RldmZzX2ludC5oPgogI2VuZGlmCiAjdW5kZWYgX0tFUk5FTAorI2luY2x1ZGUgPHVmcy91ZnMvaW5vZGUuaD4KIAogCiAjaWYgKF9fRnJlZUJTRF92ZXJzaW9uID49IDExMDEwMDEpCkBAIC0xMDAsNyArMTIzLDcgQEAgX2dsaWJ0b3Bfc3lzZGVwc19mcmVlYnNkX2Rldl9pbm9kZSAoZ2xpYnRvcCAqc2VydmVyLCBzdHJ1Y3Qgdm5vZGUgKnZub2RlLAogICAgICAgICAqaW51bSA9IDA7CiAgICAgICAgICpkZXYgPSAwOwogCi0gICAgICAgIGlmIChrdm1fcmVhZCAoc2VydmVyLT5tYWNoaW5lLT5rZCwgKGd1bG9uZykgJnZub2RlLT52X3RhZywKKyAgICAgICAgaWYgKGt2bV9yZWFkIChzZXJ2ZXItPm1hY2hpbmUtPmtkLCAoZ3Vsb25nKSAmdm5vZGUtPnZfbG9jay5sb2NrX29iamVjdC5sb19uYW1lLAogIAkgICAgICAgICAgICAgKGNoYXIgKikgJnRhZ3B0ciwgc2l6ZW9mICh0YWdwdHIpKSAhPSBzaXplb2YgKHRhZ3B0cikgfHwKICAgICAgICAgICAgIGt2bV9yZWFkIChzZXJ2ZXItPm1hY2hpbmUtPmtkLCAoZ3Vsb25nKSB0YWdwdHIsCiAJCSAgICAgKGNoYXIgKikgdGFnc3RyLCBzaXplb2YgKHRhZ3N0cikpICE9IHNpemVvZiAodGFnc3RyKSkKQEAgLTEyMCw3ICsxNDMsNyBAQCBfZ2xpYnRvcF9zeXNkZXBzX2ZyZWVic2RfZGV2X2lub2RlIChnbGlidG9wICpzZXJ2ZXIsIHN0cnVjdCB2bm9kZSAqdm5vZGUsCiAgICAgICAgICAgICAgICAgcmV0dXJuOwogICAgICAgICB9CiAKLSAgICAgICAgaWYgKGt2bV9yZWFkIChzZXJ2ZXItPm1hY2hpbmUtPmtkLCAoZ3Vsb25nKSBWVE9JKHZuKSwgKGNoYXIgKikgJmlub2RlLAorICAgICAgICBpZiAoa3ZtX3JlYWQgKHNlcnZlci0+bWFjaGluZS0+a2QsIChndWxvbmcpICgoc3RydWN0IGlub2RlICopKHZuKS0+dl9kYXRhKSwgKGNoYXIgKikgJmlub2RlLAogIAkgICAgICAgICAgICAgIHNpemVvZiAoaW5vZGUpKSAhPSBzaXplb2YgKGlub2RlKSkKICAgICAgICAgewogICAgICAgICAgICAgICAgIGdsaWJ0b3Bfd2Fybl9pb19yIChzZXJ2ZXIsICJrdm1fcmVhZCAoaW5vZGUpIik7Cg==' | base64 -d | patch -p0 -l
            echo 'LS0tIHN5c2RlcHMvZnJlZWJzZC9wcm9jb3BlbmZpbGVzLmMub3JpZwkyMDE0LTEwLTEyIDA3OjE3OjI2IFVUQworKysgc3lzZGVwcy9mcmVlYnNkL3Byb2NvcGVuZmlsZXMuYwpAQCAtMzIyLDEyICszMjIsMjEgQEAgZ2xpYnRvcF9nZXRfcHJvY19vcGVuX2ZpbGVzX3MgKGdsaWJ0b3AgKnNlcnZlciwgZ2xpYnRvCiAJCQkJc3RydWN0IHNvY2thZGRyX3VuICpzdW47CiAKIAkJCQllbnRyeS50eXBlID0gR0xJQlRPUF9GSUxFX1RZUEVfTE9DQUxTT0NLRVQ7CisvKiA2NGJpdCBpbm9kZXMgKi8KKyNpZiBfX0ZyZWVCU0RfdmVyc2lvbiA+PSAxMjAwMDMxCisJCQkJc3VuID0gKHN0cnVjdCBzb2NrYWRkcl91biAqKSZraWYtPmtmX3VuLmtmX3NvY2sua2Zfc2FfbG9jYWw7CisjZWxzZQogCQkJCXN1biA9IChzdHJ1Y3Qgc29ja2FkZHJfdW4gKikma2lmLT5rZl9zYV9sb2NhbDsKKyNlbmRpZgogCiAJCQkJaWYgKHN1bi0+c3VuX3BhdGhbMF0pIHsKIAkJCQkJY2hhciAqYWRkcnN0cjsKIAorI2lmIF9fRnJlZUJTRF92ZXJzaW9uID49IDEyMDAwMzEKKwkJCQkJYWRkcnN0ciA9IGFkZHJfdG9fc3RyaW5nKCZraWYtPmtmX3VuLmtmX3NvY2sua2Zfc2FfbG9jYWwpOworI2Vsc2UKIAkJCQkJYWRkcnN0ciA9IGFkZHJfdG9fc3RyaW5nKCZraWYtPmtmX3NhX2xvY2FsKTsKKyNlbmRpZgogCQkJCQlnX3N0cmxjcHkoZW50cnkuaW5mby5sb2NhbHNvY2submFtZSwKIAkJCQkJCSAgYWRkcnN0ciwKIAkJCQkJCSAgc2l6ZW9mKGVudHJ5LmluZm8ubG9jYWxzb2NrLm5hbWUpKTsKQEAgLTMzNSw3ICszNDQsMTEgQEAgZ2xpYnRvcF9nZXRfcHJvY19vcGVuX2ZpbGVzX3MgKGdsaWJ0b3AgKnNlcnZlciwgZ2xpYnRvCiAJCQkJfSBlbHNlIHsKIAkJCQkJY2hhciAqYWRkcnN0cjsKIAorI2lmIF9fRnJlZUJTRF92ZXJzaW9uID49IDEyMDAwMzEKKwkJCQkJYWRkcnN0ciA9IGFkZHJfdG9fc3RyaW5nKCZraWYtPmtmX3VuLmtmX3NvY2sua2Zfc2FfcGVlcik7CisjZWxzZQogCQkJCQlhZGRyc3RyID0gYWRkcl90b19zdHJpbmcoJmtpZi0+a2Zfc2FfcGVlcik7CisjZW5kaWYKIAkJCQkJZ19zdHJsY3B5KGVudHJ5LmluZm8ubG9jYWxzb2NrLm5hbWUsCiAJCQkJCQkgIGFkZHJzdHIsCiAJCQkJCQkgIHNpemVvZihlbnRyeS5pbmZvLmxvY2Fsc29jay5uYW1lKSk7CkBAIC0zNDksMTIgKzM2MiwyMCBAQCBnbGlidG9wX2dldF9wcm9jX29wZW5fZmlsZXNfcyAoZ2xpYnRvcCAqc2VydmVyLCBnbGlidG8KIAkJCQkJZW50cnkudHlwZSA9IEdMSUJUT1BfRklMRV9UWVBFX0lORVRTT0NLRVQ7CiAJCQkJZWxzZQogCQkJCQllbnRyeS50eXBlID0gR0xJQlRPUF9GSUxFX1RZUEVfSU5FVDZTT0NLRVQ7CisjaWYgX19GcmVlQlNEX3ZlcnNpb24gPj0gMTIwMDAzMQorCQkJCWFkZHJzdHIgPSBhZGRyX3RvX3N0cmluZygma2lmLT5rZl91bi5rZl9zb2NrLmtmX3NhX3BlZXIpOworI2Vsc2UKIAkJCQlhZGRyc3RyID0gYWRkcl90b19zdHJpbmcoJmtpZi0+a2Zfc2FfcGVlcik7CisjZW5kaWYKIAkJCQlnX3N0cmxjcHkoZW50cnkuaW5mby5zb2NrLmRlc3RfaG9zdCwKIAkJCQkJICBhZGRyc3RyLAogCQkJCQkgIHNpemVvZihlbnRyeS5pbmZvLnNvY2suZGVzdF9ob3N0KSk7CiAJCQkJZ19mcmVlKGFkZHJzdHIpOworI2lmIF9fRnJlZUJTRF92ZXJzaW9uID49IDEyMDAwMzEKKwkJCQllbnRyeS5pbmZvLnNvY2suZGVzdF9wb3J0ID0gYWRkcl90b19wb3J0KCZraWYtPmtmX3VuLmtmX3NvY2sua2Zfc2FfcGVlcik7CisjZWxzZQogCQkJCWVudHJ5LmluZm8uc29jay5kZXN0X3BvcnQgPSBhZGRyX3RvX3BvcnQoJmtpZi0+a2Zfc2FfcGVlcik7CisjZW5kaWYKIAkJCX0KIAkJfSBlbHNlIGlmIChraWYtPmtmX3R5cGUgPT0gS0ZfVFlQRV9QSVBFKSB7CiAJCQllbnRyeS50eXBlID0gR0xJQlRPUF9GSUxFX1RZUEVfUElQRTsK' | base64 -d | patch -p0 -l
            sed -i '/#include <sys\/ipc.h>/i #define _WANT_SYSVMSG_INTERNALS 1' sysdeps/bsd/msg_limits.c
            sed -i '/^#include <config.h>/a #include <sys/cdefs.h>' sysdeps/freebsd/procmap.c
            touch offset.inc
          '';
        });
        gtk2 = appendCflags "-Wno-incompatible-function-pointer-types -Wno-implicit-int" (
          prev.gtk2.overrideAttrs (old: {
            buildInputs = (old.buildInputs or [ ]) ++ [
              prev.libxcomposite
              prev.libxcursor
              prev.libxi
              prev.libxrandr
              prev.libxrender
            ];
          })
        );
        polkit = prev.polkit.overrideAttrs (old: {
          doCheck = false;
          mesonFlags =
            (map (f: if builtins.isString f && f == "-Dos_type=redhat" then "-Dos_type=netbsd" else f) (
              old.mesonFlags or [ ]
            ))
            ++ [ "-Dsession_tracking=ConsoleKit" ];
          postPatch = (old.postPatch or "") + ''
                      cat > new-pam-block <<'EOF'
              if (argv[1] != NULL && strcmp (argv[1], "--socket-activated") == 0)
                {
                  uid_t peer_uid;
                  gid_t peer_gid;

                  user_to_auth_free = read_cookie (argc, argv);
                  if (!user_to_auth_free)
                    goto error;
                  user_to_auth = user_to_auth_free;

                  if (getpeereid(STDIN_FILENO, &peer_uid, &peer_gid) < 0)
                    {
                      syslog (LOG_ERR, "Unable to get credentials from socket");
                      fprintf (stderr, "polkit-agent-helper-1: unable to get credentials from socket");
                      goto error;
                    }

                  uid = peer_uid;
                }
              else
                user_to_auth = argv[1];
            EOF
                      sed -i '141,180d' src/polkitagent/polkitagenthelper-pam.c
                      sed -i '140r new-pam-block' src/polkitagent/polkitagenthelper-pam.c
                      rm new-pam-block
          '';
        });
        libblake3 = prev.libblake3.overrideAttrs (old: {
          postFixup = (old.postFixup or "") + ''
            for f in "$out"/lib/pkgconfig/libblake3.pc "$dev"/lib/pkgconfig/libblake3.pc; do
              if [ -f "$f" ]; then
                sed -i 's/ -lc++//g' "$f"
              fi
            done
          '';
        });
        libwnck = prev.libwnck.overrideAttrs (old: {
          buildInputs = (old.buildInputs or [ ]) ++ [
            prev.libxcb
            prev.libxcb-util
            prev.libx11
          ];
          NIX_LDFLAGS =
            (
              let
                l = old.NIX_LDFLAGS or "";
              in
              if builtins.isString l then l else ""
            )
            + " -lxcb -lxcb-util -lX11-xcb";
        });
        plymouth = prev.plymouth.overrideAttrs (old: {
          buildInputs = (old.buildInputs or [ ]) ++ [
            final.epoll-shim
            prev.linuxHeaders
            final.libexecinfo
          ];
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE =
              ((old.env or { }).NIX_CFLAGS_COMPILE or "")
              + " -I${final.epoll-shim}/include/libepoll-shim -I${prev.linuxHeaders}/include -Dsighandler_t=sig_t -DELIBACC=ENOEXEC -include sys/ioctl.h";
            NIX_LDFLAGS = ((old.env or { }).NIX_LDFLAGS or "") + " -lepoll-shim -lexecinfo -lm";
          };
          postPatch = (old.postPatch or "") + ''
                      mkdir -p stubs/sys
                      cat > stubs/sys/klog.h <<'EOF'
            #ifndef _FAKE_SYS_KLOG_H
            #define _FAKE_SYS_KLOG_H
            static inline int klogctl(int type, char *buf, int len) { (void)type; (void)buf; (void)len; return -1; }
            #endif
            EOF
                      cat > stubs/sys/sysmacros.h <<'EOF'
            #ifndef _FAKE_SYS_SYSMACROS_H
            #define _FAKE_SYS_SYSMACROS_H
            #include <sys/types.h>
            #ifndef major
            #define major(dev) ((int)(((unsigned long)(dev) >> 8) & 0xff))
            #endif
            #ifndef minor
            #define minor(dev) ((int)((dev) & 0xff))
            #endif
            #ifndef makedev
            #define makedev(maj, min) (((unsigned long)(maj) << 8) | (unsigned long)(min))
            #endif
            #endif
            EOF
                      cat > stubs/sys/ioctl.h <<'EOF'
            #ifndef _FAKE_SYS_IOCTL_H
            #define _FAKE_SYS_IOCTL_H
            #include_next <sys/ioctl.h>
            #ifndef TIOCSLCKTRMIOS
            #define TIOCSLCKTRMIOS 0x80000000
            #endif
            #ifndef TIOCGLCKTRMIOS
            #define TIOCGLCKTRMIOS 0x80000001
            #endif
            #endif
            EOF
                      cat > stubs/values.h <<'EOF'
            #ifndef _FAKE_VALUES_H
            #define _FAKE_VALUES_H
            #include <limits.h>
            #include <float.h>
            #endif
            EOF
                      ${prev.python3}/bin/python3 - <<'PY'
            from pathlib import Path
            p = Path("src/libply/ply-utils.c")
            s = p.read_text()
            old = """        if (setsockopt (fd, SOL_SOCKET, SO_PASSCRED,
                                    &should_pass_credentials, sizeof(should_pass_credentials)) < 0) {
                            ply_save_errno ();
                            close (fd);
                            ply_restore_errno ();
                            return -1;
                    }"""
            assert old in s
            s = s.replace(old, "#ifdef SO_PASSCRED\n" + old + "\n#endif", 1)
            old = """bool
            ply_get_credentials_from_fd (int    fd,
                                         pid_t *pid,
                                         uid_t *uid,
                                         gid_t *gid)
            {
                    struct ucred credentials;
                    socklen_t credential_size;

                    credential_size = sizeof(credentials);
                    if (getsockopt (fd, SOL_SOCKET, SO_PEERCRED, &credentials,
                                    &credential_size) < 0)
                            return false;

                    if (credential_size < sizeof(credentials))
                            return false;

                    if (pid != NULL)
                            *pid = credentials.pid;

                    if (uid != NULL)
                            *uid = credentials.uid;

                    if (gid != NULL)
                            *gid = credentials.gid;

                    return true;
            }"""
            new = """bool
            ply_get_credentials_from_fd (int    fd,
                                         pid_t *pid,
                                         uid_t *uid,
                                         gid_t *gid)
            {
            #ifdef __FreeBSD__
                    extern int getpeereid(int, uid_t *, gid_t *);
                    uid_t peer_uid;
                    gid_t peer_gid;

                    if (getpeereid (fd, &peer_uid, &peer_gid) < 0)
                            return false;

                    if (pid != NULL)
                            *pid = -1;

                    if (uid != NULL)
                            *uid = peer_uid;

                    if (gid != NULL)
                            *gid = peer_gid;

                    return true;
            #else
                    struct ucred credentials;
                    socklen_t credential_size;

                    credential_size = sizeof(credentials);
                    if (getsockopt (fd, SOL_SOCKET, SO_PEERCRED, &credentials,
                                    &credential_size) < 0)
                            return false;

                    if (credential_size < sizeof(credentials))
                            return false;

                    if (pid != NULL)
                            *pid = credentials.pid;

                    if (uid != NULL)
                            *uid = credentials.uid;

                    if (gid != NULL)
                            *gid = credentials.gid;

                    return true;
            #endif
            }"""
            assert old in s
            s = s.replace(old, new, 1)
            p.write_text(s)
            PY
          '';
          preConfigure = (old.preConfigure or "") + ''
            export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -I$PWD/stubs"
          '';
        });
        xfce4-dev-tools = prev.xfce4-dev-tools.overrideAttrs (old: {
          preConfigure = (old.preConfigure or "") + ''
            mkdir -p xdt-tools
            ln -sf ${prev.gnused}/bin/sed xdt-tools/gsed
            if [ -x ${prev.gnumake}/bin/gmake ]; then
              ln -sf ${prev.gnumake}/bin/gmake xdt-tools/gmake
            else
              ln -sf ${prev.gnumake}/bin/make xdt-tools/gmake
            fi
            export PATH="$PWD/xdt-tools:$PATH"
          '';
        });
        qt6 = prev.qt6.overrideScope (
          qf: qp: {
            qtbase = qp.qtbase.overrideAttrs (old: {
              postPatch = (old.postPatch or "") + ''
                substituteInPlace src/corelib/io/qfilesystemwatcher.cpp \
                  --replace-fail '#if (defined(Q_OS_LINUX) || defined(Q_OS_QNX)) && QT_CONFIG(inotify)' '#if (defined(Q_OS_LINUX) || defined(Q_OS_QNX) || defined(Q_OS_FREEBSD)) && QT_CONFIG(inotify)'
                sed -i 's/SOL_SCTP/IPPROTO_SCTP/g' src/network/socket/qnativesocketengine_unix.cpp src/network/configure.cmake
              '';
            });
          }
        );
        libopenmpt = prev.libopenmpt.overrideAttrs (_: {
          doCheck = false;
        });
        libgudev = prev.libgudev.overrideAttrs (old: {
          doCheck = false;
          checkInputs = [ ];
          mesonFlags = map (f: if builtins.isString f && f == "-Dtests=true" then "-Dtests=false" else f) (
            old.mesonFlags or [ ]
          );
          postPatch = (old.postPatch or "") + ''
            sed -i "s/'-export-dynamic'/'-Wl,--export-dynamic'/" gudev/meson.build
          '';
        });
        accountsservice = prev.accountsservice.overrideAttrs (old: {
          buildInputs = builtins.filter (p: (p.pname or "") != "systemd-minimal-libs") (
            old.buildInputs or [ ]
          );
          mesonFlags = (old.mesonFlags or [ ]) ++ [ "-Dtests=false" ];
          doCheck = false;
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE =
              ((old.env or { }).NIX_CFLAGS_COMPILE or "") + " -Wno-return-mismatch -DENODATA=ENOATTR";
          };
          postPatch = (old.postPatch or "") + ''
                      mkdir -p stubs/systemd
                      cat > stubs/systemd/sd-login.h <<'EOF'
            #ifndef _FAKE_SD_LOGIN_H
            #define _FAKE_SD_LOGIN_H
            #include <sys/types.h>
            #include <errno.h>
            typedef struct sd_login_monitor sd_login_monitor;
            static inline int sd_get_sessions(char ***sessions) { (void)sessions; return -ENOSYS; }
            static inline int sd_seat_can_multi_session(const char *seat) { (void)seat; return 0; }
            static inline int sd_session_get_class(const char *session, char **k) { (void)session; (void)k; return -ENOSYS; }
            static inline int sd_session_get_display(const char *session, char **v) { (void)session; (void)v; return -ENOSYS; }
            static inline int sd_session_get_seat(const char *session, char **v) { (void)session; (void)v; return -ENOSYS; }
            static inline int sd_session_get_state(const char *session, char **v) { (void)session; (void)v; return -ENOSYS; }
            static inline int sd_session_get_type(const char *session, char **v) { (void)session; (void)v; return -ENOSYS; }
            static inline int sd_session_get_uid(const char *session, uid_t *uid) { (void)session; (void)uid; return -ENOSYS; }
            static inline int sd_uid_get_sessions(uid_t uid, int require_active, char ***sessions) { (void)uid; (void)require_active; (void)sessions; return -ENOSYS; }
            static inline int sd_login_monitor_new(const char *category, sd_login_monitor **ret) { (void)category; if (ret) *ret = 0; return -ENOSYS; }
            static inline int sd_login_monitor_get_fd(sd_login_monitor *m) { (void)m; return -1; }
            static inline int sd_login_monitor_flush(sd_login_monitor *m) { (void)m; return -1; }
            static inline sd_login_monitor *sd_login_monitor_unref(sd_login_monitor *m) { (void)m; return 0; }
            #endif
            EOF
                      cat > stubs/shadow-compat.h <<'EOF'
            #ifndef _FAKE_SHADOW_COMPAT_H
            #define _FAKE_SHADOW_COMPAT_H
            #include <stdio.h>
            #include <sys/types.h>
            struct spwd;
            static inline struct spwd *fgetspent(FILE *fp) { (void)fp; return 0; }
            static inline struct spwd *getspnam(const char *name) { (void)name; return 0; }
            static inline int fgetspent_r(FILE *fp, struct spwd *spbuf, char *buf, size_t len, struct spwd **entry) { (void)fp; (void)spbuf; (void)buf; (void)len; if (entry) *entry = 0; return -1; }
            #endif
            EOF
                      substituteInPlace meson.build --replace-fail "logind_dep = dependency('libsystemd', version: '>= 186')" "logind_dep = declare_dependency()"
          '';
          preConfigure = (old.preConfigure or "") + ''
            export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -I$PWD/stubs -include $PWD/stubs/shadow-compat.h"
          '';
        });
        nix = prev.nix.overrideAttrs (old: {
          doCheck = false;
          doInstallCheck = false;
          checkInputs = [ ];
        });
        nixVersions = prev.nixVersions // {
          latest = prev.nixVersions.latest.overrideAttrs (old: {
            doCheck = false;
            doInstallCheck = false;
            checkInputs = [ ];
          });
          nix_2_35 = (prev.nixVersions.nix_2_35 or prev.nixVersions.latest).overrideAttrs (old: {
            doCheck = false;
            doInstallCheck = false;
            checkInputs = [ ];
          });
        };
        xf86-input-libinput = prev.xf86-input-libinput.overrideAttrs (old: {
          buildInputs = builtins.filter (p: (p.pname or "") != "evdev-proto") (old.buildInputs or [ ]) ++ [
            final."evdev-proto"
          ];
        });
        xf86-input-evdev = prev.xf86-input-evdev.overrideAttrs (old: {
          buildInputs = builtins.filter (p: (p.pname or "") != "evdev-proto") (old.buildInputs or [ ]) ++ [
            final."evdev-proto"
          ];
        });
        xfce4-terminal = prev.xfce4-terminal.overrideAttrs (old: {
          buildInputs = builtins.filter (p: (p.pname or "") != "libutempter") (old.buildInputs or [ ]);
          mesonFlags = (old.mesonFlags or [ ]) ++ [ "-Dlibutempter=disabled" ];
        });
        xfwm4 = prev.xfwm4.overrideAttrs (old: {
          buildInputs = (old.buildInputs or [ ]) ++ [ final.libxinerama ];
        });
        gnome-icon-theme = prev.gnome-icon-theme.overrideAttrs (old: {
          postInstall =
            builtins.replaceStrings [ "rm -r \"$out/share/locale\"" ] [ "rm -rf \"$out/share/locale\"" ]
              (old.postInstall or "");
        });
        lightdm = prev.lightdm.overrideAttrs (old: {
          buildInputs = (builtins.filter (p: (p.pname or "") != "audit") (old.buildInputs or [ ])) ++ [
            prev.linuxHeaders
          ];
          NIX_CFLAGS_COMPILE = (old.NIX_CFLAGS_COMPILE or "") + " -I${prev.linuxHeaders}/include";
          prePatch = ''
            substituteInPlace autogen.sh --replace "which" "${prev.which}/bin/which"
            substituteInPlace src/shared-data-manager.c --replace /bin/rm ${prev.coreutils}/bin/rm
          '';
          postPatch = (old.postPatch or "") + ''
                      ${prev.python3}/bin/python3 - <<'PY'
            from pathlib import Path
            p = Path("liblightdm-gobject/language.c")
            s = p.read_text()
            s = s.replace("""        if (locale)
                    {
                        const gchar *current = setlocale (LC_ALL, NULL);
                        setlocale (LC_IDENTIFICATION, locale);
                        setlocale (LC_MESSAGES, "");

                        const gchar *language_en = nl_langinfo (_NL_IDENTIFICATION_LANGUAGE);
                        if (language_en && strlen (language_en) > 0)
                            priv->name = g_strdup (dgettext ("iso_639_3", language_en));

                        setlocale (LC_ALL, current);
                    }
            """, "        (void) locale;\n")
            s = s.replace("""        if (locale)
                    {
                        gchar *current = setlocale (LC_ALL, NULL);
                        setlocale (LC_IDENTIFICATION, locale);
                        setlocale (LC_MESSAGES, "");

                        gchar *country_en = nl_langinfo (_NL_IDENTIFICATION_TERRITORY);
                        if (country_en && strlen (country_en) > 0 && g_strcmp0 (country_en, "ISO") != 0)
                            priv->territory = g_strdup (dgettext ("iso_3166", country_en));

                        setlocale (LC_ALL, current);
                    }
            """, "        (void) locale;\n")
            p.write_text(s)
            p = Path("src/session-child.c")
            s = p.read_text()
            s = s.replace("#include <utmp.h>\n", "")
            old = """/* GNU provides this but we can't rely on that so let's make our own version */
            static void
            updwtmpx (const gchar *wtmp_file, struct utmpx *ut)
            {
                struct utmp u;
                memset (&u, 0, sizeof (u));
                u.ut_type = ut->ut_type;
                u.ut_pid = ut->ut_pid;
                if (ut->ut_line)
                    strncpy (u.ut_line, ut->ut_line, sizeof (u.ut_line));
                if (ut->ut_id)
                    strncpy (u.ut_id, ut->ut_id, sizeof (u.ut_id));
                if (ut->ut_user)
                    strncpy (u.ut_user, ut->ut_user, sizeof (u.ut_user));
                if (ut->ut_host)
                    strncpy (u.ut_host, ut->ut_host, sizeof (u.ut_host));
                u.ut_tv.tv_sec = ut->ut_tv.tv_sec;
                u.ut_tv.tv_usec = ut->ut_tv.tv_usec;

                updwtmp (wtmp_file, &u);
            }
            """
            new = """/* BSD fallback for wtmp/btmp updates */
            static void
            updwtmpx (const gchar *wtmp_file, struct utmpx *ut)
            {
                FILE *f = fopen (wtmp_file, "a");
                if (f) {
                    fwrite (ut, sizeof (*ut), 1, f);
                    fclose (f);
                }
            }
            """
            assert old in s
            s = s.replace(old, new, 1)
            p.write_text(s)
            PY
          '';
        });
        librist = appendCflags "-D__CLANG_ATOMICS=1 -Wno-atomic-access" prev.librist;
        maturin = appendCflags "-D__XSI_VISIBLE=1 -D__BSD_VISIBLE=1" prev.maturin;
        ruby_3_4 = prev.ruby_3_4.overrideAttrs (_: {
          doInstallCheck = false;
        });
        ruby = prev.ruby.overrideAttrs (_: {
          doInstallCheck = false;
        });
        bash =
          if prev.stdenv.hostPlatform.isStatic then
            prev.bash.overrideAttrs (old: {
              configureFlags = (old.configureFlags or [ ]) ++ [ "ac_cv_lib_dl_dlopen=no" ];
            })
          else
            prev.bash;
        bashInteractive = final.bash;

        # Linux-only/FreeBSD build compatibility fixes.
        openssh = prev.openssh.overrideAttrs (_: {
          doCheck = false;
        });
        doctest = prev.doctest.overrideAttrs (_: {
          doCheck = false;
        });
        procps = fixedProcps;
        gfortran = prev.wrapCC gfortranInner;
        gfortran15 = prev.wrapCC gfortranInner;
        unixtools = prev.unixtools // {
          procps = fixedProcps;
          watch = procpsWatch;
        };
        "evdev-proto" = prev."evdev-proto".overrideAttrs (old: {
          postInstall = ''
            if [ -d "work/stage$prefix" ]; then
              cp -a "work/stage$prefix/." "$out/"
            else
              cp -a "$prefix/." "$out/"
            fi
          '';
          env = (old.env or { }) // {
            PKG_BIN = "${prev.writeShellScriptBin "pkg" ''
              case "$1" in
                -v|--version) echo 2.7.5 ;;
                version) echo ">" ;;
                *) exit 0 ;;
              esac
            ''}/bin/pkg";
            SRCTOP = "${prev.freebsd.source}";
          };
          makeFlags = (old.makeFlags or [ ]) ++ [ "SRCTOP=${prev.freebsd.source}" ];
        });
        mtdev = prev.mtdev.overrideAttrs (old: {
          buildInputs = builtins.filter (p: (p.pname or "") != "evdev-proto") (old.buildInputs or [ ]) ++ [
            final."evdev-proto"
          ];
        });
        alsa-lib = appendCflags "-DCLOCK_MONOTONIC_RAW=CLOCK_MONOTONIC -D__BSD_VISIBLE=1 -D__XSI_VISIBLE=1 -D__POSIX_VISIBLE=200809L" prev.alsa-lib;
        "libudev-zero" =
          (appendCflags "-include sys/types.h -D__BSD_VISIBLE=1" prev."libudev-zero").overrideAttrs
            (old: {
              buildInputs = builtins.filter (p: (p.pname or "") != "evdev-proto") (old.buildInputs or [ ]) ++ [
                final."evdev-proto"
              ];
              postPatch = (old.postPatch or "") + ''
                          substituteInPlace udev.h --replace-fail '#include <sys/sysmacros.h>' '#include <sys/types.h>'
                          mkdir -p include/linux
                          cat > include/linux/netlink.h <<'EOF'
                #ifndef _LINUX_NETLINK_H
                #define _LINUX_NETLINK_H
                #include <sys/socket.h>
                #ifndef AF_NETLINK
                #define AF_NETLINK 38
                #endif
                #ifndef NETLINK_KOBJECT_UEVENT
                #define NETLINK_KOBJECT_UEVENT 15
                #endif
                struct sockaddr_nl {
                  sa_family_t nl_family;
                  unsigned short nl_pad;
                  unsigned int nl_pid;
                  unsigned int nl_groups;
                };
                #endif
                EOF
              '';
              preInstall = (old.preInstall or "") + ''
                export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -I$PWD/include"
              '';
            });
        libredirect = prev.libredirect.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            sed -i '/#include <sys\/xattr.h>/d' libredirect.c
            sed -i 's/^#if !defined(__APPLE__)$/#if !defined(__APPLE__) \&\& !defined(__FreeBSD__)/' libredirect.c
          '';
          doInstallCheck = false;
        });
        lerc = prev.lerc.overrideAttrs (_: {
          patches = [ ];
        });
        v4l-utils = (prev.v4l-utils.override { withBPF = false; }).overrideAttrs (old: {
          hardeningDisable = (old.hardeningDisable or [ ]) ++ [ "fortify" ];
          buildInputs = (old.buildInputs or [ ]) ++ [
            final.epoll-shim
            final.libexecinfo
          ];
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.python3 ];
          postPatch = (old.postPatch or "") + ''
                      mkdir -p stubs/sys stubs/linux
                      cat > stubs/sys/sysmacros.h <<'EOF'
            #ifndef _FAKE_SYS_SYSMACROS_H
            #define _FAKE_SYS_SYSMACROS_H
            #include <sys/types.h>
            #ifndef major
            #define major(dev) ((int)(((unsigned long)(dev) >> 8) & 0xff))
            #endif
            #ifndef minor
            #define minor(dev) ((int)((dev) & 0xff))
            #endif
            #ifndef makedev
            #define makedev(maj, min) (((unsigned long)(maj) << 8) | (unsigned long)(min))
            #endif
            #endif
            EOF
                      cat > stubs/linux/const.h <<'EOF'
            #ifndef _FAKE_LINUX_CONST_H
            #define _FAKE_LINUX_CONST_H
            #ifndef _BITUL
            #define _BITUL(x) (1UL << (x))
            #endif
            #ifndef _BITULL
            #define _BITULL(x) (1ULL << (x))
            #endif
            #ifndef _AC
            #define _AC(X, Y) ((X) | (Y))
            #endif
            #endif
            EOF
                      cat > stubs/linux/types.h <<'EOF'
            #ifndef _FAKE_LINUX_TYPES_H
            #define _FAKE_LINUX_TYPES_H
            #include <stdint.h>
            #include <stddef.h>
            #include <sys/types.h>
            typedef uint8_t __u8;
            typedef uint16_t __u16;
            typedef uint32_t __u32;
            typedef uint64_t __u64;
            typedef int8_t __s8;
            typedef int16_t __s16;
            typedef int32_t __s32;
            typedef int64_t __s64;
            typedef uint16_t __le16;
            typedef uint32_t __le32;
            typedef uint64_t __le64;
            typedef uint16_t __be16;
            typedef uint32_t __be32;
            typedef uint64_t __be64;
            #endif
            EOF
                      cat > stubs/linux/ioctl.h <<'EOF'
            #ifndef _FAKE_LINUX_IOCTL_H
            #define _FAKE_LINUX_IOCTL_H
            #include <sys/ioctl.h>
            #ifndef _IOC_TYPECHECK
            #define _IOC_TYPECHECK(t) sizeof(t)
            #endif
            #endif
            EOF
                      cat > stubs/linux/string.h <<'EOF'
            #ifndef _FAKE_LINUX_STRING_H
            #define _FAKE_LINUX_STRING_H
            #include <string.h>
            #endif
            EOF
                      cat > stubs/linux/kernel.h <<'EOF'
            #ifndef _FAKE_LINUX_KERNEL_H
            #define _FAKE_LINUX_KERNEL_H
            #endif
            EOF
                      cat > stubs/linux/errno.h <<'EOF'
            #ifndef _FAKE_LINUX_ERRNO_H
            #define _FAKE_LINUX_ERRNO_H
            #include <errno.h>
            #endif
            EOF
                      cat > stubs/linux/i2c.h <<'EOF'
            #ifndef _FAKE_LINUX_I2C_H
            #define _FAKE_LINUX_I2C_H
            #endif
            EOF
                      cat > stubs/sys/epoll.h <<'EOF'
            #ifndef _FAKE_SYS_EPOLL_H
            #define _FAKE_SYS_EPOLL_H
            #include "${final.epoll-shim}/include/libepoll-shim/sys/epoll.h"
            #undef close
            #endif
            EOF
                      python3 - <<'PY'
            from pathlib import Path
            p = Path("utils/dvb/dvbv5-daemon.c")
            s = p.read_text()
            s = s.replace("static void close_all_devs(void)", """static void free_opendevs_walk(const void *node, VISIT which, int depth)
            {
            \tif (which == postorder || which == leaf)
            \t\tfree_opendevs((void *)node);
            }

            static void close_all_devs(void)""")
            s = s.replace("tdestroy(desc_root, free_opendevs);", "twalk(desc_root, free_opendevs_walk);")
            p.write_text(s)
            p = Path("utils/edid-decode/edid-decode.h")
            s = p.read_text()
            s = s.replace("static inline int read_edid(int adapter_fd, unsigned char *edid) { return -ENODEV; }", "static inline int read_edid(int adapter_fd, unsigned char *edid, bool silent = false) { return -ENODEV; }")
            p.write_text(s)
            p = Path("utils/v4l2-ctl/v4l2-ctl-streaming.cpp")
            s = p.read_text()
            s = s.replace("#include <netdb.h>\n", "#include <netdb.h>\n#include <sys/socket.h>\n#include <netinet/in.h>\n#include <arpa/inet.h>\n", 1)
            p.write_text(s)
            p = Path("utils/v4l2-tracer/v4l2-tracer.cpp")
            s = p.read_text()
            s = s.replace("#include <time.h>\n", "#include <time.h>\n#include <signal.h>\n#include <unistd.h>\n#include <stdlib.h>\nextern char **environ;\n", 1)
            p.write_text(s)
            PY
          '';
          preConfigure = (old.preConfigure or "") + ''
            export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -I$PWD/include -I$PWD/stubs -I${final.epoll-shim}/include/libepoll-shim -DMSG_MORE=0 -DENONET=ENETUNREACH -DEBADR=53 -D__BSD_VISIBLE=1 -D_IOC_NONE=0 -D_IOC_READ=2 -D_IOC_WRITE=1"
            export NIX_LDFLAGS="$NIX_LDFLAGS -lepoll-shim -lexecinfo -lm"
          '';
        });
        lapack-reference = prev.lapack-reference.overrideAttrs (old: {
          doCheck = false;
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.patchelf ];
          postFixup = (old.postFixup or "") + ''
            for f in $(find $out/lib -maxdepth 1 -type f -name '*.so*'); do
              rp=$(patchelf --print-rpath "$f" 2>/dev/null || true)
              if [ -n "$rp" ]; then
                patchelf --set-rpath "${final.gfortran.cc.lib}/lib:$rp" "$f"
              else
                patchelf --set-rpath "${final.gfortran.cc.lib}/lib" "$f"
              fi
            done
          '';
        });
        openblas = prev.openblas.overrideAttrs (old: {
          doCheck = false;
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.patchelf ];
          postFixup = (old.postFixup or "") + ''
            for f in $(find $out/lib -maxdepth 1 -type f -name '*.so*'); do
              rp=$(patchelf --print-rpath "$f" 2>/dev/null || true)
              if [ -n "$rp" ]; then
                patchelf --set-rpath "${final.gfortran.cc.lib}/lib:$rp" "$f"
              else
                patchelf --set-rpath "${final.gfortran.cc.lib}/lib" "$f"
              fi
            done
          '';
          env = (old.env or { }) // {
            NIX_CC_USE_RESPONSE_FILE = "1";
            NIX_LD_USE_RESPONSE_FILE = "1";
          };
        });
        blas = prev.blas.overrideAttrs (old: {
          postFixup = (old.postFixup or "") + ''
            ln -sf ${final.gfortran.cc.lib}/lib/libgcc_s.so.1 $out/lib/libgcc_s.so.1
          '';
        });
        lapack = prev.lapack.overrideAttrs (old: {
          postFixup = (old.postFixup or "") + ''
            ln -sf ${final.gfortran.cc.lib}/lib/libgcc_s.so.1 $out/lib/libgcc_s.so.1
          '';
        });
        busybox = prev.busybox.overrideAttrs (old: {
          makeFlags = (old.makeFlags or [ ]) ++ [ "HOSTCC=${final.stdenv.cc.targetPrefix}cc" ];
        });
        bmake = prev.bmake.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [ "--without-filemon" ];
        });
        boost-build = prev.boost-build.overrideAttrs (old: {
          env = (old.env or { }) // {
            B2_DONT_EMBED_MANIFEST = "1";
          };
        });
        lua5_4 = prev.lua5_4.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/Makefile \
              --replace-fail '-DLUA_USE_LINUX -DLUA_USE_READLINE -I/usr/include/edit' '-DLUA_USE_POSIX' \
              --replace-fail '-Wl,-E -ledit' '-Wl,-E'
          '';
        });
        lua = final.lua5_4;
        s6 = prev.s6.overrideAttrs (old: {
          NIX_LDFLAGS = (old.NIX_LDFLAGS or "") + " -lpthread";
        });
        libhwy = prev.libhwy.overrideAttrs (old: {
          doCheck = false;
          postPatch = (old.postPatch or "") + ''
            substituteInPlace hwy/contrib/thread_pool/futex.h --replace-fail '_umtx_op(address,' '_umtx_op(const_cast<void *>(address),'
          '';
        });
        kmod =
          (appendCflags "-Dprogram_invocation_short_name=getprogname() -include stdlib.h -DENODATA=ENOATTR" prev.kmod)
          .overrideAttrs
            (old: {
              postPatch = (old.postPatch or "") + ''
                substituteInPlace shared/util.c --replace-fail 'get_current_dir_name()' 'getcwd(NULL, 0)'
                printf '%s\n' \
                  '#ifdef __FreeBSD__' \
                  'long delete_module(const char *name, unsigned int flags) { errno = ENOSYS; return -1; }' \
                  'long init_module(const void *mem, unsigned long len, const char *args) { errno = ENOSYS; return -1; }' \
                  '#endif' >> libkmod/libkmod-module.c
              '';
            });
        shadow =
          prev.runCommand "shadow-4.19.4-stub"
            {
              outputs = [
                "out"
                "su"
              ];
            }
            ''
              mkdir -p $out/bin $su/bin
              for x in useradd userdel usermod chage chpasswd; do
                ln -s ${prev.coreutils}/bin/false $out/bin/$x
              done
              ln -s ${prev.coreutils}/bin/false $su/bin/su
            '';
        libfaketime = prev.writeShellScriptBin "faketime" ''
          if [ "$1" = "-f" ]; then shift 2; fi
          exec "$@"
        '';
        openapv = prev.openapv.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace app/oapv_app_util.h --replace-fail '#elif __linux__ || __CYGWIN__ || __APPLE__' '#elif defined(__linux__) || defined(__CYGWIN__) || defined(__APPLE__) || defined(__FreeBSD__)'
          '';
        });
        gobject-introspection-unwrapped = prev.gobject-introspection-unwrapped.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.freebsd.ldd ];
          propagatedBuildInputs = (old.propagatedBuildInputs or [ ]) ++ [ prev.freebsd.ldd ];
          doCheck = false;
        });
        glib = prev.glib.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.freebsd.ldd ];
        });
        replaceVarsWith =
          args:
          let
            r = prev.replaceVarsWith args;
          in
          if (args.name or "") == "nixos-version" then
            r.overrideAttrs (_: {
              doCheck = false;
            })
          else
            r;
        yara = prev.yara.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.patchelf ];
          preFixup = (old.preFixup or "") + ''
            for f in $out/bin/*; do
              if [ -f "$f" ]; then
                patchelf --shrink-rpath --allowed-rpath-prefixes "$NIX_STORE" "$f" || true
              fi
            done
          '';
        });
        mesa = (prev.mesa.override { elfutils = prev.libelf; }).overrideAttrs (old: {
          hardeningDisable = (old.hardeningDisable or [ ]) ++ [ "fortify" ];
          buildInputs = builtins.filter (p: (p.pname or "") != "lm-sensors") (old.buildInputs or [ ]);
          mesonFlags =
            (map (
              f:
              if builtins.isString f && f == "-Dgallium-extra-hud=true" then
                "-Dgallium-extra-hud=false"
              else if builtins.isString f && builtins.match ".*gallium-rusticl=true.*" f != null then
                "-Dgallium-rusticl=false"
              else if builtins.isString f && builtins.match "-Dvulkan-drivers=.*" f != null then
                builtins.replaceStrings [ "gfxstream," ",gfxstream" ] [ "" "" ] f
              else
                f
            ) (old.mesonFlags or [ ]))
            ++ [ "-Dlmsensors=false" ];
          postFixup = builtins.replaceStrings [ " $opencl/lib/libRusticlOpenCL.so" ] [ "" ] (
            old.postFixup or ""
          );
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE =
              ((old.env or { }).NIX_CFLAGS_COMPILE or "")
              + " -DENODATA=ENOENT -DCLOCK_MONOTONIC_RAW=CLOCK_MONOTONIC_FAST -DSYS_gettid=SYS_thr_self";
          };
          postPatch = (old.postPatch or "") + ''
                      ${prev.python3}/bin/python3 - <<'PY'
            from pathlib import Path
            block = "\n".join([
                "#ifndef _IOC_SIZE",
                "#define _IOC_SIZE(x) (((x) >> 16) & 0x1fff)",
                "#endif",
                "#ifndef _IOC_NR",
                "#define _IOC_NR(x) ((x) & 0xff)",
                "#endif",
                "#ifndef _IOC_TYPE",
                "#define _IOC_TYPE(x) (((x) >> 8) & 0xff)",
                "#endif",
                "#ifndef _IOC_READ",
                "#define _IOC_READ 2",
                "#endif",
                "#ifndef _IOC_WRITE",
                "#define _IOC_WRITE 1",
                "#endif",
            ]) + "\n"
            for rel in [
                "src/asahi/lib/agx_device_virtio.c",
                "src/drm-shim/device.c",
                "src/freedreno/drm/virtio/virtio_device.c",
                "src/freedreno/vulkan/msm_kgsl.h",
                "src/freedreno/vulkan/tu_knl_drm_virtio.cc",
                "src/imagination/drm-shim/pvr_noop.c",
                "src/intel/dev/virtio/i915_virtio_ccmd.c",
                "src/intel/tools/intel_dump_gpu.c",
                "src/intel/tools/intel_sanitize_gpu.c",
            ]:
                p = Path(rel)
                if p.exists():
                    s = p.read_text()
                    if "_FAKE_IOC_COMPAT" not in s:
                        p.write_text("#define _FAKE_IOC_COMPAT 1\n" + block + s)
            p = Path("src/intel/common/xe/intel_gem.c")
            if p.exists():
                s = p.read_text()
                s = s.replace("#ifdef CLOCK_MONOTONIC_RAW", "#if defined(CLOCK_MONOTONIC_RAW) && CLOCK_MONOTONIC_RAW != CLOCK_MONOTONIC")
                s = s.replace("#ifdef CLOCK_BOOTTIME", "#if defined(CLOCK_BOOTTIME) && CLOCK_BOOTTIME != CLOCK_MONOTONIC")
                s = s.replace("#ifdef CLOCK_TAI", "#if defined(CLOCK_TAI) && CLOCK_TAI != CLOCK_MONOTONIC && CLOCK_TAI != CLOCK_REALTIME")
                p.write_text(s)
            p = Path("meson.build")
            if p.exists():
                s = p.read_text()
                s = s.replace("'-Werror=format'", "'-Wno-error=format'")
                p.write_text(s)
            p = Path("include/sys/sysmacros.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("#ifndef _FAKE_SYS_SYSMACROS_H\n#define _FAKE_SYS_SYSMACROS_H\n#include <sys/types.h>\n#endif\n")
            p = Path("include/linux/const.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("\n".join([
                "#ifndef _FAKE_LINUX_CONST_H",
                "#define _FAKE_LINUX_CONST_H",
                "#define __AC(X,Y) (X##Y)",
                "#define _AC(X,Y) __AC(X,Y)",
                "#define _AT(T,X) ((T)(X))",
                "#define _BITUL(x) (_AC(1,UL) << (x))",
                "#define _BITULL(x) (_AC(1,ULL) << (x))",
                "#define __ALIGN_KERNEL(x, a) __ALIGN_KERNEL_MASK(x, (__typeof__(x))(a) - 1)",
                "#define __ALIGN_KERNEL_MASK(x, mask) (((x) + (mask)) & ~(mask))",
                "#define __KERNEL_DIV_ROUND_UP(n, d) (((n) + (d) - 1) / (d))",
                "#endif",
            ]) + "\n")
            p = Path("include/linux/dma-heap.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("\n".join([
                "#ifndef _FAKE_LINUX_DMA_HEAP_H",
                "#define _FAKE_LINUX_DMA_HEAP_H",
                "#include <stdint.h>",
                "#include <sys/ioctl.h>",
                "struct dma_heap_allocation_data { uint64_t len; uint32_t fd; uint32_t fd_flags; uint64_t heap_flags; };",
                "#define DMA_HEAP_IOC_MAGIC 'H'",
                "#define DMA_HEAP_IOCTL_ALLOC _IOWR(DMA_HEAP_IOC_MAGIC, 0x0, struct dma_heap_allocation_data)",
                "#endif",
            ]) + "\n")
            p = Path("include/linux/types.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("\n".join([
                "#ifndef _FAKE_LINUX_TYPES_H",
                "#define _FAKE_LINUX_TYPES_H",
                "#include <stdint.h>",
                "#include <stddef.h>",
                "typedef int8_t __s8; typedef uint8_t __u8;",
                "typedef int16_t __s16; typedef uint16_t __u16;",
                "typedef int32_t __s32; typedef uint32_t __u32;",
                "typedef int64_t __s64; typedef uint64_t __u64;",
                "typedef uint16_t __le16; typedef uint16_t __be16;",
                "typedef uint32_t __le32; typedef uint32_t __be32;",
                "typedef uint64_t __le64; typedef uint64_t __be64;",
                "typedef size_t __kernel_size_t;",
                "#endif",
            ]) + "\n")
            p = Path("include/linux/ioctl.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("#ifndef _FAKE_LINUX_IOCTL_H\n#define _FAKE_LINUX_IOCTL_H\n#include <sys/ioctl.h>\n#endif\n")
            p = Path("include/linux/limits.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("#ifndef _FAKE_LINUX_LIMITS_H\n#define _FAKE_LINUX_LIMITS_H\n#include <limits.h>\n#endif\n")
            p = Path("include/linux/bug.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("#ifndef _FAKE_LINUX_BUG_H\n#define _FAKE_LINUX_BUG_H\n#include <stdlib.h>\n#define BUG_ON(c) do { if (c) abort(); } while (0)\n#define BUG() abort()\n#endif\n")
            p = Path("include/sys/sysinfo.h")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text("\n".join([
                "#ifndef _FAKE_SYS_SYSINFO_H",
                "#define _FAKE_SYS_SYSINFO_H",
                "#include <unistd.h>",
                "struct sysinfo { unsigned long totalram, freeram, sharedram, bufferram, totalswap, freeswap, procs, pad, totalhigh, freehigh, mem_unit; };",
                "static inline int sysinfo(struct sysinfo *info) {",
                "  long p = sysconf(_SC_PHYS_PAGES), s = sysconf(_SC_PAGESIZE);",
                "  info->totalram = (p > 0 && s > 0) ? (unsigned long)((unsigned long long)p * (unsigned long long)s) : 0;",
                "  info->freeram = 0; info->sharedram = 0; info->bufferram = 0;",
                "  info->totalswap = 0; info->freeswap = 0; info->procs = 0; info->pad = 0;",
                "  info->totalhigh = 0; info->freehigh = 0; info->mem_unit = 1;",
                "  return 0;",
                "}",
                "#endif",
            ]) + "\n")
            p = Path("src/gallium/drivers/rocket/intercept.c")
            if p.exists():
                s = p.read_text()
                s = s.replace("#include <linux/limits.h>", "#include <linux/limits.h>\n#include <sys/stat.h>")
                s = s.replace("#ifdef __GLIBC__", "#if defined(__GLIBC__) || defined(__FreeBSD__)")
                p.write_text(s)
            PY
          '';
        });
        pkg = (prev.pkg.override { elfutils = prev.libelf; }).overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace auto.def --replace-fail 'define-feature static' '# static disabled for Nix shared build'
          '';
        });

        freebsd = prev.freebsd.overrideScope (
          freebsdFinal: freebsdPrev: {
            config = freebsdPrev.config.overrideAttrs (_: {
              preBuild = "";
              NIX_CFLAGS_COMPILE = "-Wno-typedef-redefinition -Wno-c++20-extensions -Wno-unused-command-line-argument -Wno-nullability-completeness -Wno-error";
            });
            sys = appendCflags "-Wno-unused-command-line-argument -Wno-default-const-init-field-unsafe -Wno-format -Wno-uninitialized-const-pointer -Wno-sometimes-uninitialized -Wno-unused-function" freebsdPrev.sys;
            libspl = appendCflags "-Wno-typedef-redefinition -Wno-unused-command-line-argument" freebsdPrev.libspl;
            libzfs = appendCflags "-Wno-typedef-redefinition -Wno-unused-command-line-argument" freebsdPrev.libzfs;
            makefs = appendCflags "-Wno-unterminated-string-initialization -Wno-unused-command-line-argument" freebsdPrev.makefs;
            ctfconvert = appendCflags "-U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0" freebsdPrev.ctfconvert;
            ctfmerge = appendCflags "-U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0" freebsdPrev.ctfmerge;
            "drm-kmod" = freebsdPrev."drm-kmod".overrideAttrs (old: {
              NIX_CFLAGS_COMPILE =
                (
                  if builtins.isList old.NIX_CFLAGS_COMPILE then
                    old.NIX_CFLAGS_COMPILE
                  else
                    [ old.NIX_CFLAGS_COMPILE ]
                )
                ++ [ "-Wno-unused-command-line-argument" ];
            });
            "drm-kmod-firmware" =
              appendCflags "-Wno-unused-command-line-argument"
                freebsdPrev."drm-kmod-firmware";
            "iwlwifi-firmware" =
              appendCflags "-Wno-unused-command-line-argument"
                freebsdPrev."iwlwifi-firmware";
          }
        );

      }
    )
  ];

  environment.xfce.excludePackages = [
    pkgs.xfce.parole
    pkgs.xfce.xfce4-notifyd
    pkgs.xfce.xfce4-screensaver
    pkgs.xfce.xfce4-settings
    pkgs.xfce.xfce4-screenshooter
    pkgs.xfce.xfce4-taskmanager
    pkgs.xfce.ristretto
    pkgs.xfce.mousepad
  ];
}
