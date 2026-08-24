# 扩展 linuxKernel.packagesFor，把 qnap8528 注入每个内核包集合，
# 使 config.boot.kernelPackages.qnap8528 始终对应当前运行内核。
# （nixos-26.05 起顶层 linuxPackages 由 linuxKernel.packagesFor 构建，
# 旧的 linuxPackagesFor 是它的别名，包装旧接口已无效）
final: prev: {
  linuxKernel = prev.linuxKernel // {
    packagesFor = kernel: (prev.linuxKernel.packagesFor kernel).extend (kfinal: _: {
      qnap8528 = kfinal.callPackage ./qnap8528.nix { };
    });
  };
}
