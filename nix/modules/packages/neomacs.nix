{pkgs}:
pkgs.stdenv.mkDerivation rec {
  pname = "neomacs";
  version = "0.0.24";

  src = pkgs.fetchurl {
    url = "https://github.com/eval-exec/neomacs/releases/download/v${version}/neomacs-${version}-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-Qeyu42xPILUiJ+XeIwx8QZFFxkfS2v/pUPcBrPI8PAE=";
  };

  nativeBuildInputs = with pkgs; [autoPatchelfHook makeWrapper];
  buildInputs = with pkgs; [
    stdenv.cc.cc.lib
    dbus
    fontconfig
    glib
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    ncurses
    zlib
  ];
  # The window and GPU backends load these at runtime.
  runtimeDependencies = with pkgs; [
    wayland
    libxkbcommon
    libx11
    libxcursor
    libxfixes
    libxi
    libxrandr
    libxrender
    libxcb
    libGL
    vulkan-loader
  ];

  installPhase = ''
    # Preserve the executable name and layout so Neomacs finds its portable dump.
    root=$out/lib/neomacs
    mkdir -p $root/share $out/bin $out/share
    cp --parents bin/neomacs libexec/neomacs/*/*/neomacs.pdump $root/
    cp -r share/neomacs $root/share/
    cp -r share/applications share/icons $out/share/
    substituteInPlace $out/share/applications/neomacs.desktop \
      --replace-fail 'Exec=neomacs ' "Exec=$out/bin/neomacs "
    # Winit warns about optional icon and unminimize requests on Wayland.
    makeWrapper $root/bin/neomacs $out/bin/neomacs \
      --set NEOMACS_RUNTIME_ROOT "$root/share/neomacs" \
      --set-default RUST_LOG 'warn,winit_wayland::window=error' \
      --add-flags '--init-directory="''${XDG_CONFIG_HOME:-$HOME/.config}/neomacs"'
  '';

  meta.platforms = ["x86_64-linux"];
}
