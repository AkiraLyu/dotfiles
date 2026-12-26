alias ls="ls -a --color=auto"
alias l="/bin/ls --color=auto"
alias vim=/bin/nvim
alias vi=/bin/vim
alias cat=bat
alias rm='trash-put'
alias cls="printf '\e[H\e[3J'"
if status is-interactive
    abbr --add --command cd -- ... ../..
    abbr --add --command cd -- .... ../../..
end

# scripts
alias snap="~/.local/scripts/backup/btrfs/snapshots.fish create"
alias ec="sq encrypt --for C3A6D775185C8AFA98F2399E2E1C0CF20F1C8FE61241A9275A9B9078D3CFE6C3 --without-signature"
alias de="sq decrypt"
alias gi="~/.local/scripts/dev/git/init-repo.sh"
