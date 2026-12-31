-- ~/.config/nvim/init.lua
-- ============================================
-- NVIM ZEN + OPENCODE
-- ============================================

-- ============================================
-- 1) CONFIG BASE (antes de plugins)
-- ============================================
require("config.options")
require("config.winbar")
require("config.keymaps")

-- ============================================
-- 2) BOOTSTRAP LAZY.NVIM
-- ============================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
    vim.fn.system({
        "git", "clone", "--filter=blob:none",
        "https://github.com/folke/lazy.nvim.git",
        "--branch=stable",
        lazypath,
    })
end
vim.opt.rtp:prepend(lazypath)

-- ============================================
-- 3) PLUGINS
-- ============================================
require("lazy").setup({
    -- ======================
    -- Navegación / archivos
    -- ======================
    {
        "nvim-neo-tree/neo-tree.nvim",
        branch = "v3.x",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-tree/nvim-web-devicons",
            "MunifTanjim/nui.nvim",
        },
        config = function() require("config.neotree") end,
    },
    {
        "nvim-telescope/telescope.nvim",
        branch = "master",
        dependencies = { "nvim-lua/plenary.nvim" },
        config = function() require("config.telescope") end,
    },

    -- ======================
    -- Markdown
    -- ======================
    {
        "iamcco/markdown-preview.nvim",
        cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
        ft = { "markdown" },
        build = function() vim.fn["mkdp#util#install"]() end,
        keys = {
            { "<leader>M", "<cmd>MarkdownPreviewToggle<cr>", desc = "Markdown preview" },
        },
    },

    -- ======================
    -- LSP / Tooling
    -- ======================
    {
        "williamboman/mason.nvim",
        cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonUninstall" },
    },
    { "williamboman/mason-lspconfig.nvim" },
    { "neovim/nvim-lspconfig" },
    {
        -- Solo se carga si no hay TypeScript 7 (ver config/typescript.lua)
        "pmizio/typescript-tools.nvim",
        dependencies = { "nvim-lua/plenary.nvim", "neovim/nvim-lspconfig" },
        lazy = true,
        config = function() require("config.typescript").setup_typescript_tools() end,
    },
    { "nvim-lua/plenary.nvim" },

    -- ======================
    -- Autocomplete + Snippets
    -- ======================
    { "hrsh7th/nvim-cmp" },
    { "hrsh7th/cmp-nvim-lsp" },
    { "hrsh7th/cmp-path" },
    { "hrsh7th/cmp-buffer" },
    { "hrsh7th/cmp-cmdline" },
    { "L3MON4D3/LuaSnip" },
    { "saadparwaiz1/cmp_luasnip" },
    { "rafamadriz/friendly-snippets" },

    -- ======================
    -- Formatter (el linting lo hacen los LSP de ESLint y Biome)
    -- ======================
    { "stevearc/conform.nvim" },

    -- ======================
    -- UI
    -- ======================
    { "nvim-tree/nvim-web-devicons", lazy = true },
    {
        "zaldih/themery.nvim",
        config = function() require("config.themery") end,
    },
    { "catppuccin/nvim",       name = "catppuccin", lazy = true },
    { "rose-pine/neovim",      name = "rose-pine",  lazy = true },
    { "folke/tokyonight.nvim", lazy = true },
    { "rebelot/kanagawa.nvim", lazy = true },

    -- ======================
    -- Treesitter
    -- ======================
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        build = ":TSUpdate",
        -- Defer parser install check past startup; Neovim's built-in loader
        -- handles the first FileType event via the pre-installed queries.
        event = "BufReadPost",
        config = function() require("config.treesitter") end,
    },
    { "nvim-treesitter/nvim-treesitter-textobjects", branch = "main", event = "VeryLazy" },
    {
        "windwp/nvim-ts-autotag",
        event = "InsertEnter",
        config = function() require("nvim-ts-autotag").setup() end,
    },

    -- ======================
    -- Edición
    -- ======================
    {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        config = function() require("config.autopairs") end,
    },
    {
        "kylechui/nvim-surround",
        event = "VeryLazy",
        config = function() require("nvim-surround").setup() end,
    },
    { "JoosepAlviste/nvim-ts-context-commentstring", lazy = true },
    {
        "numToStr/Comment.nvim",
        event = "VeryLazy",
        config = function() require("config.comment") end,
    },
    {
        "max397574/better-escape.nvim",
        event = "InsertEnter",
        config = function()
            require("better_escape").setup({
                default_mappings = false,
                mappings = { i = { j = { k = "<Esc>" } }, v = { j = { k = "<Esc>" } } },
            })
        end,
    },

    -- ======================
    -- Git
    -- ======================
    {
        "lewis6991/gitsigns.nvim",
        event = "BufReadPre",
        config = function() require("config.gitsigns") end,
    },
    {
        "kdheepak/lazygit.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        cmd = "LazyGit",
        keys = {
            -- No usar <leader>g…: haría esperar a <leader>g (live grep)
            { "<leader>G", "<cmd>LazyGit<cr>", desc = "LazyGit" },
        },
    },
    {
        "sindrets/diffview.nvim",
        cmd = { "DiffviewOpen", "DiffviewFileHistory" },
        keys = {
            { "<leader>D", function() require("config.diffview").toggle() end, desc = "Diff de la rama (abrir/cerrar)" },
        },
        config = function() require("config.diffview") end,
    },

    -- ======================
    -- Utilidades
    -- ======================
    {
        "nvim-pack/nvim-spectre",
        dependencies = { "nvim-lua/plenary.nvim" },
        keys = {
            { "<leader>sr", function() require("spectre").open() end,                              desc = "Search & replace" },
            { "<leader>sw", function() require("spectre").open_visual({ select_word = true }) end, desc = "Search word" },
        },
        config = function() require("spectre").setup() end,
    },
    {
        "folke/todo-comments.nvim",
        event = "VeryLazy",
        dependencies = { "nvim-lua/plenary.nvim" },
        config = function() require("todo-comments").setup({ signs = false }) end,
    },
    { "roobert/tailwindcss-colorizer-cmp.nvim", event = "InsertEnter" },
    {
        "lukas-reineke/indent-blankline.nvim",
        event = "BufReadPre",
        main = "ibl",
        config = function() require("config.indent") end,
    },
    {
        "folke/trouble.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        cmd = "Trouble",
        keys = {
            { "<leader>l", "<cmd>Trouble diagnostics toggle<cr>",              desc = "Trouble (project)" },
            { "<leader>L", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Trouble (buffer)" },
        },
        config = function()
            require("trouble").setup({ use_diagnostic_signs = true })
        end,
    },
    {
        "j-hui/fidget.nvim",
        event = "LspAttach",
        config = function()
            require("fidget").setup({ notification = { window = { winblend = 0 } } })
        end,
    },

    -- ======================
    -- UI extras
    -- ======================
    {
        "folke/zen-mode.nvim",
        cmd = "ZenMode",
        config = function() require("config.zen") end,
    },
    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        config = function() require("config.which-key") end,
    },
    {
        "folke/flash.nvim",
        event = "VeryLazy",
        config = function() require("config.flash") end,
    },

    -- ======================
    -- AI
    -- ======================
    {
        "milanglacier/minuet-ai.nvim",
        dependencies = { "nvim-cmp" },
        config = function() require("config.minuet") end,
    },

    -- ======================
    -- Sessions
    -- ======================
    {
        "folke/persistence.nvim",
        lazy = false,
        config = function() require("config.session") end,
    },
}, {
    rocks = { enabled = false }, -- ningún plugin necesita luarocks
})

-- ============================================
-- 4) MÓDULOS (post-plugins)
-- ============================================
require("config.project_tools")
require("config.cmp")
require("config.typescript")
-- Defer LSP setup to the first buffer so mason-lspconfig.setup(), vim.lsp.config()
-- and vim.lsp.enable() don't run during startup before any file is opened.
vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
    once = true,
    callback = function() require("config.lsp") end,
})
require("config.formatting")
require("config.snippets")
require("config.ui")
require("config.ia")
require("config.filetypes")
require("config.sticky")
require("config.worktrees")

vim.defer_fn(function()
    local ok = pcall(require, "config.textobjects")
    if not ok then
        print("⚠️  Textobjects no pudo cargar (¿falta nvim-treesitter-textobjects?)")
    end
end, 200)
