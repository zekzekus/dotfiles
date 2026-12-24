{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1798099239-g83542b";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "e160ea5bf02a4bd743c5081743223f575d95fa48995611f3fc2d4c54d2854c30";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "8a118a634abdd907261fcf4d34007537c702a04093473161a4c601013d2da715";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "720e1ca339ce0902c981b632795bf859f22d9742d45417b4f19a31109db5af1d";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "0d43ee9e72a7b229bee6d8584c8ade58525cdf95d58ca5b8caa9da5a02d9dc20";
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
