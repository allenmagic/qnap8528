{
  lib,
  stdenv,
  kernel,
}:

let
  # Single source of truth for the version: dkms.conf (same as the root Makefile).
  dkmsConf = builtins.readFile ../dkms.conf;
  versionLine = lib.findFirst
    (line: lib.hasPrefix "PACKAGE_VERSION=" line)
    (throw "PACKAGE_VERSION not found in dkms.conf")
    (lib.splitString "\n" dkmsConf);
in
stdenv.mkDerivation {
  pname = "qnap8528";
  version = lib.removePrefix "PACKAGE_VERSION=" versionLine;

  src = ../.;

  # Out-of-tree kernel modules are not PIC and must not get format hardening.
  hardeningDisable = [
    "pic"
    "format"
  ];

  nativeBuildInputs = kernel.moduleBuildDependencies;

  buildPhase = ''
    runHook preBuild
    make -C src KERNEL_DIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm644 src/qnap8528.ko "$out/lib/modules/${kernel.modDirVersion}/extra/qnap8528.ko"
    runHook postInstall
  '';

  meta = with lib; {
    description = "Linux kernel driver for the QNAP ITE8528 embedded controller (fans, temperatures, LEDs, buttons, VPD)";
    homepage = "https://github.com/allenmagic/qnap8528";
    license = licenses.gpl2Plus;
    platforms = platforms.x86;
  };
}
