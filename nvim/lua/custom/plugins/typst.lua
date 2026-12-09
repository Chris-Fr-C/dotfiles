vim.pack.add({
    { src = "https://github.com/chomosuke/typst-preview.nvim", load = false },
})


vim.filetype.add({
    extension = {
        typ = "typst",
    },
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = "typst",
    callback = function(ev)
        vim.cmd.packadd("typst-preview")
        require("typst-preview").setup({})

        vim.treesitter.start(ev.buf)

        local containers = require("custom.config.keymap-containers")

        vim.keymap.set(
            "n",
            containers.local_leader.key .. "v",
            "<Cmd>TypstPreviewToggle<CR>",
            {
                buffer = ev.buf,
                desc = "Preview typst file",
            }
        )
    end,
})

return {}
