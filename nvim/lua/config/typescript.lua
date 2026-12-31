-- ~/.config/nvim/lua/config/typescript.lua
-- ============================================
-- TYPESCRIPT: un solo server por buffer
-- ============================================
-- TypeScript 7 trae un server nativo (tsc --lsp) que usa mucha menos memoria
-- que tsserver. Para cada archivo se elige, en este orden:
--   1. el typescript del proyecto, si es versión 7 o más
--   2. una copia propia de Neovim (se instala con :TsNativeInstall)
--   3. si no hay ninguno, typescript-tools, que usa tsserver
-- Para usar siempre typescript-tools: vim.g.typescript_native en options.lua

local tools = require("config.project_tools")

local M = {}

-- Copia aparte: no pisa el typescript@5 global que necesita tsserver
local native_dir = vim.fn.stdpath("data") .. "/ts7"

-- Devuelve el tsc nativo que corresponde al buffer, o nil si toca typescript-tools
local function native_tsc(bufnr)
  if vim.g.typescript_native == false then return nil end

  local major, pkg_dir = tools.package_major("typescript", vim.api.nvim_buf_get_name(bufnr))
  if major and major >= 7 then return pkg_dir .. "/bin/tsc" end

  local own = native_dir .. "/node_modules/typescript/bin/tsc"
  if vim.uv.fs_stat(own) then return own end

  vim.notify_once("Falta TypeScript 7 (:TsNativeInstall). Uso typescript-tools.")
  return nil
end

-- Los dos servers preguntan acá. La respuesta queda fija por buffer: si cambiara
-- con el archivo abierto (por ejemplo al instalar TypeScript 7) quedarían los dos.
local function uses_native(bufnr)
  if vim.b[bufnr].typescript_tsc == nil then
    vim.b[bufnr].typescript_tsc = native_tsc(bufnr) or false
  end
  return vim.b[bufnr].typescript_tsc
end

function M.setup(capabilities)
  local default_root_dir = vim.lsp.config.tsgo.root_dir
  local tsc_by_root = {}

  vim.lsp.config("tsgo", {
    capabilities = capabilities,
    root_dir = function(bufnr, on_dir)
      local tsc = uses_native(bufnr)
      if not tsc then
        -- Recién acá se carga typescript-tools; su setup lo prende en este buffer
        vim.schedule(function() require("lazy").load({ plugins = { "typescript-tools.nvim" } }) end)
        return
      end
      default_root_dir(bufnr, function(root)
        tsc_by_root[root] = tsc_by_root[root] or tsc
        on_dir(root)
      end)
    end,
    cmd = function(dispatchers, config)
      return vim.lsp.rpc.start(
        { tsc_by_root[config.root_dir], "--lsp", "--stdio" }, dispatchers, { cwd = config.root_dir })
    end,
  })
  vim.lsp.enable("tsgo")
end

function M.setup_typescript_tools()
  require("typescript-tools").setup({
    capabilities = require("config.cmp").capabilities,
    root_dir = function(bufnr, on_dir)
      if uses_native(bufnr) then return end
      on_dir(require("typescript-tools.utils").get_root_dir(bufnr))
    end,
  })
end

vim.api.nvim_create_user_command("TsNativeInstall", function()
  if vim.fn.executable("npm") == 0 then
    vim.notify("No encontré npm en el PATH", vim.log.levels.ERROR)
    return
  end
  vim.notify("Instalando TypeScript 7...")
  local cmd = { "npm", "install", "--no-audit", "--no-fund", "--prefix", native_dir, "typescript@7" }
  vim.system(cmd, { text = true }, vim.schedule_wrap(function(out)
    if out.code == 0 then
      vim.notify("TypeScript 7 instalado. Reiniciá Neovim para usarlo.")
    else
      vim.notify("No se pudo instalar TypeScript 7:\n" .. (out.stderr or ""), vim.log.levels.ERROR)
    end
  end))
end, { desc = "Instalar o actualizar el server nativo de TypeScript 7" })

return M
