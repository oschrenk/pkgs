{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  sources = lib.importJSON ./sources.json;
in
stdenvNoCC.mkDerivation {
  pname = "perses";
  inherit (sources) version;

  src = fetchurl sources.systems.${stdenvNoCC.hostPlatform.system};

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 perses $out/bin/perses
    install -Dm755 percli $out/bin/percli
    mkdir -p $out/share/perses
    cp -r plugins-archive $out/share/perses/
    runHook postInstall
  '';

  meta = {
    description = "Dashboard and visualization server for observability data";
    homepage = "https://perses.dev/";
    license = lib.licenses.asl20;
    mainProgram = "perses";
    platforms = builtins.attrNames sources.systems;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
