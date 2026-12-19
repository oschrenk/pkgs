{
  lib,
  stdenvNoCC,
  fetchurl,
  versionCheckHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "kobodl";
  version = "0.15.0";

  src = fetchurl {
    url = "https://github.com/subdavis/kobo-book-downloader/releases/download/${finalAttrs.version}/kobodl-macos";
    hash = "sha256-mFAPMcno5bjOp6Fv2wVPM4Gu50D5lOiPoxWXh8jItQQ=";
  };

  dontUnpack = true;

  # A PyInstaller bundle keeps its archive after the Mach-O; strip or re-sign would break it.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/kobodl
    runHook postInstall
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "Download books from your Kobo account";
    homepage = "https://github.com/subdavis/kobo-book-downloader";
    license = lib.licenses.unlicense;
    mainProgram = "kobodl";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
