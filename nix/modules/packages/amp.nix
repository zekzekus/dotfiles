{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1798747244-g2af932";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "ccd70c85a5ca60f88f1344178637ba0255c2936c235bb5852f5ce95d8bb38c90";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "8a70760c44481c4e23af1b100b64b1439b72035f5bb3057d53ff1033adb5707e";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "0dd12099b12612188d3af13e8a8e743a8d862e17852f3a1c9c63d07fa5edfd0e";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "0f469de301d96bb0ab8c4745b4a115411d888c21073635f9a211d89b6217b809";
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
