--!strict
-- layout: shows the tiling layout of Astur's focused workspace.
-- The helper astur-layout.ps1 (same folder) listens to Astur and prints the
-- layout each time it changes; this widget shows the latest line.
local rsb = require("@rsb")

local NAMES: { [string]: string } = {
	scrolling_vertical = "scrolling ↕",
}

return rsb.widget({
	name = "layout",
	options = {
		format = "{layout}",
		-- Full path to astur-layout.ps1. Empty: the copy next to this file,
		-- assuming RSB's config folder is %APPDATA%\rsb.
		script = "",
		-- Astur's GlazeWM-compatible WebSocket port.
		port = 6123,
	},
	permissions = {
		exec = { "powershell.exe" },
	},
	about = { title = "Astur layout" },
	setup = function(props, ctx)
		local command = { "powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass" }
		if props.script ~= "" then
			table.insert(command, "-File")
			table.insert(command, props.script)
			table.insert(command, "-Port")
			table.insert(command, tostring(props.port))
		else
			-- ctx.dir is this widget's folder, relative to the config folder.
			local rel = string.gsub(ctx.dir, "'", "''")
			table.insert(command, "-Command")
			table.insert(command, string.format(
				"& (Join-Path $env:APPDATA 'rsb\\%s\\astur-layout.ps1') -Port %d",
				rel, props.port
			))
		end
		local line = rsb.exec.lines(command)
		local label = rsb.computed(function()
			local value = line.value
			if value == nil or value == "" then
				return ""
			end
			local shown = NAMES[value] or value
			return (string.gsub(props.format, "{layout}", shown))
		end)
		return rsb.text({
			class = "layout",
			visible = function()
				return label.value ~= ""
			end,
			text = label,
		})
	end,
})
