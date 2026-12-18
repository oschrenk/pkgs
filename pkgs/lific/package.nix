{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

let
  sources = lib.importJSON ./sources.json;
in
# stdenv, not stdenvNoCC: the Linux asset links glibc dynamically, and
# autoPatchelfHook needs the C stdenv's bintools.
stdenv.mkDerivation {
  pname = "lific";
  inherit (sources) version;

  src = fetchurl sources.systems.${stdenv.hostPlatform.system};

  dontUnpack = true;

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/lific
    runHook postInstall
  '';

  meta = {
    description = "Local-first issue tracker with a built-in MCP server";
    homepage = "https://lific.dev";
    license = lib.licenses.asl20;
    mainProgram = "lific";
    platforms = builtins.attrNames sources.systems;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
