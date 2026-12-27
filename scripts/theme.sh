#!/usr/bin/env bash
# 恢复应用持有的设置。日常切换不下载文件，也不改动透明度。
set -euo pipefail
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
[[ -x /usr/bin/darkly-theme ]] || { echo '请先安装 kde-config。' >&2; exit 1; }
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT

# 按 kde-config 的 Darkly 参数生成 GTK 样式，保留用户已有的文件。
if [[ ! -f $data/themes/Darkly/gtk-3.0/gtk.css || ! -f $data/themes/Darkly/gtk-3.0/gtk-dark.css ||
      ! -f $data/themes/Darkly/gtk-4.0/gtk.css || ! -f $data/themes/Darkly/gtk-4.0/gtk-dark.css ||
      ! -d $data/themes/Darkly/gtk-3.0/darkly-gtk-assets || ! -d $data/themes/Darkly/gtk-4.0/darkly-gtk-assets ]]; then
    command -v sassc >/dev/null || { echo '请先安装 sassc。' >&2; exit 1; }
    git clone --quiet --depth 1 --revision=36d24ba0fed2b5274cfe28100a3104465fb69516 \
        https://github.com/wrymt/darkly-gtk.git "$temp/gtk"
    mkdir -p "$temp/config"
    cp /usr/share/kde-config/darklyrc "$temp/config/darklyrc"
    XDG_CONFIG_HOME="$temp/config" "$temp/gtk/install.sh" -d "$temp/themes"
    # 逐文件复制，避免在 .local/share 中新增目录链接。
    mkdir -p "$data/themes"
    cp -RL --update=none "$temp/themes/Darkly" "$data/themes/"
fi
if [[ ! -f $data/fcitx5/themes/win11-light/theme.conf || ! -f $data/fcitx5/themes/win11-dark/theme.conf ]]; then
    git clone --quiet --depth 1 --revision=5e83e2200918c746ed14ac24b5cd4c45b4e996ec \
        https://github.com/AkiraLyu/fcitx5-win11-themes.git "$temp/fcitx"
    mkdir -p "$data/fcitx5/themes"
    cp -R --update=none "$temp/fcitx"/win11-{light,dark} "$data/fcitx5/themes/"
fi

set_key() {
    local file="$config/$1" group=$2 key=$3 value=$4
    if [[ $(kreadconfig6 --file "$file" --group "$group" --key "$key") != "$value" ]]; then
        kwriteconfig6 --file "$file" --group "$group" --key "$key" --notify "$value"
    fi
}

# 仅在首次恢复时补入软件包的默认值。已有的透明度和模糊设置优先。
restore_defaults() {
    local file=$1 group=$2 key default
    shift 2
    for key in "$@"; do
        if [[ $(kreadconfig6 --file "$config/$file" --group "$group" --key "$key" --default __missing__) == __missing__ ]]; then
            default=$(kreadconfig6 --file "/usr/share/kde-config/$file" --group "$group" --key "$key")
            if [[ -n $default ]]; then set_key "$file" "$group" "$key" "$default"; fi
        fi
    done
}

restore_defaults darklyrc Style DolphinSidebarOpacity MenuBarOpacity MenuOpacity TabBarOpacity ToolBarOpacity
restore_defaults darklyrc Windeco BlurTransparentTitleBar
restore_defaults darklyrc Common FloatingTitlebar
restore_defaults kwinrc Effect-better-blur-dx BlurStrength CornerRadius Saturation WindowClasses
restore_defaults kwinrc Effect-wechat-glass-live BackgroundOpacity
if [[ -z $(kreadconfig6 --file kwinrc --group Plugins --key blurEnabled) &&
      -z $(kreadconfig6 --file kwinrc --group Plugins --key better_blur_dxEnabled) ]]; then
    restore_defaults kwinrc Plugins better_blur_dxEnabled blurEnabled
fi

set_key kdeglobals Icons Theme Papirus
set_key kcminputrc Mouse cursorTheme breeze_cursors
set_key kcminputrc Mouse cursorSize 18
for version in 3.0 4.0; do
    dir="gtk-$version"
    mkdir -p "$config/$dir"
    set_key "$dir/settings.ini" Settings gtk-theme-name Darkly
    set_key "$dir/settings.ini" Settings gtk-icon-theme-name Papirus
    set_key "$dir/settings.ini" Settings gtk-cursor-theme-name breeze_cursors
    set_key "$dir/settings.ini" Settings gtk-cursor-theme-size 18
    # colors.css 由 KDE gtkconfig 生成，已有用户样式表保留原样。
    if [[ ! -e $config/$dir/gtk.css && ! -L $config/$dir/gtk.css ]]; then
        printf "%s\n" "@import 'colors.css';" > "$config/$dir/gtk.css"
    fi
done
gsettings set org.gnome.desktop.interface gtk-theme Darkly
gsettings set org.gnome.desktop.interface icon-theme Papirus
gsettings set org.gnome.desktop.interface cursor-theme breeze_cursors
gsettings set org.gnome.desktop.interface cursor-size 18

desktop=noctalia-desktop/default/settings.conf
mkdir -p "$config/${desktop%/*}"
set_key "$desktop" Desktop FollowNoctaliaTheme true
set_key "$desktop" Desktop DesktopIconSize 32
set_key "$desktop" Desktop FgColor '#ffffffff'
set_key "$desktop" Desktop LabelBackdrop halo
set_key "$desktop" Desktop LabelHaloRadius 1
set_key "$desktop" Desktop LabelHaloStrength 90
set_key "$desktop" System FallbackIconThemeName Papirus

python3 "$repo_dir/scripts/theme-config.py"
if fcitx5-remote --check >/dev/null 2>&1; then
    busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 ReloadAddonConfig s classicui
fi
if command -v noctalia >/dev/null; then
    noctalia config validate
    if timeout 3s noctalia msg theme-mode-get >/dev/null 2>&1; then
        noctalia msg config-reload
    fi
fi
if systemctl --user is-active --quiet graphical-session.target; then
    systemctl --user start theme-sync.service
else
    echo '下次图形登录时由 theme-sync.service 恢复亮暗模式。'
fi
