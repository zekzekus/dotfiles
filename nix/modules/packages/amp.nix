{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797321638-gbd5d08";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "31415a4f6c0cbe7dca64354f05522fd3394aa146bf2d7e26af76abff0cbc5275";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "8db96834d13022927369dd0ac868542ddbb461de239a53307f5763c3adae5a7e";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "b19039c6069021a7d5163d43444763f2774865e86baa99d326bea3906434d40b";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "cfaafc70e427fbfdafc319e318b941dd151cccfde05064b0bf3cfed2d93a75f1";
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
