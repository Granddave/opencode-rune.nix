{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  addDriverRunpath,
  mesa,
  withMesaFallback ? true,
  binutils,
  alsa-lib,
  fontconfig,
  glib,
  gst_all_1,
  icu,
  libglvnd,
  libpulseaudio,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  vulkan-loader,
  wayland,
  desktop-file-utils,
  writableTmpDirAsHomeHook,
}:
let
  release = lib.importJSON ./release.json;
  architectures = {
    aarch64-linux = "arm64";
    x86_64-linux = "amd64";
  };
  arch = architectures.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode-rune";
  inherit (release) version;

  src = fetchurl {
    url = "https://opencode.ai/files/bin/${finalAttrs.version}/opencode-desktop-linux-${arch}.deb";
    hash = release.hashes.${arch};
  };

  nativeBuildInputs = [
    autoPatchelfHook
    binutils
  ]
  ++ lib.optional withMesaFallback makeWrapper;

  # Rune loads its windowing, rendering and media backends with dlopen.
  runtimeDependencies = map lib.getLib [
    alsa-lib
    fontconfig
    glib
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    icu
    libglvnd
    libpulseaudio
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    vulkan-loader
    wayland
  ];

  unpackPhase = ''
    ar p "$src" data.tar.xz | tar -xJ
  '';
  # Preserve the bundled CLI's embedded Bun payload.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r usr/bin usr/share "$out/"
    ln -s opencode-dev "$out/bin/opencode-rune"
    substituteInPlace "$out/share/applications/ai.opencode.desktop.dev.desktop" \
      --replace-fail 'Exec=/usr/bin/opencode-dev' "Exec=$out/bin/opencode-rune"
    runHook postInstall
  '';

  # On non-NixOS hosts, the host Vulkan manifests often reference libraries
  # outside the Nix loader's search path. Prefer any configured drivers.
  postInstall = lib.optionalString withMesaFallback ''
    wrapProgram "$out/bin/opencode-dev" --run '
      if [[ ! -d ${addDriverRunpath.driverLink}/share/vulkan/icd.d && -z "$VK_ADD_DRIVER_FILES$VK_DRIVER_FILES$VK_ICD_FILENAMES" ]]; then
        export VK_ADD_DRIVER_FILES=${mesa}/share/vulkan/icd.d
      fi'
  '';

  nativeInstallCheckInputs = [
    desktop-file-utils
    writableTmpDirAsHomeHook
  ];
  doInstallCheck = stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform;
  installCheckPhase = ''
    runHook preInstallCheck
    desktop-file-validate "$out/share/applications/ai.opencode.desktop.dev.desktop"
    "$out/bin/opencode-rune" --version | grep -Fx 'opencode-rune ${finalAttrs.version} (dev)'
    cli="$out/share/opencode-dev/opencode-cli"
    "$cli" --version | grep -Fx "opencode v$(cat "$cli.version")"
    runHook postInstallCheck
  '';

  meta = {
    description = "Native OpenCode desktop client built with Rune";
    homepage = "https://github.com/anomalyco/opencode/tree/dev/packages/desktop";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "opencode-rune";
    platforms = builtins.attrNames architectures;
  };
})
