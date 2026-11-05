-- Run from nvim/: nvim --clean --headless -i NONE -l tests/terminal_theme.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
require("config.terminal_theme").setup()

local function hl(name)
	return vim.api.nvim_get_hl(0, { name = name, link = false })
end

local sent = {}
vim.api.nvim_ui_send = function(sequence) table.insert(sent, sequence) end

local function reply(sequence)
	vim.api.nvim_exec_autocmds("TermResponse", { data = { sequence = sequence } })
	-- Drain scheduled palette updates without waiting for terminal I/O.
	local done = false
	vim.schedule(function() done = true end)
	assert(vim.wait(100, function() return done end))
end

for _, palette in ipairs({
	{ mode = "light", fg = "4141/4e4e/6161", bg = "fafa/f7f7/efef", foreground = 0x414e61 },
	{ mode = "dark", fg = "8383/9494/9696", bg = "0000/2b2b/3636", foreground = 0x839496 },
}) do
	vim.o.background = palette.mode
	vim.cmd("colorscheme default")
	local accents = { String = hl("String"), Function = hl("Function") }
	assert(hl("NormalFloat").bg, "A fallback surface must exist without terminal replies")
	reply("\027]10;rgb:" .. palette.fg .. "\007")
	reply("\027]11;rgb:" .. palette.bg .. "\007")
	for name, value in pairs(vim.api.nvim_get_hl(0, {})) do
		assert(not value.italic and not (value.cterm and value.cterm.italic), name .. " must not use italics")
	end
	local surface = hl("NormalFloat")
	assert(surface.fg == palette.foreground)
	assert(hl("FloatBorder").bg == surface.bg and hl("FloatBorder").fg ~= surface.fg)
	assert(hl("Pmenu").bg == surface.bg and hl("MiniPickNormal").bg == surface.bg)
	assert(hl("PmenuSel").bg ~= surface.bg)
	assert(hl("MiniPickMatchCurrent").bg == hl("PmenuSel").bg)
	assert(hl("Normal").fg == nil and hl("Normal").bg == nil)
	assert(hl("StatusLine").bg == surface.bg and not hl("StatusLine").reverse)
	assert(hl("MiniStatuslineModeNormal").bg == surface.bg and hl("MiniStatuslineModeNormal").bold)
	assert(hl("MiniIconsRed").fg == hl("MiniIconsBlue").fg)
	assert(hl("MiniHipatternsTodo").bold and not hl("MiniHipatternsTodo").reverse)
	assert(hl("MiniHipatternsTodo").bg == nil and hl("MiniHipatternsFixme").underline)
	for name, value in pairs(accents) do
		assert(vim.deep_equal(hl(name), value), "Syntax accents must remain unchanged")
	end
	vim.cmd("colorscheme default")
	assert(hl("NormalFloat").bg == surface.bg, "Reload must retain terminal-derived surfaces")

	-- Replies received while another theme is active must not restyle that theme.
	vim.cmd("colorscheme quiet")
	local other = hl("NormalFloat")
	reply("\027]10;rgb:ff/ff/ff\007")
	assert(vim.deep_equal(hl("NormalFloat"), other))
	vim.cmd("colorscheme default")
	reply("\027]10;rgb:" .. palette.fg .. "\007")
	assert(hl("NormalFloat").bg == surface.bg)
	print("PASS: " .. palette.mode .. " palette, popup/selection contrast, syntax accents and reloads")
end

local before = hl("NormalFloat")
for _, sequence in ipairs({
	"\027]10;rgb:xyz/ff/ff", "\027]11;rgb:fffff/00/00",
	"\027]4;1;rgb:ff/ff/ff", "\027]10;rgb:ff/ff/ffjunk",
}) do
	reply(sequence)
end
assert(vim.deep_equal(hl("NormalFloat"), before), "Ignore malformed and unrelated replies")
reply("\027]10;rgb:f/8/0\007")
assert(hl("NormalFloat").fg == 0xff8800, "Scale short RGB channels")
reply("\027]10;rgb:4141/4e4e/6161\027\\")
assert(hl("NormalFloat").fg == 0x414e61, "Accept the ST response terminator")

-- Query only when a UI is attached, and avoid duplicate hooks after setup.
vim.api.nvim_list_uis = function() return { { stdout_tty = true } } end
require("config.terminal_theme").setup()
sent = {}
vim.api.nvim_exec_autocmds("FocusGained", {})
reply("unrelated")
assert(#sent == 1 and sent[1] == "\027]10;?\007\027]11;?\007")
print("PASS: response parsing, terminal refresh and idempotent setup")
