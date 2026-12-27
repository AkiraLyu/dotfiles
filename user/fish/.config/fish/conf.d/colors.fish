# 多个终端共享模式文件。提示符只在值改变后重载配色。
function __sync_darkly_colors --on-event fish_prompt
    set -l theme light
    set -l state_home "$HOME/.local/state"
    if set -q XDG_STATE_HOME; and test -n "$XDG_STATE_HOME"
        set state_home "$XDG_STATE_HOME"
    end
    set -l mode_file "$state_home/theme/mode"
    if test -r "$mode_file"
        read -l saved_theme <"$mode_file"
        if not contains -- "$saved_theme" light dark
            return
        end
        set theme "$saved_theme"
    end
    if test "$__darkly_loaded_mode" = "$theme"
        return
    end
    set -g __darkly_loaded_mode "$theme"
    set -gx TERTHEME "$theme"
    for theme_file in \
        "$HOME/.config/fish/functions/themes/fish_prompt.fish.$theme" \
        "$HOME/.config/fish/conf.d/colors/ls_colors.$theme.fish"
        if test -r "$theme_file"
            source "$theme_file"
        end
    end
end

__sync_darkly_colors
