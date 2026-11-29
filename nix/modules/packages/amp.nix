{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1795953644-g1b098e";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "4204cd409d9cb390bbaaa433ddc6b853dd3f8fb6a226419d606a9a8390a7de99";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "1509c474ccdbd58a0119ad1c2d58174d915b04b527b1133971e0479e7fedaec0";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "ae40b9830f12a18ba39efc1f668bdd3e3ad5051240a13be16852635994f7a2df";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "b2c12790f44654cf6b01738ea1dbcd84868710725cac293fbefce38e0cb1ad31";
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
