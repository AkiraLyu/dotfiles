"""只修改 Fcitx5 皮肤和已有 Panel Colorizer 实例的背景色来源。"""

import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

config = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
state = Path(os.getenv("XDG_STATE_HOME") or Path.home() / ".local/state")


def update(path, transform):
    path = path.resolve()
    original = path.read_text() if path.exists() else ""
    result = transform(original)
    if original == result:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        backups = state / "theme/backups"
        backups.mkdir(mode=0o700, parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(
            dir=backups, prefix=path.name + ".", delete=False
        ) as backup:
            backup.write(path.read_bytes())
        print(f"原配置已备份到 {backup.name}")
    with tempfile.NamedTemporaryFile(dir=path.parent, mode="w", delete=False) as new:
        new.write(result)
    os.replace(new.name, path)


def classic_ui(text):
    values = {"Theme": "win11-light", "DarkTheme": "win11-dark", "UseDarkTheme": "True"}
    for key, value in values.items():
        text, count = re.subn(rf"^(?:#[ \t]*)?{key}=.*$", f"{key}={value}", text, flags=re.M)
        if not count:
            text = text.rstrip("\n") + ("\n" if text else "") + f"{key}={value}\n"
    return text


def panel_colors(text):
    # 只识别 Panel Colorizer 的配置组，不依赖显示器名称或面板编号。
    sections = re.split(r"^(\[.+\])$", text, flags=re.M)
    applets = {
        group for group, body in zip(sections[1::2], sections[2::2])
        if "plugin=luisbocanegra.panel.colorizer" in body.splitlines()
    }
    for i in range(1, len(sections), 2):
        group = sections[i]
        suffix = "[Configuration][General]"
        if not group.endswith(suffix) or group.removesuffix(suffix) not in applets:
            continue
        match = re.search(r"^globalSettings=(.+)$", sections[i + 1], re.M)
        if not match:
            continue
        try:
            settings = json.loads(match[1])
            color = settings["panel"]["normal"]["backgroundColor"]
        except (ValueError, TypeError, KeyError):
            print(f"保留无法识别的 Panel Colorizer 设置 {group}", file=sys.stderr)
            continue
        if not isinstance(color, dict) or color.get("sourceType") != 0:
            continue
        if str(color.get("custom")).lower() != "#ffffff":
            continue
        color.update(sourceType=1, systemColor="backgroundColor")
        encoded = json.dumps(settings, ensure_ascii=False, separators=(",", ":"))
        sections[i + 1] = match.string[:match.start(1)] + encoded + match.string[match.end(1):]
    return "".join(sections)


if __name__ == "__main__":
    update(config / "fcitx5/conf/classicui.conf", classic_ui)
    panels = config / "plasma-org.kde.plasma.desktop-appletsrc"
    if panels.exists():
        plasma = subprocess.run(
            ["pgrep", "-u", str(os.getuid()), "-x", "plasmashell"], stdout=subprocess.DEVNULL
        )
        if plasma.returncode == 1:
            update(panels, panel_colors)
        else:
            print("Plasma 正在运行。可在 Niri 或 Umbriel 会话中运行 ./install.sh theme 更新面板背景色。")
