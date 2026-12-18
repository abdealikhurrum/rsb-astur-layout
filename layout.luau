--!strict
-- layout: shows the tiling layout of Astur's focused workspace in its own
-- pill. Click it for a menu of layouts.
-- The helper astur-layout.ps1 (same folder) listens to Astur and prints the
-- layout each time it changes; with -Set it changes the layout.
local rsb = require("@rsb")

-- How a layout name is shown on the bar and in the menu.
local NAMES: { [string]: string } = {
	dwindle = "dwindle",
	master = "master",
	columns = "columns",
	rows = "rows",
	grid = "grid",
	monocle = "monocle",
	scrolling = "scrolling",
	scrolling_vertical = "scrolling ↕",
	mosaic = "mosaic",
	floating = "floating",
}

local ALL = { "dwindle", "master", "columns", "rows", "grid", "monocle", "scrolling", "scrolling_vertical", "mosaic", "floating" }

local function shown(name: string): string
	return NAMES[name] or name
end

return rsb.widget({
	name = "layout",
	options = {
		format = "{layout}",
		-- Full path to astur-layout.ps1. Empty: the copy next to this file,
		-- assuming RSB's config folder is %APPDATA%\rsb.
		script = "",
		-- Astur's GlazeWM-compatible WebSocket port.
		port = 6123,
		-- Left click: "menu" (choose a layout) or "next" (step to the next one).
		click = "menu",
		-- The layouts in the menu, in order.
		layouts = ALL,
	},
	permissions = {
		exec = { "powershell.exe" },
	},
	about = { title = "Astur layout" },
	setup = function(props, ctx)
		-- powershell.exe arguments that run the helper with extra arguments.
		local function helper(extra: { string }): { string }
			local command = { "powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass" }
			if props.script ~= "" then
				table.insert(command, "-File")
				table.insert(command, props.script)
				table.insert(command, "-Port")
				table.insert(command, tostring(props.port))
				for _, a in extra do
					table.insert(command, a)
				end
			else
				-- ctx.dir is this widget's folder, relative to the config folder.
				-- Every extra argument is a checked layout name, so it is safe here.
				local rel = string.gsub(ctx.dir, "'", "''")
				table.insert(command, "-Command")
				table.insert(command, string.format(
					"& (Join-Path $env:APPDATA 'rsb\\%s\\astur-layout.ps1') -Port %d %s",
					rel, props.port, table.concat(extra, " ")
				))
			end
			return command
		end

		local line = rsb.exec.lines(helper({}))
		local current = rsb.computed(function(): string
			return string.match(line.value or "", "^%s*(.-)%s*$") or ""
		end)
		local open = rsb.state(false)

		local function set(name: string)
			if not string.match(name, "^[a-z_]+$") then
				return
			end
			rsb.task.spawn(function()
				local r = rsb.exec.run(helper({ "-Set", name }), { timeout = "10s" })
				if not r.ok then
					rsb.log.warn("astur layout: could not set", name, r.stderr)
				end
			end)
		end

		local label = rsb.computed(function(): string
			local value = current.value
			if value == "" then
				return ""
			end
			return (string.gsub(props.format, "{layout}", shown(value)))
		end)

		return rsb.row({
			class = { "item", "layout" },
			visible = function()
				return label.value ~= ""
			end,
			tooltip = "Layout: click to choose",
			on_click = function(_e)
				if props.click == "next" then
					set("next")
				else
					open.value = not open:peek()
				end
			end,
			rsb.text({ text = label }),
			rsb.popup({
				name = "astur-layout",
				open = open,
				placement = "below",
				align = "start",
				dismiss = { outside = true, escape = true },
				rsb.column({
					class = "layout-menu",
					style = function()
						local dark = rsb.theme.dark
						return {
							background = if dark then "#202020" else "#f9f9f9",
							color = if dark then "#ffffff" else "#1a1a1a",
							border = if dark then "1px solid #3a3a3a" else "1px solid #d0d0d0",
							border_radius = 8,
							padding = 4,
							gap = 2,
						}
					end,
					rsb.each(props.layouts, function(name: string)
						return rsb.text({
							class = function()
								return if name == current.value then { "layout-option", "current" } else { "layout-option" }
							end,
							style = function()
								return {
									padding = "4px 12px",
									border_radius = 6,
									background = if name == current.value then "rgba(127,127,127,0.25)" else "none",
								}
							end,
							text = shown(name),
							on_click = function()
								open.value = false
								set(name)
							end,
						})
					end),
				}),
			}),
		})
	end,
})