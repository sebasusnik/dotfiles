-- ~/.config/nvim/lua/config/worktrees.lua
-- ============================================
-- WORKTREES: ver y cambiar de worktree (<leader>W)
-- ============================================
-- Elegir uno mueve Neovim entero: cambia la carpeta actual para todas las
-- pestañas, así buscar, el árbol y LazyGit quedan apuntando al mismo lado.
-- Lo del worktree anterior se cierra (también sus LSP, que ocupan memoria),
-- salvo los archivos con cambios sin guardar, que quedan abiertos.

-- Sin locks opcionales: en esos worktrees puede haber un agente usando git
local function git(cwd, ...)
  return { "git", "--no-optional-locks", "-C", cwd, ... }
end

local function age(seconds)
  local diff = os.time() - seconds
  if diff >= 86400 then return ("hace %d d"):format(diff / 86400) end
  if diff >= 3600 then return ("hace %d h"):format(diff / 3600) end
  return ("hace %d min"):format(diff / 60)
end

local function list(cwd)
  local out = vim.system(git(cwd, "worktree", "list", "--porcelain"), { text = true }):wait()
  if out.code ~= 0 then return nil end
  local worktrees = {}
  for block in vim.gsplit(out.stdout, "\n\n", { trimempty = true }) do
    local path = block:match("^worktree ([^\n]+)")
    local bare = ("\n" .. block .. "\n"):find("\nbare\n", 1, true)
    if path and not bare and vim.uv.fs_stat(path) then
      worktrees[#worktrees + 1] = {
        path = path,
        head = block:match("\nHEAD (%x+)"),
        branch = block:match("\nbranch refs/heads/([^\n]+)") or "(sin rama)",
      }
    end
  end
  return worktrees
end

-- Completa cambios y fecha de cada worktree, todos los git a la vez
local function load_status(worktrees, on_done)
  local pending = #worktrees + 1
  local function done()
    pending = pending - 1
    if pending == 0 then on_done() end
  end

  local heads = vim.tbl_map(function(w) return w.head end, worktrees)
  vim.system(git(worktrees[1].path, "log", "--no-walk", "--format=%H %ct", unpack(heads)), { text = true }, function(out)
    local dates = {}
    for hash, date in out.stdout:gmatch("(%x+) (%d+)") do dates[hash] = tonumber(date) end
    for _, w in ipairs(worktrees) do w.date = dates[w.head] end
    done()
  end)
  for _, w in ipairs(worktrees) do
    vim.system(git(w.path, "status", "--porcelain"), { text = true }, function(out)
      if out.code == 0 then w.changes = select(2, out.stdout:gsub("\n", "")) end
      done()
    end)
  end
end

-- Worktree al que pertenece un archivo. Gana la ruta más larga, porque los de
-- los agentes están adentro del checkout principal (.claude/worktrees)
local function owner(worktrees, file)
  local best
  for _, w in ipairs(worktrees) do
    if vim.startswith(file, w.path .. "/") and (not best or #w.path > #best.path) then best = w end
  end
  return best
end

-- Ruta real del archivo de un buffer, o nil si no es un archivo
local function buf_file(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype ~= "" or name == "" then return nil end
  return vim.uv.fs_realpath(name) or name
end

local function close_diffview()
  if package.loaded["diffview"] and require("diffview.lib").get_current_view() then vim.cmd.DiffviewClose() end
end

local function switch(worktrees, target)
  close_diffview()
  vim.api.nvim_set_current_dir(target.path)

  -- En cada ventana, el mismo archivo pero del worktree nuevo
  local missing = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local file = buf_file(vim.api.nvim_win_get_buf(win))
    local from = file and owner(worktrees, file)
    if from and from ~= target then
      local relative = file:sub(#from.path + 2)
      vim.api.nvim_win_call(win, function()
        local cursor = vim.api.nvim_win_get_cursor(0)
        if vim.uv.fs_stat(target.path .. "/" .. relative) then
          vim.cmd.edit(vim.fn.fnameescape(relative))
          pcall(vim.api.nvim_win_set_cursor, 0, cursor)
        else
          missing[#missing + 1] = vim.fs.basename(relative)
          vim.cmd.enew()
        end
      end)
    end
  end

  -- Cerrar lo que quedó del worktree anterior
  local unsaved = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local file = buf_file(buf)
    local from = file and owner(worktrees, file)
    if from and from ~= target then
      if vim.bo[buf].modified then
        unsaved[#unsaved + 1] = vim.fs.basename(file)
      elseif #vim.fn.win_findbuf(buf) == 0 then
        vim.api.nvim_buf_delete(buf, {})
      end
    end
  end
  for _, client in ipairs(vim.lsp.get_clients()) do
    if vim.tbl_isempty(client.attached_buffers) then client:stop() end
  end

  local message = "Worktree: " .. target.branch
  if #unsaved > 0 then message = message .. ". Sin guardar en el otro: " .. table.concat(unsaved, ", ") end
  if #missing > 0 then message = message .. ". No existe acá: " .. table.concat(missing, ", ") end
  -- En una sola línea: si no entra, Neovim frena y pide Enter
  vim.notify(vim.fn.strcharpart(message, 0, vim.o.columns - 15))
end

local function open_picker(worktrees, current)
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local conf = require("telescope.config").values

  local width = 0
  for _, w in ipairs(worktrees) do width = math.max(width, vim.fn.strdisplaywidth(w.branch)) end
  local displayer = require("telescope.pickers.entry_display").create({
    separator = "  ",
    items = { { width = 1 }, { width = math.min(width, 50) }, { width = 12 }, { width = 12 }, { remaining = true } },
  })

  local function display(entry)
    local w = entry.value
    local changes = not w.changes and "..." or w.changes == 0 and "limpio" or w.changes .. " cambios"
    return displayer({
      { w == current and "●" or " ", "DiagnosticOk" },
      w.branch,
      { changes, (w.changes or 0) > 0 and "DiagnosticWarn" or "Comment" },
      { w.date and age(w.date) or "...", "Comment" },
      { vim.fs.basename(w.path), "Comment" },
    })
  end

  local function finder()
    return require("telescope.finders").new_table({
      results = worktrees,
      entry_maker = function(w)
        return { value = w, display = display, ordinal = w.branch .. " " .. vim.fs.basename(w.path) }
      end,
    })
  end

  local picker = require("telescope.pickers").new({}, {
    prompt_title = "Worktrees",
    finder = finder(),
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if entry and entry.value ~= current then switch(worktrees, entry.value) end
      end)
      return true
    end,
  })
  picker:find()

  -- Vuelve a dibujar la lista sin perder lo escrito ni la fila elegida
  return function()
    if not vim.api.nvim_buf_is_valid(picker.prompt_bufnr) then return end
    local row = picker:get_selection_row()
    local restored = false
    picker:register_completion_callback(function()
      if restored then return end
      restored = true
      picker:set_selection(row)
    end)
    picker:refresh(finder(), { reset_prompt = false })
  end
end

vim.keymap.set("n", "<leader>W", function()
  local file = buf_file(0)
  local worktrees = list(file and vim.fs.dirname(file) or vim.fn.getcwd()) or list(vim.fn.getcwd())
  if not worktrees or #worktrees == 0 then
    vim.notify("Esta carpeta no es un repo de git", vim.log.levels.WARN)
    return
  end
  local current = owner(worktrees, (vim.uv.fs_realpath(vim.fn.getcwd()) or "") .. "/")

  -- Casi siempre los git terminan enseguida. En un repo enorme se abre igual y
  -- los datos aparecen cuando están.
  local ready, refresh = false, nil
  load_status(worktrees, vim.schedule_wrap(function()
    ready = true
    if refresh then refresh() end
  end))
  vim.wait(200, function() return ready end, 10)
  refresh = open_picker(worktrees, current)
end, { desc = "Cambiar de worktree" })
