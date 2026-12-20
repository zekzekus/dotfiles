{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797796839-g37a007";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "fddd949f0f10f888d29074b617117d722a47a7a1ea7745591c4802aed2656e78";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "696f1e309f8aa4887983013ca59a201128bbd18e87d428e582b736c190493c45";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "ee8b07bc82434a3f30ba00c72f7641dd7a238c9ec518dacc6e91a5b19457ffe7";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "ef28c213514ff9de864101d86d85604485740e11b8579c50b05130deaa3ba1d5";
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
