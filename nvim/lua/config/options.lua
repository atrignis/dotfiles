local o = vim.o

o.termguicolors = true
o.number = true
o.cursorline = true
o.signcolumn = "yes"
o.mouse = "a"
o.clipboard = "unnamedplus" -- wl-clipboard (wl-copy) is installed
o.showmode = false -- the statusline shows the mode
o.laststatus = 3 -- one global statusline
o.cmdheight = 1
o.wrap = false
o.scrolloff = 8
o.sidescrolloff = 8
o.splitright = true
o.splitbelow = true
o.confirm = true
o.winborder = "single" -- square floats: design language has radius 0
o.pumheight = 12
o.fillchars = "eob: ,fold: "
o.list = true
o.listchars = "tab:→ ,trail:·,nbsp:␣"

-- Editing
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.undofile = true
o.swapfile = false
o.updatetime = 250
o.timeoutlen = 400
o.completeopt = "menu,menuone,noselect"

-- Folding by treesitter, all open by default
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldlevelstart = 99

-- Neovim knows .tscn/.tres but not this one (same syntax)
vim.filetype.add({ filename = { ["project.godot"] = "gdresource" } })

-- Netrw off: neo-tree is the explorer
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Providers we do not use (faster startup)
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_node_provider = 0

vim.diagnostic.config({
  severity_sort = true,
  update_in_insert = false,
  virtual_text = { spacing = 2, prefix = "●" },
  float = { border = "single", source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "\u{f057}",
      [vim.diagnostic.severity.WARN] = "\u{f071}",
      [vim.diagnostic.severity.INFO] = "\u{f05a}",
      [vim.diagnostic.severity.HINT] = "\u{f0eb}",
    },
  },
})
