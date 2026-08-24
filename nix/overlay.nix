final: prev:
let
  extendKernelPackages = kfinal: _: {
    qnap8528 = kfinal.callPackage ./qnap8528.nix { };
  };
in
if prev ? linuxKernel then
  # nixpkgs ≥ 25.05：顶层 linuxPackages 改由 linuxKernel.packagesFor 构建，
  # 包装它即可覆盖全部内核包集合；此时不要同时包装 linuxPackagesFor
  # （后者是前者的别名，双包装会互相引用导致无限递归）。
  # 注意：不要对 prev.linuxKernel 使用 `?` 运算符检查属性
  # （spliced 集合上的 `?` 会触发无限递归），用顶层 `prev ? linuxKernel` 判断。
  {
    linuxKernel = prev.linuxKernel // {
      packagesFor = kernel: (prev.linuxKernel.packagesFor kernel).extend extendKernelPackages;
    };
  }
else
  # nixpkgs ≤ 24.11：旧构建路径
  {
    linuxPackagesFor = kernel: (prev.linuxPackagesFor kernel).extend extendKernelPackages;
  }
