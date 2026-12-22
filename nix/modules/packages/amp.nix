{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797912038-g99059a";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "d304c084283ee4987577686aadf5f553ed241d4e8c080cb23ce416bf572ac0aa";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "53049c5d46e32c9febb7bae5757bdf3c2a09b848b009176d3d5fcdbe96861cd1";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "2bedc9815eba9ca9c9f1b386daf332e578a5ad166e488fccbd6cf089d774877f";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "d8acd26b845182b2afb32c8f573febcb8bec996dabc8f7e72e5fec069926d77a";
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
