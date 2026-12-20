-- VSCode-style keys. Ctrl+Shift combos and Ctrl+` need a terminal with the kitty keyboard protocol
-- (Kitty has it); every one also has a <leader> fallback. <leader> is Space.
local map = vim.keymap.set
local function tel(fn, opts)
  return function()
    require("telescope.builtin")[fn](opts)
  end
end

-- File / buffer
map({ "n", "i", "v" }, "<C-s>", "<Cmd>write<CR><Esc>", { desc = "Save" })
map("n", "<leader>w", "<Cmd>write<CR>", { desc = "Save" })
map("n", "<leader>q", "<Cmd>quit<CR>", { desc = "Quit window" })
map("n", "<A-w>", "<Cmd>bprevious<Bar>bdelete #<CR>", { desc = "Close tab" })
map("n", "<leader>bd", "<Cmd>bprevious<Bar>bdelete #<CR>", { desc = "Close tab" })
map("n", "<A-l>", "<Cmd>BufferLineCycleNext<CR>", { desc = "Next tab" })
map("n", "<A-h>", "<Cmd>BufferLineCyclePrev<CR>", { desc = "Previous tab" })
map("n", "<S-l>", "<Cmd>BufferLineCycleNext<CR>", { desc = "Next tab" })
map("n", "<S-h>", "<Cmd>BufferLineCyclePrev<CR>", { desc = "Previous tab" })
map("n", "<A-S-l>", "<Cmd>BufferLineMoveNext<CR>", { desc = "Move tab right" })
map("n", "<A-S-h>", "<Cmd>BufferLineMovePrev<CR>", { desc = "Move tab left" })

-- Explorer, search, palette
map({ "n", "i", "v" }, "<C-b>", "<Cmd>Neotree toggle<CR>", { desc = "Explorer" })
map("n", "<leader>e", "<Cmd>Neotree reveal<CR>", { desc = "Reveal file in explorer" })
map("n", "<C-p>", tel("find_files"), { desc = "Go to file" })
map("n", "<leader>ff", tel("find_files"), { desc = "Files" })
map("n", "<C-S-f>", tel("live_grep"), { desc = "Search in files" })
map("n", "<leader>fg", tel("live_grep"), { desc = "Grep" })
map("n", "<leader>fb", tel("buffers"), { desc = "Buffers" })
map("n", "<leader>fr", tel("oldfiles"), { desc = "Recent files" })
map("n", "<leader>fh", tel("help_tags"), { desc = "Help" })
map("n", "<leader>fs", tel("lsp_document_symbols"), { desc = "Symbols (file)" })
map("n", "<leader>fS", tel("lsp_dynamic_workspace_symbols"), { desc = "Symbols (workspace)" })
map("n", "<C-S-o>", tel("lsp_document_symbols"), { desc = "Go to symbol" })
map("n", "<C-t>", tel("lsp_dynamic_workspace_symbols"), { desc = "Go to symbol in workspace" })
map({ "n", "i" }, "<C-S-p>", "<Cmd>Telescope commands<CR>", { desc = "Command palette" })
map("n", "<leader>fc", "<Cmd>Telescope commands<CR>", { desc = "Command palette" })
map("n", "<leader>fk", tel("keymaps"), { desc = "Keymaps" })
map("n", "<C-f>", "/", { desc = "Find in file" })
map("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- Editing
map({ "n", "v" }, "<C-/>", "gc", { remap = true, desc = "Toggle comment" })
map("n", "<C-/>", "gcc", { remap = true, desc = "Toggle comment" })
map({ "n", "v" }, "<C-_>", "gc", { remap = true, desc = "Toggle comment" })
map("n", "<C-_>", "gcc", { remap = true, desc = "Toggle comment" })
map("n", "<A-Down>", "<Cmd>m .+1<CR>==", { desc = "Move line down" })
map("n", "<A-Up>", "<Cmd>m .-2<CR>==", { desc = "Move line up" })
map("v", "<A-Down>", ":m '>+1<CR>gv=gv", { silent = true, desc = "Move selection down" })
map("v", "<A-Up>", ":m '<-2<CR>gv=gv", { silent = true, desc = "Move selection up" })
map("n", "<A-S-Down>", "<Cmd>t .<CR>", { desc = "Duplicate line down" })
map("n", "<A-S-Up>", "<Cmd>t .-1<CR>", { desc = "Duplicate line up" })
map("v", "<", "<gv")
map("v", ">", ">gv")
map({ "n", "v" }, "<A-S-f>", function()
  require("conform").format()
end, { desc = "Format" })

-- Windows
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })
map("n", "<leader>|", "<Cmd>vsplit<CR>", { desc = "Split right" })
map("n", "<leader>-", "<Cmd>split<CR>", { desc = "Split below" })

-- Diagnostics (Problems panel)
map("n", "<C-S-m>", "<Cmd>Trouble diagnostics toggle<CR>", { desc = "Problems" })
map("n", "<leader>xx", "<Cmd>Trouble diagnostics toggle<CR>", { desc = "Problems (workspace)" })
map("n", "<leader>xb", "<Cmd>Trouble diagnostics toggle filter.buf=0<CR>", { desc = "Problems (buffer)" })
map("n", "<F8>", function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = "Next problem" })
map("n", "<S-F8>", function() vim.diagnostic.jump({ count = -1, float = true }) end, { desc = "Previous problem" })

-- Git
map("n", "<leader>gg", "<Cmd>terminal lazygit<CR>i", { desc = "lazygit" })
map("n", "<leader>gb", "<Cmd>Gitsigns blame_line<CR>", { desc = "Blame line" })
map("n", "<leader>gp", "<Cmd>Gitsigns preview_hunk<CR>", { desc = "Preview hunk" })
map("n", "<leader>gr", "<Cmd>Gitsigns reset_hunk<CR>", { desc = "Reset hunk" })
map("n", "]h", "<Cmd>Gitsigns next_hunk<CR>", { desc = "Next hunk" })
map("n", "[h", "<Cmd>Gitsigns prev_hunk<CR>", { desc = "Previous hunk" })

-- Terminal panel (Ctrl+`)
local term = { buf = nil, win = nil }
local function toggle_terminal()
  if term.win and vim.api.nvim_win_is_valid(term.win) then
    vim.api.nvim_win_hide(term.win)
    term.win = nil
    return
  end
  vim.cmd("botright 16split")
  term.win = vim.api.nvim_get_current_win()
  if term.buf and vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_win_set_buf(term.win, term.buf)
  else
    vim.cmd.terminal()
    term.buf = vim.api.nvim_get_current_buf()
    vim.bo[term.buf].buflisted = false
  end
  vim.wo[term.win].number = false
  -- darker than the code, like the explorer and popups
  vim.wo[term.win].winhighlight = "Normal:PanelNormal,NormalNC:PanelNormal,SignColumn:PanelNormal"
  vim.cmd.startinsert()
end
map({ "n", "t" }, "<C-`>", toggle_terminal, { desc = "Terminal" })
map("n", "<leader>t", toggle_terminal, { desc = "Terminal" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Terminal normal mode" })

-- LSP keys are set per buffer in config/autocmds.lua (LspAttach)
