function theme --description '切换 Darkly 的亮暗配色'
    # 由用户入口同步桌面配色。
    command darkly-theme $argv
    set -l command_status $status

    if test $command_status -eq 0; and contains -- "$argv[-1]" light dark toggle apply
        if functions -q __sync_darkly_colors
            __sync_darkly_colors
        else
            source "$HOME/.config/fish/conf.d/colors.fish"
        end
    end

    return $command_status
end
