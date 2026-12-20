local function lsp_names()
  local names = vim.tbl_map(function(c)
    return c.name
  end, vim.lsp.get_clients({ bufnr = 0 }))
  return #names > 0 and ("LSP " .. table.concat(names, ",")) or ""
end

local function lualine_theme()
  local p = require("theme").palette
  local function mode(color)
    return {
      a = { fg = p.on_accent, bg = color, gui = "bold" },
      b = { fg = p.text, bg = p.raised },
      c = { fg = p.muted, bg = p.surface },
    }
  end
  return {
    normal = mode(p.accent),
    insert = mode(p.info),
    visual = mode(p.warning),
    replace = mode(p.error),
    command = mode(p.success),
    inactive = {
      a = { fg = p.muted, bg = p.surface },
      b = { fg = p.muted, bg = p.surface },
      c = { fg = p.muted, bg = p.surface },
    },
  }
end

local function bufferline_highlights()
  local p = require("theme").palette
  local idle = { fg = p.muted, bg = p.surface }
  local sel = { fg = p.text, bg = p.bg, bold = true }
  return {
    fill = { bg = p.surface },
    background = idle,
    buffer_visible = idle,
    buffer_selected = sel,
    separator = { fg = p.surface, bg = p.surface },
    separator_visible = { fg = p.surface, bg = p.surface },
    separator_selected = { fg = p.surface, bg = p.bg },
    indicator_selected = { fg = p.accent, bg = p.bg },
    modified = { fg = p.warning, bg = p.surface },
    modified_visible = { fg = p.warning, bg = p.surface },
    modified_selected = { fg = p.warning, bg = p.bg },
    close_button = idle,
    close_button_visible = idle,
    close_button_selected = { fg = p.text, bg = p.bg },
    numbers = idle,
    diagnostic = idle,
    error = idle,
    warning = idle,
    info = idle,
    hint = idle,
    error_selected = { fg = p.error, bg = p.bg, bold = true },
    warning_selected = { fg = p.warning, bg = p.bg, bold = true },
    info_selected = { fg = p.info, bg = p.bg, bold = true },
    hint_selected = { fg = p.muted, bg = p.bg, bold = true },
    error_diagnostic = { fg = p.error, bg = p.surface },
    warning_diagnostic = { fg = p.warning, bg = p.surface },
    info_diagnostic = { fg = p.info, bg = p.surface },
    hint_diagnostic = { fg = p.muted, bg = p.surface },
    error_diagnostic_selected = { fg = p.error, bg = p.bg },
    warning_diagnostic_selected = { fg = p.warning, bg = p.bg },
    info_diagnostic_selected = { fg = p.info, bg = p.bg },
    hint_diagnostic_selected = { fg = p.muted, bg = p.bg },
    offset_separator = { fg = p.border, bg = p.surface },
  }
end

return {
  { "nvim-tree/nvim-web-devicons", lazy = true },

  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = function()
      return {
        options = {
          theme = lualine_theme(),
          globalstatus = true,
          section_separators = "",
          component_separators = "│",
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff" },
          lualine_c = { { "filename", path = 1 }, { "diagnostics" } },
          lualine_x = { { lsp_names }, "encoding", "filetype" },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
        extensions = { "neo-tree", "lazy", "trouble", "nvim-dap-ui" },
      }
    end,
    config = function(_, opts)
      require("lualine").setup(opts)
      -- after :ThemeReload
      vim.api.nvim_create_autocmd("User", {
        pattern = "ThemeApplied",
        callback = function()
          opts.options.theme = lualine_theme()
          require("lualine").setup(opts)
        end,
      })
    end,
  },

  {
    -- VSCode-style editor tabs
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    config = function()
      local function setup()
        require("bufferline").setup({
          options = {
            mode = "buffers",
            diagnostics = "nvim_lsp",
            always_show_bufferline = true,
            show_buffer_close_icons = false,
            show_close_icon = false,
            separator_style = "thin",
            offsets = {
              { filetype = "neo-tree", text = "Explorer", highlight = "Directory", separator = true },
            },
          },
          highlights = bufferline_highlights(),
        })
      end
      setup()
      vim.api.nvim_create_autocmd("User", { pattern = "ThemeApplied", callback = setup })
    end,
  },

  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = { "BufReadPost", "BufNewFile" },
    opts = { indent = { char = "│" }, scope = { enabled = false } },
  },

  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      signs = { add = { text = "▎" }, change = { text = "▎" }, delete = { text = "▁" }, topdelete = { text = "▔" }, changedelete = { text = "▎" } },
      current_line_blame = false,
    },
  },

  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "classic",
      win = { border = "single" },
      spec = {
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>d", group = "debug" },
        { "<leader>c", group = "code" },
        { "<leader>x", group = "diagnostics" },
      },
    },
  },
}
