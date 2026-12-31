-- ~/.config/nvim/lua/config/sticky.lua
-- ============================================
-- MODOS STICKY (sin plugin)
-- ============================================
-- <leader>m + j/k   mover línea o selección
-- <leader>n + j/k   saltar entre declaraciones (usa ]m y [m)
-- Se repite con solo j/k. Cualquier otra tecla sale; Esc sale sin hacer nada más.

local function sticky(name, actions)
  local esc = vim.keycode("<Esc>")
  while true do
    vim.cmd.redraw()
    vim.api.nvim_echo({ { name .. ": j/k, Esc para salir", "ModeMsg" } }, false, {})
    local ok, key = pcall(vim.fn.getcharstr)
    if not ok or key == esc then break end
    local action = actions[key]
    if not action then
      -- La tecla no es del modo: salir y ejecutarla normalmente
      vim.api.nvim_feedkeys(key, "m", false)
      break
    end
    action()
  end
  vim.api.nvim_echo({ { "" } }, false, {})
end

-- Mueve las líneas first..last una posición y devuelve el rango nuevo
local function move_lines(first, last, delta)
  if first + delta < 1 or last + delta > vim.api.nvim_buf_line_count(0) then
    return first, last
  end
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local dest = delta > 0 and last + 1 or first - 2
  vim.cmd(("silent keepjumps %d,%dmove %d"):format(first, last, dest))
  first, last = first + delta, last + delta
  vim.api.nvim_win_set_cursor(0, { first, col })
  return first, last
end

local function move_mode(first, last)
  sticky("Mover líneas", {
    j = function() first, last = move_lines(first, last, 1) end,
    k = function() first, last = move_lines(first, last, -1) end,
  })
end

vim.keymap.set("n", "<leader>m", function()
  local line = vim.api.nvim_win_get_cursor(0)[1]
  move_mode(line, line)
end, { desc = "Mover línea (sticky)" })

vim.keymap.set("x", "<leader>m", function()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
  move_mode(math.min(a, b), math.max(a, b))
end, { desc = "Mover selección (sticky)" })

vim.keymap.set("n", "<leader>n", function()
  sticky("Declaraciones", {
    j = function() vim.cmd.normal("]m") end,
    k = function() vim.cmd.normal("[m") end,
  })
end, { desc = "Navegar declaraciones (sticky)" })
