-- Side-by-side review of a whole branch
return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory" },
    keys = {
      {
        "<leader>gv",
        function()
          for _, ref in ipairs({ "origin/development", "origin/HEAD", "origin/main" }) do
            local base = vim.trim(vim.fn.system({ "git", "merge-base", ref, "HEAD" }))
            if vim.v.shell_error == 0 then
              return vim.cmd("DiffviewOpen " .. base)
            end
          end
          vim.cmd("DiffviewOpen --untracked-files=true")
        end,
        desc = "Review Branch (Diffview)",
      },
      -- Diffview leaves new files out when comparing with a commit; this shows them
      { "<leader>gu", "<cmd>DiffviewOpen --untracked-files=true<cr>", desc = "Review Uncommitted (Diffview)" },
      { "<leader>gV", "<cmd>DiffviewClose<cr>", desc = "Close Review" },
    },
  },
}
