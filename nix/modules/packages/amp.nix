{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1797177637-gd129ff";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "7064ca2fbe45d3947dfa0e10c84b3a85e65984e8c94434c0ee3ebdc14135f542";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "dc8d1399ea48292ec1d496d802cff0636f99b66eb72e524c16f1fd292236fa18";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "b914795d2afd0e6bf7839e251de9ed4461e0db98c4e09d175cf6e61e57517c64";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "f5d8ccb21443b109baad2f41392205497adb35d0f46c34849b5a2a59e42f2fda";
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
