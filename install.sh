#!/bin/sh
# Sets up this computer: checks programs, links the configs.
# Safe to run again. Never overwrites a file;
# it only adds one line to your zsh config.
set -eu
cd "$(dirname "$0")"

# command:Fedora package
packages=""
for item in stow:stow git:git tmux:tmux tmuxp:python3-tmuxp nvim:neovim \
    lazygit:lazygit delta:git-delta gcc:gcc rg:ripgrep fd:fd-find \
    tree-sitter:tree-sitter-cli fzf:fzf gh:gh; do
    command -v "${item%%:*}" >/dev/null || packages="$packages ${item#*:}"
done
[ -z "$packages" ] || echo "Missing programs. On Fedora: sudo dnf install$packages"
if command -v gh >/dev/null && ! gh extension list 2>/dev/null | grep -q gh-dash; then
    echo "Missing: gh-dash. Sign in with: gh auth login, then: gh extension install dlvhdr/gh-dash"
fi
if [ -x /usr/bin/python3 ] && ! /usr/bin/python3 -c 'import yaml' 2>/dev/null; then
    echo "Missing: PyYAML, for saving sessions. On Fedora: sudo dnf install python3-pyyaml"
fi
if command -v fc-list >/dev/null && ! fc-list | grep -q "Nerd Font"; then
    echo "Missing: a Nerd Font, for the rounded tab in tmux and the icons in Neovim"
fi
command -v stow >/dev/null || { echo "Install stow, then run this again."; exit 1; }

mkdir -p "$HOME/.config"
if ! stow --no-folding --restow -d "$PWD" -t "$HOME" bin nvim tmux lazygit zsh; then
    echo "Nothing was linked. Move the files named above out of the way, then run this again."
    exit 1
fi
echo "Configs linked."

# Load the zsh part: from .zshrc.local when .zshrc reads it, else from .zshrc
if ! grep -qs '^[^#]*devtools\.zsh' "$HOME/.zshrc.local" "$HOME/.zshrc"; then
    rc=.zshrc
    ! grep -qs '^[^#]*\.zshrc\.local' "$HOME/.zshrc" || rc=.zshrc.local
    printf '\n# Plain `tmux` opens the project picker (dev-tools repo)\nsource ~/.config/zsh/devtools.zsh\n' >> "$HOME/$rc"
    echo "Added a line to ~/$rc that loads devtools.zsh. Open a new terminal to use it."
fi

echo "Done."
