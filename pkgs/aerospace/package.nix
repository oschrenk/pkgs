{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  installShellFiles,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "aerospace";
  version = "0.22.1-Beta";

  src = fetchurl {
    url = "https://github.com/nikitabobko/AeroSpace/releases/download/v${finalAttrs.version}/AeroSpace-v${finalAttrs.version}.zip";
    hash = "sha256-JCfickDTJK2f9VuQ3GXtTkysjoXaGe1b/rLolorWblE=";
  };

  nativeBuildInputs = [
    unzip
    installShellFiles
  ];

  # Keep upstream's bundle signature; fixup would strip and re-sign it.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications
    cp -R AeroSpace.app $out/Applications/
    install -Dm755 bin/aerospace $out/bin/aerospace
    installManPage manpage/*
    installShellCompletion --cmd aerospace \
      --bash shell-completion/bash/aerospace \
      --fish shell-completion/fish/aerospace.fish \
      --zsh shell-completion/zsh/_aerospace
    runHook postInstall
  '';

  # Every upstream tag ends in -Beta, which nix-update otherwise skips as unstable.
  passthru.nixUpdateArgs = [ "--version=unstable" ];

  meta = {
    description = "i3-like tiling window manager for macOS";
    homepage = "https://github.com/nikitabobko/AeroSpace";
    license = lib.licenses.mit;
    mainProgram = "aerospace";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
