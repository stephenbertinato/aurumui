# Lucide icons

Every icon in AurumUI comes from [Lucide](https://lucide.dev). The library does
not draw its own shapes, use text glyphs or use emoji.

- Source: `lucide-static` 1.89.0, copied from the npm package (unpkg:
  `https://unpkg.com/lucide-static@1.89.0/icons/<name>.svg`).
- Licence: ISC. The full text and the Feather MIT notice are in `LICENSE`.
- Raw SVGs: `svg/<lucide-name>.svg`, unmodified.
- Atlas: `atlas.png`, white on transparent, 768x576.
  - 4x block: 48px icons on a 24 grid, 96px cells, starting at y 0.
  - 2x block: the same icons at 48px cells, starting at y 384.
  - Each cell has 6px (4x) or 3px (2x) of optical padding, so a 2px stroke
    with round caps never touches the cell edge.
- Rects: `icons.json` maps each Lucide name to the pixel rect and the
  normalized UV rect for both densities.
- Rebuild: `npm install && node tools/build-icons.mjs`.
- Gate: `node tools/check-icons.mjs`.

The atlas ID is not committed. Upload `atlas.png` as a Roblox image, then set:

```lua
UI.IconAtlas = "rbxassetid://<id>"
```

Until then, or if the image fails to load, the library rasterizes the real
Lucide path data into an `EditableImage` at runtime. A missing name shows a red
placeholder and warns once. The atlas is regenerated with the same SVG set, so
`icons.json` and the compiled table in `src/05-icons.luau` always match.

Icon sizes are 16, 20 or 24px only, always square and vertically centred.
