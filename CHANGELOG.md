# Changelog

All notable changes to AurumUI. The version in this file matches `VERSION`.

## 1.1.0 - 2026-12-10

### Added

- Lucide icon set: 26 vendored SVGs, a white 2x/4x atlas at
  `assets/lucide/atlas.png`, `assets/lucide/icons.json`, and a runtime
  EditableImage fallback built from real Lucide path data. Missing names show
  a visible red placeholder. `UI.IconAtlas` selects the uploaded atlas.
- Three themes (`dark`, `light`, `ember`) as typed role tables.
  `UI:SetTheme(name)` repaints open windows in place. Per-component
  `SetColor(role, color)` overrides survive a theme swap.
- Typed config with schema per control: key, type, default, validator.
  Debounced autosave, atomic temp/verify/backup save, version 2 with migration
  from version 1, corrupt and wrong-type recovery with visible warnings once,
  and `SaveConfig`, `LoadConfig`, `ResetConfig`, `ExportConfig`,
  `ImportConfig`.
- `UI:Diagnostics()`, per-theme contrast auditing, and the icon/theme/config
  gates.
- `examples/test-everything.luau` plus a mock runner that verifies the pushed
  GitHub URL before replacing it with the bundle.

### Changed

- Icons are looked up by canonical Lucide kebab-case names (`house`,
  `chevron-down`, `trash-2`, `grip-vertical`, `zap`, `move`). Old short names
  are removed.
- Colour call sites use roles (`Role = "card"`) instead of palette hexes.
- Window position/size persistence moved into the typed config file
  (`aurumui_config.json`); the old `aurumui_state.json` is migrated when read.

### Fixed

- Slider `Set` ignored non-numeric input instead of resetting to the minimum.
- Colour picker rejected non-userdata colour values.
- Colour picker panel used a size token that did not exist.
- Section note could overlap a long section title.
- Search `Set` did not fire `OnChanged`.
- Keybind conflict handling and Backspace clear paths are tested end to end.

## 1.0.0 - 2026-12-10

First release.

### Added

- `UI:Create`, `win:Tab`, `tab:Section`, `section:Group`.
- Window: drag, corner resize with min and max size, viewport clamping, saved
  position and size, collapse and close, hide key.
- Tabs with a spring selection indicator and optional line icons.
- Components: Button (icon, loading, confirm), Toggle, Slider (drag, keyboard
  entry, live readout), Dropdown (search, scroll, multi-select, keyboard),
  Input with validation, Keybind (capture, clear, conflicts), ColorPicker,
  Label, Paragraph, Divider, Badge, Progress, Table, Search, Empty, Loading,
  Tooltip.
- Overlays: stacked notifications, modal confirm, context menu.
- One animation driver on a single `RenderStepped` connection. Springs and
  timed eases, no `TweenService`, all numbers in one table.
- Palette, spacing, type and radius tokens, with an audited contrast report.
- Single-file build (`dist/AurumUI.luau`) verified byte-for-byte against
  `src/`.
- Checks: Luau analysis, style greps, token scales, contrast, and a geometry
  harness at 1280x720, 1920x1080 and 2560x1440.
- Examples: `demo.luau` (one test per component) and `test-all.luau` (every
  component in one tab).
