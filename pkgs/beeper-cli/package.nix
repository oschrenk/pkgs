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
  pname = "beeper-cli";
  inherit (sources) version;

  src = fetchurl sources.systems.${stdenvNoCC.hostPlatform.system};

  nativeBuildInputs = [ unzip ];

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 bin/beeper $out/bin/beeper
    runHook postInstall
  '';

  meta = {
    description = "Official Beeper CLI";
    homepage = "https://github.com/beeper/cli";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "beeper";
    platforms = builtins.attrNames sources.systems;
  };
}
