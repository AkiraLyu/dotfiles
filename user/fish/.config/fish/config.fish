set -g fish_key_bindings fish_vi_key_bindings


# 让用户安装的 darkly-theme 等命令优先于系统版本。
fish_add_path --global --path --move "$HOME/.local/bin"

# The next line updates PATH for the Google Cloud SDK.
if [ -f "$HOME/.local/bin/google-cloud-sdk/path.fish.inc" ]; . "$HOME/.local/bin/google-cloud-sdk/path.fish.inc"; end
