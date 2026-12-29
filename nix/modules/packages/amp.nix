{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1798553379-ga9954a";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "fc2f055d3e549f4cc3a16e29f854a8552209e7f49aaf9cb8bed8b3a4cd7e4343";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "7e0eff993e30653a0fff114c89b6455884a6ca2e6d5c0da43262e8f309f6401e";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "997d0c81e9a2946e8eb50b75512146bbda2fa3db8dc6e9e1431328799cc2ad76";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "10a3d75bb9bc65c5117a3b44d623c8c43f84b4d3765d26fc2e4d7abd899a754a";
    };
  };

  source =
    sources.${stdenv.hostPlatform.system}
    or (throw "amp: unsupported system ${stdenv.hostPlatform.system}");
in
  # The Linux binary is a Bun single-file executable: Bun's runtime with the
  # amp script appended as a tail-of-file chunk. autoPatchelfHook / patchelf
  # rewrites that grow the file shift the embedded chunk's offset, so the
  # script bundle can't be found and the binary degrades to plain Bun.
  # Instead, ship the unmodified bytes and rely on nix-ld
  # (programs.nix-ld.enable = true) to provide /lib64/ld-linux-*.so.2.
  stdenv.mkDerivation {
    pname = "amp";
    inherit version;

    src = fetchurl {
      url = "https://static.ampcode.com/cli/${version}/amp-${source.platform}";
      inherit (source) sha256;
    };

    dontUnpack = true;
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 $src $out/bin/amp
      runHook postInstall
    '';

    meta = {
      description = "Amp CLI by Sourcegraph";
      homepage = "https://ampcode.com";
      mainProgram = "amp";
      platforms = builtins.attrNames sources;
    };
  }
