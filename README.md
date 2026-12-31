# dev-tools

Terminal setup: tmux with a project picker, Neovim (LazyVim), lazygit and gh-dash.

![The project picker over Neovim: running sessions, one marked "not saved", and saved projects](docs/picker.png)

- Run `tmux` to pick a project: running sessions and saved ones in one list.
- Save a running session as a project, with its windows, splits, folders and commands.
- Key hints after the tmux prefix, like which-key in Neovim.
- The tmux and lazygit colors come from your terminal theme. With [Iro Shell](https://github.com/dorvillethiago/iro-shell), tmux uses its accent color.

## Install

    git clone https://github.com/dorvillethiago/dev-tools.git ~/dev/dev-tools
    ~/dev/dev-tools/install.sh

The installer lists missing programs and links the configs into your home folder
with GNU Stow, so keep the cloned folder. It never overwrites a file, and only adds
one line to your zsh config (`.zshrc.local` if your `.zshrc` reads it, else `.zshrc`).

It is made for Linux with zsh, and names Fedora packages; elsewhere, install the same
programs your own way. You also need a [Nerd Font](https://www.nerdfonts.com).
Older versions of tmux and fzf lack some of the options used here. Tested with
tmux 3.8, fzf 0.75 and Neovim 0.13.

## Projects

`t`, or plain `tmux`, opens the picker. To add a project, set up a session the way you
want it and press `Ctrl+Space` `S`. Press it again later to update the project; it shows
what would change, and asks first.

An update keeps a window's text in the file, with your comments, when the window has the
same name and number of panes. So a new command or pane size in such a window is not
picked up: press `r` instead of `y` to save every window again, which drops comments.

Updating or deleting a project keeps the old file next to it, as `.yaml.bak`.

**Check for secrets before you share a project file.** Saving records the full command each
pane runs, so a password or token typed on the command line ends up in the file, and in its
`.bak`. The files stay on your computer unless you copy them somewhere.

The picker lists the session you are in first, marked `here`. A running session without
a project is marked `not saved`. The mark does not track later changes to the session.

Projects are [tmuxp](https://tmuxp.git-pull.com) layouts in `~/.config/tmuxp/`, so you
can also write them by hand:

```yaml
session_name: my-app
start_directory: ~/dev/my-app
windows:
  - window_name: editor
    focus: true
    panes:
      - nvim
  - window_name: git
    panes:
      - lazygit
```

## GitHub

`Ctrl+Space` `g` opens [gh-dash](https://gh-dash.dev), a dashboard of your pull requests
and issues. Install it once with `gh auth login` and `gh extension install dlvhdr/gh-dash`.

It works without a config. Your own goes in `~/.config/gh-dash/config.yml`, which this
repo leaves alone, for example:

```yaml
prSections:
  - title: Mine
    filters: is:open author:@me archived:false
  - title: To review
    filters: is:open review-requested:@me archived:false
issuesSections:
  - title: Assigned
    filters: is:open assignee:@me archived:false
pager:
  diff: delta
```

If a command named `ghd` exists, the key runs that instead, so you can wrap gh-dash
with your own theme.

## Keys

The tmux prefix is `Ctrl+Space` or `Ctrl+b`. It shows the key hints; the next key does its job.
To change the hints, edit `bin/.local/bin/tmux-hints`.

![The key hints in a corner of the terminal](docs/hints.png)

The screenshots use the [Iro Shell](https://github.com/dorvillethiago/iro-shell) colors;
yours follow your terminal, and Neovim uses Tokyo Night.

| tmux | Does |
|---|---|
| `Ctrl+Space` `t` | Pick a project |
| `Ctrl+Space` `S` | Save this session as a project, or update it |
| `Ctrl+x` in that list | Close the highlighted session |
| `Ctrl+n` in that list | New session, named after the search text |
| `Ctrl+s` in that list | Save the highlighted session as a project |
| `Ctrl+u` in that list | Update the saved project to what is open now |
| `Ctrl+e` in that list | Edit the saved project |
| `Ctrl+d` in that list | Delete the saved project, after typing its name; a running session stays open |
| `Ctrl+Space` `g` | GitHub dashboard |
| `Ctrl+Space` `c` / `1` `2` | New window / go to window |
| `Ctrl+Space` <code>&#124;</code> / `-` | Split beside / below |
| `Ctrl+h/j/k/l` | Move between panes and Neovim windows |
| `Ctrl+Space` `s` / `w` | List of sessions / windows |
| `Ctrl+Space` `d` | Leave, everything keeps running |
| `Ctrl+Space` `r` | Reload the config |

| Neovim | Does |
|---|---|
| `Space` | Menu |
| `Space` `e` | File tree |
| `Space` `Space` | Find a file |
| `Space` `g` `v` | Review the branch (without new, unadded files) |
| `Space` `g` `u` | Review uncommitted work, with new files |
| `Space` `g` `V` | Close the review |
| `Space` `g` `g` | lazygit |

## Uninstall

    cd ~/dev/dev-tools
    stow -D -t ~ bin nvim tmux lazygit zsh

Then remove the line that loads `devtools.zsh` from `~/.zshrc.local` or `~/.zshrc`.
Your projects in `~/.config/tmuxp/` stay.

## License

[MIT](LICENSE), except `nvim/`, which is based on the
[LazyVim starter](https://github.com/LazyVim/starter) and keeps its
[Apache 2.0 license](nvim/.config/nvim/LICENSE).
