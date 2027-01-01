{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1798833632-g0d2a81";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "9bfb401536356cae73068f098fb5f45c22a7f7bf03c50549d57b982010cf17e8";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "93a22e3018502c92b7e3a92e4ca8c0edf239ff3fe851155151812823c7730045";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "6727b441ed998448b55d581e87ba1bc8830cd659dae6bd29619a94661f441d8e";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "7c0d9624b1e5bacec29797b0f55346fafdef8da8f8d07b899825dac438710de7";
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
