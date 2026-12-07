{
  swiftPackages,
  swiftpm,
  swiftpm2nix,
  fetchFromGitHub,
  lib,
  rcodesign,
  apple-sdk_26,
}:

let
  # Dependency locks from `swiftpm2nix` in the upstream checkout at `rev`.
  generated = swiftpm2nix.helpers ./nix;
  rev = "b48e55336b64eacac7d9170cf6820e2c2040a783";
in
swiftPackages.stdenv.mkDerivation (finalAttrs: {
  pname = "aerospace";
  version = "0-unstable-2026-12-05";

  # Upstream main, ahead of the last release (0.21.3-Beta) and of nixpkgs.
  src = fetchFromGitHub {
    owner = "nikitabobko";
    repo = "AeroSpace";
    inherit rev;
    hash = "sha256-+4NhcRuDmi/xmr5ADT2mjjR4gTR9E9BVGkADmLq2APM=";
  };

  nativeBuildInputs = [
    swiftPackages.swift
    swiftpm
    rcodesign
  ];

  configurePhase = generated.configure;

  # Same deployment target as upstream versions.sh; Package.swift reads it.
  env.SWIFTPM_MACOS_MIN_DEPLOYMENT_TARGET = "13";

  # Mirrors upstream script/build-release-{cli,app}.sh: both binaries carry
  # version and commit in the __aero_build section, which `--version` prints
  # and the CLI compares against the server. No own buildPhase: macros need
  # the hook's --disable-sandbox.
  preBuild = ''
    # In the macOS 27 SDK, SwiftUI's @State is a macro whose plugin ships only with Xcode.
    export DEVELOPER_DIR=${apple-sdk_26} SDKROOT=${apple-sdk_26.sdkroot}
    printf '%s\n%s\n%s\n' ${finalAttrs.version} ${rev} ${builtins.substring 0 7 rev} > build-info.txt
    appendToVar swiftpmFlags -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __aero_build -Xlinker $PWD/build-info.txt
  '';

  # Upstream assembles the bundle with xcodebuild from xcode/project.yml,
  # which nix lacks. This writes the Info.plist keys that project sets, and
  # leaves out the asset catalog because it needs Xcode's actool.
  installPhase = ''
    runHook preInstall
    app=$out/Applications/AeroSpace.app/Contents
    install -Dm755 "$(swiftpmBinPath)/AeroSpaceApp" $app/MacOS/AeroSpace
    install -Dm644 docs/config-examples/default-config.toml $app/Resources/default-config.toml
    cat > $app/Info.plist <<EOF
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
      <key>CFBundleExecutable</key><string>AeroSpace</string>
      <key>CFBundleIdentifier</key><string>bobko.aerospace</string>
      <key>CFBundleName</key><string>AeroSpace</string>
      <key>CFBundlePackageType</key><string>APPL</string>
      <key>CFBundleShortVersionString</key><string>${finalAttrs.version}</string>
      <key>CFBundleVersion</key><string>1</string>
      <key>LSMinimumSystemVersion</key><string>13.0</string>
      <key>LSUIElement</key><true/>
    </dict>
    </plist>
    EOF
    install -Dm755 "$(swiftpmBinPath)/aerospace" $out/bin/aerospace
    runHook postInstall
  '';

  # Ad-hoc bundle signature, as in despacer.nix. It must run after fixup,
  # whose strip and per-file re-sign would break it.
  postFixup = ''
    rcodesign sign --binary-identifier AeroSpace=bobko.aerospace \
      $out/Applications/AeroSpace.app
  '';

  meta = {
    description = "i3-like tiling window manager for macOS";
    homepage = "https://github.com/nikitabobko/AeroSpace";
    license = lib.licenses.mit;
    mainProgram = "aerospace";
    platforms = [ "aarch64-darwin" ];
  };
})
