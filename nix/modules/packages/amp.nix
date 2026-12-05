{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796500835-g20916d";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "b9e4dcd869701e5427a42c1e04e004e6d7919463c8091f4e460bb487b7012920";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "7ffac81e8f0106829556fe3bc634763dcd6472a916070d7e8640eb89f8deda35";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "a305a5c075fb5ea90376836f917c1276ef2337c43a70b52763a41a5395a89a84";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "048360216fc11183ea7dc4ded9e29716fa4bdd5c381da62ed73043568cd7b0d7";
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
