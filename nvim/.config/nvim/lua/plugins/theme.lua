-- Tokyo Night, or the "iro" theme when Iro Shell is installed
-- (https://github.com/dorvillethiago/iro-shell)
return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        local ok, iro = pcall(require, "iro")
        vim.cmd.colorscheme(ok and iro.theme() and "iro" or "tokyonight")
      end,
    },
  },
  {
    "folke/snacks.nvim",
    opts = { picker = { win = { list = { wo = { cursorlineopt = "both" } } } } },
  },
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      transparent = true,
      styles = { sidebars = "transparent", floats = "transparent" },
    },
  },
}
