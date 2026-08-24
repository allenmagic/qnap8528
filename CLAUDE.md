# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

这是一个树外（out-of-tree）Linux 内核模块（通过 DKMS 安装），用于将 QNAP NAS 设备上的 ITE8528 嵌入式控制器（EC）功能通过标准内核子系统（hwmon、LED class、input、sysfs）暴露给用户空间。模块通过 x86 I/O 端口直接与 EC 通信，不依赖任何其他内核子系统或总线。本项目与 QNAP Systems Inc. 无任何关联。

面向用户的完整文档（安装方法、sysfs 用法、支持型号表、模块参数）见 `README.md` —— 此处不重复其内容。

## 构建、安装与测试

```sh
make -C src              # 在 src/ 下编译 qnap8528.ko（需要内核头文件，KERNEL_DIR 默认为 /lib/modules/$(uname -r)/build）
make install             # DKMS 编译+安装，版本号取自 dkms.conf 中的 PACKAGE_VERSION
make uninstall           # DKMS 卸载
dkms status              # 查看 DKMS 安装状态
```

没有单元测试、CI 或 lint。模块只能在装有 ITE8528 EC 的真实 QNAP 硬件上验证（或通过跳过检查的方式加载）：

```sh
insmod src/qnap8528.ko skip_hw_check=true        # ENE EC 机型需要（TS-464、TS-253D 等），见 README
cat /sys/devices/platform/qnap8528/ec/fw_version # 冒烟测试
ls /sys/class/leds/qnap8528::* /sys/class/hwmon/ # 验证设备已注册
dmesg | tail                                     # probe 匹配到配置时会打印 "Device model is <型号名>"
```

编译需要与运行内核匹配的内核头文件；没有匹配内核源码的容器内无法真正编译/测试该模块。

调试输出：取消注释 `src/Makefile` 中的 `#CFLAGS_qnap8528.o := -DDEBUG` 即可编译进 `pr_debug`/`DRIVER_DATA_DEBUG`。

NixOS 打包（flake）：

```sh
nix build                 # 在仓库内构建模块（针对 nixos-26.05 稳定分支的默认内核，仅作验证；flake 构建只包含已 git add 的文件）
nix flake check           # 以 flake check 方式运行同一构建
```

正式安装不通过这里的 `nix build`，而是把本仓库作为 flake 输入，导入 `nixosModules.default` 并启用 `hardware.qnap8528.enable = true`（详见 README 的 NixOS 章节）。

## 本机设备：TS-564

- 配置已内置（MB 码 `SAQ10`，BP 码 `SBP90`，`src/qnap8528.h` 中 "TS-564" 条目，v1.10 起支持），**无需** `skip_hw_check` 等额外加载参数。
- 该配置特性：状态 LED、USB LED、面板亮度（`panel_brightness`）、单个风扇（`fan1`）；无 `ident`/`jbod`/`10GbE` LED，`power_recovery`/`eup_mode` sysfs 属性在运行时会自动隐藏。
- 磁盘 LED 注意（README *2）：`hdd4`/`hdd5` 有完整绿/红 LED；`hdd1`–`hdd3` 只有红色（error/locate）LED，对这些槽位写入亮度 `1` 点亮的也是红灯。
- 安装/加载：标准流程 `make install`（DKMS）→ `modprobe qnap8528`；冒烟测试见上文。TS-564 无 bp 表以外的特殊处理，`vpd_bp_table` 特性已启用。

### DKMS 内核自动更新处理

`dkms.conf` 已设 `AUTOINSTALL=yes`：系统（apt）安装新内核时，DKMS 会在内核包安装后阶段自动为新内核编译并安装模块。

- **每次内核更新后验证**：`dkms status` 应显示 `qnap8528/<版本>, <新内核>, x86_64: installed`。
- **编译失败的表现**：新内核下模块无法加载，但系统仍能正常启动（模块仅是硬件监控，缺失时 LED/风扇退回 EC 默认行为）；旧内核及其模块不受影响，可从 GRUB 选旧内核启动继续使用。
- **排查**：编译日志位于 `/var/lib/dkms/qnap8528/<版本>/build/make.log`；可手动触发 `dkms autoinstall`，或对单个内核执行 `dkms install -m qnap8528 -v <版本> -k <kernver>`。
- **修复源码后的重新安装**：若保持版本号不变，DKMS 会因"已安装"而拒绝覆盖 —— 需先 `dkms remove -m qnap8528 -v <版本> --all` 再 `make install`；推荐直接按上文"版本号"一节同步升级版本号后 `make install`，旧版本保留可回退。
- 无法及时修复时，可先用 `dkms uninstall -m qnap8528 -v <版本> -k <kernver>` 清理失败内核下的残留，并用旧内核继续运行。

## 架构

只有两个源文件，但体量极不对称：

- `src/qnap8528.c`（约 1300 行）—— 全部驱动逻辑。一个 platform driver，在 `qnap8528_init` 中注册一个合成的 platform device，随后 probe 流程为：可选 EC 芯片 ID 检查（通过端口 0x2e/0x2f）→ 匹配设备配置 → 注册 input 设备（轮询式按键）、LED class 设备和 hwmon 设备。
- `src/qnap8528.h`（约 4100 行）—— 分三段：
  1. 寄存器/端口 `#define`、结构体定义，以及 .c 文件中每个 static 函数的原型（.c 包含此头文件）。
  2. 巨大的 static `qnap8528_configs[]` 逐型号配置表（约第 268 行到文件末尾）—— 每个受支持型号一条配置，包含 VPD MB/BP 匹配码、功能位标志、风扇索引和磁盘槽位 LED 配置。

### EC 通信

所有 EC 访问都汇入 `qnap8528_ec_read()` / `qnap8528_ec_write()`（命令端口 0x6c、数据端口 0x68，0x88 前缀扩展命令协议），由一个全局 mutex 串行化，且每次事务后延时 50µs。EC 可能很慢：每次 IBF/OBF 等待最多轮询 5000 × 1ms。因此 sysfs 访问可能阻塞，用户空间脚本（如 `examples/`）必须控制 EC 通信频率。

### 型号匹配与配置表排序

`qnap8528_find_config()` 读取 VPD 条目 `QNAP8528_VPD_MB_MODEL` 和 `QNAP8528_VPD_BP_MODEL`，去掉其中的短横线，然后按顺序用 `strstr` 前缀匹配扫描 `qnap8528_configs[]`，返回第一个 MB 码匹配且（若该条目 `bp_model` 非空）BP 码也匹配的条目。

**排序约束**（`src/Makefile` 中打印的警告，README Q&A 中也有提及）：只有 MB 码（`bp_model` 为空）的配置条目会匹配任何背板，因此必须放在数组**末尾**，位于所有共享该 MB 码的型号之后 —— 否则会遮蔽更具体的条目。新增配置条目时，先检查哪些已有条目共享该 MB 码。

### sysfs 布局

- `/sys/devices/platform/qnap8528/ec/{fw_version,cpld_version,power_recovery,eup_mode}` —— `eup_mode`/`power_recovery` 属性在运行时由 `qnap8528_ec_attr_check_visible` 根据匹配配置的功能位决定是否隐藏。
- `/sys/devices/platform/qnap8528/vpd/*` —— VPD 条目。每条是一个打包的 u32：bit [31:26] = VPD 表（0=主板，1=背板），[25:24] = 类型（0=字符串，1=数字，2=日期），[23:16] = 长度，[15:0] = 偏移量。新增 VPD 属性时，用打包后的条目值定义 `QNAP8528_DEVICE_ATTR` 并加入 `qnap8528_vpd_attrs`。
- LED 位于 `/sys/class/leds/qnap8528::*`；每个物理 LED 一个 LED class 设备，亮度值编码颜色（0=灭，1=第一种颜色，2=第二种颜色）。硬件闪烁回调仅在请求的延时在 EC 固定硬件闪烁速率的 ±25% 以内时才注册。
- hwmon 暴露风扇/PWM/温度；温度传感器在 probe 时通过读取所有可能的通道并保留有效值（0 < v < 128）来枚举；风扇索引来自型号配置；PWM 通道与 EC 的 4 个风扇组中每组的第一个风扇一一对应（见 `qnap8528_hwmon_is_visible`）。

### 版本号

升级版本需要同步三处：`src/qnap8528.c` 的版本历史注释头、同文件中的 `MODULE_VERSION()`、以及 `dkms.conf` 中的 `PACKAGE_VERSION`。

### NixOS 打包（flake）

- `flake.nix` — 输出 `overlays.default`、`nixosModules.default`、`packages`/`checks`（x86_64-linux）。`inputs.nixpkgs`（nixos-26.05 稳定分支）只用于仓库内 `nix build`；作为 flake 输入被使用时，模块针对宿主系统自己的 nixpkgs/内核编译。
- `nix/overlay.nix` — 扩展 `linuxKernel.packagesFor`，把 `qnap8528` 注入每个内核包集合，使 `config.boot.kernelPackages.qnap8528` 始终对应当前运行内核（nixos-26.05 起顶层 linuxPackages 由 linuxKernel.packagesFor 构建，旧的 linuxPackagesFor 包装已失效）。
- `nix/qnap8528.nix` — 包定义：`src = ../.`（仓库根），版本号运行时从 `dkms.conf` 解析（不新增同步点）；`buildPhase` 为 `make -C src KERNEL_DIR=...`；安装到 `$out/lib/modules/<modDirVersion>/extra/`，depmod 由 NixOS 的 `makeModulesClosure` 处理。
- `nix/module.nix` — NixOS 模块 `hardware.qnap8528`：`enable` + `skipHwCheck`/`blinkSwOnly`/`preserveLeds` 选项（合成为 `boot.extraModprobeConfig`），并自动引入 overlay、设置 `boot.extraModulePackages` 与 `boot.kernelModules`。
- NixOS 下不使用 DKMS（等效 AUTOINSTALL 行为：内核更新时自动针对新内核重编译 `extraModulePackages`）；上面的"DKMS 内核自动更新处理"一节仅适用于 Debian 系。
- flake 构建只看到已提交到 git 的文件 —— 新增/修改 nix 文件后必须先 `git add`，否则构建报错或使用旧内容。

### dev_scripts/

`generate_config.py` 解析 QNAP 官方的型号 `.ini` 配置文件（期望位于脚本旁的 `moreconfigs/` 目录，文件名为 `<型号>_<mb码>_<bp码>`，未提交到仓库），生成 C 配置结构体条目，用于粘贴进 `qnap8528_configs[]`。**已知 bug**（见 `dev_scripts/WANRING`）：去重逻辑可能即使 MB/BP 码不同也静默跳过某些型号，因此生成的输出必须先与源配置文件核对后才能加入。

### examples/

面向用户的 bash 脚本（基于 sysfs 统计或 blktrace 的磁盘活动 LED 监控脚本、状态 LED 辅助脚本）和 `fancontrol.conf`（TS-564 风扇自动控温示例配置，README 的"使用 fancontrol 自动控温"一节引用它），有自己的 README。不属于模块构建的一部分。
