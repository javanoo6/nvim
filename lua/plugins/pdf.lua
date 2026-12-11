return {
  "r-pletnev/pdfreader.nvim",
  ft = "pdf",
  event = { "BufReadPre *.pdf", "BufNewFile *.pdf" },
  cmd = "PDFReader",
  dependencies = { "folke/snacks.nvim", "nvim-telescope/telescope.nvim" },
  config = function()
    require("pdfreader").setup()

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("PdfReaderKeys", { clear = true }),
      pattern = "pdf",
      callback = function(event)
        vim.keymap.set("n", "gp", function()
          vim.ui.input({ prompt = "Go to PDF page: " }, function(input)
            if not input or not vim.api.nvim_buf_is_loaded(event.buf) then
              return
            end

            local page = tonumber(input)
            if not page or page < 1 or page % 1 ~= 0 then
              vim.notify("Enter a positive whole page number", vim.log.levels.WARN)
              return
            end

            vim.api.nvim_buf_call(event.buf, function()
              vim.cmd.PDFReader({ args = { "setPage", tostring(page) } })
            end)
          end)
        end, { buffer = event.buf, desc = "Go to PDF page" })
      end,
    })
  end,
}
