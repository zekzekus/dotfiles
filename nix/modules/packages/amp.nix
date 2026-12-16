{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797422445-g4c8a6f";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "bc6d6bd913417d3258b8966806fa2ed57ec27a1ebb482a1d1484fae654b3581e";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "95011ca4139470629a060e94d0f01420e3182de1163bdd4a428d11ff270d45fc";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "6d0ffe67c0fa69b085a2f0c0dfd7090010d8afc533afe8db2b79a06ad7a74112";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "30653f73452cba897c43e4366eed43167f283863c4049b1f78165baf78d0bb6f";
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
