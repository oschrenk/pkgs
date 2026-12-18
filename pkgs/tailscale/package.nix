{
  lib,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
  makeWrapper,
  getent,
  iproute2,
  iptables,
  shadow,
  procps,
}:

let
  sources = lib.importJSON ./sources.json;
in
# Upstream's static build. The PATH wrap and the unit edits mirror the Linux
# postInstall of the nixpkgs tailscale, so services.tailscale runs it unchanged.
stdenvNoCC.mkDerivation {
  pname = "tailscale";
  inherit (sources) version;

  src = fetchurl sources.systems.${stdenvNoCC.hostPlatform.system};

  nativeBuildInputs = [
    installShellFiles
    makeWrapper
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 -t $out/bin tailscale tailscaled
    wrapProgram $out/bin/tailscaled \
      --prefix PATH : ${
        lib.makeBinPath [
          getent
          iproute2
          iptables
          shadow
        ]
      } \
      --suffix PATH : ${lib.makeBinPath [ procps ]}

    sed -i -e "s#/usr/sbin#$out/bin#" -e "/^EnvironmentFile/d" systemd/tailscaled.service
    substituteInPlace systemd/tailscale-wait-online.service --replace-fail "/usr/bin" "$out/bin"
    install -Dm444 -t $out/lib/systemd/system \
      systemd/{tailscaled.service,tailscale-online.target,tailscale-wait-online.service}

    installShellCompletion --cmd tailscale \
      --bash <($out/bin/tailscale completion bash) \
      --fish <($out/bin/tailscale completion fish) \
      --zsh <($out/bin/tailscale completion zsh)

    runHook postInstall
  '';

  meta = {
    description = "Node agent for Tailscale, a mesh VPN built on WireGuard";
    homepage = "https://tailscale.com";
    license = lib.licenses.bsd3;
    mainProgram = "tailscale";
    platforms = builtins.attrNames sources.systems;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
