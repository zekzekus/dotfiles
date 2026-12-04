{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796385654-gf7b298";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "90aad1aada2c140abddc7ce49ec851a3e9aa32db59f1a49da2b55559162d609d";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "4fef61a10f0baec02adccc00054d1cfaeabd5787fca5bd23ec2c3017423873f8";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "01fa9e016c1cc2ba3b2b5ddba9bb77740b9f2b9e5f8d538f611ea5a5309f6612";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "459a4a9a83104cd1d0979c48460f6bc3827b44c86be8ca69559f66d105fdf543";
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
