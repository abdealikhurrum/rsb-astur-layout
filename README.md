# rsb-astur-layout

An RSB status-bar widget that shows the tiling layout of the focused
workspace in the Astur window manager (for example `dwindle`, `columns`,
`scrolling ↕`) in its own pill. It updates as soon as you switch workspace or
change layout. Click the pill for a list of layouts and pick one to switch to it.

## How it works

- `astur-layout.ps1` connects to Astur's GlazeWM-compatible WebSocket
  (`ws://127.0.0.1:6123`), subscribes to all events and prints the focused
  workspace's layout whenever it changes. It also re-checks every 2 seconds and
  reconnects if Astur restarts. With `-Set <layout|next|previous>` it sends
  Astur `command layout <name>` once and exits.
- `layout.luau` runs the helper and shows its latest line in a pill. Clicking
  it opens a popup listing the layouts, with the current one highlighted.
  When the layout is unknown (Astur isn't running), the widget hides.

Windows PowerShell 5.1 (built into Windows) is all it needs.

## Install

Put both files in a folder under RSB's `widgets` folder. The folder name and
file name make the widget's name. For `widgets\astur\layout.luau`:

```powershell
git clone https://github.com/abdealikhurrum/rsb-astur-layout "$env:APPDATA\rsb\widgets\astur"
```

Then add `astur/layout` to a zone in `bar.toml`:

```toml
[[bar]]
left = ["workspaces", "astur/layout", "media"]
```

Restart RSB after installing or updating the widget (tray icon > Quit, then
start it again, or `rsb quit` and run `rsb.exe`): `rsb reload` may keep
running the previous version of a widget file.

## Options

```toml
[widget."astur/layout"]
format = "{layout}"   # e.g. "⊞ {layout}"
click = "menu"        # "menu": choose from a list; "next": step to the next layout
layouts = ["dwindle", "master", "columns", "grid", "monocle"]   # what the list offers, in order (default: all 10)
port = 6123           # Astur's WebSocket port
script = ""           # full path to astur-layout.ps1; empty = next to layout.luau
```

`script` only matters if your RSB config folder isn't `%APPDATA%\rsb`.

To rename a layout on the bar, edit the `NAMES` table at the top of
`layout.luau`. Style the pill in `style.css` with the `.layout` class. The list's colours
follow Windows' light or dark theme and are set in `layout.luau`.

## License

MIT, see [LICENSE](LICENSE).
