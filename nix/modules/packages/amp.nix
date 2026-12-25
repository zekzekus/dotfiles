{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1798171249-g3ab116";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "f2f9c4865a1f1982574737bd1e6f6d12f0fa177eeba764f8fa2a0507cfb1259c";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "ef5c2b5ef73721060003607566baeaa9ea9e9e210977bcc727bdf1eab78d6a29";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "1ab8e5dd8fd158d4e2dbbdd03479cf2d45d1c266247191701b22d19e9acd5719";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "96e5b5f77b6da53f197f7c3e0c356319b38b3febd15a58f64961114cc595714e";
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
