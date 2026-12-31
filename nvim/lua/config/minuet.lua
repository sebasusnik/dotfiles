-- ~/.config/nvim/lua/config/minuet.lua
-- ============================================
-- MINUET: AI Autocompletion for Neovim
-- ============================================
-- Uses OpenAI-compatible adapter with Kimi API (Moonshot)

-- Get configuration from environment (no fallbacks - must be set in ~/.zshenv)
local ai_model = os.getenv("AI_MODEL_PLUS")
local ai_url = os.getenv("AI_BASE_URL")
local ai_key_value = os.getenv("AI_API_KEY_PLUS")

-- Sin credenciales, Minuet queda apagado sin molestar en cada arranque
if not ai_model or not ai_url or not ai_key_value then
  return
end

-- Archivos que nunca se mandan al proveedor de AI, ni activando Minuet a mano
local function is_sensitive(bufnr)
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t"):lower()
  return name:match("%.env") ~= nil
    or name:match("%.pem$") ~= nil
    or name:match("%.key$") ~= nil
    or name:match("^id_") ~= nil
    or name:match("secret") ~= nil
    or name:match("credential") ~= nil
    or name == ".npmrc"
    or name == ".netrc"
    or name == ".zshenv"
end

-- Pedir una sugerencia a mano (Alt-] / Alt-[) no pasa por enable_predicates,
-- así que el mismo filtro se aplica acá
local action = require("minuet.virtualtext").action
for _, name in ipairs({ "next", "prev" }) do
  local original = action[name]
  action[name] = function()
    if is_sensitive(vim.api.nvim_get_current_buf()) then
      vim.notify("Minuet: archivo sensible, no se envía a la AI", vim.log.levels.WARN)
      return
    end
    original()
  end
end

require("minuet").setup({
  provider = "openai_compatible",
  provider_options = {
    openai_compatible = {
      model = ai_model,
      -- Use a function to return the API key
      api_key = function()
        return vim.env.AI_API_KEY_PLUS or os.getenv("AI_API_KEY_PLUS")
      end,
      name = "Kimi",
      end_point = ai_url .. "/chat/completions",
      optional = {
        max_tokens = 256,
        -- Remove top_p and temperature to use model defaults
      },
    },
  },
  -- Si devuelve false, no hay sugerencias automáticas
  enable_predicates = {
    function() return not is_sensitive(vim.api.nvim_get_current_buf()) end,
  },
  -- Enable virtual text mode (inline ghost text like Copilot)
  virtualtext = {
    -- Apagado por defecto: cada sugerencia manda el contenido del archivo al
    -- proveedor. Se activa por buffer con <leader>at o <leader>ae.
    auto_trigger_ft = {},
    keymap = {
      accept = '<Tab>',           -- Accept whole completion
      accept_line = '<A-a>',      -- Accept one line (Alt-a)
      dismiss = '<S-Tab>',        -- Dismiss suggestion
      prev = '<A-[>',             -- Previous suggestion (Alt-[)
      next = '<A-]>',             -- Next suggestion (Alt-])
    },
  },
  -- Throttle and debounce (reduced for faster response)
  throttle = 500,
  debounce = 200,
  request_timeout = 5,
  context_window = 8192,
  notify = 'warn',  -- Only show warnings and errors
})

-- Commands to test/control Minuet:
-- :Minuet virtualtext enable  - Enable virtual text mode
-- :Minuet virtualtext disable - Disable virtual text mode
-- :Minuet virtualtext toggle  - Toggle virtual text mode
-- :Minuet change_model        - Change AI model interactively

-- Keybindings
vim.keymap.set('n', '<leader>ae', '<cmd>Minuet virtualtext enable<cr>', { desc = "Enable AI completion" })
vim.keymap.set('n', '<leader>ad', '<cmd>Minuet virtualtext disable<cr>', { desc = "Disable AI completion" })
vim.keymap.set('n', '<leader>at', '<cmd>Minuet virtualtext toggle<cr>', { desc = "Toggle AI completion" })
vim.keymap.set('n', '<leader>am', '<cmd>Minuet change_model<cr>', { desc = "Change AI model" })
