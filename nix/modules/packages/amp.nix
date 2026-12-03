{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796284852-ga6597e";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "69f4bae34606c4e8da841a1652bb4a14961dc0bbb87c34d1e783b094502caab1";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "d7f334a0654c4fc3e86e9e99c7fa7b7e4a11b6f85fc3e5edb26fe74cda9dde75";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "2eaf0c0eebe0dbe398c27e52d3d1220c5e2884fe4845bdb3c575e3078c553b31";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "5f199056515d6585d0366cea0d286491436d11b71b5081eb6ae7442c83c81a53";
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
