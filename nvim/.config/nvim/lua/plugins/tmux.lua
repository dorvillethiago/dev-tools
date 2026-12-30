-- Ctrl+h/j/k/l across Neovim windows and tmux panes
return {
  {
    "christoomey/vim-tmux-navigator",
    cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight" },
    keys = {
      { "<c-h>", "<cmd>TmuxNavigateLeft<cr>", desc = "Left Window or Pane" },
      { "<c-j>", "<cmd>TmuxNavigateDown<cr>", desc = "Lower Window or Pane" },
      { "<c-k>", "<cmd>TmuxNavigateUp<cr>", desc = "Upper Window or Pane" },
      { "<c-l>", "<cmd>TmuxNavigateRight<cr>", desc = "Right Window or Pane" },
    },
  },
}
