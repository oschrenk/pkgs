{ lib, mongodb-7_0 }:

mongodb-7_0.overrideAttrs (old: {
  postInstall = old.postInstall + ''
    doc=$out/share/doc/mongodb
    install -Dm644 LICENSE-Community.txt $doc/LICENSE-Community.txt
    install -Dm644 -t $doc/patches ${lib.concatMapStringsSep " " (p: "${p}") old.patches}
    cat > $doc/SOURCE <<EOF
    Source: ${old.src.gitRepoUrl} at tag ${old.src.tag}, with the patches in ./patches applied.
    Build recipe: https://github.com/oschrenk/pkgs (pkgs/mongodb-7_0.nix and nixpkgs at the revision in flake.lock).
    EOF
  '';
  meta = old.meta // {
    platforms = [ "aarch64-linux" ];
  };
})
