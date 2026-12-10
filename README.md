# AurumUI

A window library for Roblox Luau. One file, no dependencies. It runs under an
executor with `loadstring(game:HttpGet(...))()` and in Studio.

Built for the Miner's Haven script. The visual rules are written down in
[Design system](#design-system), and `tools/check.mjs` enforces the numeric
ones.

- Version: 1.1.0
- License: MIT (icons: ISC, see `assets/lucide/LICENSE`)
- Roblox: GUI API only, no `TweenService`, no image assets required
- Themes: `dark`, `light`, `ember`
- Icons: Lucide, atlas or runtime fallback

## Install

Executor:

```lua
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/stephenbertinato/aurumui/main/dist/AurumUI.luau"))()
```

Pin a tag or commit instead of `main` if you deploy this to other people:

```lua
local SOURCE = "https://raw.githubusercontent.com/stephenbertinato/aurumui/v1.1.0/dist/AurumUI.luau"
local UI = assert(loadstring(game:HttpGet(SOURCE)))()
```

Studio:

1. Put `dist/AurumUI.luau` in `ReplicatedStorage`.
2. `local UI = require(game.ReplicatedStorage.AurumUI)`.

The built file is a plain chunk. It returns one table and creates nothing
until you call `UI:Create`.

## Icons

Every icon is a Lucide icon. The library has no hand-drawn shapes, no emoji
and no text glyphs.

The shipped atlas is `assets/lucide/atlas.png`. It is white on transparent,
with a 2x grid (48px cells) and a 4x grid (96px cells) on a 24-unit grid, 2px
stroke, and 2 units of padding inside every cell so nothing clips.
`assets/lucide/icons.json` maps every Lucide name to its pixel rect and
normalized UV rect in both densities.

Upload `assets/lucide/atlas.png` to Roblox as an image, then set the id:

```lua
UI.IconAtlas = "rbxassetid://1234567890"
```

Until an atlas is set, or if the atlas image fails to load, each icon is
rasterized at runtime from the real Lucide path data into an `EditableImage`.
That fallback is real vector data, not redrawn shapes. A name that does not
exist shows a visible red placeholder and warns once, never a blank box.

Icons are used at 16, 20 or 24 px, vertically centred, and tinted only from
palette roles (`text`, `muted`, `accent`, `onAccent`, `success`, `warning`,
`danger`).

Vendored names:

```
house route database settings bug search check x
chevron-down chevron-right chevron-left plus play
grip-vertical info triangle-alert clock zap move
trash-2 refresh-cw save download upload minus circle-alert
```

`UI.Icon.has(name)` reports whether a name exists. `UI.Icon.names` is the
list. `UI.Icon.AtlasId` holds the current id.

## Quick start

```lua
local UI = loadstring(game:HttpGet(SOURCE))()
UI.IconAtlas = "rbxassetid://1234567890"

local win = UI:Create({
    title = "Miner's Haven",
    subtitle = "AurumUI " .. UI.Version,
    key = Enum.KeyCode.RightShift,
})

local tab = win:Tab("Home", "house")
local section = tab:Section("Actions")

section:Button({
    text = "Run route",
    icon = "play",
    onActivate = function() print("run") end,
})

section:Toggle({
    text = "Auto route",
    description = "Route new ore.",
    default = true,
    configKey = "autoRoute",
}):OnChanged(function(value)
    print("auto route", value)
end)

UI:SetTheme("light")
UI:Notify({ title = "Ready", text = "The window is open.", tone = "success" })
```

`win:Tab(name, icon)` takes an optional Lucide name. The name list is above.

## API

### `UI`

| Member | Returns | Notes |
| --- | --- | --- |
| `UI.Version` | string | Stamped by the build from `VERSION`. |
| `UI.Name` | string | `"AurumUI"`. |
| `UI.Theme` | table | Colors, spacing, sizes, radii, type. |
| `UI.Motion` | table | Every duration and spring constant. |
| `UI.Themes` | table | `{ "dark", "light", "ember" }`. |
| `UI.Config` | table | Live config state, status and version. |
| `UI.Icon` | table | `has`, `names`, `setAtlas`, `AtlasId`. |
| `UI.IconAtlas` | string | Get or set the atlas asset id. |
| `UI:Create(config)` | Window | New window. |
| `UI:SetTheme(name)` | boolean | Repaints every live window. Returns false for an unknown name. |
| `UI:GetTheme()` | string | Active theme name. |
| `UI:Notify(opts)` | Notification | Stacked toast. |
| `UI:Modal(opts)` | Modal | Confirm dialog object. |
| `UI:ContextMenu(opts)` | ContextMenu | Menu object. |
| `UI:SaveConfig()` | boolean | Writes now. |
| `UI:LoadConfig()` | boolean | Reads the file and applies it to live components. |
| `UI:ResetConfig()` | boolean | Defaults, removes the file, writes defaults. |
| `UI:ExportConfig(asJSON)` | table or string | Full config with schema metadata. |
| `UI:ImportConfig(data)` | boolean | Table or JSON string. |
| `UI:ContrastAudit(theme?)` | table | Ratios for one theme, or the active one. |
| `UI:PrintContrastReport()` | nil | Prints all themes. |
| `UI:Diagnostics()` | table | `windows`, `paint`, `screens`, `theme`, `iconAtlas`. |
| `UI:Destroy()` | nil | Destroys windows, overlays, tooltips, animations, paint. |

`config` for `Create`:

| Key | Type | Default |
| --- | --- | --- |
| `title` | string | `"AurumUI"` |
| `subtitle` | string | `"Miner's Haven"` |
| `width`, `height` | number | 880, 580 |
| `minSize`, `maxSize` | `Vector2` | 640x440, 1180x800 |
| `key` | `Enum.KeyCode` or `false` | `RightShift` (hide/show) |

### Window

| Method | Returns | Notes |
| --- | --- | --- |
| `win:Tab(name, icon?)` | Tab | Creates and shows the first tab. |
| `win:SelectTab(indexOrTabOrName)` | Window | Switches pages. |
| `win:SetTitle(text)` | Window | Updates the titlebar and the config key. |
| `win:SetKey(keyCode)` | Window | Changes the hide key. `false` disables it. |
| `win:SetVisible(bool)` | Window | Hides or shows the whole window. |
| `win:IsVisible()` | boolean | |
| `win:SetCollapsed(bool)` | Window | Collapses to the titlebar. |
| `win:SetPosition(x, y)` | Window | Clamped inside the viewport. |
| `win:GetSize()` | `Vector2` | |
| `win:SetSize(w, h)` | Window | Clamped to the min and max size. |
| `win:Notify(opts)` | Notification | Shortcut for `UI:Notify`. |
| `win:SaveConfig()` | Window | |
| `win:LoadConfig()` | Window | |
| `win:ResetConfig()` | Window | |
| `win:Destroy()` | nil | Saves state, disconnects, destroys. |

Window behavior:

- Drag the titlebar. The window clamps inside the viewport.
- Resize from the bottom-right grip. Sizes clamp to `minSize` and `maxSize`
  and to the screen.
- The close and collapse buttons sit in the titlebar.
- Position, size, collapsed state, active tab and theme persist. Config keys
  are per window title.
- `RightShift` hides and shows the window by default. Typing in a text field
  does not toggle it.

### Tab

| Method | Returns | Notes |
| --- | --- | --- |
| `tab:Section(title, opts?)` | Section | `opts.note` is muted text on the right. |
| `tab:SetNote(text)` | Tab | Replaces the page subtitle. |
| `tab:Select()` | Tab | |
| `tab:Destroy()` | nil | |

Tabs animate their selection indicator with a spring. The page scrolls when
the content is taller than the window.

### Section and Group

`section:Group(title, description?)` creates a second-level header with a
hairline divider. A group has the same component methods as a section.

```lua
local group = section:Group("Advanced")
group:Toggle({ text = "Verbose log" })
```

| Method | Notes |
| --- | --- |
| `section:SetTitle(text)` | |
| `section:Destroy()` | Destroys every row it owns. |

### Component objects

Every component returns one object:

| Method | Notes |
| --- | --- |
| `:Set(value)` | Sets the value and fires `OnChanged`. |
| `:Get()` | Current value. |
| `:OnChanged(fn)` | Fires now with the current value, then on every change. |
| `:Destroy()` | Cancels its animations, disconnects, destroys its rows. |
| `:SetVisible(bool)` | Hides the row. |
| `:SetTooltip(text)` | Tooltip on hover. |
| `:SetColor(role, color)` | Per-component colour override for its subtree. |
| `:ClearColor(role?)` | Removes one override, or all of them. |

Extras: `Button:SetLoading`, `Button:SetEnabled`, `Badge:SetTone`,
`Input:SetError`, `Input:GetError`, `Keybind:ClearCapture`, `Table:SetRows`,
`Table:GetRows`, `Table:GetSelected`, `Table:SetEmpty`, `Progress:Set` (0 to
1), `Notification:Close`, `Notification:SetTitle`, `Notification:SetTone`.

### Components

All options are tables: `section:Toggle({ text = "Auto route" })`.

#### Button

| Option | Type | Notes |
| --- | --- | --- |
| `text` | string | Label. |
| `icon` | string | Lucide name. |
| `tone` | `"default"`, `"accent"`, `"danger"` | |
| `enabled` | boolean | Default true. |
| `confirm` | boolean | First click asks, second click fires. |
| `confirmText` | string | Default `"Click again to confirm"`. |
| `onActivate` | `function(button)` | |

```lua
local run = section:Button({ text = "Run route", icon = "play" })
run:SetLoading(true)   -- sweeps a 2px bar, blocks clicks
run:SetLoading(false)
run:OnChanged(function(clicks) print(clicks) end)
```

#### Toggle

`text`, `description`, `default` (boolean), `configKey`, `onChanged(value)`.

#### Slider

`text`, `min`, `max`, `step`, `default`, `suffix`, `format(value)`,
`configKey`, `onChanged(value)`. Drag the track, click to jump, or click the
readout and type a value.

#### Dropdown

`text`, `items` (array of strings), `default`, `multi`, `search` (default
true), `placeholder`, `configKey`, `onChanged(value | values)`.

The panel is searchable, scrollable and keyboard driven: Up, Down, Enter,
Escape. With `multi = true`, `Get` returns an array of strings.

#### Input

`text`, `placeholder`, `default`, `description`, `validate(value) -> ok,
message`, `configKey`, `onChanged(value)`.

Validation runs on focus loss and on Set. The error line is inside the row, so
the layout does not move.

#### Keybind

`text`, `default` (`Enum.KeyCode`), `configKey`, `onChanged(key)`. Click the
keycap, then press a key. Escape cancels, Backspace clears. A key owned by
another bind is rejected and the field shows the owner.

#### ColorPicker

`text`, `default` (`Color3`), `configKey`, `onChanged(color)`. The popover has
a saturation/value square, a hue strip and a hex field.

#### Label

`text`, `muted` (boolean), `size` (`Theme.Type.*`), `color`, `font`, `tone`.
`tone` reads a palette role; `color` sets a fixed `Color3`.

#### Paragraph

`text`. Wrapped, muted, fixed row height.

#### Divider

No options. A 1px hairline on the shared grid.

#### Badge

`label`, `text`, `tone` (`"neutral"`, `"accent"`, `"success"`, `"warning"`,
`"danger"`).

#### Progress

`text`, `value` (0 to 1), `format(value, percent)`. The fill animates on Set.

#### Table

`columns` (`{ key, label, width }`; `width` is a flex weight), `rows` (array
of tables), `configKey`, `onSelect(row)`. Header row plus a scrolling body.
Five rows are visible before it scrolls.

#### Search

`text`, `placeholder`, `default`, `configKey`, `onChanged(query)`.

#### Empty

`title`, `text`. Centered icon, title and muted line.

#### Loading

`text`. An indeterminate 2px sweep. It stops when destroyed.

#### Tooltip

`label`, `text`. Hover the row to show the tooltip. Every component also has
`SetTooltip`.

### Overlays

#### Notification

```lua
local toast = UI:Notify({
    title = "Route saved",
    text = "3 ores routed.",
    tone = "success",      -- neutral, accent, success, warning, danger
    duration = 5,          -- seconds; 0 keeps it open
})
toast:SetTitle("Updated")
toast:Close()
```

Toasts stack from the bottom right, fade in, auto-dismiss and have a close
button. They return the standard component object.

#### Modal

```lua
local modal = UI:Modal({
    title = "Reset routes?",
    text = "This cannot be undone.",
    confirmText = "Reset",
    cancelText = "Keep",
    danger = true,
    onConfirm = function() end,
    onCancel = function() end,
})
modal:Open()
```

`modal:Close()`, `modal:IsOpen()`. Enter confirms, Escape cancels.

#### ContextMenu

```lua
local menu = UI:ContextMenu({
    items = {
        { text = "Inspect", icon = "search", onActivate = function() end },
        { separator = true },
        { text = "Remove", icon = "trash-2", tone = "danger", onActivate = function() end },
    },
})
menu:Open(x, y)
```

`OpenAt(x, y)` is an alias. The menu clamps inside the viewport and closes on
Escape, an outside click, or an item.

## Themes

Components never read hex. Every colour is a palette ROLE. The three themes
are data in `src/01-tokens.luau`, and `UI:SetTheme(name)` swaps the palette and
repaints every bound instance in place. No window is rebuilt, so scroll
position, focus and animations survive.

### Roles

| Role | Dark | Light | Ember |
| --- | --- | --- | --- |
| `window` | `0E1013` | `F5F6F8` | `14100D` |
| `sidebar` | `13161A` | `ECEFF3` | `1A1512` |
| `card` | `181C21` | `FFFFFF` | `201A16` |
| `panel` | `13161A` | `ECEFF3` | `1A1512` |
| `control` | `20252B` | `E7EBF0` | `28211B` |
| `field` | `20252B` | `F2F4F7` | `28211B` |
| `line` | `2A3038` | `D2D8E0` | `3A2F26` |
| `lineStrong` | `3A434D` | `B9C2CD` | `4A3C31` |
| `lineSoft` | `23282F` | `E4E8EE` | `2B231D` |
| `text` | `E9EBEE` | `16191E` | `F3ECE4` |
| `muted` | `A0A8B3` | `5C6572` | `B4A69A` |
| `placeholder` | `8C95A2` | `5F6874` | `A09386` |
| `accent` | `D6A44C` | `8A610F` | `E08B5A` |
| `onAccent` | `0E1013` | `FFFFFF` | `1A120C` |
| `success` | `55B77F` | `256B43` | `74C08F` |
| `warning` | `DDA34C` | `8C5A00` | `E5B45F` |
| `danger` | `E2776E` | `B03A2F` | `EF8479` |

Derived fills, computed per theme and never written as hex: `hover` (control
mixed 7% toward text), `press` (12%). `white` and `black` are fixed and used
only by the colour picker.

Contrast is computed at runtime (`UI:ContrastAudit`) and in the gate for every
theme. 48 pairs, all at or above 4.5:1. The lowest pair across the three
themes is `light` accent on control at 4.62:1.

### Per-component override

```lua
section:Button({ text = "Depart", tone = "accent" }):SetColor("accent", Color3.fromRGB(80, 180, 255))
```

The override wins over the theme and survives a theme swap. `:ClearColor()`
returns the component to the palette.

## Config

Every persisted control has a typed schema: key, type, default and an optional
validator. Values persist across sessions with window position, size,
collapsed state, active tab and theme.

### Schema and keys

Pass `configKey` to keep a value stable when labels change:

```lua
section:Slider({
    text = "Depth",
    min = 0, max = 200, step = 5, default = 40,
    configKey = "miningDepth",
})
```

If you omit it, a key is derived from tab, section, kind and label. A full
override is also accepted:

```lua
section:Toggle({
    text = "Experimental",
    config = { type = "boolean", default = false, validate = function(v) return type(v) == "boolean" end },
})
```

Types: `boolean`, `number`, `string`, `keybind`, `color`, `array`, `table`.
Buttons and display-only primitives are not settings, so they are not saved.

### File and safety

- File: `aurumui_config.json` in the executor workspace, version `2`.
- Save is debounced (1.5 s). `UI:SaveConfig()` writes at once. `win:Destroy()`
  and `UI:Destroy()` flush.
- Atomic write: encode, write `.tmp`, read it back and compare, copy the old
  file to `.bak`, write the final file, verify, remove the temp. When the
  executor exposes `rename`, that is used instead of the copy. A crash can
  leave the old `.bak` or a verified `.tmp`, never a half-written final file.
- Load order: final, then `.bak`, then `.tmp`.
- A corrupt or recovered file falls back to defaults with one visible warning
  toast and a `Config.status` of `corrupt` or `recovered`. A missing first-run
  file starts at defaults and logs once (nothing was lost, so no toast).
- A wrong type in the file is restored to that control's default, logged, and
  the status becomes `repaired`.
- Version 1 files (the old geometry-only state) migrate to version 2 on load.
- In Studio, or without a file API, values live for the session only.

### Export and import

```lua
local tableCopy = UI:ExportConfig()
local json = UI:ExportConfig(true)
UI:ImportConfig(tableCopy)
UI:ImportConfig(json)
```

The export carries `version`, `theme`, `windows` and every value with its
type. Import validates and migrates before it applies. Junk returns false.

Window titles are the config identity. Use a unique title per window if you
open two at once.

## Design system

No gradients on surfaces, no blur, no drop shadows, no 24px corners on
rectangles, no emoji, no all-caps labels, no second accent color.

### Spacing

The only gaps and paddings: `4, 8, 12, 16, 24, 32` (`Theme.Space.xs` to
`xxl`). Row heights, padding, gaps and card insets are multiples of 4.
Hairlines are 1px, indicators 2px.

### Type

Four roles, sentence case:

| Role | Size | Font |
| --- | --- | --- |
| Title | 20 | GothamBold |
| Section header | 14 | GothamMedium |
| Body | 13 | Gotham |
| Muted | 12 | Gotham |

### Radii

4 for inner pieces, 6 for controls, 8 for cards and the window, pill for tags
and knobs. The window is 8, never 24.

### Motion

All motion is driven by our own integrator on one `RenderStepped` connection.
No `TweenService`, no `TweenInfo`, no cloned frames and no per-frame rebuilds.
Only `Position`, `Size` and transparency properties are animated.

| Token | Value | Used by |
| --- | --- | --- |
| `hover` | 100 ms | hover fills |
| `press` | 80 ms | press fill |
| `open` | 180 ms | window, modal |
| `close` | 140 ms | dismissals |
| `dropdown` | 120 ms | dropdown reveal |
| `toast` | 200 ms | toast in |
| `tooltip` | 100 ms | tooltip |
| `spring` | k 900, damping 1.0 | default |
| `indicator` | k 520, damping 0.9 | tab indicator |
| `knob` | k 700, damping 1.0 | toggle knob |

Springs use semi-implicit Euler with fixed substeps. The driver disconnects
its `RenderStepped` connection when nothing is animating, and every component
cancels its own tracks when destroyed.

### Layout contract

- One inner padding per container: 24 for a page, 16 for a card, 8 for a row
  inset.
- Text and controls share one left edge per column. Controls right-align in a
  200px column.
- Rows sit on a fixed grid: 20 for a label, 36 for a control row, 52 for a
  slider, 64 for a validated input, 32 for a field.
- Hover and focus never change the layout. They change a fill's transparency
  or a stroke.

`tests/run-layout.luau` proves this with geometry at 1280x720, 1920x1080 and
2560x1440: nothing overflows its parent, no interactive controls overlap,
every row height is a multiple of 4, every gap is 0 or on the spacing scale,
text fits its box, and the indicator is centred on the active tab.

## Repository

```
assets/lucide/         vendored SVGs, atlas.png, icons.json, LICENSE
build.mjs              concatenates src, stamps VERSION, verifies
VERSION                semver, read by the build
src/                   modules, in build order
  00-header             version constants
  01-tokens             theme definitions, space, type, radius, sizes, motion
  02b-paint             role bindings, live repaint, overrides
  02-util               math, contrast, files, JSON, colors
  03-signal             signals and connection bags
  04-instance           instance helpers (Role props)
  05-icons              Lucide names, atlas rects, EditableImage fallback
  06-anim               the only animation driver
  07-tooltip            tooltip host
  07b-layer             screens and popover control
  08-component          component base, row scaffold, SetColor
  09-section            Section and Group
  10-primitives         Label, Paragraph, Divider, Badge, Progress,
                        Empty, Loading, Tooltip, Search
  11-button 12-toggle 13-slider 14-input 15-keybind 16-colorpicker
  17-dropdown 18-config 19-table 20-overlays 21-window 22-api
dist/AurumUI.luau      the single file to load
examples/demo.luau     full demo, one test per component
examples/test-all.luau every component in one tab
examples/test-everything.luau  end-to-end test, loads only the GitHub URL
tests/                 mock runtime, layout, theme, config, interaction,
                       end-to-end runners, selftest
tools/check.mjs        the gate
tools/check-icons.mjs  icon names vs icons.json vs atlas
tools/build-icons.mjs  rebuilds the atlas and 05-icons from the SVGs
tools/contrast.luau    per-theme contrast assertion
```

## Build and checks

The icon tooling needs dev dependencies once: `npm install` (sharp). The
library itself has no dependencies.

```bash
node build.mjs            # rebuild dist and verify it against src
node build.mjs --check    # verify only (CI)
node tools/check.mjs      # the full gate
```

`tools/check.mjs` runs:

1. `build.mjs --check`, so a hand-edited dist fails.
2. `luau-analyze` on every `.luau` file and on the dist. No syntax errors, no
   warnings, and no unresolved globals other than the Roblox and executor APIs.
3. Style greps: no `TweenService`, no `Clone`, no hex colour outside the theme
   file, no emoji, no pixel literal outside the token tables.
4. Token scale checks: spacing is exactly 4/8/12/16/24/32, sizes sit on the
   4px grid, the type scale is 20/14/13/12, radii are 4/6/8/pill.
5. The icon gate: every icon name used in `src/` exists in `icons.json` and in
   the atlas, every entry has both rects, and no `rbxassetid` is hardcoded
   outside `Icon.AtlasId`.
6. Contrast for all three themes, 48 pairs, 4.5:1 minimum.
7. The theme suite: live repaint on the same instances, overrides survive,
   unknown themes rejected.
8. The config suite: round-trip for every type, corrupt, missing, old version,
   wrong type, save during an animation, two windows, crash during save,
   export/import.
9. The interaction suite: clicks and state for popovers, toasts, modal, menu,
   key capture, table, window.
10. The end-to-end script, `examples/test-everything.luau`, with the URL line
    verified and replaced by the mock bundle.
11. The layout harness at the three viewport sizes.

Current results: `CHECK: PASS (827 checks)`, with `THEME: 123 passed`,
`CONFIG: 46 passed`, `INTERACTIONS: 46 passed`,
`EVERYTHING: 42 passed, 0 failed` and `LAYOUT: 777 checks, 0 failures`.

The Luau binaries live in `.tools/` and are not committed. Download
`luau-windows.zip` from https://github.com/luau-lang/luau/releases and unzip
`luau.exe`, `luau-analyze.exe` and their companions into `.tools/`.

The harness:

```bash
node tests/build-bundle.mjs
.tools/luau.exe tests/selftest.luau
.tools/luau.exe tests/run-theme.luau
.tools/luau.exe tests/run-config.luau
.tools/luau.exe tests/run-interactions.luau
node tests/run-everything.mjs
.tools/luau.exe tests/run-layout.luau
```

## Limits

- Everything here was tested against a mock Roblox runtime, not a real client.
  The mock has no renderer and no EditableImage, so icons become the red
  placeholder there; the atlas and the raster fallback need a real client.
  Click the demo in a real executor before publishing.
- Icons need the atlas upload for crisp 2x/4x output. The runtime fallback is
  correct but slower and lower resolution.
- The palette roles are fixed by theme; a component can override a role, but
  there is no per-window free theme editor.
- Config is keyed by window title. Use unique titles for two windows.
- Text is measured by Roblox. Very long labels truncate with an ellipsis; they
  never overflow their box.

## License

MIT for the library. Lucide icons are ISC; the full text and attribution are in
`assets/lucide/LICENSE` and `assets/lucide/README.md`.
