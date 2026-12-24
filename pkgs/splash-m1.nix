{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  versionCheckHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "splash-m1";
  version = "1.9.1-m1.1";

  src = fetchurl {
    url = "https://github.com/paperniuk/splash/releases/download/${finalAttrs.version}/splash-${finalAttrs.version}-arm64-macos26.tar.gz";
    hash = "sha256-AyT9ZQbicMOu37WJktWm3rkrfgCb4uu84Ab6yjwUIj0=";
  };

  nativeBuildInputs = [ makeWrapper ];

  # The tarball carries a bundled Python and signed Metal libraries; fixup would rewrite them.
  dontFixup = true;

  # Same command as upstream's install-m1.sh, pointed at the store copy.
  # Completions are links: each finds its `models` helper beside the file it resolves to.
  installPhase = ''
    runHook preInstall
    app=$out/libexec/splash-m1
    mkdir -p $out/libexec
    cp -R . $app
    makeWrapper $app/python/bin/python3 $out/bin/splash \
      --set PYTHONDONTWRITEBYTECODE 1 \
      --add-flags "-u $app/install/launcher.py"
    mkdir -p $out/share/bash-completion/completions $out/share/fish/vendor_completions.d $out/share/zsh/site-functions
    ln -s $app/install/completions/splash.bash $out/share/bash-completion/completions/splash
    ln -s $app/install/completions/splash.fish $out/share/fish/vendor_completions.d/splash.fish
    ln -s $app/install/completions/_splash $out/share/zsh/site-functions/_splash
    runHook postInstall
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  passthru.nixUpdateArgs = [ "--version=unstable" ];

  meta = {
    description = "Splash LLM server with kernels for M1 and M2 Macs (community fork)";
    homepage = "https://github.com/paperniuk/splash";
    license = lib.licenses.asl20;
    mainProgram = "splash";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
