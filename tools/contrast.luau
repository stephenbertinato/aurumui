-- tools/contrast.luau - asserts every documented text/background pair.
-- Run after tests/build-bundle.mjs.

local bundle = require("../tests/.build/bundle")
local report = bundle.UI:ContrastAudit()

local failures = 0
print("CONTRAST:")
for _, entry in ipairs(report) do
	print(string.format(
		"  %-24s %-18s %6.2f:1  min %.1f  %s",
		entry.name,
		entry.foreground .. "/" .. entry.background,
		entry.ratio,
		entry.minimum,
		entry.ok and "ok" or "FAIL"
	))
	if not entry.ok then
		failures = failures + 1
	end
end
print(string.format("CONTRAST: %d pairs, %d failures", #report, failures))
if failures > 0 then
	error("contrast failure", 0)
end
