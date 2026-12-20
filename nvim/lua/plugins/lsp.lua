-- Native LSP (vim.lsp.config / vim.lsp.enable). nvim-lspconfig only supplies the server
-- definitions in its lsp/ folder (lua_ls, roslyn_ls); no setup() calls.
return {
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      -- Roslyn is the global dotnet tool `roslyn-language-server` (pre-release).
      -- Its folder is not on PATH, and the apphost needs DOTNET_ROOT (checked: it fails without).
      local dotnet_root = vim.env.DOTNET_ROOT or (vim.env.HOME .. "/.dotnet")
      local tools = vim.env.HOME .. "/.dotnet/tools"
      if not vim.env.PATH:find(tools, 1, true) then
        vim.env.PATH = vim.env.PATH .. ":" .. tools
      end

      vim.lsp.config("roslyn_ls", {
        cmd_env = { DOTNET_ROOT = dotnet_root },
      })

      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            workspace = { checkThirdParty = false },
            completion = { callSnippet = "Replace" },
            hint = { enable = true },
            telemetry = { enable = false },
          },
        },
      })

      vim.lsp.enable({ "lua_ls", "roslyn_ls" })
    end,
  },
  {
    -- Neovim API types for lua_ls, only when editing Lua
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        -- Hyprland's Lua API (`hl.*`): EmmyLua stubs shipped with Hyprland (verified: they define
        -- the global `hl`). Loaded only in buffers that mention `hl.`, e.g. everything under hypr/.
        { path = "/usr/share/hypr/stubs", words = { "hl%.[%w_]+" } },
      },
    },
  },
}
