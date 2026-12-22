-- Neovim 0.12: lazy.nvim + treesitter + native LSP (see lua/plugins/lsp.lua) + DAP.
-- Colours come from ~/.config/theme (see lua/theme/). Layout: lua/config/*, lua/plugins/*.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("config.options")
require("theme").setup()
require("config.lazy")
require("config.keymaps")
require("config.autocmds")
