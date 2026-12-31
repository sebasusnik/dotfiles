-- ~/.config/nvim/lua/config/filetypes.lua
-- ============================================
-- FILETYPE OVERRIDES Y HANDLERS ESPECIALES
-- ============================================

vim.filetype.add({
    pattern = {
        [".*tailwind.*%.css"] = "scss",
        [".*%.css"]           = "css",
        [".*%.svg"]           = "svg",
    },
})

vim.api.nvim_create_autocmd("BufReadCmd", {
    pattern = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" },
    callback = function(ev)
        vim.ui.open(vim.fn.fnamemodify(ev.match, ":p"))
        vim.schedule(function() vim.cmd("bd!") end)
    end,
    desc = "Abrir imágenes con la app del sistema (los .svg se editan como texto)",
})
