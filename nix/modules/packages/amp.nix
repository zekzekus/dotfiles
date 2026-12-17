{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797523251-g6f595b";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "7e6700759f6fba29e5a7b781caadf20d02941ce07b58e16ef3ed8aadf3551ca3";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "c90a5cfe78766071f3d00e9f9e942ec393d588004aeb784a220e72db9918c778";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "4cffa8068677f5699e6529a461cf41ddd8a27142c06b8dbb5faa302775516e28";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "e5a58201e0458c6654e401c476cb2c136956408fca40d098884a94bde8b119b1";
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
