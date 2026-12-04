{
  stdenv,
  fetchurl,
}: let
  version = "0.0.1796414441-g59aa73";

  # Per-system source: (platform, sha256). Pattern is parsed by scripts/update-amp.
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      sha256 = "a7fb14ff07a7e3f10c98fc5be051290fc18431d950b91297ce4db9613cb4931c";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      sha256 = "30d79f41352cea4a7577c4406d8dbad00d092cde69bdc82136efab2765c35195";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      sha256 = "1f1a8a7c0931c0aac742418b2f25c9cd606a6f64da766fda3fb7a524954358f8";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      sha256 = "dcdc07e9d179fdaf93a5e8a1a03a5ae217dcd0b1a798947d59cc2df02595bb94";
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
