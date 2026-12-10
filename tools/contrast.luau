-- tools/contrast.luau
-- Asserts every documented text pair in every shipped theme at 4.5:1.
-- Run: .tools/luau.exe tools/contrast.luau

local bundle = require("../tests/.build/bundle")
local UI = bundle.UI
local Theme = UI.Theme

local minimum = 4.5
local failures = 0
local pairsChecked = 0
local worstRatio = math.huge
local worstName = ""

print("CONTRAST")

for _, themeName in ipairs(Theme.ThemeNames) do
	local colors = Theme.colorsFor(themeName)
	if colors == nil then
		print("  missing theme: " .. themeName)
		failures = failures + 1
	else
		for _, entry in ipairs(UI:ContrastAudit(themeName)) do
			pairsChecked = pairsChecked + 1
			local pair = { name = entry.name, fg = entry.foreground, bg = entry.background }
			local foreground = colors[pair.fg]
			local background = colors[pair.bg]
			if foreground == nil or background == nil then
				print(string.format("  %-7s %-28s missing role", themeName, pair.name))
				failures = failures + 1
			else
				local ratio = entry.ratio
				local ok = ratio >= minimum
				if ratio < worstRatio then
					worstRatio = ratio
					worstName = themeName .. " " .. pair.name
				end
				if not ok then
					failures = failures + 1
				end
				print(string.format("  %-7s %-28s %-14s %6.2f:1  min %.1f  %s", themeName, pair.name, pair.fg .. "/" .. pair.bg, ratio, minimum, ok and "ok" or "FAIL"))
			end
		end
	end
end

print(string.format("  worst pair: %s at %.2f:1", worstName, worstRatio))
print(string.format("CONTRAST: %d pairs across %d themes, %d failures", pairsChecked, #Theme.ThemeNames, failures))
if failures > 0 then
	error("contrast failures", 0)
end
