-- ~/.config/nvim/lua/config/which-key.lua
-- ============================================
-- WHICH-KEY: Keybinding hints
-- ============================================

require("which-key").setup({
  preset = "modern",
  delay = 500,  -- Delay before showing (ms)
  icons = {
    breadcrumb = "»",
    separator = "→",
    group = "+",
  },
  win = {
    border = "rounded",
    padding = { 1, 2 },
  },
})

-- Register keybinding groups (which-key auto-discovers the rest)
require("which-key").add({
  -- Groups
  { "<leader>h",        group = "Git Hunks",     icon = { icon = "󰊢", color = "orange" } },
  { "<leader>a",        group = "AI",            icon = { icon = "󰚩", color = "purple" } },
  { "<leader>t",        group = "Theme",         icon = { icon = "󰏘", color = "cyan" } },
  { "<leader>r",        group = "Refactor",      icon = { icon = "󰑕", color = "yellow" } },
  { "<leader>c",        group = "Code",          icon = { icon = "󰅱", color = "azure" } },
  { "<leader>s",        group = "Search/Replace", icon = { icon = "󰛔", color = "blue" } },
  { "<leader>sr",       desc = "Search & replace (Spectre)", icon = { icon = "󰛔", color = "blue" } },
  { "<leader>sw",       desc = "Search word (Spectre)",      icon = { icon = "󰛔", color = "blue" } },
  { "<leader>w",        group = "Window/Splits", icon = { icon = "󰕮", color = "grey" } },
  { "<leader>x",        group = "Session",       icon = { icon = "󰆓", color = "cyan" } },
  -- Standalone
  { "<leader>f",        desc = "Find files",             icon = { icon = "󰍉", color = "blue" } },
  { "<leader>g",        desc = "Grep project",           icon = { icon = "󰛔", color = "yellow" } },
  { "<leader>l",        desc = "Trouble (project)",      icon = { icon = "󰝤", color = "red" } },
  { "<leader>L",        desc = "Trouble (buffer)",       icon = { icon = "󰝤", color = "orange" } },
  { "<leader>m",        desc = "Move lines (sticky)",    icon = { icon = "󰜮", color = "green" } },
  { "<leader>n",        desc = "Declarations (sticky)",  icon = { icon = "󰜮", color = "azure" } },
  { "<leader>G",        desc = "LazyGit",                icon = { icon = "", color = "orange" } },
  { "<leader>D",        desc = "Branch diff (open/close)", icon = { icon = "󰦓", color = "orange" } },
  { "<leader>W",        desc = "Switch worktree",        icon = { icon = "󰙅", color = "cyan" } },
  { "<leader>e",        desc = "Toggle Neo-tree",        icon = { icon = "󰙅", color = "green" } },
  { "<leader>z",        desc = "Zen Mode",               icon = { icon = "󱅻", color = "grey" } },
  { "<leader>q",        desc = "Close file",             icon = { icon = "󰅖", color = "red" } },
  { "<leader><leader>", desc = "Alternate last 2 files", icon = { icon = "󰓁", color = "blue" } },
})
