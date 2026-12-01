{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796126448-gd31b65";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "7a1edec015b543243d776e5842f87e38fbbd0fa605812144392700c03e31bd85";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "2877c11e940c02d58969f87acc45ac533e2e274ab37ee9a16c42bb4fc60836c6";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "7b5a0c3443b1cad75ea8cbe49dbff520d809d903c4650c2c7e7fee4f3b1b02a3";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "23d2f917791e685cde3fdafac1fcc4b60107c51577c450b1234f1c1f2c10a7be";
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
