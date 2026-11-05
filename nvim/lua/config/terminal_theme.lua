-- Adapt the default colorscheme's UI to the host terminal, keeping syntax accents.
local M = {}
local terminal, fallback = {}, {}

local function blend(background, foreground, amount)
	local color = 0
	for _, shift in ipairs({ 16, 8, 0 }) do
		local bg = math.floor(background / 2 ^ shift) % 256
		local fg = math.floor(foreground / 2 ^ shift) % 256
		color = color + math.floor(bg + (fg - bg) * amount + 0.5) * 2 ^ shift
	end
	return color
end

local function apply_palette()
	if vim.g.colors_name ~= "default" then return end
	local fg, bg = terminal.fg or fallback.fg, terminal.bg or fallback.bg
	if not (fg and bg) then return end
	local muted = blend(bg, fg, 0.68)
	local border = blend(bg, fg, 0.25)
	local surface = blend(bg, fg, 0.04)
	local selected = blend(bg, fg, 0.16)
	local hi = vim.api.nvim_set_hl

	for _, group in ipairs({
		"StatusLine", "StatusLineNC", "MiniStatuslineDevinfo", "MiniStatuslineFilename",
		"MiniStatuslineFileinfo", "MiniStatuslineInactive",
	}) do
		hi(0, group, { bg = surface })
	end
	for _, mode in ipairs({ "Normal", "Insert", "Visual", "Replace", "Command", "Other" }) do
		hi(0, "MiniStatuslineMode" .. mode, { bg = surface, bold = true })
	end
	hi(0, "Comment", { fg = muted })
	for _, group in ipairs({ "LineNr", "NonText", "FoldColumn" }) do
		hi(0, group, { fg = blend(bg, fg, 0.45) })
	end
	hi(0, "Whitespace", { fg = blend(bg, fg, 0.18) })
	hi(0, "WinSeparator", { fg = border })
	hi(0, "CursorLineNr", { bold = true })
	hi(0, "CursorLine", { bg = surface })
	hi(0, "Visual", { fg = fg, bg = selected })

	hi(0, "NormalFloat", { fg = fg, bg = surface })
	hi(0, "FloatBorder", { fg = border, bg = surface })
	for _, group in ipairs({ "FloatTitle", "FloatFooter" }) do
		hi(0, group, { fg = fg, bg = surface, bold = true })
	end
	for _, group in ipairs({ "Pmenu", "PmenuKind", "PmenuExtra" }) do
		hi(0, group, { fg = fg, bg = surface })
	end
	for _, group in ipairs({ "PmenuSel", "PmenuKindSel", "PmenuExtraSel" }) do
		hi(0, group, { fg = fg, bg = selected })
	end
	hi(0, "PmenuBorder", { link = "FloatBorder" })
	hi(0, "PmenuSbar", { bg = surface })
	hi(0, "PmenuThumb", { bg = border })
	for _, group in ipairs({ "MiniPickNormal", "MiniFilesNormal" }) do
		hi(0, group, { link = "NormalFloat" })
	end
	for _, group in ipairs({ "MiniPickBorder", "MiniFilesBorder" }) do
		hi(0, group, { link = "FloatBorder" })
	end
	hi(0, "MiniPickMatchCurrent", { fg = fg, bg = selected, bold = true })
	hi(0, "MiniPickMatchRanges", { bold = true, underline = true })
	hi(0, "MiniPickHeader", { fg = muted, bold = true })
	for _, group in ipairs({ "MiniPickPrompt", "MiniPickPromptCaret", "MiniPickPromptPrefix" }) do
		hi(0, group, { fg = fg, bold = true })
	end

	for _, color in ipairs({ "Azure", "Blue", "Cyan", "Green", "Grey", "Orange", "Purple", "Red", "Yellow" }) do
		hi(0, "MiniIcons" .. color, { fg = muted })
	end
	for _, word in ipairs({ "Fixme", "Hack", "Todo", "Note" }) do
		hi(0, "MiniHipatterns" .. word, { bold = true, underline = word == "Fixme" or word == "Hack" })
	end
end

local function customize_default()
	fallback = vim.api.nvim_get_hl(0, { name = "Normal" })
	for _, group in ipairs({ "Normal", "NormalNC", "SignColumn" }) do
		vim.cmd("highlight " .. group .. " guibg=NONE ctermbg=NONE")
	end
	-- Plain text inherits the terminal foreground; syntax accents keep their colors.
	for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
		if fallback.fg and not hl.link and hl.fg == fallback.fg and hl.bg == nil then
			hl.fg, hl.ctermfg = nil, nil
			vim.api.nvim_set_hl(0, name, hl)
		end
	end
	apply_palette()
end

local function query_colors()
	if vim.g.colors_name == "default" and #vim.api.nvim_list_uis() > 0 then
		vim.api.nvim_ui_send("\027]10;?\007\027]11;?\007")
	end
end

local function receive_color(event)
	local sequence = event.data.sequence:gsub("\027\\$", ""):gsub("\007$", "")
	local command, red, green, blue = sequence:match("^\027%](1[01]);rgb:(%x+)/(%x+)/(%x+)$")
	if not command then return end
	local color = 0
	for _, channel in ipairs({ red, green, blue }) do
		if #channel > 4 then return end
		color = color * 256 + math.floor(tonumber(channel, 16) * 255 / (16 ^ #channel - 1) + 0.5)
	end
	local key = command == "10" and "fg" or "bg"
	if terminal[key] == color then return end
	terminal[key] = color
	vim.schedule(function()
		apply_palette()
		-- A background update can announce a live terminal theme change.
		if command == "11" and vim.g.colors_name == "default" then
			vim.api.nvim_ui_send("\027]10;?\007")
		end
		vim.cmd("redraw")
	end)
end

function M.setup()
	local group = vim.api.nvim_create_augroup("terminal-theme", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group, pattern = "default",
		callback = function()
			customize_default()
			vim.schedule(query_colors)
		end,
		desc = "Adapt the default theme to the terminal palette",
	})
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group, pattern = "*",
		callback = function()
			for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
				if not hl.link and (hl.italic or (hl.cterm and hl.cterm.italic)) then
					hl.italic = false
					if hl.cterm then hl.cterm.italic = false end
					vim.api.nvim_set_hl(0, name, hl)
				end
			end
		end,
		desc = "Keep text upright across theme changes",
	})
	vim.api.nvim_create_autocmd({ "UIEnter", "FocusGained" }, {
		group = group, callback = function() vim.schedule(query_colors) end,
		desc = "Refresh terminal colors on attach or focus",
	})
	vim.api.nvim_create_autocmd("TermResponse", {
		group = group, callback = receive_color,
		desc = "Update muted colors and popup surfaces from terminal replies",
	})
end

return M
