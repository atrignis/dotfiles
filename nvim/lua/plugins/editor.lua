return {
  {
    "nvim-telescope/telescope.nvim",
    branch = "master",
    cmd = "Telescope",
    dependencies = {
      "nvim-lua/plenary.nvim",
      { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
      "nvim-telescope/telescope-ui-select.nvim",
    },
    opts = function()
      local actions = require("telescope.actions")
      return {
        defaults = {
          prompt_prefix = "> ",
          selection_caret = "▌ ",
          entry_prefix = "  ",
          results_title = false,
          dynamic_preview_title = true, -- the preview is titled with its file
          path_display = { "filename_first" }, -- name first, then its folder
          preview = { msg_bg_fillchar = " " }, -- no stripes behind "cannot be previewed"
          sorting_strategy = "ascending",
          layout_config = { prompt_position = "top", width = 0.9, height = 0.85 },
          borderchars = { "─", "│", "─", "│", "┌", "┐", "┘", "└" },
          file_ignore_patterns = { "^%.git/", "^bin/", "^obj/", "node_modules/" },
          mappings = {
            i = { ["<Esc>"] = actions.close, ["<C-j>"] = actions.move_selection_next, ["<C-k>"] = actions.move_selection_previous },
          },
        },
        pickers = {
          find_files = { hidden = true, prompt_title = "files" },
          live_grep = { prompt_title = "grep", disable_coordinates = true },
          buffers = { prompt_title = "buffers" },
          oldfiles = { prompt_title = "recent" },
          commands = { prompt_title = "commands" },
        },
        extensions = { ["ui-select"] = { require("telescope.themes").get_dropdown() } },
      }
    end,
    config = function(_, opts)
      local t = require("telescope")
      t.setup(opts)
      pcall(t.load_extension, "fzf")
      pcall(t.load_extension, "ui-select")
    end,
  },

  {
    -- Explorer sidebar (Ctrl+B)
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons", "MunifTanjim/nui.nvim" },
    opts = {
      close_if_last_window = true,
      popup_border_style = "single",
      enable_git_status = true,
      enable_diagnostics = true,
      default_component_configs = {
        indent = { with_expanders = true },
        git_status = { symbols = { added = "\u{f067}", modified = "\u{f040}", deleted = "\u{f068}", renamed = "➜", untracked = "?", ignored = "◌", unstaged = "○", staged = "●", conflict = "\u{f071}" } },
      },
      window = { width = 34, mappings = { ["<space>"] = "none", ["l"] = "open", ["h"] = "close_node" } },
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true, -- event-driven refresh, no polling
        filtered_items = { visible = true, hide_dotfiles = false, hide_gitignored = true, hide_by_name = { ".git", "bin", "obj" } },
      },
    },
  },

  {
    -- Problems panel (Ctrl+Shift+M)
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
  },

  {
    -- Format on save: LSP formatting (Roslyn, lua_ls), or the tools below.
    -- XML only on request (Alt+Shift+F): reindenting can change mixed content and .csproj diffs.
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    opts = {
      default_format_opts = { lsp_format = "fallback" },
      formatters_by_ft = {
        gdscript = { "gdscript-formatter", "gdformat", stop_after_first = true },
        -- the server when it runs, else the tool. jq cannot read comments, so jsonc needs the server
        json = { "jq", lsp_format = "prefer" },
        xml = { "xmllint", "xml_declaration", lsp_format = "prefer" },
        svg = { "xmllint", "xml_declaration", lsp_format = "prefer" },
      },
      formatters = {
        -- xmllint always adds <?xml ...?>: drop it when the file had none
        xml_declaration = {
          format = function(_, ctx, lines, callback)
            local first = vim.api.nvim_buf_get_lines(ctx.buf, 0, 1, false)[1] or ""
            if not first:find("<?xml", 1, true) and (lines[1] or ""):find("^<%?xml") then
              lines = vim.list_slice(lines, 2)
            end
            callback(nil, lines)
          end,
        },
      },
      -- no lsp_format here: it would override the per-filetype values above
      format_on_save = function(buf)
        if vim.list_contains({ "xml", "svg" }, vim.bo[buf].filetype) then
          return nil
        end
        return { timeout_ms = 1500 }
      end,
    },
  },
}
