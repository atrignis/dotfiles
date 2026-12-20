-- Colours from theme/generated/nvim-palette.lua (symlinked as theme/palette.lua).
-- No colourscheme plugin. Re-render with theme/switch.sh, then run :ThemeReload.
local M = {}

local function load_palette()
  package.loaded["theme.palette"] = nil
  local ok, p = pcall(require, "theme.palette")
  if ok then
    return p
  end
  vim.notify("theme: palette missing (run theme/render.sh nvim-palette.lua)", vim.log.levels.WARN)
end

function M.apply()
  local p = load_palette()
  if not p then
    return
  end
  M.palette = p
  local t = p.term

  vim.cmd("highlight clear")
  if vim.fn.exists("syntax_on") == 1 then
    vim.cmd("syntax reset")
  end
  vim.g.colors_name = "theme"
  vim.o.background = (tonumber(p.base:sub(2, 3), 16) or 0) > 0x80 and "light" or "dark"

  local function hl(group, spec)
    vim.api.nvim_set_hl(0, group, spec)
  end
  local function link(group, target)
    vim.api.nvim_set_hl(0, group, { link = target })
  end

  -- Editor UI
  hl("Normal", { fg = p.text, bg = p.bg })
  hl("NormalNC", { fg = p.text, bg = p.bg })
  hl("NormalFloat", { fg = p.text, bg = p.base })
  hl("FloatBorder", { fg = p.muted, bg = p.base })
  hl("FloatTitle", { fg = p.accent, bg = p.base, bold = true })
  hl("Cursor", { fg = p.on_accent, bg = p.accent })
  hl("CursorLine", { bg = p.raised })
  hl("CursorColumn", { bg = p.raised })
  hl("ColorColumn", { bg = p.raised })
  hl("LineNr", { fg = p.muted })
  hl("CursorLineNr", { fg = p.accent, bg = p.raised, bold = true })
  hl("SignColumn", { fg = p.muted, bg = p.bg })
  hl("FoldColumn", { fg = p.muted, bg = p.bg })
  hl("Folded", { fg = p.muted, bg = p.raised })
  hl("EndOfBuffer", { fg = p.bg })
  hl("NonText", { fg = p.border })
  hl("Whitespace", { fg = p.border })
  hl("SpecialKey", { fg = p.border })
  hl("Conceal", { fg = p.muted })
  hl("WinSeparator", { fg = p.border })
  link("VertSplit", "WinSeparator")
  hl("Visual", { bg = p.selection })
  hl("VisualNOS", { bg = p.selection })
  hl("Search", { fg = p.on_accent, bg = p.warning })
  hl("CurSearch", { fg = p.on_accent, bg = p.accent })
  hl("IncSearch", { fg = p.on_accent, bg = p.accent })
  hl("Substitute", { fg = p.on_accent, bg = p.error })
  hl("MatchParen", { fg = p.on_accent, bg = p.accent })
  hl("Directory", { fg = p.accent })
  hl("Title", { fg = p.accent, bold = true })
  hl("Question", { fg = p.accent })
  hl("MoreMsg", { fg = p.success })
  hl("ModeMsg", { fg = p.text })
  hl("ErrorMsg", { fg = p.error })
  hl("WarningMsg", { fg = p.warning })
  hl("WildMenu", { fg = p.on_accent, bg = p.accent })

  -- Bars, popup menu, tabs
  hl("StatusLine", { fg = p.text, bg = p.raised })
  hl("StatusLineNC", { fg = p.muted, bg = p.surface })
  hl("TabLine", { fg = p.muted, bg = p.surface })
  hl("TabLineSel", { fg = p.on_accent, bg = p.accent })
  hl("TabLineFill", { bg = p.surface })
  hl("WinBar", { fg = p.text, bg = p.bg })
  hl("WinBarNC", { fg = p.muted, bg = p.bg })
  hl("Pmenu", { fg = p.text, bg = p.surface })
  hl("PmenuSel", { fg = p.text, bg = p.selection, bold = true })
  hl("PmenuSbar", { bg = p.raised })
  hl("PmenuThumb", { bg = p.border })
  hl("PmenuMatch", { fg = p.accent, bold = true })
  hl("PmenuMatchSel", { fg = p.accent, bg = p.selection, bold = true })

  -- Syntax: terminal-palette colours, like the Micro scheme
  hl("Comment", { fg = p.muted, italic = true })
  hl("Constant", { fg = t.magenta })
  hl("String", { fg = t.green })
  hl("Character", { fg = t.green })
  hl("Number", { fg = t.magenta })
  hl("Boolean", { fg = t.magenta })
  hl("Float", { fg = t.magenta })
  hl("Identifier", { fg = t.blue })
  hl("Function", { fg = t.blue })
  hl("Statement", { fg = t.cyan })
  hl("Conditional", { fg = t.cyan })
  hl("Repeat", { fg = t.cyan })
  hl("Label", { fg = t.cyan })
  hl("Operator", { fg = p.text })
  hl("Keyword", { fg = t.cyan })
  hl("Exception", { fg = t.cyan })
  hl("PreProc", { fg = t.bright_magenta })
  hl("Include", { fg = t.bright_magenta })
  hl("Define", { fg = t.bright_magenta })
  hl("Macro", { fg = t.bright_magenta })
  hl("Type", { fg = t.yellow })
  hl("StorageClass", { fg = t.cyan })
  hl("Structure", { fg = t.yellow })
  hl("Typedef", { fg = t.yellow })
  hl("Special", { fg = t.cyan })
  hl("SpecialChar", { fg = t.cyan })
  hl("Delimiter", { fg = p.text })
  hl("Underlined", { fg = t.blue, underline = true })
  hl("Todo", { fg = t.yellow, bold = true })
  hl("Error", { fg = p.error })

  -- Treesitter and LSP semantic tokens mostly link to the groups above; set the few that differ
  hl("@variable", { fg = p.text })
  hl("@variable.builtin", { fg = t.magenta })
  hl("@variable.parameter", { fg = p.text })
  hl("@property", { fg = p.text })
  hl("@field", { fg = p.text })
  hl("@constructor", { fg = t.yellow })
  hl("@tag", { fg = t.blue })
  hl("@tag.attribute", { fg = t.yellow })
  hl("@tag.delimiter", { fg = p.muted })
  hl("@punctuation", { fg = p.muted })
  hl("@markup.heading", { fg = p.accent, bold = true })
  hl("@markup.link", { fg = t.blue, underline = true })
  hl("@markup.raw", { fg = t.green })
  hl("@markup.strong", { bold = true })
  hl("@markup.italic", { italic = true })
  hl("@lsp.type.namespace", { fg = p.text })
  hl("@lsp.type.class", { fg = t.yellow })
  hl("@lsp.type.interface", { fg = t.yellow })
  hl("@lsp.type.struct", { fg = t.yellow })
  hl("@lsp.type.enum", { fg = t.yellow })
  hl("@lsp.type.enumMember", { fg = t.magenta })
  hl("@lsp.type.parameter", { fg = p.text })
  hl("@lsp.type.property", { fg = p.text })
  hl("@lsp.type.method", { fg = t.blue })
  hl("@lsp.type.function", { fg = t.blue })

  -- Diagnostics and LSP
  hl("DiagnosticError", { fg = p.error })
  hl("DiagnosticWarn", { fg = p.warning })
  hl("DiagnosticInfo", { fg = p.info })
  hl("DiagnosticHint", { fg = p.muted })
  hl("DiagnosticOk", { fg = p.success })
  hl("DiagnosticUnderlineError", { undercurl = true, sp = p.error })
  hl("DiagnosticUnderlineWarn", { undercurl = true, sp = p.warning })
  hl("DiagnosticUnderlineInfo", { undercurl = true, sp = p.info })
  hl("DiagnosticUnderlineHint", { undercurl = true, sp = p.muted })
  hl("DiagnosticVirtualTextError", { fg = p.error })
  hl("DiagnosticVirtualTextWarn", { fg = p.warning })
  hl("DiagnosticVirtualTextInfo", { fg = p.info })
  hl("DiagnosticVirtualTextHint", { fg = p.muted })
  hl("LspReferenceText", { bg = p.selection })
  hl("LspReferenceRead", { bg = p.selection })
  hl("LspReferenceWrite", { bg = p.selection })
  hl("LspInlayHint", { fg = p.muted, bg = p.raised, italic = true })
  hl("LspCodeLens", { fg = p.muted })
  hl("LspSignatureActiveParameter", { fg = p.accent, bold = true })

  -- Diff and git
  hl("DiffAdd", { fg = p.success })
  hl("DiffChange", { fg = p.warning })
  hl("DiffDelete", { fg = p.error })
  hl("DiffText", { fg = p.on_accent, bg = p.warning })
  hl("Added", { fg = p.success })
  hl("Changed", { fg = p.warning })
  hl("Removed", { fg = p.error })
  hl("GitSignsAdd", { fg = p.success })
  hl("GitSignsChange", { fg = p.warning })
  hl("GitSignsDelete", { fg = p.error })
  hl("GitSignsCurrentLineBlame", { fg = p.muted, italic = true })
  hl("SpellBad", { undercurl = true, sp = p.error })
  hl("SpellCap", { undercurl = true, sp = p.warning })

  hl("PanelNormal", { fg = p.text, bg = p.base }) -- terminal panel (config/keymaps.lua)

  -- Plugins
  -- Floats sit on the darker base with quiet borders; the accent marks only what has focus
  hl("TelescopeNormal", { fg = p.text, bg = p.base })
  hl("TelescopeBorder", { fg = p.border, bg = p.base })
  hl("TelescopePromptNormal", { fg = p.text, bg = p.base })
  hl("TelescopePromptBorder", { fg = p.border_active, bg = p.base })
  hl("TelescopePromptTitle", { fg = p.accent, bg = p.base, bold = true })
  hl("TelescopePreviewTitle", { fg = p.muted, bg = p.base, italic = true })
  hl("TelescopePromptPrefix", { fg = p.accent, bg = p.base, bold = true })
  hl("TelescopePromptCounter", { fg = p.muted, bg = p.base })
  hl("TelescopeResultsComment", { fg = p.muted, italic = true })
  hl("TelescopeSelection", { fg = p.text, bg = p.selection })
  hl("TelescopeMatching", { fg = p.accent, bold = true })
  hl("TelescopeSelectionCaret", { fg = p.accent, bg = p.selection })

  hl("NeoTreeNormal", { fg = p.text, bg = p.base })
  hl("NeoTreeNormalNC", { fg = p.text, bg = p.base })
  hl("NeoTreeEndOfBuffer", { fg = p.base, bg = p.base })
  hl("NeoTreeWinSeparator", { fg = p.border, bg = p.base })
  hl("NeoTreeRootName", { fg = p.accent, bold = true })
  hl("NeoTreeDirectoryName", { fg = p.text })
  hl("NeoTreeDirectoryIcon", { fg = p.accent })
  hl("NeoTreeIndentMarker", { fg = p.border })
  hl("NeoTreeDotfile", { fg = p.muted })
  hl("NeoTreeGitModified", { fg = p.warning })
  hl("NeoTreeGitAdded", { fg = p.success })
  hl("NeoTreeGitUntracked", { fg = p.success })
  hl("NeoTreeGitDeleted", { fg = p.error })
  hl("NeoTreeGitConflict", { fg = p.error, bold = true })
  hl("NeoTreeFloatBorder", { fg = p.muted, bg = p.base })
  hl("NeoTreeCursorLine", { bg = p.selection })

  hl("BlinkCmpMenu", { fg = p.text, bg = p.base })
  hl("BlinkCmpMenuBorder", { fg = p.muted, bg = p.base })
  hl("BlinkCmpMenuSelection", { fg = p.text, bg = p.selection, bold = true })
  hl("BlinkCmpDoc", { fg = p.text, bg = p.base })
  hl("BlinkCmpDocBorder", { fg = p.muted, bg = p.base })
  hl("BlinkCmpSignatureHelp", { fg = p.text, bg = p.base })
  hl("BlinkCmpSignatureHelpBorder", { fg = p.muted, bg = p.base })
  hl("BlinkCmpLabelMatch", { fg = p.accent, bold = true })
  hl("BlinkCmpLabelDeprecated", { fg = p.muted, strikethrough = true })
  hl("BlinkCmpGhostText", { fg = p.muted })

  hl("WhichKey", { fg = p.accent })
  hl("WhichKeyGroup", { fg = t.blue })
  hl("WhichKeyDesc", { fg = p.text })
  hl("WhichKeySeparator", { fg = p.muted })
  hl("WhichKeyNormal", { fg = p.text, bg = p.base })
  hl("WhichKeyBorder", { fg = p.muted, bg = p.base })

  hl("IblIndent", { fg = p.border })
  hl("IblScope", { fg = p.muted })

  hl("TroubleNormal", { fg = p.text, bg = p.surface })
  hl("TroubleNormalNC", { fg = p.text, bg = p.surface })

  hl("DapBreakpoint", { fg = p.error })
  hl("DapBreakpointCondition", { fg = p.warning })
  hl("DapLogPoint", { fg = p.info })
  hl("DapStopped", { fg = p.success })
  hl("DapStoppedLine", { bg = p.selection })
  link("NvimDapVirtualText", "Comment")

  hl("LazyNormal", { fg = p.text, bg = p.base })
  hl("LazyButton", { fg = p.text, bg = p.raised })
  hl("LazyButtonActive", { fg = p.on_accent, bg = p.accent })
  hl("LazyH1", { fg = p.on_accent, bg = p.accent, bold = true })

  vim.api.nvim_exec_autocmds("User", { pattern = "ThemeApplied", modeline = false })
end

function M.setup()
  M.apply()
  vim.api.nvim_create_user_command("ThemeReload", M.apply, { desc = "Reload colours from theme/generated" })
end

return M
