{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797235239-gac8c7a";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "f79ce531c0acac00897d0d8d2838529a0d612e7956d8262df571804123148030";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "b6772a6350ef092dcfe0cf2110ca2b07ce8299c379c4e571f5847cfb2135674c";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "e7fccc7c75175d7bd65f1d90f9027ac5d50119f6a9ce5c0ae3d3882ab55edb07";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "4d1fc6c8e06f33b500537d752f34df4c051a4d3a6b8792736d100c04ac67f8e9";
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
