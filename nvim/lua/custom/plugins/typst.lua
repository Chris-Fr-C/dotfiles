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


    vim.keymap.set("n", containers.local_leader.key .. "c", function()
      vim.cmd("silent write")

      local overseer = require("overseer")
      local file = vim.api.nvim_buf_get_name(ev.buf)

      local task = overseer.new_task({
        cmd = "typst",
        args = { "watch", file },
        cwd = vim.fn.fnamemodify(file, ":h"),
        components = {
          "default",
          "on_output_quickfix",
        },
      })

      task:start()
      overseer.open({ enter = false, direction = "bottom" })
    end, {
      buffer = ev.buf,
      desc = "Watch Typst compilation in Overseer",
    })

    end,
})

return {}
