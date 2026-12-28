#!/usr/bin/env bash
# 用隔离的 KDE 和 Noctalia 状态测试同步，避免修改当前桌面或通知真实终端。
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME=$tmp XDG_STATE_HOME=$tmp/state PATH="$tmp:$PATH"
mode=$XDG_STATE_HOME/theme/mode
auto=${mode%/*}/auto

# 用真实模板和 Kitty 配置核对聚焦、失焦两种状态的背景色和 Alpha。
if command -v kitty >/dev/null && command -v noctalia >/dev/null; then
    (
        export XDG_CONFIG_HOME="$tmp/config" XDG_RUNTIME_DIR="$tmp" XDG_CURRENT_DESKTOP=umbriel
        export GSETTINGS_BACKEND=memory
        export KITTY_CONFIG_DIRECTORY="$root/user/kitty/.config/kitty"
        template="$root/de-wm/theme/.config/noctalia/templates/umbriel.toml.in"
        mkdir -p "${mode%/*}"
        for variant in light dark; do
            echo "$variant" > "$mode"
            noctalia theme /usr/share/noctalia/assets/noctalia-wallpaper.png \
                --default-mode "$variant" -r "$template:$tmp/umbriel.toml"
            kitty +runpy '
import os, tomllib
from kitty.config import load_config
opts = load_config(os.path.join(os.environ["KITTY_CONFIG_DIRECTORY"], "kitty.conf"))
bg = opts.background
rgba = f"#{bg.red:02x}{bg.green:02x}{bg.blue:02x}{round(255 * opts.background_opacity):02x}"
with open(os.path.expanduser("~/umbriel.toml"), "rb") as f:
    rules = tomllib.load(f)["window_rule"]
rule = next(r for r in rules if r["match"]["app_id"] == "^kitty$")
for key in ("title_bar_background", "title_bar_background_unfocused"):
    assert rule[key].lower() == rgba, (key, rule[key], rgba)
'
        done
        unlink "$mode"
    )
fi

sed 's|^backend=/usr/bin/darkly-theme$|backend=$HOME/backend|' \
    "$root/de-wm/theme/.local/bin/darkly-theme" > "$tmp/darkly-theme"
grep -q '^backend=\$HOME/backend$' "$tmp/darkly-theme"

cat > "$tmp/backend" <<'BACKEND'
#!/usr/bin/env bash
set -eu
file=$XDG_STATE_HOME/theme/mode
case $1 in
    light|dark) sleep 0.03 ;;
    status) cat "$file"; exit ;;
    *) exit 1 ;;
esac
[[ ! -e $HOME/fail ]] || exit 2
echo "$1" >> "$HOME/writes"
echo "$1" > "$file"
BACKEND
cat > "$tmp/date" <<'DATE'
#!/usr/bin/env bash
exec /usr/bin/date --date="$TEST_UTC UTC" "$@"
DATE
cat > "$tmp/systemctl" <<'SYSTEMCTL'
#!/usr/bin/env bash
[[ $* == '--user start darkly-auto.timer' && ! -e $HOME/timer-fail ]] || exit 1
touch "$HOME/timer-started"
SYSTEMCTL
cat > "$tmp/noctalia" <<'SHELL'
#!/usr/bin/env bash
set -eu
[[ $1 == msg && -f $HOME/shell ]] || exit 1
case $2 in
    theme-mode-get) cat "$HOME/shell" ;;
    theme-mode-set)
        echo "$3" >> "$HOME/sends"
        echo "$3" > "$HOME/shell" ;;
    templates-apply) touch "$HOME/rendered" ;;
    *) exit 1 ;;
esac
SHELL
printf '%s\n' '#!/bin/sh' 'cat "$HOME/kde"' > "$tmp/kreadconfig6"
chmod +x "$tmp"/{darkly-theme,backend,noctalia,kreadconfig6,date,systemctl}
for stub in pkill notify-send gsettings; do ln -s /usr/bin/true "$tmp/$stub"; done
export TZ=UTC TEST_UTC='07:59'

# 外壳缺席时保留登录模式，启动后按保存值显式设置。
darkly-theme apply
[[ $(<"$mode") == light ]]
darkly-theme --quiet toggle
echo light > "$tmp/shell"
darkly-theme --quiet --noctalia-started
[[ $(<"$tmp/shell") == dark ]]
NOCTALIA_THEME_MODE=dark darkly-theme --from-noctalia
NOCTALIA_THEME_MODE=light darkly-theme --from-noctalia
[[ $(wc -l < "$tmp/writes") == 2 && $(wc -l < "$tmp/sends") == 1 ]]

# 外壳回调、KDE 配色、无关写入与失败重试。
echo light > "$tmp/shell"
NOCTALIA_THEME_MODE=light darkly-theme --from-noctalia
[[ $(<"$mode") == light ]]
echo Layan > "$tmp/kde"
darkly-theme --from-kde
darkly-theme --from-kde
echo Other > "$tmp/kde"
darkly-theme --from-kde
[[ $(<"$mode") == dark && $(<"$tmp/shell") == dark ]]
[[ $(wc -l < "$tmp/writes") == 4 && $(wc -l < "$tmp/sends") == 2 ]]
darkly-theme apply
[[ -f $tmp/rendered ]]
touch "$tmp/fail"
if darkly-theme light; then exit 1; fi
[[ $(<"$tmp/shell") == dark ]]
unlink "$tmp/fail"

# 暗色进入自动模式时仍是夜间。重复回调与过期事件应保留自动模式。
touch "$tmp/timer-fail"
if darkly-theme --quiet auto; then exit 1; fi
[[ ! -f $auto ]]
unlink "$tmp/timer-fail"
darkly-theme --quiet toggle
[[ -f $auto && -f $tmp/timer-started && $(<"$mode") == dark ]]
[[ $(darkly-theme status) == *auto* ]]
before=$(wc -l < "$tmp/writes")
echo Layan > "$tmp/kde"
darkly-theme --from-kde
NOCTALIA_THEME_MODE=dark darkly-theme --from-noctalia
NOCTALIA_THEME_MODE=light darkly-theme --from-noctalia
darkly-theme --from-timer
[[ -f $auto && $(wc -l < "$tmp/writes") == "$before" ]]

# 08 和 09 必须按十进制解释。检查每个边界以及外壳实际收到的颜色。
check_time() {
    TEST_UTC=$1 darkly-theme --from-timer
    [[ -f $auto && $(<"$mode") == "$2" && $(<"$tmp/shell") == "$2" ]]
}
check_time 08:00 light
check_time 08:01 light
check_time 09:00 light
check_time 19:59 light
check_time 20:00 dark
check_time 20:01 dark
check_time 00:00 dark
check_time 07:59 dark
TZ=Asia/Tokyo check_time 07:59 light

# 重新登录和外壳重新启动时根据当时的本地时间恢复。
darkly-theme apply
[[ -f $auto && $(<"$mode") == dark && $(<"$tmp/shell") == dark ]]
TEST_UTC=12:00 darkly-theme --noctalia-started
[[ -f $auto && $(<"$mode") == light && $(<"$tmp/shell") == light ]]
touch "$tmp/fail"
if darkly-theme dark; then exit 1; fi
[[ -f $auto && $(<"$mode") == light ]]
unlink "$tmp/fail"

# 即使颜色相同，自动模式的下一项也是固定亮色。定时任务不修改手动选择。
darkly-theme --quiet toggle
[[ ! -f $auto && $(<"$mode") == light ]]
before=$(wc -l < "$tmp/writes")
darkly-theme --from-timer
[[ $(wc -l < "$tmp/writes") == "$before" && $(<"$mode") == light ]]

# 用户在 KDE 或 Noctalia 中选择另一种配色时退出自动模式。
darkly-theme --quiet auto
echo LayanLight > "$tmp/kde"
darkly-theme --from-kde
[[ ! -f $auto && $(<"$mode") == light ]]
TEST_UTC=12:00 darkly-theme --quiet auto
echo dark > "$tmp/shell"
NOCTALIA_THEME_MODE=dark darkly-theme --from-noctalia
[[ ! -f $auto && $(<"$mode") == dark ]]

# 三次并发切换必须回到原模式。
darkly-theme --quiet toggle & first=$!
darkly-theme --quiet toggle & second=$!
darkly-theme --quiet toggle & third=$!
wait "$first"
wait "$second"
wait "$third"
[[ ! -f $auto && $(<"$mode") == dark && $(<"$tmp/shell") == dark ]]
echo '亮暗同步与自动模式测试通过。'
