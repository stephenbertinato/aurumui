# Changelog

All notable changes to AurumUI. The version in this file matches `VERSION`.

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
