{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797060675-gedc070";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "a6290309dc0f6296fc4ef3dce2f39bc978ae77168c4fe9752bb606598dd6c0ef";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "9360ae731e53e8a046437fe3004b2a2f7de208816cf6381bb7949dd737bcf6e2";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "087a0c76f07cc845b3fbf648c45fb3740f09e2c5d64706af82ffdcb01cc776dd";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "0211d3ba98e1ea35ede6f230b7f58550bb7d669aa124901a30d50644349b44a0";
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
