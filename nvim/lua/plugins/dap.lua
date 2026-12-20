-- Debugger: nvim-dap + netcoredbg (C#). netcoredbg is NOT in the official repos (checked with
-- pacman -Si): installed by hand from Samsung's GitHub release into ~/.local/opt/netcoredbg.
local function ask_dll()
  return vim.fn.input("Path to dll: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
end

-- The nearest .csproj at or above the current file, else at or above Neovim's directory.
local function find_project()
  local file = vim.api.nvim_buf_get_name(0)
  local dir = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
  local function is_project(name)
    return name:match("%.csproj$") ~= nil
  end
  return vim.fs.find(is_project, { path = dir, upward = true })[1]
    or vim.fs.find(is_project, { path = vim.fn.getcwd(), upward = true })[1]
end

local function project_dir()
  local project = find_project()
  return project and vim.fs.dirname(project) or vim.fn.getcwd()
end

-- F5: save, build the project, then launch the dll MSBuild reports. nvim-dap waits for the
-- returned coroutine, so the editor stays usable while the build runs.
local function build_dll()
  local project = find_project()
  if not project then
    return ask_dll()
  end
  vim.cmd("silent! wall")
  return coroutine.create(function(dap_co)
    local function fail(out)
      vim.notify("Build failed:\n" .. (out.stdout or "") .. (out.stderr or ""), vim.log.levels.ERROR)
      coroutine.resume(dap_co, require("dap").ABORT)
    end
    local function run(args, on_ok)
      vim.system(args, { text = true }, vim.schedule_wrap(function(out)
        if out.code == 0 then on_ok(out) else fail(out) end
      end))
    end
    vim.notify("Building " .. vim.fs.basename(project) .. " ...")
    run({ "dotnet", "build", project, "-nologo", "-v", "q" }, function()
      run({ "dotnet", "msbuild", project, "-getProperty:TargetPath" }, function(out)
        local dll = vim.trim(out.stdout)
        -- empty for multi-target projects
        coroutine.resume(dap_co, dll ~= "" and dll or ask_dll())
      end)
    end)
  end)
end

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
    },
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "Debug: start/continue" },
      { "<S-F5>", function() require("dap").terminate() end, desc = "Debug: stop" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "Debug: toggle breakpoint" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "Debug: step out" },
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Breakpoint" },
      { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end, desc = "Conditional breakpoint" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Start/continue" },
      { "<leader>da", function()
        require("dap").run({ type = "coreclr", name = "Attach", request = "attach", processId = require("dap.utils").pick_process })
      end, desc = "Attach to process" },
      { "<leader>dr", function() require("dap").restart() end, desc = "Restart" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "Terminate" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Debug UI" },
      { "<leader>de", function() require("dapui").eval() end, mode = { "n", "v" }, desc = "Evaluate" },
    },
    config = function()
      local dap, dapui = require("dap"), require("dapui")

      -- PATH first; else the manual install (Neovim may start without ~/.local/bin).
      local netcoredbg = vim.fn.exepath("netcoredbg")
      if netcoredbg == "" then
        netcoredbg = vim.env.HOME .. "/.local/opt/netcoredbg/netcoredbg"
      end

      -- netcoredbg starts a .dll as plain `dotnet`, so it needs PATH. Set the variables here
      -- for it to inherit: the adapter's `options.env` would replace the whole environment.
      vim.env.DOTNET_ROOT = vim.env.DOTNET_ROOT or (vim.env.HOME .. "/.dotnet")
      if not (":" .. vim.env.PATH .. ":"):find(":" .. vim.env.DOTNET_ROOT .. ":", 1, true) then
        vim.env.PATH = vim.env.PATH .. ":" .. vim.env.DOTNET_ROOT
      end

      dap.adapters.coreclr = {
        type = "executable",
        command = netcoredbg,
        args = { "--interpreter=vscode" },
      }
      dap.configurations.cs = {
        -- One entry only, so F5 starts without a menu (attach is <leader>da).
        { type = "coreclr", name = "Build and launch", request = "launch", program = build_dll, cwd = project_dir },
      }

      dapui.setup({ floating = { border = "single" } })
      require("nvim-dap-virtual-text").setup({})
      dap.listeners.after.event_initialized["dapui"] = function() dapui.open() end
      dap.listeners.before.event_terminated["dapui"] = function() dapui.close() end
      dap.listeners.before.event_exited["dapui"] = function() dapui.close() end

      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DapBreakpoint" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DapBreakpointCondition" })
      vim.fn.sign_define("DapLogPoint", { text = "◇", texthl = "DapLogPoint" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DapStopped", linehl = "DapStoppedLine" })
    end,
  },
}
