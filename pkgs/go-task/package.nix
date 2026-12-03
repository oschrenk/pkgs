{
  lib,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
}:

let
  sources = lib.importJSON ./sources.json;
in
stdenvNoCC.mkDerivation {
  pname = "go-task";
  inherit (sources) version;

  src = fetchurl sources.systems.${stdenvNoCC.hostPlatform.system};

  sourceRoot = ".";

  nativeBuildInputs = [ installShellFiles ];

  installPhase = ''
    runHook preInstall
    install -Dm755 task $out/bin/task
    ln -s task $out/bin/go-task
    installShellCompletion \
      --bash completion/bash/task.bash \
      --fish completion/fish/task.fish \
      --zsh completion/zsh/_task
    touch $out/uncached-test
    runHook postInstall
  '';

  meta = {
    description = "Task runner / simpler Make alternative written in Go";
    homepage = "https://taskfile.dev";
    license = lib.licenses.mit;
    mainProgram = "task";
    platforms = builtins.attrNames sources.systems;
  };
}
