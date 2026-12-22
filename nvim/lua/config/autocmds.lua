local aug = vim.api.nvim_create_augroup("config", { clear = true })
local au = vim.api.nvim_create_autocmd

au("TextYankPost", { group = aug, callback = function() vim.hl.on_yank({ timeout = 150 }) end })

-- Reopen at the last cursor position
au("BufReadPost", {
  group = aug,
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Reload files changed on disk (checktime on focus, no timers)
au({ "FocusGained", "BufEnter" }, { group = aug, command = "silent! checktime" })

-- Two-space files
au("FileType", { group = aug, pattern = { "lua", "json", "jsonc", "json5", "yaml", "toml", "xml", "svg" }, callback = function()
  vim.bo.shiftwidth, vim.bo.tabstop = 2, 2
end })

-- VSCode-like LSP keys, only in buffers with a server attached
au("LspAttach", {
  group = aug,
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    local function map(modes, lhs, rhs, desc)
      vim.keymap.set(modes, lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    local tb = function(fn) return function() require("telescope.builtin")[fn]() end end

    map("n", "<F12>", tb("lsp_definitions"), "Go to definition")
    map("n", "gd", tb("lsp_definitions"), "Go to definition")
    map("n", "<C-F12>", tb("lsp_implementations"), "Go to implementation")
    map("n", "gi", tb("lsp_implementations"), "Go to implementation")
    map("n", "<S-F12>", tb("lsp_references"), "References")
    map("n", "gr", tb("lsp_references"), "References")
    map("n", "gy", tb("lsp_type_definitions"), "Go to type definition")
    map("n", "gD", vim.lsp.buf.declaration, "Declaration")
    map("n", "K", vim.lsp.buf.hover, "Hover")
    map("n", "<F2>", vim.lsp.buf.rename, "Rename symbol")
    map("n", "<leader>cr", vim.lsp.buf.rename, "Rename symbol")
    map({ "n", "v" }, "<C-.>", vim.lsp.buf.code_action, "Code action")
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("i", "<C-k>", vim.lsp.buf.signature_help, "Signature help")
    map("n", "<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
    map("n", "<leader>ch", function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
    end, "Toggle inlay hints")

    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
    end
  end,
})
