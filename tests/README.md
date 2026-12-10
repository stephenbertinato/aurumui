# Layout harness

Runs the real `dist/AurumUI.luau` headless under the standalone Luau CLI and
measures the geometry of a full demo window at 1280x720, 1920x1080 and
2560x1440. No Roblox install is needed.

## Run

```bash
node tests/build-bundle.mjs          # mock runtime + dist into tests/.build/bundle.luau
.tools/luau.exe tests/run-layout.luau
```

The Luau binaries live in `.tools/` (gitignored). Get them from
https://github.com/luau-lang/luau/releases if they are missing.

`build-bundle.mjs` exits with code 2 and a clear message when `dist/AurumUI.luau`
does not exist yet.

## Self-check of the harness

```bash
.tools/luau.exe tests/selftest.luau
```

Prints `SELFTEST: 16 passed, 0 failed`. It checks the mock's UDim math, padding,
list stacking, anchors and scrolling canvas against exact numbers.

## What `run-layout.luau` checks

1. Every root panel stays inside the viewport.
2. Every visible rect stays inside its parent, or inside the canvas of a
   scrolling frame.
3. No two sibling hit targets (buttons, text boxes, active frames) overlap.
4. Gaps between stacked rows are 0, 4, 8, 12, 16, 24 or 32.
5. Row heights are on the 4 px grid.
6. Unwrapped text fits its label box (approximate Gotham metrics).
7. The tab indicator is centred on the active `Home` tab and inside the window.
8. Components expose `:Set`, `:Get`, `:OnChanged` and `:Destroy`.
9. Every call in the demo tree succeeds (API mismatches are reported, not fatal).

Exit code is 1 on any failure. The last line is `LAYOUT: n checks, m failures`.

## Limits

- The mock does not render. Shadows, colours, contrast and hover states are not
  measured here.
- `AutomaticSize` is reported, not solved. Size containers explicitly.
- `AbsoluteSize`/`AbsolutePosition` return zero. Do not use them while building.
- `getgenv` and `gethui` are nil, so the library must run through its Studio path.
- Input and tweening do not run. Animations must be driven by the single
  `RenderStepped` connection; the runner steps 150 frames before measuring.
- Only the globals aliased in `tests/build-bundle.mjs` exist. Add a name there and
  in `Mock.globals` if the library needs another one.
