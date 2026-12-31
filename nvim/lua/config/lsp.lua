local mason = require("mason")
local mason_lspconfig = require("mason-lspconfig")
local tools = require("config.project_tools")
local cmpcfg = require("config.cmp")

-- ============================================================
-- Mason
-- ============================================================

mason.setup()

mason_lspconfig.setup({
  ensure_installed = { "biome", "eslint", "lua_ls", "tailwindcss" }
})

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
-- Biome / ESLint (mutuamente excluyentes)
-- ============================================================
-- Los dos quedan habilitados y cada uno decide por proyecto en su root_dir.
-- Prender y apagar servers globalmente rompía los proyectos ya abiertos.

vim.lsp.config("biome", { capabilities = cmpcfg.capabilities })
vim.lsp.enable("biome")

local eslint_default = vim.lsp.config.eslint

-- Versión mayor de ESLint instalada en el proyecto (nil si no se encuentra)
local function eslint_major(root_dir)
  local pkg = vim.fs.find("node_modules/eslint/package.json", { path = root_dir, upward = true })[1]
  if not pkg then return nil end
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(pkg), "\n"))
  end)
  return ok and tonumber((data.version or ""):match("^(%d+)")) or nil
end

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
    if (eslint_major(config.root_dir) or 0) >= 9 then
      config.settings.useESLintClass = true
      config.settings.experimental = { useFlatConfig = false }
    end
  end,
})
vim.lsp.enable("eslint")
