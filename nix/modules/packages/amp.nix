{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797091246-g5200af";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "760b3e970976fcba49f7f72f35b0f25fa9b5997d1aec210bbf5efcd2011cadaf";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "cca76a6ae3164a828c50836df3331239c9de4a5fa03609ace8c643a9823284bd";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "9911f299c4190746d38319d59b8cf1a59eb645b5b9780afab6f43e0640581b39";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "3543c4d6bbb99af15499273dfa4e666e1e66f8cabb250897b52314beff99fde3";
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
