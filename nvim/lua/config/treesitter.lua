-- ~/.config/nvim/lua/config/treesitter.lua
-- ============================================
-- TREESITTER: Syntax highlighting y parsing
-- New nvim-treesitter main branch API
-- ============================================

-- La rama main no activa el highlighting sola: hay que iniciarlo por filetype
vim.api.nvim_create_autocmd("FileType", {
  pattern = {
    "typescript", "typescriptreact", "javascript", "javascriptreact",
    "json", "jsonc", "css", "scss", "html", "yaml", "toml",
    "bash", "sh", "zsh", "python", "rust", "go", "c", "cpp",
  },
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
  end,
})

require("nvim-treesitter").install({
  -- Core
  "lua", "vim", "vimdoc", "query",
  -- Web dev
  "javascript", "typescript", "tsx", "jsx",
  "html", "css", "scss",
  -- Data formats
  "json", "yaml", "toml", "xml",
  -- Documentation
  "markdown", "markdown_inline",
  -- Shell/Config
  "bash", "fish", "dockerfile", "make",
  -- Git
  "git_config", "git_rebase", "gitcommit", "gitignore",
  -- Other languages
  "python", "rust", "go", "c", "cpp",
  -- Misc
  "regex", "comment",
})
