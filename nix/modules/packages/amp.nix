{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796630438-g6600a0";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "f964904500d9b63135e7535073faa91d6c8d310cdb8f433e04e9358facc73b79";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "8cb46c92b57b8205e103d630f6908b317aecdea913935de22eb98cabfa7cfdd1";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "01eee70cb780f2786bf2524e33877f1c6ff80ee63b0ea2bf05c56324192d7fdd";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "6158012b49f3a28611eb6884636a4355622d5f5fcf9ca443ed99a6709c714be4";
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
