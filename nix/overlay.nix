final: prev: {
  linuxPackagesFor = kernel: (prev.linuxPackagesFor kernel).extend (kfinal: _: {
    qnap8528 = kfinal.callPackage ./qnap8528.nix { };
  });
}
