-- nvim-treesitter `main` branch (the rewrite Neovim 0.12 needs). Parsers compile with gcc + tree-sitter-cli.
local parsers = {
  -- programming
  "bash", "c", "c_sharp", "cpp", "gdscript", "gdshader", "javascript", "lua", "luadoc",
  "python", "qmljs", "typescript", "zsh",
  -- web, data, documents
  "css", "html", "json", "json5", "markdown", "markdown_inline", "toml", "xml", "yaml",
  -- build, config, git
  "cmake", "desktop", "diff", "git_config", "gitcommit", "gitignore",
  "godot_resource", -- .tscn, .tres, project.godot
  "hyprlang", -- hypridle.conf
  "ini", "make", "rasi",
  -- Neovim
  "query", "regex", "vim", "vimdoc",
}

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false, -- the plugin does not support lazy-loading
  build = ":TSUpdate",
  config = function()
    local ts = require("nvim-treesitter")
    local function has_query(lang, name)
      return #vim.api.nvim_get_runtime_file("queries/" .. lang .. "/" .. name .. ".scm", false) > 0
    end

    local function start(buf)
      local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
      -- Without its queries a parser gives plain white text: keep Neovim's own colours then
      if lang and has_query(lang, "highlights") and pcall(vim.treesitter.start, buf, lang) then
        -- no indent rules for some (QML, Zsh, Make): keep Neovim's own indenting there
        if has_query(lang, "indents") then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end
    end

    -- A language needs both its parser and its queries; get_installed() alone accepts either half
    local have = ts.get_installed("parsers")
    local missing = vim.tbl_filter(function(l)
      return not (vim.list_contains(have, l) and has_query(l, "highlights"))
    end, parsers)
    if #missing > 0 then
      -- async; first start or repair only. Then colour the files that are already open
      ts.install(missing, { force = true }):await(vim.schedule_wrap(function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
            start(buf)
          end
        end
      end))
    end

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
      callback = function(ev) start(ev.buf) end,
    })
  end,
}
