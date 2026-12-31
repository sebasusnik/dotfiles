local conform = require("conform")
local tools = require("config.project_tools")

local function installed(cmd) return vim.fn.executable(cmd) == 1 end

-- Lenguajes con formatter propio, que no depende de Biome ni de Prettier
local native = {
  go = function()
    if installed("goimports") then return { "goimports" } end
    if installed("gofmt") then return { "gofmt" } end
  end,
  rust = function()
    if installed("rustfmt") then return { "rustfmt" } end
  end,
  c = function(bufnr)
    -- Sin un .clang-format en el proyecto no se toca nada
    if not vim.fs.root(bufnr, { ".clang-format", "_clang-format" }) then return nil end
    -- Si falta el programa, clangd formatea igual: lo trae adentro
    return installed("clang-format") and { "clang-format" } or { lsp_format = "prefer" }
  end,
}
native.cpp = native.c

-- Lista de formatters en el formato de conform, o nil si no hay ninguno
local function choose_formatter(bufnr)
  local ft = vim.bo[bufnr].filetype
  if native[ft] then return native[ft](bufnr) end

  local det = tools.detect(bufnr)
  if det.use_biome then return { "biome" } end
  if det.use_prettier then return { "prettier" } end
  return nil
end

-- Devuelve el formatter solo para los archivos que formateamos al guardar
local function on_save_formatter(bufnr)
  local ft = vim.bo[bufnr].filetype
  if not (native[ft] or ft:match("typescript") or ft:match("javascript") or ft == "json") then return nil end
  return choose_formatter(bufnr)
end

conform.setup({
  -- Biome, gofmt, rustfmt y clang-format son rápidos: formatean antes de guardar
  format_on_save = function(bufnr)
    local fmt = on_save_formatter(bufnr)
    if fmt and fmt[1] ~= "prettier" then
      return { formatters = { fmt[1] }, timeout_ms = 2000, lsp_format = fmt.lsp_format or "never" }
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
    vim.notify("No encontré con qué formatear este archivo en este proyecto", vim.log.levels.WARN)
    return
  end
  conform.format({ bufnr = bufnr, formatters = { fmt[1] }, lsp_format = fmt.lsp_format })
end, { desc = "Formatear (auto por proyecto)" })
