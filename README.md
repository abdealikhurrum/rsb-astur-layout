# rsb-astur-layout

An RSB status-bar widget that shows the tiling layout of the focused
workspace in the Astur window manager (for example `dwindle`, `columns`,
`scrolling ↕`). It updates as soon as you switch workspace or change layout.

## How it works

- `astur-layout.ps1` connects to Astur's GlazeWM-compatible WebSocket
  (`ws://127.0.0.1:6123`), subscribes to all events and prints the focused
  workspace's layout whenever it changes. It also re-checks every 2 seconds and
  reconnects if Astur restarts.
- `layout.luau` runs the helper and shows its latest line. When the layout is
  unknown (Astur isn't running), the widget hides.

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

## Options

```toml
[widget."astur/layout"]
format = "{layout}"   # e.g. "⊞ {layout}"
port = 6123           # Astur's WebSocket port
script = ""           # full path to astur-layout.ps1; empty = next to layout.luau
```

`script` only matters if your RSB config folder isn't `%APPDATA%\rsb`.

To rename a layout on the bar, edit the `NAMES` table at the top of
`layout.luau`. Style it in `style.css` with the `.layout` class.

## License

MIT, see [LICENSE](LICENSE).
