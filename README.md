- [概述](#概述)
  - [支持的功能](#支持的功能)
- [安装说明](#安装说明)
  - [使用 DKMS 安装](#使用-dkms-安装)
  - [在 TrueNAS Scale 上安装](#在-truenas-scale-上安装)
    - [使用 Kylian 的 Docker 容器编译](#使用-kylians-docker-容器编译)
    - [安装步骤](#安装步骤)
    - [卸载步骤](#卸载步骤)
  - [在 fnOS（飞牛 OS）上安装](#在-fnos飞牛-os上安装)
  - [在 NixOS 上安装](#在-nixos-上安装)
  - [使用 Modprobe 开机自动加载模块](#使用-modprobe-开机自动加载模块)
  - [使用 Systemd 开机自动加载模块](#使用-systemd-开机自动加载模块)
  - [卸载模块](#卸载模块)
- [如何使用本模块](#如何使用本模块)
  - [模块参数](#模块参数)
  - [VPD（重要产品数据）条目](#vpd重要产品数据条目)
  - [EC 固件版本与 CPLD 版本](#ec-固件版本与-cpld-版本)
  - [EuP 与电源恢复模式](#eup-与电源恢复模式)
  - [按键与开关](#按键与开关)
  - [风扇报告/控制与温度传感器](#风扇报告控制与温度传感器)
    - [使用 fancontrol 自动控温](#使用-fancontrol-自动控温)
  - [系统 LED 控制](#系统-led-控制)
  - [磁盘槽位 LED 控制](#磁盘槽位-led-控制)
  - [未来可能的功能](#未来可能的功能)
- [支持的型号](#支持的型号)
- [问答](#问答)


## 概述

qnap8528 项目是一个内核模块，通过通用内核 API 和子系统暴露 QNAP NAS 设备上 ITE8528 嵌入式控制器（EC）的功能。目标是让尽可能多的使用 IT8528 EC 的 QNAP 设备得到支持。本项目与 *QNAP Systems Inc.* 无任何关联。

### 支持的功能

✅ 读取 EC 固件版本和 CPLD 版本\
✅ 修改交流电源恢复模式\
✅ 修改 EuP 模式\
✅ 通过 hwmon 报告和控制风扇（见注释）\
✅ 通过 hwmon 报告温度（见注释）\
✅ Copy/Reset/Chassis 按键输入\
✅ 系统 LED 控制（例如 *status*、*usb*、*ident*、*jbod*）\
✅ 磁盘槽位 LED 控制（见注释）\
✅ 读取 VPD 条目（例如设备序列号）

听起来很棒吧？下面是本模块的安装和使用说明！如果你安装了本模块，请帮忙运行一些测试来验证所有功能是否正常，并通过创建 issue 或发送邮件到 `qnap8528 [AT] giddi.net` 反馈结果。

**注意**：本模块不支持 QM2/扩展卡，请查看 [qnap-qm2](https://github.com/0xGiddi/qnap-qm2) 模块。

## 安装说明
安装前，请先查看*支持的型号*表格，确认你的设备受本模块支持；如果你的设备尚未支持，请查看问答部分获取更多信息。以下说明已在 *Debian 12 x64* 上测试。

**免责声明：** 本内核模块按原样提供，不对其功能或特定用途的适用性作任何保证。开发者对因使用本模块而造成的任何损坏、数据丢失或系统不稳定不承担任何责任，使用风险自负。
### 使用 DKMS 安装

> **_⚠️ TR-464/TR-464xx/TS-253D/Qu-X05 用户：_** 这些设备似乎使用 ENE EC，返回的芯片 ID 不正确，需要将 `skip_hw_check` 设为 true（`insmod qnap8528.ko skip_hw_check=true`），另外还要在 systemd 服务单元文件的 `ExecStart` 末尾加上该参数。

1. 从 [releases 页面](https://github.com/allenmagic/qnap8528/releases/latest)下载最新版本，或本地克隆仓库：`git clone https://github.com/allenmagic/qnap8528.git`
2. 解压压缩包：`unzip <文件>`、`tar xzf <文件>`
3. 进入项目目录 `qnap8528`
4. 使用 `make install` 编译并安装模块
5. 使用 `dkms status` 确认模块已安装

### 在 TrueNAS Scale 上安装

> **❗重要**：TrueNAS 系统更新会覆盖安装本模块时所做的任何修改，需要重新执行安装过程。

#### 使用 Kylian 的 Docker 容器编译

访问 https://github.com/kylian-002/Truenas-qnap8528-module 并按说明构建模块。
这种方式的好处是不需要本地 shell，也不需要启用 TrueNAS 的"Developer-Mode"。
> 注意：本节链接的仓库和代码不受本作者控制，请自行验证。

#### 安装步骤
> **❗重要**：TrueNAS Scale 是一个高度受限的操作系统，不支持修改宿主操作系统环境。要添加此模块，必须启用 **Developer Mode**，它允许安装构建工具并修改根文件系统以包含内核模块。但是，启用 Developer Mode 会使 iXsystems 在其支持平台上提供的官方支持失效。更多信息请参考 [TrueNAS 文档](https://www.truenas.com/docs/scale/scaletutorials/systemsettings/advanced/developermode/)。

1. 通过 Web 控制台、SSH 或本地 Linux shell 连接 TrueNAS。
2. 使用 `sudo install-dev-tools` 解除根文件系统的读保护并安装所需工具。
3. 从 [release 页面](https://github.com/allenmagic/qnap8528/releases/latest)下载最新源码包并使用 `tar xzf <文件名>` 解压。
4. 进入项目的 `src` 目录：`cd qnap8528-<版本>/src`。
5. 运行 `make`，**不要加 `sudo`**（以 `truenas_admin` 或本地控制台的 `root` 身份）。
6. 使用 `echo $?` 检查模块编译成功（应为 `0`），并确认生成了 `qnap8528.ko`。
7. 将内核模块复制到 Linux 模块目录：`sudo cp qnap8528.ko /lib/modules/$(uname -r)/extra`
8. 运行 `sudo depmod -a` 更新模块数据库。
9. 模块已安装并可加载，可参考[使用 Systemd 开机自动加载模块](#使用-systemd-开机自动加载模块)设置开机自启，或手动执行 `modprobe qnap8528`。

#### 卸载步骤
1. 使用 `modprobe -r qnap8528` 卸载模块，或停止上一步骤 9 中创建的服务。
2. 删除模块文件：`rm /lib/modules/$(uname -r)/extra/qnap8528.ko`
3. 更新模块数据库：`depmod -a`

### 在 fnOS（飞牛 OS）上安装
**fnOS** 是中国开发的一款面向小型和嵌入式系统的轻量级操作系统。
由于无法直接在宿主机上安装工具链，可以使用 Docker 环境编译模块。
具体设置方法（中文）见 [gzxiexl](https://github.com/gzxiexl/qnap8528/) 的仓库。
> 注意：fnOS 以及本节链接的仓库和代码不受本作者控制，请自行验证。

### 在 NixOS 上安装

本仓库是一个 Nix flake，提供内核模块包和 NixOS 模块。不涉及 DKMS：NixOS 在每次内核更新时都会针对你的系统内核从源码重新编译模块。

1. 将 flake 添加为输入并启用模块：

```nix
# flake.nix
{
  inputs.qnap8528.url = "github:allenmagic/qnap8528";

  outputs = { nixpkgs, qnap8528, ... }: {
    nixosConfigurations.your-host = nixpkgs.lib.nixosSystem {
      modules = [
        qnap8528.nixosModules.default
        {
          hardware.qnap8528.enable = true;
        }
      ];
    };
  };
}
```

2. 重新构建并重启：`sudo nixos-rebuild switch --flake .#your-host`
3. 验证：`lsmod | grep qnap8528`，并查看 `/sys/devices/platform/qnap8528/vpd`

可选选项（映射为模块加载参数）：

 - `hardware.qnap8528.skipHwCheck = true` - 适用于 ENE EC 报告错误芯片 ID 的机型（如 TS-464、TS-253D）
 - `hardware.qnap8528.blinkSwOnly = true` - 仅使用软件方式闪烁 LED
 - `hardware.qnap8528.preserveLeds` - 模块卸载时保留 LED 状态（默认 `true`）

注意事项：

 - flake 构建只能看到已提交到 git 的文件；`nixos-rebuild` 之前请先对新增文件执行 `git add`。
 - 在仓库内执行 `nix build` 是针对 nixos-26.05 稳定分支的默认内核构建模块（CI 式检查）；上面的 NixOS 模块才是正式的安装方式。本仓库的 nixpkgs 输入只影响仓库内验证构建，不影响你的系统（系统使用你自己配置中的 nixpkgs）。
 - 如果新版 NixOS 内核编译模块失败，可暂时固定旧内核，例如 `boot.kernelPackages = pkgs.linuxPackages_6_12;`，待修复后再升级。

### 使用 Modprobe 开机自动加载模块
1. 创建自动加载文件：`echo qnap8528 | sudo tee /etc/modules-load.d/qnap8528.conf`
2. 如需加载选项，在 `/etc/modprobe.d/qnap8528.conf` 中添加选项文件（例如：`options qnap8528 skip_hw_check=true
`）

### 使用 Systemd 开机自动加载模块
1. 创建新的 unit 文件：`touch /etc/systemd/system/qnap8528-load-module.service`
2. 用你喜欢的编辑器打开并添加以下内容：
```ini
[Unit]
Description=Load qnap8528 EC kernel module

[Service]
Type=oneshot
RemainAfterExit=yes
# 如需要（例如 TS-464），在下面这行末尾添加 skip_hw_check=true
ExecStart=/sbin/modprobe qnap8528
ExecStop=/sbin/modprobe -r qnap8528

[Install]
WantedBy=multi-user.target
```
3. 启用服务：`systemctl enable --now qnap8528-load-module.service`
4. 检查模块是否已加载：`lsmod | grep qnap8528`

如果模块未加载，尝试 `systemctl daemon-reload` 和 `systemctl start qnap8528-load-module.service`

### 卸载模块
1. 停止并禁用服务：`systemctl disable --now qnap8528-load-module.service`
2. 删除服务单元文件：`/etc/systemd/system/qnap8528-load-module.service`
3. 使用 `make uninstall` 卸载内核模块
4. 使用 `dkms status` 确认模块已不再安装

## 如何使用本模块

### 模块参数
模块目前有 3 个可在加载时设置的配置参数：

`skip_hw_check`:\
默认 `false`，设为 true 可跳过模块对有效 *IT8528* 的检查。该检查是为了防止模块在错误的机器上加载时过多地访问未知设备的 I/O 端口。正常情况下不应设置此参数，主要用于调试。

`blink_sw_only`:\
默认 `false`，设为 true 可阻止在设备上注册硬件闪烁回调，所有闪烁都由软件完成。大多数情况下不需要，是测试 LED 子系统时的遗留产物，但由于 LED 闪烁逻辑混乱且可能存在一些边缘情况，此参数用于阻止 EC 闪烁 LED。`ident` LED 是例外，因为它的行为就是只闪烁。

`preserve_leds`:\
默认 `true`，可防止模块卸载时 LED 子系统关闭 LED。保持启用很有用，这样即使模块未加载（例如关机时），LED 也能传达信息（例如你可能希望状态 LED 保持特定颜色直到设备完全断电）。

伪 LED `panel_brightness`（控制所有 LED 的亮度）不受此参数影响，卸载模块时始终保留其值。

### VPD（重要产品数据）条目
VPD 条目提供设备信息，已知的 VPD 条目可在 `/sys/devices/platform/qnap8528/vpd` 下读取，支持以下 VPD 条目：

 - `backplane_date`
 - `backplane_manufacturer`
 - `backplane_model` - 用于定位设备配置
 - `backplane_name`
 - `backplane_serial`
 - `backplane_vendor`
 - `enclosure_nickname`
 - `enclosure_serial` - 即外壳贴纸上的序列号
 - `mainboard_date`
 - `mainboard_manufacturer`
 - `mainboard_model` - 用于定位设备配置
 - `mainboard_name`
 - `mainboard_serial`
 - `mainboard_vendor`

### EC 固件版本与 CPLD 版本
位于 `/sys/devices/platform/qnap8528/ec` 下：
 - `fw_version` - 返回 EC 固件版本
 - `cpld_version` - 返回 CPLD 固件版本

### EuP 与电源恢复模式
*并非所有设备都可用 - 取决于配置*
位于 `/sys/devices/platform/qnap8528/ec` 下，用于控制网络唤醒（Wake-on-LAN）和电源恢复等功能。当 EuP 模式设为 ON 时，Wake-on-LAN 和自动电源恢复不可用。

- `eup_mode` - 读取时返回当前 EuP 模式，写入时设置。
- `power_recovery` - 读取时返回电源恢复模式，写入时设置。

EuP 模式的有效值：
|值| 模式
|-|-|
|0| EuP 模式关闭（WOL/电源恢复可用）
|1| EuP 模式开启（WOL/电源恢复不可用）

电源恢复选项的有效值：
|值| 模式
|-|-|
|0| 保持设备断电
|1| 恢复设备供电
|2| 恢复断电前状态

### 按键与开关
按键和开关以 input 设备表示。它们以 `EV_KEY` 事件上报，可以用标准软件和库（如 `evtest`）读取。input 设备始终注册，物理按键取决于 QNAP 设备型号。

 支持以下按键：
 |名称|事件码| 描述|
 |-|-|-
 |Chassis Open（机箱打开）|`BTN_0`| 机箱打开开关
 |Reset（复位）|`BTN_1`| 复位按钮
 |USB Copy（USB 一键复制）|`BTN_2`| 前面板 USB 复制按钮

### 风扇报告/控制与温度传感器
风扇和温度传感器通过 hwmon 子系统暴露。

温度传感器在模块加载时枚举，不属于设备配置的一部分；有效的温度传感器是数值介于（不含）`0` 和 `128` 之间的传感器（所以加载模块时不要把 NAS 放在冰箱里）。根据研究，温度传感器与其编号的映射如下（传感器的确切位置取决于型号，没有对应表）：

|温度传感器索引|QNAP "区域"
|-|-
|`temp0`、`temp1`| CPU 传感器（注 1）|
|`temp5` - `temp7`| 系统传感器
|`temp10`、`temp11`| 冗余电源传感器
|`temp15` - `temp8`| 环境传感器

注 1：不确定在没有"正规"处理器（Intel 或 AMD 处理器）的设备上这是否是实际 CPU 温度，因为作者没有这类设备；在有"正规"处理器的机型上，CPU 温度单位设为 `DTS` 而非 `EC`，传感器报告的数值来源不明。

风扇输入按设备配置注册，转速以 RPM 报告（位于 `/sys/class/hwmon/hwmonX/fanY_input`），风扇控制通过 PWM 通道进行（位于 `/sys/class/hwmon/hwmonX/pwmX`）。

一个不重要的补充说明：EC 按组控制风扇（修改单个 PWM 通道会影响同组的多个风扇），共有 4 个 PWM 通道。对于每组，如果组内存在风扇，PWM 组的索引与该组中第一个存在的风扇相同，例如 7 号风扇（属于控制 6、7 号风扇的第二组）在 6 号风扇不存在时会创建 `pwm7` 通道：

|PWM 组 | 控制的风扇
|-|-
|第 1 组|风扇 0-5
|第 2 组|风扇 6、7
|第 3 组|风扇 20-25
|第 4 组|风扇 30-35

**为什么不在运行时枚举风扇：**\
作者尝试过在运行时枚举风扇：组合检查风扇状态 EC 寄存器中的风扇状态、检查 PWM 值在 `0` 到 `255` 之间、检查报告的 RPM 不是垃圾值（例如作者设备上的 `65535`）。但 RPM 检查不够充分，垃圾值不总是 MAX_SHORT 之类易于检测的值。这种枚举方式还会延长模块加载时间。如果需要此功能，实现起来并不难，请创建 issue 提出请求。

#### 使用 fancontrol 自动控温

本模块只暴露风扇报告（`fanY_input`）和 PWM 控制（`pwmX`）接口，不内置控温策略，推荐使用 `fancontrol`（lm-sensors）或类似脚本实现自动控温。

TS-564 的对应关系：单风扇 `fan1`（EC 第 1 风扇组）→ `pwm1`。完整的开箱配置见 `examples/fancontrol.conf`，核心内容如下：

```ini
INTERVAL=5
FCTEMPS=/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input
FCFANS=/sys/devices/platform/qnap8528/hwmon/hwmon*/pwm1=/sys/devices/platform/qnap8528/hwmon/hwmon*/fan1_input
MINTEMP=/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input=40
MAXTEMP=/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input=70
MINSTOP=/sys/devices/platform/qnap8528/hwmon/hwmon*/pwm1=30
MINSTART=/sys/devices/platform/qnap8528/hwmon/hwmon*/pwm1=60
```

**NixOS**：使用内置的 `hardware.fancontrol` 模块（生成 `/etc/fancontrol` 并运行 systemd 服务），配置内容可直接内联：

```nix
{
  hardware.qnap8528.enable = true;
  hardware.fancontrol = {
    enable = true;
    config = ''
      INTERVAL=5
      FCTEMPS=/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input
      FCFANS=/sys/devices/platform/qnap8528/hwmon/hwmon*/pwm1=/sys/devices/platform/qnap8528/hwmon/hwmon*/fan1_input
      MINTEMP=/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input=40
      MAXTEMP=/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input=70
      MINSTOP=/sys/devices/platform/qnap8528/hwmon/hwmon*/pwm1=30
      MINSTART=/sys/devices/platform/qnap8528/hwmon/hwmon*/pwm1=60
    '';
  };
}
```

也可以直接引用仓库中的示例文件（单一来源，仓库更新后自动跟随；需要把 `inputs` 传入模块参数）：

```nix
{ inputs, ... }:
{
  hardware.qnap8528.enable = true;
  hardware.fancontrol = {
    enable = true;
    config = builtins.readFile "${inputs.qnap8528}/examples/fancontrol.conf";
  };
}
```

**Debian 等系统**：`apt install lm-sensors fancontrol`，把 `examples/fancontrol.conf` 复制为 `/etc/fancontrol`（或用 `pwmconfig` 自动生成），然后 `systemctl enable --now fancontrol`。

注意事项：

 - **温度源**：有 x86 CPU 的机型（如 TS-564）建议用 `coretemp` 的 DTS 传感器；模块的 EC CPU 温度（hwmon 上的 `temp1`/`temp2`）来源不明（见上方注 1），EC 系统传感器索引 5–7 显示为 `temp6`–`temp8`
 - **hwmon 路径**：`hwmonX` 编号随加载顺序变化，用设备路径 + `hwmon*/` 通配符固定
 - **无 `pwmX_enable`**：本模块不提供自动/手动模式切换属性，fancontrol 假定始终处于手动模式，正常可用
 - **EC 通信频率**：每次轮询产生数次 EC 读写（EC 全局互斥、每次带毫秒级延时），`INTERVAL` 不建议低于 1 秒
 - **MINSTART/MINSTOP 需实测**：不同风扇起转/停转阈值不同，先手动向 `pwm1` 写值并观察 `fan1_input` 响应再定值

### 系统 LED 控制

系统 LED 可以通过标准 Linux LED 子系统控制。对于有多种颜色的 LED（例如 *Status* LED），亮度值决定 LED 的颜色，例如将 *Status* 设为 `0` 关闭，设为 `1` 为绿色，`2` 为红色。

要闪烁 LED，使用标准 Linux 内核 LED 触发器，如 `ledtrig_trimer`、`ledtrig_oneshot` 等。如果选择的闪烁速率（`delay_on`/`delay_off`）与硬件闪烁速率接近（±25% 以内），模块会忽略请求的精确速率并使用硬件闪烁 LED。如果闪烁时序很重要（硬件闪烁最多偏离请求值 ±200ms），加载模块时设置 `blink_sw_only=true` 禁用硬件加速。

如果 LED 有多种颜色，可以在闪烁前或闪烁期间设置正确的亮度值来控制闪烁颜色。要停止闪烁，需要向亮度值写入 `0`。

以下是支持的 LED 列表（不含 `qnap8528::` 前缀）：
|名称|设备名|亮度值|备注
|-|-|-|-
|Status（状态）|`status`|`0`、`1`、`2` 分别为关闭、绿色常亮、红色常亮| 支持闪烁，见下方注释
|USB|`usb`|`0`、`1` 为关闭、亮起（蓝色）| 支持闪烁
|Enclosure Identification（机箱定位）|`ident`|`0`、`1` 为关闭、亮起（红绿交替闪烁）| 启用时覆盖所有磁盘 LED，直到关闭
|JBOD Expansion（JBOD 扩展）|`jbod`|`0`、`1` 为关闭、亮起（橙色？/蓝色）|
|10GbE Expansion（10GbE 扩展）|`10GbE`|`0`、`1` 为关闭、亮起（绿色？）|
|Panel Brightness（面板亮度）|`panel_brightness`|`0`-`100` 为关闭、最大亮度| 影响所有 LED

***Status LED 注释***\
Status LED 是一个特殊情况，它可以红绿交替闪烁。模块会创建一个特殊属性 `blink_bicolor`（前提是未禁用硬件闪烁），向其写入任何值（空字符串除外）都会让 *Status* LED 进入红绿交替闪烁模式。要停止该模式，将 LED 亮度设为其他任何值即可。

**为什么不为每种颜色创建单独的 LED 设备？**\
由于 LED 要么亮要么灭，颜色不能混合，设计决定每个 LED 用单个内核 LED 设备表示。这不仅减少了 `/sys/class/leds` 目录中创建的 LED 条目数量（尤其是每个磁盘有 2 个 LED 时），也更容易跟踪两个关联 LED 的状态。

### 磁盘槽位 LED 控制

磁盘槽位 LED 的控制方式与系统 *Status* LED 类似，亮度值决定颜色（如有多种颜色）。槽位 LED 按 QNAP 设备文档中的名称命名，槽位编号与它们所属的物理磁盘槽位保持一致。唯一的名称变化是：QNAP 用通用的 *Disk X* 命名的磁盘槽位，模块用 `hddX` 表示其类型。下表是槽位名称示例：

|QNAP 名称|模块 LED 名称
|-|-
|Disk X| `hddX`
|SSD X| `ssdX`
|M.2 SSD X| `m2ssdX`
|U.2 SSD X| `u2ssdX`

此外，还有几条关于不同设备型号磁盘槽位 LED 的说明：

**磁盘槽位不一定有 LED**\
某些磁盘槽位的 LED 由其他硬件控制，如果是这样，本模块不会暴露它们（例如 *TES-1885U* 只有 6/18 个磁盘的 LED 由 EC 控制，其余 12 个由其他设备控制）。或者，槽位 LED 可能根本不存在，例如某些内置 M.2 硬盘（如 *TS-855EU* 有 2 个内置 M.2 磁盘）。请查看支持型号表中的 *Disk LEDs* 列，确认有多少磁盘 LED 可用。

**某些设备没有双色 LED**\
某些设备，如 *TS-873AEU*，磁盘（由 EC 控制的）只有红色 LED 而没有绿色 LED。在这种情况下（反之亦然，如果没有红色 LED，只有绿色），写入磁盘槽位 LED 的亮度值会点亮/闪烁实际存在的那个 LED，所以如果没有绿色 LED 而写入值 `1`（而不是 `2`），会点亮红色 LED。

**磁盘槽位活动闪烁**\
某些设备（如 *TS-473A*）在磁盘被访问时闪烁绿色槽位 LED，但由于背板架构的原因，这种"开箱即用"的行为只对部分磁盘有效（作者的 NAS 上 1、2 号盘闪烁，3、4 号盘保持绿色常亮）。不幸的是（作者目前）不知道如何禁用这种不希望出现的闪烁，无论向 EC 中的活动闪烁寄存器写入什么值都会闪烁。不过，完全关闭绿色 LED 可以阻止活动闪烁。


### 未来可能的功能
- 添加 SATA 磁盘电源控制以支持热插拔磁盘

## 支持的型号

下表列出了模块中具有有效配置、开箱即用的所有设备。如果你在表中找不到你的型号，要么是它还没有配置条目，要么是它不使用 IT8528 芯片。更多信息请查看问答部分。

注意，某些型号带有"额外字母"，如果这些字母未体现在配置的 `MODEL_NAME` 或 `DISPLAY_FIXED_MODEL_NAME` 中，则不会列在型号名称列下，驱动可能仍能正常工作，将其识别为不带额外字母的基础型号。

|型号名称|MB 码|BP 码|磁盘 LED|备注
|-|-|-|-|-|
|TVS-874|B6490|Q0AA0|10/10 |
|TVS-674|B6490|Q0BK0|8/8 |
|TVS-H874T|B6491|Q0AA0|10/10 |
|TVS-H674T|B6491|Q0BK0|8/8 |
|TVS-H874X|B6492|Q0AA0|10/10 |
|TVS-H674X|B6492|Q0BK0|8/8 |
|TS-983XU|Q00I1|Q00X0|9/9 |
|TS-2888X|Q00Q0|Q00S0|28/28 | ❗第 3 代码 `Q00R0`，见 *3
|TS-2483XU|Q00V1|Q00W0|24/24 |
|TVS-872XT|Q0120|Q0160|10/10 |
|TVS-672XT|Q0120|Q0170|8/8 |
|TVS-472XT|Q0120|Q0180|6/6 |
|TVS-872X|Q0121|Q0160|10/10 |
|TVS-672X|Q0121|Q0170|8/8 |
|TS-2490FU|Q03X0|Q04K0|24/24 |
|TNS-1083X|Q0410|Q0490|10/12 | ⚠️ 见 *1 ❗第 3 代码 `Q04U0`，见 *3
|TNS-C1083X|Q0411|Q0490|10/12 | ⚠️ 见 *1 ❗第 3 代码 `Q04U0`，见 *3
|TVS-872N|Q0420|Q0160|10/10 |
|TVS-672N|Q0420|Q0170|8/8 |
|TVS-472X|Q0420|Q0180|6/6 |
|TS-1886XU|Q0470|Q04L0|18/18 |
|TS-1673AU-RP|Q0520|Q0580|16/16 |
|TS-1273AU|Q0520|Q05G0|12/12 |
|TS-873AU|Q0520|Q05G1|8/8 |
|TS-1273AU-RP|Q0520|Q0670|12/12 |
|TS-873AU-RP|Q0520|Q0671|8/8 |
|TDS-2489FU|Q0530|Q0590|24/26 | ⚠️ 见 *1
|TDS-2489FU R2|Q0531|Q0590|24/26 | ⚠️ 见 *1
|TS-886|Q05S0|Q0650|10/10 |
|TS-686|Q05S0|Q0660|8/8 |
|TS-886|Q05S1|Q0650|10/10 |
|TS-686|Q05S1|Q0660|8/8 |
|TVS-1688X|Q05T0|Q0630|18/18 |
|TVS-1288X|Q05W0|Q05K0|14/14 |
|TS-3088XU|Q06X0|Q06Y0|30/30 |
|TS-973AX|Q0711|Q0760|9/9 |
|TS-873A|Q07D0|Q07L0|10/10 |✅ 已测试，感谢 @calypso
|TS-673A|Q07D0|Q07M0|8/8 |✅ 已测试，感谢 @IT-Ralph
|TS-473A|Q07D0|Q07N0|6/6 |  ✅ 已测试（作者本人）
|TS-1655|Q07Z1|Q08G0|18/18 |
|TS-2287XU|Q0840|Q08A0|22/22 |
|TS-1887XU|Q0840|Q0950|18/18 |
|TVS-675|Q08B0|Q0890|8/8 |
|TS-3087XU|Q08H0|Q08Z0|30/30 |
|TS-1290FX|Q09A0|Q09C0|12/12 |
|TS-1090FU|Q09B0|Q09I0|10/10 |
|TS-873AEU|Q0AK0|Q0AO0|8/10 | ⚠️ 见 *1、*2
|TS-873AEU-RP|Q0AK0|Q0AO1|8/10 | ⚠️ 见 *1、*2
|TS-1886XU R2|Q0B50|Q0950|18/18 |
|TVS-474|Q0BB0|Q0BL0|6/6 |
|TS-855EU|Q0BT0|Q0BU0|8/10 | ⚠️ 见 *1
|TS-655X|Q0CH0|Q0CI0|8/8 |
|TS-855X|Q0CH0|Q0CJ0|10/10 |
|TES-1885U|QX540|QY270|6/18 | ⚠️ 见 *1
|TES-3085U|QX541|QY510|6/30 | ⚠️ 见 *1
|TS-1685|QY380|QY390|22/22 |
|TES-1685-SAS|QY380|QY390|22/22 |
|TS-977XU|QZ480|Q0060|9/9 |
|TS-1277XU|QZ490|QZ550| 12/12（测试中：8/12）|✅ 已测试，感谢 @mmastrac，磁盘 9-12 报告 *1 *2 情况
|TS-877XU|QZ490|QZ551|8/8 |
|TS-1677XU|QZ491|QZ540|16/16 |
|TS-2477XU|QZ500|Q0070|24/24 |
|TS-1683XU|QZ601|Q0040|16/16 |
|TS-1283XU|QZ601|Q00M0|12/12 |
|TS-883XU|QZ601|Q00M1|8/8 |
|TVS-875U|SAP00|SBO60|8/10 | ⚠️ 见 *1
|TVS-1275U|SAP00|SBO70|12/14 | ⚠️ 见 *1
|TVS-1675U|SAP00|SBO80|16/18 | ⚠️ 见 *1
|TS-464|Q07R1|Q08F0|4/6 |✅ 已测试，感谢 @adyanth；需要 `skip_hw_check` ⚠️ 见 *1、*2
|TS-464U|Q08S0|QY740|4/4 |可能需要 `skip_hw_check` ⚠️ 见 *2
|TS-464T4|Q0910|Q08F0|6/6 |可能需要 `skip_hw_check` ⚠️ 见 *2
|TS-464C|SAQ93|SBR00|6/6 |可能需要 `skip_hw_check` ⚠️ 见 *2
|TS-464C2|SAQ95|SBR00|6/6 |可能需要 `skip_hw_check` ⚠️ 见 *2
|TS-1264U|Q08R0|Q08X0|12/12 | ⚠️ 见 *2
|TS-464U|Q08S0|QY740|4/4 | ⚠️ 见 *2
|TS-464EU|Q0930|*N/A*|6/6 |✅ 已测试，感谢 @L3nny5；需要 `skip_hw_check` ⚠️ 见 *2
|TS-864EU|Q0AN0|Q0AS0|8/8 | ⚠️ 见 *2
|TS-451D2|SAO51|SBK41|4/4 |  
|TS-451D|SAO50|SBK40|4/4 |  
|TS-453DMINI|SAO40|*N/A*|4/4 | ⚠️ 见 2 
|TBS-453DX|QZ530|*N/A*|4/4 | ⚠️ 见 2 
|HS-453DX|QZ290|*N/A*|4/4 | ⚠️ 见 2 
|TS-ALTO4|Q05X0|Q06A0|2/2 |  
|TS-253D|Q05H0|QY570|2/2 |  ✅ 已测试，感谢 @Atomique13、@nader-eloshaiker；需要 `skip_hw_check`
|TS-251D|Q04W1|QY570|2/2 |  
|TS-653D|Q04O0|Q04N0|6/6 |  
|TS-453D|Q04M0|QY581|4/4 | ✅ 已测试，感谢 Andres R.；需要 `skip_hw_check` ⚠️ 见 2
|TVS-951N|SAN30|SBN10|9/9|
|TVS-951X|Q0090|Q00A0|9/9|✅ 已测试
|TS-451A|QX690|QX700|4/4 | ✅ 已测试，感谢 @kikakeule
|TS-251A|QX690|QX710|2/2 |
|TS-453BMINI|QY600|*N/A*|4/4 |✅ 已测试，感谢 @gzxiexl ⚠️ 见 2
|TS-453B|QZ060|QZ070|4/4 | ⚠️ 见 2
|TS-253BE|QY472|QY570|2/2 |
|TS-453BE|QY472|QY580|4/4 | ⚠️ 见 2
|TS-653B|QY471|QY590|6/6 | ⚠️ 见 2
|TS-253B|QY470|QY570|2/2 |
|TS-1277XU|QZ490|QZ550|12/12 |
|TS-1277XU|QZ492|QZ550|12/12 |
|TS-1277XU|QZ492|QZ552|12/12 |
|TS-1277XU|QZ493|QZ550|12/12 |
|TS-1277XU|QZ494|QZ550|12/12 |
|TS-1677XU|QZ491|QZ540|16/16 |
|TS-1677XU|QZ492|QZ540|16/16 |
|TS-1677XU|QZ494|QZ540|16/16 |
|TS-2477XU|QZ500|Q0070|24/24 |
|TS-2477XU|QZ502|Q0070|24/24 |
|TS-2477XU|QZ503|Q0070|24/24 |
|TS-2477XU|QZ504|Q0070|24/24 |
|TS-877XU|QZ490|QZ551|8/8 |
|TS-877XU|QZ490|QZ560|8/8 |
|TS-877XU|QZ492|QZ551|8/8 |
|TS-877XU|QZ493|QZ551|8/8 |
|TS-877XU|QZ494|QZ551|8/8 |
|TS-977XU|QZ480|Q0060|9/9 |
|TS-977XU|QZ481|Q0060|9/9 |
|TS-977XU|QZ482|Q0060|9/9 |
|TBS-464|Q07X0|N/A|4/4 |
|TS-664|Q07R2|Q07S0|6/8 | ⚠️ 见 *1 ⚠️ 见 2
|TS-664|Q07R7|Q07S0|6/8 | ⚠️ 见 *1 ⚠️ 见 2
|TS-564|SAQ10|SBP90|5/5 | ⚠️ 见 2
|TS-464|Q07R6|Q08F0|4/6 | ⚠️ 见 *1 ⚠️ 见 2
|TS-462C|SAQ92|SBR00|4/4 | ⚠️ 见 2
|TS-462|Q07R4|Q08F0|4/6 | ⚠️ 见 *1 ⚠️ 见 2
|TS-364|Q08E0|Q08T0|5/5 |
|TS-264C|SAQ91|SBQ10|4/4 |
|TS-264|Q07R5|Q09N0|2/4 | ⚠️ 见 *1
|TS-264|Q07R0|Q09N0|2/4 | ⚠️ 见 *1
|TS-262C|SAQ90|SBQ10|2/2 |
|TS-262|Q07R3|Q09N0|2/4 | ⚠️ 见 *1
|TS-453A|QX850|QX670|4/4 | ⚠️ 见 *4
|TS-853A|QX470|QX520|8/8 |
|TS-253A|QX960|QY010|2/2 |
|TBS-453A|QX910|N/A|4/4 |
|TS-453MINI II|QX580|N/A|4/4 |
|TS-653A|QX470|QX660|6/6 |
|TS-453A|QX471|QX670|4/4 |
|TS-553AS|QX370|N/A|5/5 |
|TVS-473e|QY030|QY040|6/6 | ⚠️ 见 *5
|TVS-873e|QY030|QY060|10/10 |
|TVS-673e|QY030|QY050|8/8 |
|TS-473|QY032|QY040|6/6 |  
|TS-873|QY031|QY060|10/10 |  
|TS-673|QY032|QY050|8/8 |  
|TS-673|QY031|QY050|8/8 |  
|TS-473|QY031|QY040|6/6 |
|TS-877|QZ140|QZ220|8/8 |
|TS-466C|SAQ94|SBR00|6/6 | ⚠️ 见 2
|TES-1885U|QX540|QY270|6/18 | ⚠️ 见 *1
|TS-1886XU|Q0471|Q04L0|18/18 |
|TS-1886XU|Q0470|Q04L0|18/18 |
|TS-1886XU R2|Q0B50|Q0950|18/18 |
|TES-3085U|QX541|QY510|6/30 | ⚠️ 见 *1
|BA-800|B6493|Q0AA0|10/10 |
|BA-400|Q0BB1|Q0BL0|6/6 |
|BA-600|B6493|Q0BK0|8/8 |
|Qu605|SA1450|SB1360|4/8| ⚠️ 见 2

*1 部分或全部磁盘 LED 由其他硬件（而非 EC）管理；如果某型号少了 2 个磁盘 LED（如 `8/10`），大概率是内部 M.2/NVME 接口没有对应 LED。\
*2 部分或全部磁盘没有在位（绿色）或故障（红色）LED。\
*3 该设备配置文件中包含第 3 个代码，未检查也未测试，可能暗示使用 VPD 表 3 和 4？\
*4 设备序列号可能位于主板 VPD 或网卡中。\
*5 该型号因硬件 ID 相同而存在 4 种不同配置选项（4/6 盘、1/2 风扇、部分磁盘闪烁、CPU 温度由 EC 或 DTS 报告、序列号来自 NET 和 VPD），qnap8528 模块中的配置支持 6 盘、2 风扇、磁盘 LED 不闪烁。注意：不支持 2 个额外 M.2 且只有单个风扇的硬件会创建伪 LED 和一个风扇。

## 问答

**问：我有一台尚未测试过的设备，如何确保一切功能正常？**\
**答：** *安装时不要使用 `systemd` 服务，然后检查各项功能：读取 VPD 条目，检查电源恢复和 EuP 模式（如适用），测试设置各个 LED，确认 hwmon 信息看起来正确。建议同时开着 `dmesg`，确认过程中没有报错。然后通过 issue 告知我们一切正常（已测试）或存在的问题。*

**问：本模块的开发环境是什么？**\
**答：** *本模块主要在 Debian 12（bookworm）、Linux 内核 `6.1.0-18`、amd64 架构的 TS-473A NAS 设备上开发和测试，但模块也在 Arch Linux 和 Manjaro 上编译成功。*

**问：能提供 `.deb`、`.rpm`（或其他格式）的软件包吗？**\
**答：** *希望能尽快！作者正在（时间允许时）为不同的 NAS 操作系统制作软件包（在可能的情况下）。*

**问：支持的设备表中没有我的 QNAP 型号，怎么办？**\
**答：** *要么该设备不使用 IT8528 芯片，要么作者生成配置时遗漏了它。请创建新的 issue 报告，并尽可能详细地提供该型号的信息。*

**问：什么是 `MB Code` 和 `BP Code`？**\
**答：** *它们是存储在设备 VPD 表中的型号代码。`MB` 码是主板（motherboard）的产品代码，`BP` 码是背板（backplane）的代码。这些代码用于定位设备的正确配置。有些设备共享同一代码，例如 TS-X73A 系列共享主板代码 `Q07D0`，但根据磁盘数量不同有不同的背板代码。VPD 表中的代码实际更长，包含修订号，但修订号似乎不影响配置。*

**问：模块加载后风扇转速不随温度升降而变化，怎么回事？**\
**答：** *本模块不决定如何控制风扇，它只暴露风扇控制和报告接口供第三方脚本使用。*

**问：模块加载后磁盘活动时磁盘 LED 不闪烁，怎么回事？**\
**答：** *本模块不会在磁盘被访问时闪烁磁盘活动 LED。这曾经是一个备选功能，但没有找到将物理磁盘槽位与磁盘设备关联的正确方法，所以留给用户自行决定如何实现（作者个人考虑过使用 System Taps 或类似工具触发 oneshot 事件）。此外，Linux 内核的变化使得挂钩磁盘块 IO 接口很容易导致系统不稳定。*

**问：似乎缺少了一些东西（一个风扇、一个 HDD LED 等），为什么？**\
**答：** *很可能该传感器/风扇/LED 不受 EC 管理。如果你认为是配置错误，请报告。*

**问：我需要/想要 XYZ 功能，能添加支持吗？**\
**答：** *取决于具体功能。如果它属于 IT8528 EC 的职责范围，且有可用于逆向的 API，我们可以尝试。请创建包含所有信息的 issue。*
