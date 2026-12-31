-- ~/.config/nvim/lua/config/session.lua
require("persistence").setup()

-- Auto-restaurar sesión al abrir nvim sin archivo (como VS Code)
local reading_stdin = false
vim.api.nvim_create_autocmd("StdinReadPre", {
    callback = function() reading_stdin = true end,
})
vim.api.nvim_create_autocmd("VimEnter", {
    nested = true,
    callback = function()
        if vim.fn.argc() == 0 and not reading_stdin then
            vim.schedule(function()
                require("persistence").load()
            end)
        end
    end,
})

vim.keymap.set("n", "<leader>xr", function() require("persistence").load() end, { desc = "Restore session" })
vim.keymap.set("n", "<leader>xq", function() require("persistence").stop() end, { desc = "Stop saving session" })
