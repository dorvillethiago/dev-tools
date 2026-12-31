#!/bin/sh
# Tests the installer, the tmux keys and the project picker by pressing keys in a
# real tmux. Each case has its own home folder and tmux servers, so your sessions
# and projects are not touched. All run at once: tests/run.sh, or some: tests/run.sh delete
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
cases="install save update delete close open new edit github footer merge replace quotes accent"

if [ "${1:-}" != --case ]; then
    [ $# -gt 0 ] || set -- $cases
    logs=$(mktemp -d /tmp/devtools-test.XXXXXX)
    for c in "$@"; do
        { "$0" --case "$c" >"$logs/$c" 2>&1 && touch "$logs/$c.ok" || true; } &
    done
    wait
    failed=0
    for c in "$@"; do
        if [ -e "$logs/$c.ok" ]; then echo "ok    $c"; else
            echo "FAIL  $c"
            sed 's/^/      /' "$logs/$c"
            failed=1
        fi
    done
    rm -r "$logs"
    exit "$failed"
fi

# One case. The inner tmux is the one tested; the outer one shows it, to read the screen
dir=$(mktemp -d /tmp/devtools-test.XXXXXX)
sockets=$dir/tmux-$(id -u)
finish() { # by socket path, so it can never reach another tmux server
    for s in default outer; do tmux -S "$sockets/$s" kill-server 2>/dev/null || true; done
    # Programs that are still closing can write a last file
    rm -rf "$dir" 2>/dev/null || { sleep 1; rm -rf "$dir"; }
}
trap finish EXIT
unset TMUX TMUX_PANE XDG_CONFIG_HOME KITTY_WINDOW_ID
mkdir -p "$dir/bin" "$dir/home/.config/tmuxp"
export HOME="$dir/home" TMUX_TMPDIR="$dir" PATH="$dir/bin:/usr/bin:/bin" SHELL=/bin/sh LANG=C.UTF-8 TERM=xterm-256color
cd "$HOME"
projects=$HOME/.config/tmuxp

screen() { tmux -S "$sockets/outer" capture-pane -p -t test; }
press() { tmux -S "$sockets/outer" send-keys -t test "$@"; }
type_text() { tmux -S "$sockets/outer" send-keys -t test -l "$1"; }
fail() { echo "FAILED: $1"; screen 2>/dev/null | grep . || true; exit 1; }
see() { # pattern: waits up to 10 seconds for it
    tries=0
    until screen | grep -qE -- "$1"; do
        tries=$((tries + 1))
        [ "$tries" -lt 100 ] || fail "never saw: $1"
        sleep 0.1
    done
}
gone() { # pattern
    tries=0
    while screen | grep -qE -- "$1"; do
        tries=$((tries + 1))
        [ "$tries" -lt 100 ] || fail "still there: $1"
        sleep 0.1
    done
}
exists() { [ -e "$1" ] || fail "missing: $1"; }
missing() { [ ! -e "$1" ] || fail "should not exist: $1"; }
project() { # name, window
    printf 'session_name: %s\nwindows:\n  - window_name: %s\n    panes:\n      - blank\n' "$1" "$2" > "$projects/$1.yaml"
}
start() { # sessions "here" (attached) and "my app"
    "$repo/install.sh" </dev/null >/dev/null
    tmux -f "$HOME/.config/tmux/tmux.conf" new-session -d -s 'my app' -n other sh
    tmux new-session -d -s here -n work sh
    tmux -L outer -f /dev/null new-session -d -s test -x 110 -y 36 'env -u TMUX tmux attach -t here'
    see ' here '
}
prefix() { # key
    press C-Space
    see 'all keys'
    sleep 0.2
    press "$1"
}
picker() { prefix t; see 'ctrl-n new'; see '● my app'; }

case "$2" in
install)
    touch .zshrc
    "$repo/install.sh" </dev/null
    "$repo/install.sh" </dev/null
    [ "$(grep -c '^source.*devtools.zsh' .zshrc)" = 1 ] || fail 'the zsh line is not there exactly once'
    for f in .local/bin/t .local/bin/tmux-save .local/bin/tmux-hints .config/tmux/tmux.conf .config/nvim/init.lua; do exists "$f"; done
    stow -D -d "$repo" -t "$HOME" bin nvim tmux lazygit zsh
    missing .local/bin/t
    # A file in the way is kept, and nothing is linked
    mkdir -p .config/lazygit
    echo mine > .config/lazygit/config.yml
    ! "$repo/install.sh" </dev/null || fail 'installed over an existing file'
    [ "$(cat .config/lazygit/config.yml)" = mine ] || fail 'changed an existing file'
    missing .local/bin/t
    ;;
save)
    start
    tmux split-window -t here 'sleep 9999'
    prefix S
    see 'Saved here'
    grep -q 'sleep 9999' "$projects/here.yaml" || fail 'the running command is not saved'
    picker
    see '▌ ● here +here · work'
    see '● my app +not saved'
    press Down
    see 'ctrl-s save'
    press C-s
    see '● my app +other'
    exists "$projects/my app.yaml"
    ;;
update)
    project here old
    start
    picker
    see 'ctrl-u update'
    press C-s # only for sessions that are not saved
    sleep 0.7
    see 'ctrl-u update'
    missing "$projects/here.yaml.bak"
    press C-u
    see 'new +work'
    see 'removed +old'
    press n
    see 'ctrl-u update'
    missing "$projects/here.yaml.bak"
    press C-u
    see 'y to update'
    press y
    see 'ctrl-u update'
    grep -q 'window_name: work' "$projects/here.yaml" || fail 'not updated'
    grep -q 'window_name: old' "$projects/here.yaml.bak" || fail 'no backup'
    ;;
merge) # an update keeps what was written by hand
    cat > "$projects/here.yaml" <<'EOF'
# My project
session_name: here
start_directory: ~/
windows:
  # The main one
  - window_name: work
    focus: true
    panes:
      # Typed but not run
      - shell_command:
          - cmd: make test
            enter: false
  - window_name: split
    panes:
      - blank
  # Not open any more
  - window_name: old
    panes:
      - blank
# After the windows
environment:
  A: b
EOF
    cp "$projects/here.yaml" before
    start
    tmux new-window -d -t here -n split sh
    tmux split-window -d -t here:split sh
    tmux new-window -d -t here -n logs 'sleep 9999'
    prefix S
    see 'kept +work'
    see 'changed +split'
    see 'new +logs'
    see 'removed +old'
    press y
    see 'Saved here'
    f=$projects/here.yaml
    cat "$f"
    [ "$(sed -n 1,12p "$f")" = "$(sed -n 1,12p before)" ] || fail 'the kept part changed'
    [ "$(tail -n 3 "$f")" = "$(tail -n 3 before)" ] || fail 'the part after the windows changed'
    ! grep -q 'old\|Not open' "$f" || fail 'the closed window is still there'
    grep -q 'sleep 9999' "$f" || fail 'the new window is not saved'
    cmp before "$f.bak"
    # Nothing new: the file and its backup stay
    cp "$f" merged
    .local/bin/tmux-save here "$f"
    cmp merged "$f"
    cmp before "$f.bak"
    # It still loads
    tmux kill-session -t here
    tmuxp load -d -y "$f"
    [ "$(tmux list-windows -t =here -F '#W' | paste -sd ' ' -)" = 'work split logs' ] || fail 'loaded other windows'
    ;;
replace)
    project here work
    echo '# a comment' >> "$projects/here.yaml"
    start
    prefix S
    see 'kept +work'
    press r
    see 'Saved here'
    ! grep -q comment "$projects/here.yaml" || fail 'did not start over'
    grep -q comment "$projects/here.yaml.bak" || fail 'no backup'
    # Files laid out in another way are replaced as a whole, and the plan says so
    for text in '{session_name: here, windows: [{window_name: work, panes: [blank]}]}' 'session_name: here' 'a: [broken'; do
        echo "$text" > other.yaml
        .local/bin/tmux-save --plan here other.yaml
        .local/bin/tmux-save --plan here other.yaml | grep -qE '^(changed +work|replaced)' || fail "wrong plan for: $text"
        [ "$(cat other.yaml)" = "$text" ] || fail 'the plan changed the file'
        .local/bin/tmux-save here other.yaml
        grep -q 'window_name: work' other.yaml || fail "not saved over: $text"
    done
    ;;
quotes) # a saved command gets the same arguments when it is opened again
    # No exec in it: its own arguments must stay readable while it runs
    printf '#!/bin/sh\nprintf "[%%s]" "$@" >> "$HOME/args"\necho >> "$HOME/args"\nsleep 9999\n' > "$dir/bin/show"
    chmod +x "$dir/bin/show"
    ran() { # times
        tries=0
        until [ "$(grep -c . args 2>/dev/null)" = "$1" ]; do
            tries=$((tries + 1))
            [ "$tries" -lt 100 ] || fail "show did not run $1 times"
            sleep 0.1
        done
    }
    start
    tmux new-window -d -t here -n args sh
    tmux send-keys -t here:args "show 'my notes.md' 'a;b' '\$HOME \${HOME}' 'x & y' \"it's\" ''" Enter
    ran 1
    .local/bin/tmux-save here "$projects/here.yaml"
    tmux kill-session -t =here
    tmuxp load -d -y "$projects/here.yaml"
    ran 2
    cat args
    [ "$(sed -n 1p args)" = "[my notes.md][a;b][\$HOME \${HOME}][x & y][it's][]" ] || fail 'the test typed other arguments'
    [ "$(sed -n 1p args)" = "$(sed -n 2p args)" ] || fail 'opened with other arguments'
    ;;
delete)
    project 'my app' x
    start
    picker
    press Down
    see 'ctrl-d delete'
    for answer in '' y my 'my app 2'; do
        press C-d
        see 'Type its name'
        type_text "$answer"
        press Enter
        see 'ctrl-d delete'
        exists "$projects/my app.yaml"
    done
    press C-d
    see 'Type its name'
    type_text 'my app'
    press Enter
    see '● my app +not saved'
    missing "$projects/my app.yaml"
    exists "$projects/my app.yaml.bak"
    tmux has-session -t '=my app' || fail 'the session was closed'
    ;;
close)
    start
    picker
    press Down
    see '▌ ● my app'
    press C-x
    see 'y to close'
    press n
    see '● my app'
    tmux has-session -t '=my app' || fail 'closed without a yes'
    press C-x
    see 'y to close'
    press y
    see 'ctrl-n new'
    gone 'my app'
    ! tmux has-session -t '=my app' 2>/dev/null || fail 'still running'
    ;;
open)
    project closed first
    start
    picker
    type_text closed
    see '▌ ○ closed'
    press Enter
    see 'first.* closed '
    ;;
new)
    start
    picker
    type_text fresh.one
    see 'fresh.one'
    press C-n
    see ' fresh_one '
    tmux has-session -t =fresh_one
    ;;
edit)
    project here old
    start
    tmux set-environment -g EDITOR less
    picker
    see 'ctrl-e edit'
    press C-e
    see 'session_name: here'
    ;;
github)
    printf '#!/bin/sh\necho "ran gh $*"\nexec cat\n' > "$dir/bin/gh"
    chmod +x "$dir/bin/gh"
    start
    prefix g
    see 'ran gh dash'
    ;;
footer)
    project closed x
    start
    picker
    see 'ctrl-n new  ctrl-s save  ctrl-x close +│'
    press Up
    see 'ctrl-n new  ctrl-e edit  ctrl-d delete +│'
    type_text nothing
    see 'ctrl-n new +│'
    ;;
accent) # cyan, or the color a theme sets in ~/.cache/theme/tmux.conf
    colors() { tmux -S "$sockets/outer" capture-pane -e -p -t test; }
    painted() { # color as the screen has it, text after it
        colors | grep -qE "$(printf '\033')\[([0-9;]*;)?$1m[^$(printf '\033')]*$2" || { colors | cat -v; fail "$2 is not in color $1"; }
    }
    start
    painted 36 here
    prefix t
    see '● my app'
    painted 36 ●
    press Escape
    gone '● my app'
    mkdir -p .cache/theme
    echo 'set -g @accent 88' > .cache/theme/tmux.conf
    prefix r
    see Reloaded
    painted '38;5;88' Reloaded
    gone Reloaded
    painted '38;5;88' here
    press C-Space
    see 'all keys'
    painted '38;5;88' Keys
    painted '38;5;88' '    t'
    press t
    see '● my app'
    painted '38;5;88' Projects
    painted '38;5;88' ●
    press C-x
    see 'y to close'
    painted '38;5;88' here
    # From a plain terminal, before tmux runs
    tmux kill-server
    project closed first
    sleep 0.5
    tmux -L outer -f /dev/null new-session -d -s test -x 110 -y 36 'env -u TMUX ~/.local/bin/t'
    see '○ closed'
    painted '38;5;88' Projects
    ;;
*) fail "no such case: $2" ;;
esac
