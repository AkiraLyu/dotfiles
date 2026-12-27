#!/usr/bin/env bash
# 新系统装好 Arch、软件源和基础工具后，再运行本脚本。
# 每次明确选择一个步骤；默认显示用法。--check 只检查或显示命令。
set -euo pipefail

# 整个脚本以目标用户运行；需要系统权限的命令会单独调用 run0。
((EUID != 0)) || { echo '请以普通用户运行本脚本。' >&2; exit 1; }

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
check_only=false
if [[ ${1:-} == --check ]]; then
    check_only=true
    shift
fi
step=${1:-help}
if (($#)); then shift; fi

# 明确列出默认部署包；Firefox、用户服务和桌面配置由独立步骤管理。
# 桌面配置只部署明确选择的会话，不自动遍历 de-wm/。
user_packages=(chromium fish fontconfig foxvault kitty local mpv paru wireplumber yazi yt-dlp zathura)
dev_packages=(cargo clang-format code git nvim scripts)

# 按 /etc 下的相对路径登记文件；部署、比较和导出共用这份清单。
# 新增系统配置时在这里登记，文件权限直接取自源文件。
system_files=(
    environment
    pacman.conf
    opt/chrome/policies/managed/webrtc.json
    makepkg.conf.d/90-local.conf
    npmrc
    tlp.conf
    scx_loader.toml
    ananicy.d/99-custom.rules
    default/earlyoom
    sysctl.d/99-desktop-responsiveness.conf
    security/limits.d/90-memlock.conf
    modprobe.d/sound.conf
    cmdline.d/root.conf
    fstab
    mkinitcpio.conf
    mkinitcpio.d/linux.preset
    initcpio/install/block
    udev/hwdb.d/90-swap-caps-esc.hwdb
    udev/rules.d/60-ioschedulers.rules
    udev/rules.d/65-rtl9210-cold-storage.rules
    udisks2/mount_options.conf
    conf.d/snapper
    snapper/configs/root
    snapper/configs/home
    systemd/system/snapper-timeline.timer.d/10-daily.conf
    systemd/journald.conf.d/10-size.conf
)

# 需要写入的普通命令会先显示；检查模式不会执行它们。
run() {
    printf '+ '
    printf '%q ' "$@"
    printf '\n'
    if ! $check_only; then "$@"; fi
}

# --no-folding 不会展开源包中的目录符号链接，部署前必须单独排除。
# .local/share 及其子目录只使用真实目录，符号链接只能指向普通文件。
check_share_sources() {
    local group=$1 package directory share invalid_link
    shift
    for package in "$@"; do
        share="$repo_dir/$group/$package/.local/share"
        for directory in "${share%/share}" "$share"; do
            if [[ -L $directory || ( -e $directory && ! -d $directory ) ]]; then
                printf '部署源必须是真实目录：%s\n' "$directory" >&2
                return 1
            fi
        done
        [[ -d $share ]] || continue
        invalid_link=$(find "$share" -type l ! -xtype f -print -quit) || return 1
        if [[ -n $invalid_link ]]; then
            printf '.local/share 下的源符号链接必须指向普通文件：%s\n' "$invalid_link" >&2
            return 1
        fi
    done
}

# Stow 逐文件建立相对链接；--restow 配合 --no-folding 将已有的
# Stow 目录链接展开成真实目录。已有不同文件会报冲突，不使用 --adopt。
stow_configs() {
    local group=$1 target=$2
    shift 2
    check_share_sources "$group" "$@"
    local options=(
        --dir "$repo_dir/$group" --target "$target" --no-folding --restow
        '--ignore=(^|/)(fish_history|fish_variables|lazy-lock\.json|__pycache__)(/.*)?'
        '--ignore=(^|/)\.config/fish/conf\.d/chromium\.fish'
    )
    if $check_only; then options+=(--simulate); fi
    stow "${options[@]}" "$@"
}

link_desktop() {
    local old="$HOME/.config/xdg-desktop-portal/KDE-portals.conf"
    local packages=(theme)
    if [[ $1 != theme ]]; then packages+=("$1"); fi
    stow_configs de-wm "$HOME" "${packages[@]}"
    # 仅清理本仓库创建的旧链接，保留手动维护的用户文件。
    if [[ $1 == kde && -L $old && $(readlink -m "$old") == "$repo_dir/de-wm/kde/.config/xdg-desktop-portal/KDE-portals.conf" ]]; then
        run unlink "$old"
    fi
    run systemctl --user daemon-reload
}

case "$step" in
    user|dev)
        if [[ $step == user ]]; then
            selected_packages=("${user_packages[@]}")
        else
            selected_packages=("${dev_packages[@]}")
        fi
        # 可按包名选择子集；先检查全部参数，再执行任何链接操作。
        for package in "$@"; do
            known=false
            for managed in "${selected_packages[@]}"; do
                if [[ $package == "$managed" ]]; then known=true; break; fi
            done
            $known || { printf '不支持的 %s 配置包：%s\n' "$step" "$package" >&2; exit 1; }
        done
        if (($#)); then selected_packages=("$@"); fi
        stow_configs "$step" "$HOME" "${selected_packages[@]}"
        ;;
    de-wm)
        [[ $# == 1 && ( $1 == kde || $1 == niri || $1 == umbriel ) ]] || {
            echo '用法：./install.sh [--check] de-wm {kde|niri|umbriel}' >&2
            exit 1
        }
        link_desktop "$1"
        ;;
    theme)
        (($# == 0)) || { echo '用法：./install.sh [--check] theme' >&2; exit 1; }
        link_desktop theme
        run "$repo_dir/scripts/theme.sh"
        ;;
    kde)
        (($# == 0)) || { echo '用法：./install.sh [--check] kde' >&2; exit 1; }
        link_desktop kde
        run env PARU_CONF="$repo_dir/user/paru/.config/paru/paru.conf" paru --sudo run0 -Sy --pkgbuilds
        run env PARU_CONF="$repo_dir/user/paru/.config/paru/paru.conf" paru --sudo run0 \
            -S --needed kde-config kde-mimeapps-export-git
        run kde-config
        run "$repo_dir/scripts/theme.sh"
        ;;
    papirus)
        (($# == 0)) || { echo '用法：./install.sh [--check] papirus' >&2; exit 1; }
        # 修改系统 Papirus 文件夹图标并写入 /var/lib/papirus-folders/keep，
        # 供 papirus-folders-git 的 pacman hook 在后续升级图标主题时自动恢复。
        if ! $check_only && ! command -v papirus-folders >/dev/null; then
            echo '未找到 papirus-folders，请先通过 ./install.sh packages 安装 papirus-folders-git。' >&2
            exit 1
        fi
        run run0 papirus-folders -C indigo
        ;;
    systemd)
        (($# == 0)) || { echo '用法：./install.sh [--check] systemd' >&2; exit 1; }
        # 各 target 的 Wants 决定下次会话启动哪些服务；此处只重读文件。
        stow_configs user "$HOME" systemd
        run systemctl --user daemon-reload
        ;;
    firefox)
        # Profile 名每台机器不同，直接使用 about:profiles 中的根目录。
        # 不猜默认 profile，也不启动浏览器或接管账户、历史和扩展数据库。
        (($# == 1)) || { echo '用法：./install.sh [--check] firefox PROFILE目录' >&2; exit 1; }
        profile=$(realpath -e -- "$1")
        [[ -f $profile/prefs.js ]] || { echo '请选择已有 Firefox profile 的根目录。' >&2; exit 1; }
        stow_configs user "$profile" firefox
        ;;
    etc)
        action=${1:-install}
        if (($#)); then shift; fi
        case "$action" in
            install|diff|export) ;;
            *) echo '用法：./install.sh [--check] etc [install|diff|export] [相对文件路径…]' >&2; exit 1 ;;
        esac

        # 可以只处理指定文件，例如 etc export pacman.conf；省略时处理全部。
        # 先核对所有参数，避免拼错路径后只执行了半批操作。
        for file in "$@"; do
            known=false
            for managed in "${system_files[@]}"; do
                if [[ $file == "$managed" ]]; then known=true; break; fi
            done
            $known || { printf '未纳入管理的 /etc 文件：%s\n' "$file" >&2; exit 1; }
        done
        if (($#)); then system_files=("$@"); fi

        refresh_hwdb=false
        reload_udev=false
        trigger_block_udev=false
        trigger_rtl9210_usb_udev=false
        reload_sysctl=false
        reload_systemd=false
        reload_journald=false
        for file in "${system_files[@]}"; do
            repo_file="$repo_dir/etc/$file"
            system_file="/etc/$file"
            target_mode=$(stat -Lc '%a' "$repo_file")
            if [[ $file == snapper/configs/* ]]; then
                target_mode=640
            fi
            if [[ $action == install ]]; then
                case "$file" in
                    environment|makepkg.conf.d/90-local.conf)
                        # 保留现有的环境变量链接；编译参数也在 HOME 挂载后读取。
                        # 只链接文件，父目录仍由系统维护。
                        run run0 mkdir -p -- "$(dirname -- "$system_file")"
                        run run0 ln -sfnrT -- "$repo_file" "$system_file"
                        ;;
                    *)
                        # 引导、挂载、包管理、PAM 限制、快照和 udev 使用独立文件。
                        # TLP 设置了 ProtectHome=yes，也不能读取 HOME 内的链接。
                        run run0 install -D -m "$target_mode" "$repo_file" "$system_file"
                        ;;
                esac
                if [[ $file == udev/hwdb.d/90-swap-caps-esc.hwdb ]]; then refresh_hwdb=true; fi
                if [[ $file == udev/rules.d/* ]]; then reload_udev=true; fi
                if [[ $file == udev/rules.d/60-ioschedulers.rules || $file == udev/rules.d/65-rtl9210-cold-storage.rules ]]; then trigger_block_udev=true; fi
                if [[ $file == udev/rules.d/65-rtl9210-cold-storage.rules ]]; then trigger_rtl9210_usb_udev=true; fi
                if [[ $file == sysctl.d/* ]]; then reload_sysctl=true; fi
                if [[ $file == fstab || $file == systemd/system/* ]]; then reload_systemd=true; fi
                if [[ $file == systemd/journald.conf.d/* ]]; then reload_journald=true; fi
                continue
            fi

            # 尚未部署的配置留在仓库；已链接的文件本来就是同一份，无需导出。
            if [[ ! -e $system_file ]]; then
                printf '尚未部署，保留仓库文件：%s\n' "$file"
                continue
            fi
            if [[ $repo_file -ef $system_file ]]; then
                printf '已链接到仓库：%s\n' "$file"
                continue
            fi
            if [[ $action == diff ]]; then
                if [[ ! -r $system_file ]]; then
                    printf '需要 root 权限读取，跳过只读比较：%s\n' "$file"
                    continue
                fi
                # diff 返回 1 仅表示内容不同；读取错误仍应使脚本失败。
                diff -u --label "仓库/etc/$file" --label "/etc/$file" \
                    "$repo_file" "$system_file" || test $? -eq 1
                system_mode=$(stat -Lc '%a' "$system_file")
                if [[ $target_mode != "$system_mode" ]]; then
                    printf '%s 权限不同：预期 %s，实机 %s\n' "$file" "$target_mode" "$system_mode"
                fi
            else
                # 导出只写仓库，保证导回仓库的文件归属当前用户。
                if [[ ! -r $system_file ]]; then
                    run run0 install -D -o "$(id -un)" -g "$(id -gn)" -m 644 "$system_file" "$repo_file"
                else
                    run install -D -m "$(stat -Lc '%a' "$system_file")" "$system_file" "$repo_file"
                fi
            fi
        done
        if $refresh_hwdb; then run run0 systemd-hwdb update; fi
        if $reload_udev; then run run0 udevadm control --reload-rules; fi
        if $trigger_block_udev; then run run0 udevadm trigger -c add -s block; fi
        if $trigger_rtl9210_usb_udev; then
            run run0 udevadm trigger -c change -s usb --attr-match=idVendor=0bda --attr-match=idProduct=9210
        fi
        if $reload_sysctl; then run run0 sysctl --system; fi
        if $reload_systemd; then run run0 systemctl daemon-reload; fi
        if $reload_journald; then run run0 systemctl reload systemd-journald; fi
        ;;
    firmware)
        (($# == 0)) || { echo '用法：./install.sh [--check] firmware' >&2; exit 1; }
        # 将手动迁入 private/ 的 AVS 固件直接复制到内核读取的位置。
        run run0 install -D -m 0644 \
            "$repo_dir/private/firmware/intel/avs/tgl/dsp_basefw.bin" \
            /usr/lib/firmware/intel/avs/tgl/dsp_basefw.bin
        ;;
    private)
        (($# == 0)) || { echo '用法：./install.sh [--check] private' >&2; exit 1; }
        # 私密配置随 private/ 手动迁移，不进入 Git；固件和独立密钥文件不参与家目录链接。
        [[ -f $repo_dir/private/.config/fish/conf.d/chromium.fish ]] || {
            echo '请先迁入 private/ 中的私密配置。' >&2
            exit 1
        }
        check_share_sources . private
        private_options=(
            --dir "$repo_dir" --target "$HOME" --no-folding --restow
            '--ignore=^(firmware|bot)(/.*)?$'
            '--ignore=\.pem$'
        )
        if $check_only; then private_options+=(--simulate); fi
        stow "${private_options[@]}" private
        ;;
    packages)
        (($# == 0)) || { echo '用法：./install.sh [--check] packages' >&2; exit 1; }
        if $check_only; then
            "$repo_dir/scripts/packages.sh" check
        else
            "$repo_dir/scripts/packages.sh" install
        fi
        ;;
    help|--help|-h)
        cat <<'USAGE'
用法：./install.sh [--check] 步骤 [参数]

  packages          按 packages/ 的当前包清单安装软件
  user [包…]        链接 user/ 的日常配置；省略包名时部署默认清单
  dev [包…]         链接 dev/ 的开发配置；省略包名时部署默认清单
  de-wm {kde|niri|umbriel}  链接指定会话和共享外观配置，重读用户 unit
  theme             链接共享配置，补齐 GTK 和 Fcitx5 主题并应用桌面外观
  kde               链接本地 KDE 配置，安装远端组件，再应用设置
  papirus           用 run0 将 Papirus 文件夹图标颜色设为 indigo
  systemd           链接 user/systemd/ 的用户 unit 并重读配置，不启动服务
  firefox PROFILE   链接 Firefox 配置到明确指定的已有 profile
  etc [操作] [文件…]  install：部署（默认）；diff：比较；export：实机同步回仓库
  firmware          用 run0 将 private/ 中的 AVS 固件复制到 /usr/lib/firmware
  private           链接手动迁入 private/ 的私密配置到家目录

导出当前包清单：./scripts/packages.sh export
桌面配置按会话选择：./install.sh de-wm kde、./install.sh de-wm niri 或 ./install.sh de-wm umbriel。
先用 --check 查看；每个步骤独立运行。详细顺序见 README.md。
USAGE
        ;;
    *)
        printf '未知步骤：%s；用 ./install.sh --help 查看用法。\n' "$step" >&2
        exit 1
        ;;
esac
