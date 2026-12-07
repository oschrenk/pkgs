{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

let
  sources = lib.importJSON ./sources.json;
in
stdenvNoCC.mkDerivation {
  pname = "beeper-server";
  inherit (sources) version;

  src = fetchurl sources.systems.${stdenvNoCC.hostPlatform.system};

  nativeBuildInputs = [ unzip ];

  installPhase = ''
    runHook preInstall
    install -Dm755 beeper-server $out/bin/beeper-server
    runHook postInstall
  '';

  meta = {
    description = "Headless Beeper Server, which serves the Beeper Desktop API";
    homepage = "https://github.com/beeper/cli";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "beeper-server";
    platforms = builtins.attrNames sources.systems;
  };
}
