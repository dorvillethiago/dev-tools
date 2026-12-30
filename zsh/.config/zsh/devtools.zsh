# Loaded from ~/.zshrc.local or ~/.zshrc
# Plain `tmux` opens the project picker. With arguments it is the normal tmux.
tmux() {
    if (( $# == 0 )) && [[ -t 0 && -t 1 ]] && (( $+commands[t] && $+commands[fzf] )); then
        t
    else
        command tmux "$@"
    fi
}
