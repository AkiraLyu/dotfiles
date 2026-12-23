# 系统配置

[返回 README](../README.md)

`/etc` 下的系统配置文件统一登记在 [install.sh](../install.sh) 的 `system_files` 数组中，`etc` 步骤的部署、差异比较和实机导出均共用这份清单。新增受管系统配置时，将文件按 `/etc` 下的相对路径放入仓库 `etc/` 目录，并在 `system_files` 数组中添加对应条目，脚本在复制文件时会直接沿用仓库源文件的权限位。

## 部署方式

| `/etc` 下的相对路径 | 部署方式 | 用途 |
| --- | --- | --- |
| `environment` | 相对链接 | 全局登录环境变量与输入法参数 |
| `makepkg.conf.d/90-local.conf` | 相对链接 | 本机指令集架构、编译缓存、构建并行数与打包压缩参数 |
| `pacman.conf` | 独立副本 | 软件源、并行下载与忽略包设置 |
| `npmrc` | 独立副本 | npm 全局安装前缀配置（`prefix=${HOME}/.local`） |
| `opt/chrome/policies/managed/webrtc.json` | 独立副本 | Chrome WebRTC UDP 泄露防护策略 |
| `tlp.conf` | 独立副本 | TLP 电源管理与插电调频能效参数 |
| `scx_loader.toml` | 独立副本 | `scx_loader` 默认调度器（`scx_lavd`）与电源联动参数（`--autopower`） |
| `ananicy.d/99-custom.rules` | 独立副本 | `umbriel`、`noctalia` 与 `Xwayland` 的进程及 I/O 优先级规则 |
| `default/earlyoom` | 独立副本 | `earlyoom` 内存与交换空间阈值、桌面进程保护和编译进程优先回收规则 |
| `sysctl.d/99-desktop-responsiveness.conf` | 独立副本 | 脏页回写上限、后台内存回收水位与 VFS 缓存权重参数 |
| `security/limits.d/90-memlock.conf` | 独立副本 | PAM 内存锁定上限配置 |
| `modprobe.d/sound.conf` | 独立副本 | Intel 声卡与无线网卡内核模块参数 |
| `cmdline.d/root.conf` | 独立副本 | 内核命令行根分区、休眠与启动参数 |
| `fstab` | 独立副本 | Btrfs 子卷、EFI 分区与交换分区的静态挂载配置 |
| `mkinitcpio.conf` | 独立副本 | initramfs 模块与钩子构建配置 |
| `mkinitcpio.d/linux.preset` | 独立副本 | `linux` 内核与 UKI 镜像输出路径 |
| `initcpio/install/block` | 独立副本 | 定制的 mkinitcpio `block` 构建钩子 |
| `udev/hwdb.d/90-swap-caps-esc.hwdb` | 独立副本 | 内置键盘与指定外接键盘的 Caps Lock 与 Esc 互换规则 |
| `udev/rules.d/60-ioschedulers.rules` | 独立副本 | 非旋转 NVMe 块设备的 `adios` I/O 调度器规则 |
| `udev/rules.d/65-rtl9210-cold-storage.rules` | 独立副本 | 禁用 RTL9210B USB 硬盘盒自动休眠并修正非旋转属性 |
| `udisks2/mount_options.conf` | 独立副本 | 外置冷备盘 ext4 分区的默认挂载参数（`noatime` 与 `errors=remount-ro`） |
| `conf.d/snapper` | 独立副本 | Snapper 启用的配置清单（`root` 与 `home`） |
| `snapper/configs/root` | 独立副本（`0640`） | 根分区 Btrfs 快照配额与定时保留策略 |
| `snapper/configs/home` | 独立副本（`0640`） | 家目录 Btrfs 快照配额与定时保留策略 |
| `systemd/system/snapper-timeline.timer.d/10-daily.conf` | 独立副本 | 将 Snapper 定时快照周期设为每日执行并启用补跑 |

各配置文件的部署方式由其读取时机和服务隔离要求决定。`environment` 与 `makepkg.conf.d/90-local.conf` 在用户会话登录或执行软件包构建时读取，此时用户家目录已经挂载，采用相对符号链接可使仓库内的修改即时生效。内核引导、静态挂载表、包管理器、调度器、进程优先级规则、内核参数、PAM 认证、内核模块、Snapper 快照、系统单元覆盖片段和早期 udev 规则需要在系统启动早期或脱离用户家目录的环境中稳定读取，而 `tlp` 与 `earlyoom` 等系统服务开启了 `ProtectHome` 沙箱隔离无法访问 `/home`，因此这些文件均通过 `install -D` 复制为 `/etc` 下的独立文件，修改仓库文件后重新运行 `etc install` 即可更新。其中 `npmrc` 由 Arch Linux 版 `npm` 的内置配置（`/usr/lib/node_modules/npm/npmrc`）通过 `globalconfig=/etc/npmrc` 读取，在已设置 `HOME` 环境变量的常规用户会话中将 `prefix=${HOME}/.local` 展开为当前用户的 `~/.local`，使 `npm install -g` 安装的可执行文件与模块落入 `~/.local/bin` 和 `~/.local/lib/node_modules`，同时将家目录下的 `~/.npmrc` 保留给 `npm login` 认证凭据与本机覆盖；Chrome 策略文件将 `WebRtcIPHandling` 设为 `disable_non_proxied_udp`，部署后可在 Chrome 的 `chrome://policy` 页面点击重新加载以验证生效状态；`snapper/configs/*` 在部署时固定以 `0640` 权限写入，避免 Git 检出后因权限放宽而与实机不一致；部署 `90-swap-caps-esc.hwdb` 时脚本会自动追加执行 `systemd-hwdb update` 更新硬件数据库，部署 `udev/rules.d/` 下的规则后会自动重载 udev 规则并在更新 `60-ioschedulers.rules` 或 `65-rtl9210-cold-storage.rules` 时重新触发对应设备规则，部署 `sysctl.d/` 下的参数文件后会自动执行 `sysctl --system`，部署 `fstab` 或 `systemd/system/` 下的覆盖单元后会自动执行 `systemctl daemon-reload` 重载系统服务与挂载单元配置。

## 比较与同步

在仓库根目录下运行 `./install.sh etc` 可执行比较、部署与反向导出操作。命令末尾可省略文件参数以处理 `system_files` 中的全部条目，也可指定一个或多个 `/etc` 下的相对路径仅处理选中文件：

```bash
./install.sh etc diff
./install.sh --check etc install pacman.conf
./install.sh etc install pacman.conf
./install.sh --check etc export pacman.conf
./install.sh etc export pacman.conf
```

| 操作 | 方向 | 行为 |
| --- | --- | --- |
| `diff` | 比较仓库与实机 | 输出内容与文件权限差异，已链接到仓库、实机未部署或需要 root 权限读取的文件会给出状态提示 |
| `install` | 仓库 → `/etc` | 按预设方式建立相对链接或以目标权限复制为独立文件 |
| `export` | `/etc` → 仓库 | 将实机独立文件的内容写回仓库，普通文件以当前用户直接复制，受限文件通过 `run0` 读取并保持当前用户归属 |

由于 `install` 与 `export` 会直接覆盖目标文件，执行同步前应先运行 `etc diff` 检查差异。对于仅允许 root 读取的配置文件（如 `0640` 权限的 `snapper/configs/*`），`etc diff` 保持只读且不触发提权，需要核对内容差异时可直接运行 `run0 diff -u etc/snapper/configs/root /etc/snapper/configs/root`；执行 `etc export` 时，脚本会自动跳过已链接到仓库同一文件的条目以及实机尚未部署的路径，并在写回仓库时保持当前用户归属与普通文件权限。

## 机器配置

将仓库迁移到新设备或更换硬件前，需先逐项核对并调整以下与机器强相关的配置项：

| 文件 | 核对项 |
| --- | --- |
| `pacman.conf` | 软件源、密钥环、镜像列表、`cachyos-v4` 架构匹配及 `IgnorePkg`（当前忽略 `dolphin` 与 `pacman`），详见[安装指南](install.md#准备环境) |
| `makepkg.conf.d/90-local.conf` | CPU 对 `-march=x86-64-v4` 的支持情况、`MAKEFLAGS` 并发数、`BUILDENV`（启用 `ccache`）、构建目录、打包者信息与 `COMPRESSZST` 压缩线程数；使用 CachyOS 版 `pacman` 时，`/etc/makepkg.conf` 默认已设为 `-march=native`，此处的 `-march=x86-64` 替换仅在使用标准 Arch `makepkg.conf` 时生效 |
| `cmdline.d/root.conf` | 根分区与休眠交换分区的 UUID、Btrfs 子卷名称及外接显示器 EDID 参数 |
| `fstab` | Btrfs 根分区、EFI 分区与交换分区的 UUID、子卷挂载点（`@`、`@data`、`@home`、`@snapshots`、`@log` 及顶层子卷 `/mnt/defvol`）及挂载选项（当前 Btrfs 启用 `noatime`、`ssd`、`discard=async`、`space_cache=v2` 与 `compress=zstd`） |
| `mkinitcpio.d/linux.preset` | `/boot/vmlinuz-linux` 对应的目标内核名称，以及 `/efi` 是否为实机 EFI 分区挂载点 |
| `mkinitcpio.conf`、`initcpio/install/block` | 实机所需的 initramfs 钩子、内核模块与块设备驱动；`initcpio/install/block` 移除了 `drivers/mfd` 作为原机型的早期触控板规避项 |
| `modprobe.d/sound.conf` | Intel 声卡 DSP 驱动选择与无线网卡内核模块参数 |
| `tlp.conf` | 磁盘设备列表（`DISK_DEVICES`）、USB 自动休眠排除列表（`USB_DENYLIST`）、插电与电池调频能效策略（当前插电使用 `powersave` 与 `balance_performance`）、Intel GPU 频率上下限（`INTEL_GPU_*_FREQ_*`）及电池充放电策略 |
| `scx_loader.toml` | 默认 `scx` 调度器及 `scx_lavd` 的 `--autopower` 电源联动参数 |
| `sysctl.d/99-desktop-responsiveness.conf` | 脏页写回字节上限与 `vm.watermark_scale_factor`（当前按 16 GiB 内存与 HMB NVMe 磁盘设定） |
| `udev/hwdb.d/90-swap-caps-esc.hwdb` | 华为 `BoDE-WXX9` 机型的 DMI 标识与外接键盘的 `evdev:input` 设备号 |
| `udev/rules.d/60-ioschedulers.rules` | NVMe 块设备所在内核是否支持 `adios` I/O 调度器 |
| `udev/rules.d/65-rtl9210-cold-storage.rules` | 外置 USB 硬盘盒的 `idVendor` 与 `idProduct`（当前为 Realtek `0bda:9210`） |
| `udisks2/mount_options.conf` | 外置冷备盘 ext4 分区的 UUID（与 `~/.config/cold-disk/config` 保持一致） |
| `conf.d/snapper`、`snapper/configs/{root,home}` | Btrfs 根分区与家目录子卷路径及 `.snapshots` 子卷初始化状态 |
| `environment` | 系统已生成的 `locale` 区域设置与输入法环境变量 |
| `de-wm/niri/.config/niri/configs/display/screen.kdl`、`de-wm/umbriel/.config/umbriel/configs/outputs.toml` | 实机显示器接口名称（如 `eDP-1`、`HDMI-A-1`）、分辨率、刷新率与缩放比例 |
| `dev/cargo/.cargo/config.toml` | Cargo 构建并行数（`jobs`）、`sccache` 缓存包装路径与 `x86_64-unknown-linux-gnu` 目标平台的 `clang`/`mold` 链接器配置 |
| `dev/scripts/.local/bin/bgbuild` | 后台编译隔离脚本中的 `MemoryHigh` 内存软上限（当前按 16 GiB 内存设为 `9G`） |
| `user/local/.config/cold-disk/config` | 外置冷备盘分区的 `DISK_UUID`、USB 硬盘盒 `USB_VID`/`USB_PID`、写入限速、温控阈值与 SMART 介质错误基线 |

在新设备部署 `fstab` 前，先对照实机分区 UUID 与子卷路径更新仓库副本，确保挂载配置与目标磁盘布局一致；修改现有系统的 `fstab` 挂载选项后，重新挂载对应文件系统或重启系统即可使变更生效。仓库中的 `mkinitcpio.d/linux.preset` 仅针对官方 `linux` 内核编写，而软件包清单中同时包含 `linux-cachyos` 内核；在多内核环境下调整引导配置时，需同步检查 `/etc/mkinitcpio.d/` 下其余内核的 preset 文件。新设备恢复 Snapper 快照策略前，需先通过 `snapper -c root create-config /` 与 `snapper -c home create-config /home` 创建对应的 Btrfs `.snapshots` 子卷，再部署仓库中的 `conf.d/snapper`、`snapper/configs/{root,home}` 与 `snapper-timeline.timer.d/10-daily.conf` 覆盖默认策略。

## 系统服务

新系统完成软件包安装与 `/etc` 配置部署后，按以下清单启用常驻服务与定时器，并屏蔽与 TLP 无线电管理冲突的 `systemd-rfkill` 单元：

| 单元 | 状态 | 用途与前置条件 |
| --- | --- | --- |
| `plasmalogin.service` | 启用 | KDE Plasma 登录管理器 |
| `NetworkManager.service` | 启用 | 网络连接管理服务 |
| `bluetooth.service` | 启用 | 蓝牙协议栈守护进程 |
| `tlp.service`、`tlp-pd.service` | 启用 | TLP 电源管理与电源配置守护进程 |
| `thermald.service` | 启用 | Intel 处理器 ACPI DPTF 温控守护进程（仅限 Intel 平台） |
| `scx_loader.service` | 启用 | `scx` 内核调度器加载服务，读取 `scx_loader.toml` 启动 `scx_lavd` |
| `ananicy-cpp.service` | 启用 | 基于 `cachyos-ananicy-rules` 与 `ananicy.d/99-custom.rules` 自动调整进程及 I/O 优先级 |
| `earlyoom.service` | 启用 | 用户态低内存守护进程，读取 `default/earlyoom` 保护桌面进程并优先终止失控编译任务 |
| `snapper-timeline.timer`、`snapper-cleanup.timer` | 启用 | Snapper 每日定时快照创建与过期快照清理，启用前需完成 Btrfs `.snapshots` 子卷初始化 |
| `systemd-rfkill.service`、`systemd-rfkill.socket` | 屏蔽 | 避免系统默认 rfkill 服务与 TLP 的无线电状态管理冲突 |

前置配置准备就绪后，可执行以下命令统一应用服务状态：

```bash
run0 systemctl enable --now \
    NetworkManager.service \
    bluetooth.service \
    tlp.service \
    tlp-pd.service \
    thermald.service \
    scx_loader.service \
    ananicy-cpp.service \
    earlyoom.service \
    snapper-timeline.timer \
    snapper-cleanup.timer
run0 systemctl enable plasmalogin.service
run0 systemctl mask systemd-rfkill.service systemd-rfkill.socket
```

## AVS 固件

搭载 Intel Tiger Lake 处理器并启用 `snd_soc_avs` 声卡驱动的机器需要加载专用的 DSP 基础固件。先将备份的固件文件放入仓库的 `private/firmware/intel/avs/tgl/dsp_basefw.bin`，再执行：

```bash
./install.sh --check firmware
./install.sh firmware
```

脚本会调用 `run0` 将该固件以 `0644` 权限安装到 `/usr/lib/firmware/intel/avs/tgl/dsp_basefw.bin`。

## 启动镜像

仓库的 `mkinitcpio.conf` 使用 `systemd` 与 `plymouth` 钩子，配合 `linux.preset` 将生成的统一内核镜像（UKI）输出到 `/efi/EFI/Linux/arch-linux.efi`。每次更新 `cmdline.d/root.conf`、`modprobe.d/sound.conf`、`mkinitcpio.conf` 或声卡固件后，先确认 EFI 分区已挂载在 `/efi`，再运行 `mkinitcpio -P` 为系统中所有内核预设重新构建启动镜像：

```bash
findmnt /efi
run0 mkinitcpio -P
```

仓库提供的 `etc/initcpio/install/block` 基于 mkinitcpio 41.1 定制，移除了 `drivers/mfd` 模块目录以规避原机器在早期引导阶段的触控板异常。由于 `/etc/initcpio/install/` 下的同名钩子会覆盖 `/usr/lib/initcpio/install/` 中的软件包版本，在系统升级 `mkinitcpio` 后，可通过以下命令比对上游改动并合入仓库副本，在新设备上若无需该硬件规避项则可从 `etc/` 与 `system_files` 中移除：

```bash
diff -u /usr/lib/initcpio/install/block etc/initcpio/install/block
```
