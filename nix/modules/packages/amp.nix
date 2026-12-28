{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1798459239-g35b8ba";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "296498b8d6eb63ef1df5125036bebd94b7834ce34c71d32a0e009b6b38ab6e87";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "81e032e466ff9e969e8bd84ce98f0f62da987d840b6128e790ed5fbff65e48e1";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "2b7be9106fc1588e2a43bbf888411eee926c0e98fb5ff50174e6be481ffe5a41";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "248ed2586b0af06fd53954ce6acd131c30a30976920d6a4c19c6216a529ac803";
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
