{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796846449-g2113da";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "d9222c8c92147e5aff46757710962c6977daa64abc8da4fdb082b6d1e0b8440a";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "5ec6125f18f8a1fd2a120e77e83eafe9c942b0f42fcabee8019b0f72719e5e9e";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "137d1904be82c7a9ca16bf52bf3877eab2475a86a5c65ff36526a69098cfa426";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "9fa86d800c783a0863cf040e0c1978ae0c5bd2b005b8b72432da5a3ceeb24865";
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
