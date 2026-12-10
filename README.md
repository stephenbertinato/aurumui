# AurumUI

A window library for Roblox Luau. One file, no dependencies. It runs under an
executor with `loadstring(game:HttpGet(...))()` and in Studio.

Built for the Miner's Haven script. The visual rules are written down in
[Design system](#design-system), and `tools/check.mjs` enforces the numeric
ones.

- Version: 1.0.0
- License: MIT
- Roblox: GUI API only, no `TweenService`, no image assets

## Install

Executor:

```lua
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/stephenbertinato/aurumui/main/dist/AurumUI.luau"))()
```

Pin a tag or commit instead of `main` if you deploy this to other people:

```lua
local SOURCE = "https://raw.githubusercontent.com/stephenbertinato/aurumui/v1.0.0/dist/AurumUI.luau"
local UI = assert(loadstring(game:HttpGet(SOURCE)))()
```

Studio:

1. Put `dist/AurumUI.luau` in `ReplicatedStorage`.
2. `local UI = require(game.ReplicatedStorage.AurumUI)`.

The built file is a plain chunk. It returns one table and creates nothing
until you call `UI:Create`.

## Quick start

```lua
local UI = loadstring(game:HttpGet(SOURCE))()

local win = UI:Create({
    title = "Miner's Haven",
    subtitle = "AurumUI " .. UI.Version,
    key = Enum.KeyCode.RightShift,
})

local tab = win:Tab("Home", "home")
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
}):OnChanged(function(value)
    print("auto route", value)
end)

UI:Notify({ title = "Ready", text = "The window is open.", tone = "success" })
```

`win:Tab(name, icon)` takes an optional icon name. The icon set is drawn from
lines, so there are no asset ids: `home`, `route`, `database`, `settings`,
`bug`, `search`, `check`, `close`, `chevronDown`, `chevronRight`,
`chevronLeft`, `plus`, `play`, `grip`, `info`, `warning`, `clock`, `energy`,
`drag`.

## API

### `UI`

| Member | Returns | Notes |
| --- | --- | --- |
| `UI.Version` | string | Stamped by the build from `VERSION`. |
| `UI.Name` | string | `"AurumUI"`. |
| `UI.Theme` | table | Colors, spacing, sizes, radii, type. |
| `UI.Motion` | table | Every duration and spring constant. |
| `UI:Create(config)` | Window | New window. |
| `UI:Notify(opts)` | Notification | Stacked toast. |
| `UI:Modal(opts)` | Modal | Confirm dialog object. |
| `UI:ContextMenu(opts)` | ContextMenu | Menu object. |
| `UI:ContrastAudit()` | table | Computed ratios for every documented pair. |
| `UI:PrintContrastReport()` | table | Prints the pairs and the lowest ratio. |
| `UI:Destroy()` | nil | Destroys windows, overlays, tooltips and animations. |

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
| `win:SelectTab(indexOrTab)` | Window | Switches pages. |
| `win:SetTitle(text)` | Window | Updates the titlebar. |
| `win:SetKey(keyCode)` | Window | Changes the hide key. `false` disables it. |
| `win:SetVisible(bool)` | Window | Hides or shows the whole window. |
| `win:IsVisible()` | boolean | |
| `win:SetCollapsed(bool)` | Window | Collapses to the titlebar. |
| `win:GetSize()` | `Vector2` | |
| `win:SetSize(w, h)` | Window | Clamped to the min and max size. |
| `win:Notify(opts)` | Notification | Shortcut for `UI:Notify`. |
| `win:Destroy()` | nil | Saves state, disconnects, destroys. |

Window behavior:

- Drag the titlebar. The window clamps inside the viewport.
- Resize from the bottom-right grip. Sizes clamp to `minSize` and `maxSize`
  and to the screen.
- The close and collapse buttons sit in the titlebar.
- Position, size and collapsed state persist per title. The executor file API
  is used when it exists (`aurumui_state.json`); otherwise the state is kept
  for the session.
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

Extras: `Button:SetLoading`, `Button:SetEnabled`, `Badge:SetTone`,
`Input:SetError`, `Input:GetError`, `Keybind:ClearCapture`, `Table:SetRows`,
`Table:GetRows`, `Table:GetSelected`, `Table:SetEmpty`, `Progress:Set` (0 to
1).

### Components

All options are tables: `section:Toggle({ text = "Auto route" })`.

#### Button

| Option | Type | Notes |
| --- | --- | --- |
| `text` | string | Label. |
| `icon` | string | Icon name. |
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

`text`, `description`, `default` (boolean), `onChanged(value)`.

#### Slider

`text`, `min`, `max`, `step`, `default`, `suffix`, `format(value)`,
`onChanged(value)`. Drag the track, click to jump, or click the readout and
type a value.

#### Dropdown

`text`, `items` (array of strings), `default`, `multi`, `search` (default
true), `placeholder`, `onChanged(value | values)`.

The panel is searchable, scrollable and keyboard driven: Up, Down, Enter,
Escape. With `multi = true`, `Get` returns an array of strings.

#### Input

`text`, `placeholder`, `default`, `description`, `validate(value) -> ok,
message`, `onChanged(value)`.

Validation runs on focus loss and on Set. The error line is inside the row, so
the layout does not move.

#### Keybind

`text`, `default` (`Enum.KeyCode`), `onChanged(key)`. Click the keycap, then
press a key. Escape cancels, Backspace clears. A key owned by another bind is
rejected and the field shows the owner.

#### ColorPicker

`text`, `default` (`Color3`), `onChanged(color)`. The popover has a
saturation/value square, a hue strip and a hex field.

#### Label

`text`, `muted` (boolean), `size` (`Theme.Type.*`), `color`, `font`, `tone`.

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
of tables), `onSelect(row)`. Header row plus a scrolling body. Five rows are
visible before it scrolls.

#### Search

`placeholder`, `default`, `onChanged(query)`.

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
        { text = "Remove", icon = "trash", tone = "danger", onActivate = function() end },
    },
})
menu:Open(x, y)
```

`OpenAt(x, y)` is an alias. The menu clamps inside the viewport and closes on
Escape, an outside click, or an item.

## Design system

No gradients on surfaces, no blur, no drop shadows, no 24px corners on
rectangles, no emoji, no all-caps labels, no second accent color.

### Palette

One neutral ramp with four steps, one accent, and three semantic colors.

| Token | Hex | Use |
| --- | --- | --- |
| `bg0` | `0E1013` | Window, content |
| `bg1` | `13161A` | Sidebar, titlebar |
| `bg2` | `181C21` | Cards |
| `bg3` | `20252B` | Fields, controls |
| `line` | `2A3038` | Hairline borders |
| `lineSoft` | `23282F` | Inner dividers |
| `text` | `E9EBEE` | Body text |
| `muted` | `A0A8B3` | Secondary text |
| `accent` | `D6A44C` | Selection, fill, focus |
| `onAccent` | `0E1013` | Text on an accent fill |
| `success` | `55B77F` | Success only |
| `warning` | `DDA34C` | Warning only |
| `danger` | `E2776E` | Danger only |

Computed contrast ratios (WCAG 2.1, 4.5:1 minimum):

| Pair | Ratio |
| --- | --- |
| text on bg0 | 15.95:1 |
| text on bg1 | 15.19:1 |
| text on bg2 | 14.33:1 |
| text on bg3 | 12.92:1 |
| muted on bg0 | 7.94:1 |
| muted on bg1 | 7.56:1 |
| muted on bg2 | 7.13:1 |
| muted on bg3 | 6.43:1 |
| accent on bg2 | 7.56:1 |
| success on bg2 | 6.90:1 |
| warning on bg2 | 7.68:1 |
| danger on bg2 | 5.79:1 |
| onAccent on accent | 8.41:1 |

`examples/demo.luau` calls `UI:PrintContrastReport()`, so the ratios are
printed on every demo run. `tools/contrast.luau` fails the build if any pair
drops below 4.5:1.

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

### Icons

Line icons on a 16x16 grid, drawn from 2px rounded segments. No image assets,
no emoji.

## Motion

All motion is driven by our own integrator on one `RenderStepped` connection.
No `TweenService`, no `TweenInfo`, no cloned frames and no per-frame rebuilds.
Only `Position`, `Size` and transparency properties are animated.

Numbers live in one table at the top of the source (`src/01-tokens.luau`):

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

## Layout contract

- One inner padding per container: 24 for a page, 16 for a card, 8 for a row
  inset.
- Text and controls share one left edge per column. Controls right-align in a
  200px column.
- Rows sit on a fixed grid: 20 for a label, 36 for a control row, 52 for a
  slider, 64 for a validated input, 32 for a field.
- Hover and focus never change the layout. They change a fill's transparency
  or a stroke.

`tests/run-layout.luau` proves this with geometry, at 1280x720, 1920x1080 and
2560x1440: nothing overflows its parent, no interactive controls overlap, every
row height is a multiple of 4, every gap is 0 or on the spacing scale, text fits
its box, and the indicator is centered on the active tab.

## Repository

```
build.mjs              concatenates src, stamps VERSION, verifies
VERSION                semver, read by the build
src/                   modules, in build order
  00-header             version constants
  01-tokens             color, space, type, radius, sizes, motion
  02-util               math, contrast, files, colors
  03-signal             signals and connection bags
  04-instance           instance helpers
  05-icons              line icon set
  06-anim               the only animation driver
  07-tooltip            tooltip host
  07b-layer             screens and popover control
  08-component          component base and row scaffold
  09-section            Section and Group
  10-primitives         Label, Paragraph, Divider, Badge, Progress,
                        Empty, Loading, Tooltip, Search
  11-button 12-toggle 13-slider 14-input 15-keybind 16-colorpicker
  17-dropdown 19-table 20-overlays 21-window 22-api
dist/AurumUI.luau      the single file to load
examples/demo.luau     full demo, one test per component
examples/test-all.luau every component in one tab
tests/                 mock Roblox runtime, layout harness, interaction
                       suite, selftest
tools/check.mjs        the gate
tools/contrast.luau    contrast assertion
```

## Build and checks

```bash
node build.mjs            # rebuild dist and verify it against src
node build.mjs --check    # verify only (CI)
node tools/check.mjs      # the full gate
```

`tools/check.mjs` runs:

1. `build.mjs --check`, so a hand-edited dist fails.
2. `luau-analyze` on every `.luau` file and on the dist. No syntax errors, and
   no unresolved globals other than the Roblox and executor APIs.
3. Style greps: no `TweenService`, no `Clone`, no hex color outside the palette
   file, no emoji, no pixel literal outside the token tables.
4. Token scale checks: spacing is exactly 4/8/12/16/24/32, sizes sit on the
   4px grid, the type scale is 20/14/13/12, radii are 4/6/8/pill.
5. Contrast assertion on all 13 pairs.
6. The interaction suite: 46 assertions that click through popovers, toasts,
   the modal, the context menu, key capture, table selection and window state.
7. The layout harness at the three viewport sizes.

The Luau binaries live in `.tools/` and are not committed. Download
`luau-windows.zip` from https://github.com/luau-lang/luau/releases and unzip
`luau.exe` and `luau-analyze.exe` into `.tools/`.

The harness:

```bash
node tests/build-bundle.mjs
.tools/luau.exe tests/selftest.luau         # the mock and resolver itself
.tools/luau.exe tests/run-interactions.luau # clicks and state, not geometry
.tools/luau.exe tests/run-layout.luau       # the geometry contract
```

## Limits

- The library needs Roblox. The harness runs the real source against a mock
  runtime, but that is geometry and API coverage, not a visual review. Click
  the demo in a real client before you publish.
- `writefile` and `readfile` are executor features. In Studio the state is
  session-only.
- The palette is fixed on purpose. One accent color, no per-window theming.
- Text is measured by Roblox. Very long labels truncate with an ellipsis; they
  never overflow their box.

## License

MIT. See `LICENSE`.
