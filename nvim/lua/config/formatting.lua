local conform = require("conform")
local tools = require("config.project_tools")

local function choose_formatter(bufnr)
  local det = tools.detect(bufnr)
  if det.use_biome then return { "biome" } end
  if det.use_prettier then return { "prettier" } end
  return nil
end

-- Devuelve el formatter solo para los archivos que formateamos al guardar
local function on_save_formatter(bufnr)
  local ft = vim.bo[bufnr].filetype
  if not (ft:match("typescript") or ft:match("javascript") or ft == "json") then return nil end
  return choose_formatter(bufnr)
end

conform.setup({
  -- Biome es rápido: formatea antes de guardar
  format_on_save = function(bufnr)
    local fmt = on_save_formatter(bufnr)
    if fmt and fmt[1] == "biome" then
      return { formatters = fmt, timeout_ms = 2000, lsp_format = "never" }
    end
  end,
  -- Prettier tarda cientos de ms: guarda primero, formatea en segundo plano
  -- y vuelve a guardar, así no congela el editor
  format_after_save = function(bufnr)
    local fmt = on_save_formatter(bufnr)
    if fmt and fmt[1] == "prettier" then
      return { formatters = fmt, timeout_ms = 5000, lsp_format = "never" }
    end
  end,
})

vim.keymap.set("n", "<leader>p", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local fmt = choose_formatter(bufnr)
  if not fmt then
    vim.notify("No encontré biome/prettier config en este proyecto", vim.log.levels.WARN)
    return
  end
  conform.format({ bufnr = bufnr, formatters = fmt })
end, { desc = "Formatear (auto por proyecto)" })