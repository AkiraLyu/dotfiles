#!/usr/bin/env bash
# 用隔离的 KDE 和 Noctalia 状态测试同步，避免修改当前桌面或通知真实终端。
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME=$tmp XDG_STATE_HOME=$tmp/state PATH="$tmp:$PATH"
mode=$XDG_STATE_HOME/theme/mode
sed 's|^backend=/usr/bin/darkly-theme$|backend=$HOME/backend|' \
    "$root/de-wm/theme/.local/bin/darkly-theme" > "$tmp/darkly-theme"
grep -q '^backend=\$HOME/backend$' "$tmp/darkly-theme"

cat > "$tmp/backend" <<'BACKEND'
#!/usr/bin/env bash
set -eu
file=$XDG_STATE_HOME/theme/mode
mode=light
if [[ -f $file ]]; then read -r mode < "$file"; fi
case $1 in
    light|dark) mode=$1 ;;
    toggle)
        sleep 0.05
        if [[ $mode == light ]]; then mode=dark; else mode=light; fi ;;
    apply) ;;
    *) exit 1 ;;
esac
[[ ! -e $HOME/fail ]] || exit 2
echo "$mode" >> "$HOME/writes"
echo "$mode" > "$file"
BACKEND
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
chmod +x "$tmp"/{darkly-theme,backend,noctalia,kreadconfig6}
ln -s /usr/bin/true "$tmp/pkill"

# 外壳缺席时保留登录模式，启动后按保存值显式设置。
darkly-theme apply
[[ $(<"$mode") == light ]]
darkly-theme toggle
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

# 两次并发切换必须回到原模式。
darkly-theme toggle & first=$!
darkly-theme toggle & second=$!
wait "$first"
wait "$second"
[[ $(<"$mode") == dark && $(<"$tmp/shell") == dark ]]
echo '亮暗同步测试通过。'
