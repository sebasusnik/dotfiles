-- ~/.config/nvim/lua/config/diffview.lua
-- ============================================
-- DIFFVIEW: revisar todo lo que cambió la rama (<leader>D)
-- ============================================

local diffview = require("diffview")

diffview.setup({
  keymaps = {
    view = {
      -- Solo sirve para resolver conflictos y taparía el <leader>ca del LSP
      { "n", "<leader>ca", false },
      -- En el resto de la config ]c salta entre clases; acá, entre cambios
      { "n", "]c", "<Cmd>normal! ]c<CR>", { desc = "Siguiente cambio" } },
      { "n", "[c", "<Cmd>normal! [c<CR>", { desc = "Cambio anterior" } },
    },
  },
})

-- Diffview esconde los archivos nuevos sin "git add" cuando compara contra un
-- commit. Son justo los que crea un agente, así que acá se muestran siempre que
-- del otro lado esté la carpeta de trabajo.
local RevType = require("diffview.vcs.rev").RevType
local GitAdapter = require("diffview.vcs.adapters.git").GitAdapter
local show_untracked = GitAdapter.show_untracked
function GitAdapter:show_untracked(opt)
  if opt and opt.revs and opt.revs.right.type == RevType.LOCAL then
    opt = vim.tbl_extend("force", opt, { revs = false })
  end
  return show_untracked(self, opt)
end

local function git(...)
  local out = vim.system({ "git", ... }, { text = true, cwd = vim.fn.getcwd() }):wait()
  return out.code == 0 and vim.trim(out.stdout) or nil
end

-- Commit donde la rama actual se separó de la principal
local function branch_base()
  local default = git("symbolic-ref", "--short", "refs/remotes/origin/HEAD")
  local names = default and { (default:gsub("^origin/", "")) } or { "main", "master" }
  local current = git("symbolic-ref", "--short", "HEAD")
  for _, name in ipairs(names) do
    local refs = {}
    for _, ref in ipairs({ "refs/remotes/origin/" .. name, name ~= current and "refs/heads/" .. name or nil }) do
      if git("rev-parse", "--verify", "--quiet", ref) then refs[#refs + 1] = ref end
    end
    -- Con la remota y la local, git usa el punto en común más nuevo de las dos
    if #refs > 0 then return git("merge-base", "HEAD", unpack(refs)) end
  end
end

local M = {}

function M.toggle()
  local lib = require("diffview.lib")
  if lib.get_current_view() then
    diffview.close()
  elseif lib.views[1] then
    -- Ya hay uno abierto en otra pestaña: ir ahí en vez de abrir otro
    vim.api.nvim_set_current_tabpage(lib.views[1].tabpage)
  elseif not git("rev-parse", "--verify", "--quiet", "HEAD") then
    vim.notify("Esta carpeta no es un repo de git con commits", vim.log.levels.WARN)
  else
    -- Sin rama principal muestra lo que falta commitear
    diffview.open({ branch_base() or "HEAD", "-C" .. vim.fn.getcwd() })
  end
end

return M
