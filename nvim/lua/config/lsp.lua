local mason = require("mason")
local mason_lspconfig = require("mason-lspconfig")
local tools = require("config.project_tools")
local cmpcfg = require("config.cmp")
local languages = require("config.languages")

-- ============================================================
-- Mason
-- ============================================================

mason.setup()

mason_lspconfig.setup({
  ensure_installed = vim.list_extend({ "biome", "eslint", "lua_ls", "tailwindcss" }, languages.mason_servers()),
  -- Mason prende todo lo que tenga instalado. Estos no: TypeScript lo decide
  -- config/typescript.lua (uno solo por archivo) y rust-analyzer viene de rustup.
  automatic_enable = { exclude = { "ts_ls", "vtsls", "tsgo", "rust_analyzer" } },
})

require("config.typescript").setup(cmpcfg.capabilities)
languages.setup(cmpcfg.capabilities)

-- Tailwind LSP (with cn/cva/clsx support for shadcn/ui)
vim.lsp.config("tailwindcss", {
  capabilities = cmpcfg.capabilities,
  settings = {
    tailwindCSS = {
      experimental = {
        classRegex = {
          { "cn\\(([^)]*)\\)",      "[\"'`]([^\"'`]*).*?[\"'`]" },
          { "cva\\(([^)]*)\\)",     "[\"'`]([^\"'`]*).*?[\"'`]" },
          { "cx\\(([^)]*)\\)",      "[\"'`]([^\"'`]*).*?[\"'`]" },
          { "clsx\\(([^)]*)\\)",    "[\"'`]([^\"'`]*).*?[\"'`]" },
          { "twMerge\\(([^)]*)\\)", "[\"'`]([^\"'`]*).*?[\"'`]" },
        },
      },
    },
  },
})
vim.lsp.enable("tailwindcss")

-- lua_ls: Neovim config aware
vim.lsp.config("lua_ls", {
  capabilities = cmpcfg.capabilities,
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = {
        checkThirdParty = false,
        library = { vim.env.VIMRUNTIME },
      },
      diagnostics = { globals = { "vim" } },
      telemetry = { enable = false },
    },
  },
})
vim.lsp.enable("lua_ls")

-- ============================================================
-- Keymaps comunes — aplican a TODOS los LSP via LspAttach
-- ============================================================

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local bufnr = args.buf
    local nmap = function(keys, fn, desc)
      vim.keymap.set("n", keys, fn, { buffer = bufnr, desc = desc })
    end

    nmap("gd", vim.lsp.buf.definition, "Go to definition")
    nmap("K", vim.lsp.buf.hover, "Hover")
    nmap("<leader>rn", vim.lsp.buf.rename, "Rename")
    nmap("<leader>ca", vim.lsp.buf.code_action, "Code actions")

    nmap("<leader>d", vim.diagnostic.open_float, "Diagnostics")
    nmap("[d", vim.diagnostic.goto_prev, "Prev diagnostic")
    nmap("]d", vim.diagnostic.goto_next, "Next diagnostic")
  end,
})

-- ============================================================
-- Resaltar las otras apariciones del símbolo bajo el cursor
-- ============================================================
-- Aparece al dejar quieto el cursor (updatetime) y se borra al moverlo.

local reference_group = vim.api.nvim_create_augroup("LspReferences", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
  group = reference_group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or not client:supports_method("textDocument/documentHighlight", args.buf) then return end
    -- Con varios servers en el mismo buffer alcanza con registrarlo una vez
    if vim.b[args.buf].lsp_references then return end
    vim.b[args.buf].lsp_references = true

    vim.api.nvim_create_autocmd("CursorHold", {
      group = reference_group,
      buffer = args.buf,
      callback = function()
        local method = "textDocument/documentHighlight"
        if #vim.lsp.get_clients({ bufnr = args.buf, method = method }) > 0 then
          vim.lsp.buf.document_highlight()
        end
      end,
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
      group = reference_group,
      buffer = args.buf,
      callback = vim.lsp.buf.clear_references,
    })
  end,
})

-- ============================================================
-- Biome / ESLint (mutuamente excluyentes)
-- ============================================================
-- Los dos quedan habilitados y cada uno decide por proyecto en su root_dir.
-- Prender y apagar servers globalmente rompía los proyectos ya abiertos.

vim.lsp.config("biome", { capabilities = cmpcfg.capabilities })
vim.lsp.enable("biome")

local eslint_default = vim.lsp.config.eslint

vim.lsp.config("eslint", {
  capabilities = cmpcfg.capabilities,
  settings = { format = false },
  root_dir = function(bufnr, on_dir)
    -- Si el proyecto usa Biome, ESLint no arranca
    if tools.detect(bufnr).use_biome then return end
    eslint_default.root_dir(bufnr, on_dir)
  end,
  before_init = function(params, config)
    eslint_default.before_init(params, config)
    -- Desde ESLint 9 la clase ESLint ya usa flat config. El modo "experimental"
    -- pide FlatESLint, que ESLint 10 eliminó, y el server falla.
    if (tools.package_major("eslint", config.root_dir) or 0) >= 9 then
      config.settings.useESLintClass = true
      config.settings.experimental = { useFlatConfig = false }
    end
  end,
})
vim.lsp.enable("eslint")
