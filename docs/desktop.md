# 桌面与应用

[返回 README](../README.md)

仓库支持 KDE Plasma 6、Niri 和 Umbriel 三种图形会话。KDE 会话的原生插件、主题与配置工具由独立项目维护并通过自有软件源安装，Niri 与 Umbriel 会话则共享 Noctalia 桌面外壳、KDE 认证代理、文件关联导出结果以及通用图形会话服务。除特别说明外，仓库管理脚本在仓库根目录下运行，桌面控制命令在当前用户的图形会话中执行。

## KDE

在 Plasma 会话中运行 `./install.sh kde` 会将 [de-wm/kde/](../de-wm/kde/) 中的本地配置链接到家目录，通过 Paru 从 [pkgbuilds](https://github.com/AkiraLyu/pkgbuilds) 安装 [kde-plugins](https://github.com/AkiraLyu/kde-plugins) 提供的远端组件，执行 `kde-config` 写入桌面设置，再恢复[共享外观](install.md#共享外观)。`kde-config` 会统一应用 Darkly 窗口装饰与控件样式、KWin 规则、Kate 透明边栏启动器，并启用微信毛玻璃特效。日常需要重新写入这套桌面设置时，直接运行以下命令即可：

```bash
kde-config
```

当系统升级 KWin 或 Kate 导致 C++ 插件 ABI 变更时，重新编译安装对应的原生插件并重新应用设置，随后重启相关应用或重新登录 Plasma 会话即可恢复效果：

```bash
paru --sudo run0 --rebuild -S adjustable-task-manager kate-translucent-bars wechat-glass-live
kde-config
```

### 文件关联

[kde-mimeapps-export](https://github.com/AkiraLyu/kde-mimeapps-export) 通过 KDE 的 KService 接口查询当前实际生效的默认应用与候选顺序（涵盖用户自定义关联、MIME 类型继承链与 URL 协议处理程序），并将完整结果以原子替换方式写入 `~/.config/mimeapps.list`（或 `$XDG_CONFIG_HOME/mimeapps.list`，也可通过 `--output` 指定输出路径）。由于该工具会将原本依赖 KDE 运行时动态回退的选择显式写出为用户级关联，在 KDE、Niri 或 Umbriel 会话中运行它即可让所有桌面会话共用一致的默认打开方式。`./install.sh kde` 已默认安装该工具；单独安装或更新文件关联时执行：

```bash
paru --sudo run0 -Sy --pkgbuilds
paru --sudo run0 -S kde-mimeapps-export-git
kde-mimeapps-export --dry-run
kde-mimeapps-export
```

### 明暗主题

KDE、Niri 和 Umbriel 共用 [`~/.local/bin/darkly-theme`](../de-wm/theme/.local/bin/darkly-theme)。运行 `darkly-theme auto` 或在 Fish 中运行 `theme auto` 后，桌面按系统本地时间在 08:00 切换为亮色，在 20:00 切换为暗色。Niri 和 Umbriel 的 `Mod+Shift+T`、[启动器的明暗切换项](../de-wm/theme/.local/share/applications/theme-toggle.desktop)和 `darkly-theme toggle` 都按亮色、暗色、自动的顺序循环。循环顺序取决于所选模式，即使自动模式白天已经显示亮色，再按一次也会切到固定亮色。支持桌面操作的启动器还可直接选择三种模式。安装方法见[共享外观](install.md#共享外观)。`command -v darkly-theme` 应指向用户目录中的命令。

```bash
darkly-theme light    # 固定亮色 LayanLight
darkly-theme dark     # 固定暗色 Layan
darkly-theme auto     # 按本地时间选择配色
darkly-theme toggle   # 亮色 → 暗色 → 自动 → 亮色
darkly-theme apply    # 重新应用所选模式、外壳模板和壁纸
darkly-theme status   # 核对所选模式、实际配色、KDE、GTK 和 Noctalia
```

用户入口通过文件锁串行处理切换，调用 `kde-config` 软件包中的 `/usr/bin/darkly-theme` 应用 KDE 和 GTK 配色。系统命令保留 `Darkly` 控件、窗口装饰和 `darkly-translucent` 桌面主题，更新 GTK 3/4 与 GSettings 的亮暗偏好，成功后将实际配色 `light` 或 `dark` 写入 `$XDG_STATE_HOME/theme/mode`，默认路径为 `~/.local/state/theme/mode`。同目录下的 `auto` 文件表示已选择自动模式。首次使用默认固定亮色，已有的手动选择继续生效。

`theme-sync.service` 通过[用户覆盖配置](../de-wm/theme/.config/systemd/user/theme-sync.service.d/desktop.conf)在图形登录时恢复所选模式，并启动 [`darkly-auto.timer`](../de-wm/theme/.config/systemd/user/darkly-auto.timer)。自动模式在登录、到达切换时间、系统时钟跳变或时区变化时重新读取本地时间。若休眠期间错过切换时间，唤醒后按当时的时段应用配色。手动模式下，定时任务直接退出。`darkly-kde.path` 监视 `~/.config/kdeglobals`。在 KDE 中选择与当前配色不同的 `LayanLight` 或 `Layan`，或在 Noctalia 中切到另一种配色，都会固定使用新配色并退出自动模式。重复通知和其他 KDE 配色保留当前选择。

[Noctalia 外观配置](../de-wm/theme/.config/noctalia/appearance.toml) 保留内置 `Noctalia` 调色板，关闭 `sync_color_scheme`。外壳启动后读取保存值，运行期间通过 `theme_mode_changed` 回传用户的切换。入口会检查事件是否仍与外壳的实际模式一致，并忽略由自身触发的重复通知。未运行 Noctalia 时仍可切换 KDE 和 GTK。三个会话的 Settings Portal 均优先使用 GTK，再回退到 KDE。KDE 的 `gtkconfig` 模块负责 GTK 颜色文件和 `xsettingsd`，Umbriel 关闭内置 XSettings 发布功能。

| 组件 | 亮暗切换与保留项 |
| --- | --- |
| Noctalia | 栏、程序坞、通知和 OSD 背景不透明度为 `0.30`，浮动面板使用 `glass`，壁纸仍由 Waywallen 管理 |
| Niri | 内置 `niri` 模板生成 `~/.config/niri/noctalia.kdl`，保留原有背景模糊、窗口规则和透明工作区 |
| Umbriel | [颜色模板](../de-wm/theme/.config/noctalia/templates/umbriel.toml.in)生成 `~/.config/umbriel/noctalia.toml`，标题栏保留 `CC` 和 `4D` 两档 Alpha，插入提示为 `80`，总览透明背景、阴影、按钮和模糊沿用会话配置 |
| Noctalia Desktop | [调色板模板](../de-wm/theme/.config/noctalia/templates/desktop.json.in)生成 `~/.config/noctalia-desktop/colors.json`，保留桌面图标布局和标签光晕 |
| Plasma | Darkly 菜单、菜单栏、工具栏、标签栏和 Dolphin 侧栏不透明度沿用 `60%`，窗口模糊由 Better Blur DX 处理 |
| GTK、Qt 和 Fcitx5 | 图标使用 `Papirus`，光标使用 `breeze_cursors`、大小 `18`。Fcitx5 经典界面按系统模式选择 `win11-light` 或 `win11-dark` |
| Firefox | [跟随设备](#firefox)时，浏览器通过 Settings Portal 接收明暗偏好，当前窗口随 `darkly-theme` 切换 |
| Kitty、Fish 和 Neovim | Kitty 收到 `SIGUSR1` 后重读配色，保留 `0.8` 背景不透明度和会话模糊设置。Fish 在下次显示提示符时刷新。独立运行的 Neovim 监视模式文件，在 VSCode Light 和 TokyoNight Moon 之间切换 |

[Panel Colorizer 预设](../de-wm/kde/.config/panel-colorizer/presets/)只包含外观参数。新建面板时，可在小组件的预设页选择 `Darkly-Bar-30` 或 `Darkly-Bar-55` 恢复两档顶栏背景不透明度，选择 `Darkly-Dock-R20` 或 `Darkly-Dock-R22` 恢复两种底栏圆角与模糊。已有面板的颜色迁移保留布局、屏幕分配、Alpha 和模糊开关。

Noctalia 的界面设置保存在 `~/.local/state/noctalia/settings.toml`，同名字段会覆盖仓库中的配置。若切换后颜色未更新，可用以下命令检查实际值。内置模板列表应只有 `niri`，Umbriel 使用用户模板，GTK、KDE 和 Kitty 由各自的配置管理。

```bash
noctalia msg config-get theme.sync_color_scheme
noctalia msg config-get theme.templates.builtin_ids
noctalia msg config-get hooks.theme_mode_changed
systemctl --user status theme-sync.service darkly-kde.path
systemctl --user list-timers darkly-auto.timer
```

`theme-sync.service` 和 `darkly-auto.service` 是一次性服务，正常执行后显示为 `inactive`。`darkly-kde.path` 和 `darkly-auto.timer` 在图形会话中保持 `active`。仓库根目录的 `./tests/theme.sh` 用隔离状态检查时段边界、时区变化、登录恢复、并发切换、外壳缺席和重复回调。

### 明暗壁纸

Darkly 根据实际配色切换 Waywallen 壁纸。亮色使用 `~/Pictures/Wallpapers/Daytime-Onigiri.png`，暗色使用 `~/Pictures/Wallpapers/Midnight-Onigiri.png`。手动在 Waywallen 中更换壁纸后，只要实际配色保持不变，进入或退出自动模式都会保留手选壁纸。下次明暗变化、图形登录或执行 `darkly-theme apply` 时，Darkly 会恢复[壁纸配置](../de-wm/theme/.config/darkly-theme/wallpapers.toml)中对应的选择。

在 Waywallen 中选好壁纸后，可用 `save` 将当前单张壁纸绑定到指定模式。该命令会沿 Stow 链接更新仓库中的 `wallpapers.toml`，保留另一种模式的配置。Fish 中可用 `theme` 代替 `darkly-theme`。

```bash
darkly-theme wallpaper save light
darkly-theme wallpaper save dark
darkly-theme wallpaper apply    # 只恢复当前配色的壁纸
darkly-theme wallpaper status   # 查看两种绑定、当前壁纸和活动播放列表
```

`~/.config/darkly-theme/wallpapers.toml` 中的 `[light]` 和 `[dark]` 可分别使用以下设置。所有活动显示器共用同一项选择。

| `type` | `value` | 适用资源 |
| --- | --- | --- |
| `"file"` | 绝对路径或以 `~/` 开头的路径字符串 | 已入库的本地壁纸 |
| `"external-id"` | 外部资源 ID 字符串 | 带来源 ID 的壁纸，如 Steam 创意工坊资源 |
| `"playlist"` | 正整数 | Waywallen 中已创建的播放列表 |

使用播放列表时，可运行 `waywallen-switch playlist list` 查询 ID。`waywallen-bin` 用户可运行 `LD_LIBRARY_PATH=/opt/waywallen-bin/usr/lib /opt/waywallen-bin/usr/bin/waywallen-switch playlist list`。当所有活动显示器都在使用目标列表时，Darkly 会保留播放进度。切换为单张壁纸时，Waywallen 会停止对应的播放列表。

配色应用成功后，Darkly 在后台启动 [`darkly-wallpaper.service`](../de-wm/theme/.config/systemd/user/darkly-wallpaper.service)。[壁纸脚本](../de-wm/theme/.local/libexec/darkly-wallpaper)在登录时等待 Waywallen 注册显示器，约 10 秒后停止重试。壁纸同步失败时，桌面配色继续生效。可运行 `journalctl --user -u darkly-wallpaper.service -b` 查看原因，修复后用 `darkly-theme wallpaper apply` 重试。

### 应用补丁

| 应用 | 组件 | 作用与用法 |
| --- | --- | --- |
| Kate | `kate-translucent-bars` | 通过 `kate-translucent` 启动器加载透明边栏插件，桌面入口由 `kde-config` 自动配置 |
| 微信 | `wechat-glass-live` | 为运行在 XWayland 与 Wayland 下的微信窗口提供实时背景毛玻璃效果，通过 `wechat-glass-control` 调节 |

微信通过 AUR 软件包 `wechat`（`portable` 沙箱封装，记录于 `packages/foreign.txt`）与 `wechat-bin`（二进制本体，记录于 `packages/foreign-deps.txt`）安装，随 `./install.sh packages` 一同恢复。安装完成后运行一次 `kde-config` 启用毛玻璃插件并写入 KWin 模糊规则，完全退出并重新打开微信后效果即会生效。可通过以下命令查看插件状态或调整背景不透明度：

```bash
wechat-glass-control status
wechat-glass-control opacity 0.52
```

## Niri

[de-wm/niri/](../de-wm/niri/) 保存 Niri 的 KDL 配置文件、Portal 后端配置以及专用 systemd 用户服务，通过 `./install.sh de-wm niri` 部署并重载用户单元，完整步骤见[安装指南](install.md#niri)。主配置文件 [config.kdl](../de-wm/niri/.config/niri/config.kdl) 按模块引入 `configs/` 子目录下的输入、环境变量、快捷键、动画、窗口规则和显示器设置，并在末尾引入 `~/.config/niri/noctalia.kdl`。会话启动时，`personal-niri.target` 通过 `niri.service.wants/` 随 Niri 服务一同拉起，负责管理 `niri-noctalia.service` 及文本、图片剪贴板监听服务；Polkit 认证代理则由 `user/systemd/` 中的 `polkit-agent.service` 统一拉起。

Noctalia 生成的 `noctalia.kdl` 是可选文件，首次启动前可以直接校验主配置。新设备需按实机核对显示器名称和路径，再检查服务状态。

```bash
niri validate -c "$HOME/.config/niri/config.kdl"
systemctl --user status personal-niri.target niri-noctalia.service
```

## Umbriel

[de-wm/umbriel/](../de-wm/umbriel/) 保存 Umbriel 合成器的主入口配置、模块化子配置、自定义动画着色器、Portal 后端配置及 XWayland 资源脚本，通过 `./install.sh de-wm umbriel` 部署到家目录，完整步骤见[安装指南](install.md#umbriel)。主入口文件 [config.toml](../de-wm/umbriel/.config/umbriel/config.toml) 通过 `[include]` 引入 `configs/` 子目录下的 9 份配置文件（`general.toml`、`outputs.toml`、`input.toml`、`appearance.toml`、`animation.toml`、`layout.toml`、`keybinds.toml`、`window-rules.toml` 与 `layer-rules.toml`），并将 `noctalia.toml` 列在 `[include.optional]` 下。其中 `configs/animation.toml` 引用 `shaders/` 子目录下的 `window_open.glsl` 与 `window_close.glsl` 提供窗口开关动画效果，`configs/appearance.toml` 提供完整的 `[colors]` 默认配色，使新设备在尚未生成 `noctalia.toml` 时也能正常加载配置，快捷键、滚动布局、图层模糊和窗口规则与 Niri 会话保持对齐。会话启动时由 `configs/general.toml` 中的 `[general] autostart` 依次拉起 `noctalia`、`kwalletd6`、`/usr/lib/pam_kwallet_init`、`$HOME/.config/umbriel/scripts/xconfig.sh`（合并 `.Xresources` 中的字体 DPI 与光标设置）和 `noctalia-desktop`，Polkit 认证代理由 `user/systemd/` 中的 `polkit-agent.service` 随图形会话自动启动。

迁移到其他设备前，先根据 `umbriel outputs` 的实机输出核对 `configs/outputs.toml` 中的显示器名称、分辨率与缩放比例，部署后可通过以下命令校验配置语法与会话服务状态：

```bash
umbriel config validate
systemctl --user status umbriel.service polkit-agent.service
```

## Papirus 图标

KDE、Niri 与 Umbriel 会话共用系统安装的 `Papirus` 图标主题，文件夹颜色通过 `./install.sh papirus` 统一设为 `indigo`。该步骤以 `run0` 运行 `papirus-folders -C indigo`，更新 `/usr/share/icons/Papirus` 下的文件夹符号链接与 GTK 图标缓存，并向 `/var/lib/papirus-folders/keep` 写入 `theme=Papirus` 与 `color=indigo`；由于 `Papirus-Dark` 与 `Papirus-Light` 的文件夹目录均链接自 `Papirus`，三种变体会同步生效。后续通过 pacman 安装或升级 `papirus-icon-theme` 时，`papirus-folders-git` 提供的 `/usr/share/libalpm/hooks/papirus-folders.hook` 会自动调用 `papirus-folders -R` 按该记录恢复配色。日常查看可用颜色列表或恢复默认蓝色时，可执行以下命令：

```bash
papirus-folders -l
run0 papirus-folders -D
```

## Firefox

按[安装指南](install.md#firefox)运行 `./install.sh firefox PROFILE`，将 [user/firefox/](../user/firefox/) 中的文件链接到已有的 Firefox 配置根目录。[user.js](../user/firefox/user.js) 开启自定义样式、Nova 界面和垂直标签页，将首页设为 `about:home`。修改已链接的 `user.js` 或 `chrome/` 下的样式后，完全退出并重新启动 Firefox 即可加载改动。

### 界面配色与布局

在 `about:addons` 的主题页面将外观设为跟随设备，保留支持浅色和深色的主题，如 Lavender。选择跟随设备时，Firefox 会清除 `ui.systemUsesDarkTheme` 的手动设置。`darkly-theme` 更新 GTK 的 `color-scheme` 后，Firefox 通过 Settings Portal 接收变化，已打开的窗口会直接切换配色。网页外观设为自动，支持 `prefers-color-scheme` 的网页可据此调整颜色。

[theme.css](../user/firefox/chrome/theme.css) 用 `light-dark()` 为同一个变量指定浅色和深色值，Firefox 根据各界面区域的 `color-scheme` 选择对应的颜色。[userChrome.css](../user/firefox/chrome/userChrome.css) 和 [userContent.css](../user/firefox/chrome/userContent.css) 都导入这份文件，分别控制浏览器界面和页面内容。单独调整书签栏或右键菜单的配色时，修改 `theme.css` 中的 `--uc-bookmarks-*` 或 `--uc-menu-*` 变量。修改共用的 `--uc-panel-background` 会同时改变地址栏输入框、新标签页和 Sidebery 活动标签页的背景。

| 界面区域 | 配色与布局 |
| --- | --- |
| 导航栏与书签栏 | 两栏都读取 Firefox 主题的 `--toolbar-color-scheme`。深色模式下，两栏底色相同，窗口失去焦点时同步变色。浅色书签栏沿用面板底色。书签栏高 `32px`，左侧为折叠的侧边栏留出 `40px` |
| 右键菜单 | `userChrome.css` 控制网页和书签的原生菜单，`userContent.css` 控制 Sidebery 的菜单。两者共用背景、文字、分隔线、悬停、按下和禁用状态的颜色 |
| 侧边栏 | [sidebar.css](../user/firefox/chrome/sidebar.css) 控制侧边栏的折叠、悬停展开和全屏隐藏。`userContent.css` 设置 Sidebery 内部的配色及多容器标签页边框 |
| 首页与新标签页 | `userContent.css` 设置背景、搜索框位置和快捷方式样式，背景图来自 [firefox.png](../user/firefox/chrome/firefox.png) |

### 扩展配置

通过 Firefox Sync 恢复书签和扩展列表后，在 Sidebery 的样式编辑器中导入 [sidebery.css](../user/firefox/sidebery.css)，在 uBlacklist 的设置中导入 [uBlacklist.txt](../user/firefox/uBlacklist.txt)。Sidebery 单独保存导入的标签页尺寸、字体和折叠布局等规则。修改 `sidebery.css` 后需要重新导入，单独修改 `chrome/` 下的配色时无需重新导入。

## Carillon

[Carillon](https://github.com/pimalaya/carillon) 用于在后台通过 IMAP IDLE 监听邮箱收件箱并触发桌面通知，仓库中的用户服务与通知脚本围绕其 `accounts.<账户名>.imap` 配置结构协同工作。

### 程序与配置

使用 Cargo 安装仓库验证过的固定提交版本（Fish 配置中的 `env.fish` 已将 `~/.cargo/bin` 加入 `PATH`）：

```bash
cargo install --locked --git https://github.com/pimalaya/carillon.git --rev b431f9f793eecdb6e65cc5437318152a7def02c0 carillon
```

将包含 IMAP 服务器地址、SASL 认证信息、监听邮箱名（`mailbox`）和通知钩子（`hook`）的私密配置文件迁入 `private/.config/carillon/config.toml`，然后运行 `./install.sh private` 将其链接到 `~/.config/carillon/config.toml`。当收到新邮件时，`accounts.Akira.imap` 中的 `hook` 会将邮件 `$id` 传给 [carillon-gmail-notify](../user/local/.local/bin/carillon-gmail-notify)，由通知脚本复用同一份配置文件中的 TLS IMAP 与 `sasl.plain` 密码命令拉取邮件主题和发件人摘要，并发送桌面通知；点击通知时会调用 `gtk-launch` 打开 Gmail PWA（重新安装 Chrome PWA 后需核对脚本顶部的 desktop ID 是否一致）。[carillon.service](../user/systemd/.config/systemd/user/carillon.service) 与通知脚本通过环境变量 `CARILLON_CONFIG` 和 `CARILLON_ACCOUNT` 共享配置路径与账户名，修改配置中的账户名时需同步更新服务单元。

### 服务

先通过命令行测试 IMAP 邮箱连接，再按[用户服务](install.md#用户服务)部署 systemd 单元并在图形会话中启动服务：

```bash
carillon --account Akira check
systemctl --user restart carillon.service
systemctl --user status carillon.service
```

`carillon.service` 设有 `ConditionPathExists` 与 `ConditionFileIsExecutable` 保护条件，当 `~/.cargo/bin/carillon` 与 `~/.config/carillon/config.toml` 均就绪时才会启动后台 `watch` 进程。
