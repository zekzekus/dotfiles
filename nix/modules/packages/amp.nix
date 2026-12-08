{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796731248-ga3960d";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "9d6fa65ab975bb1565c889fc3007d5d71ba0b0fb10be2225692c9ae6c7d12afe";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "6a312acdaec2fc906134e4af7df76a030cd3784eeb98f9a4f780e7812160f7df";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "eee3c453af600649d03cf755677843366ad0265540590d9686751041c31f12bd";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "ba168244853ade4731a1a6a56027366eb3b2ce5f0cbce79df5bb82e93117c4a4";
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
