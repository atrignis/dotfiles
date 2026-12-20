-- nvim-treesitter `main` branch (the rewrite Neovim 0.12 needs). Parsers compile with gcc + tree-sitter-cli.
local parsers = {
  "bash", "c", "c_sharp", "diff", "gitcommit", "json", "lua", "luadoc", "markdown",
  "markdown_inline", "query", "regex", "toml", "vim", "vimdoc", "xml", "yaml",
}

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false, -- the plugin does not support lazy-loading
  build = ":TSUpdate",
  config = function()
    local ts = require("nvim-treesitter")
    local have = ts.get_installed()
    local missing = vim.tbl_filter(function(l)
      return not vim.list_contains(have, l)
    end, parsers)
    if #missing > 0 then
      ts.install(missing) -- async; first start only
    end

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
      callback = function(ev)
        if pcall(vim.treesitter.start, ev.buf) then
          vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
