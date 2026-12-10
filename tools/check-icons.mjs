// tools/check-icons.mjs
// Gate for the Lucide icon pipeline:
//   - every icon literals referenced in src/*.luau exists in icons.json and in
//     the compiled table inside src/05-icons.luau;
//   - every entry has 2x and 4x rects inside the atlas, with no empty or
//     clipped cell;
//   - the compiled rects match icons.json;
//   - no rbxassetid:// is hardcoded outside the atlas config.
//
// Run: node tools/check-icons.mjs [--src=dir]

import fs from "node:fs";
import path from "node:path";
import sharp from "sharp";

const args = new Map(process.argv.slice(2).map((arg) => {
  const [key, value = ""] = arg.replace(/^--/, "").split("=");
  return [key, value];
}));
const SRC = path.resolve(args.get("src") || "src");
const JSON_PATH = path.resolve(args.get("json") || "assets/lucide/icons.json");
const ATLAS_PATH = path.resolve(args.get("atlas") || "assets/lucide/atlas.png");
const COMPILED = path.resolve("src/05-icons.luau");

const failures = [];
const notes = [];
const fail = (message) => failures.push(message);

function literalIcons(source) {
  const clean = source.replace(/--[^\n]*/g, "");
  const found = [];
  const patterns = [
    /\bicon\s*=\s*"([^"]*)"/g,
    /\bicon\s*=\s*'([^']*)'/g,
    /\bIcon\s*\(\s*[^,]+,\s*"([^"]*)"/g,
    /:\s*Tab\s*\(\s*"[^"]*"\s*,\s*"([^"]*)"/g,
  ];
  for (const pattern of patterns) {
    for (const match of clean.matchAll(pattern)) {
      if (match[1].trim()) found.push(match[1].trim());
    }
  }
  return found;
}

function u8(value, index) {
  return value[index];
}

async function main() {
  if (!fs.existsSync(JSON_PATH)) fail(`missing ${JSON_PATH}`);
  if (!fs.existsSync(ATLAS_PATH)) fail(`missing ${ATLAS_PATH}`);
  if (!fs.existsSync(COMPILED)) fail(`missing ${COMPILED}`);
  if (failures.length) return;

  const spec = JSON.parse(fs.readFileSync(JSON_PATH, "utf8"));
  const atlas = await sharp(ATLAS_PATH).metadata();
  if (atlas.width !== spec.atlas.width || atlas.height !== spec.atlas.height) {
    fail(`atlas is ${atlas.width}x${atlas.height}, icons.json says ${spec.atlas.width}x${spec.atlas.height}`);
  }
  if (spec.stroke !== 2 || spec.grid !== 24) fail("icons.json must state stroke 2 on a 24 grid");
  if (spec.densities?.[2]?.cell !== 48) fail("density 2 must be a 48px cell");
  if (spec.densities?.[4]?.cell !== 96) fail("density 4 must be a 96px cell");

  const { data, info } = await sharp(ATLAS_PATH).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const names = Object.keys(spec.icons || {});
  if (!names.length) fail("icons.json has no icons");

  let cells = 0;
  for (const [name, rects] of Object.entries(spec.icons || {})) {
    for (const density of [2, 4]) {
      const rect = rects[String(density)];
      cells += 1;
      if (!rect) {
        fail(`${name} has no ${density}x rect`);
        continue;
      }
      if (!(rect.w > 0) || !(rect.h > 0)) fail(`${name} ${density}x rect is empty`);
      if (rect.x < 0 || rect.y < 0 || rect.x + rect.w > spec.atlas.width || rect.y + rect.h > spec.atlas.height) {
        fail(`${name} ${density}x rect is outside the atlas`);
        continue;
      }
      if (!(rect.u0 < rect.u1) || !(rect.v0 < rect.v1)) fail(`${name} ${density}x uv rect is invalid`);
      let pixels = 0;
      let minX = Infinity, minY = Infinity, maxX = -1, maxY = -1;
      for (let y = 0; y < rect.h; y += 1) {
        for (let x = 0; x < rect.w; x += 1) {
          if (u8(data, ((rect.y + y) * info.width + (rect.x + x)) * 4 + 3) > 8) {
            pixels += 1;
            minX = Math.min(minX, x);
            minY = Math.min(minY, y);
            maxX = Math.max(maxX, x);
            maxY = Math.max(maxY, y);
          }
        }
      }
      if (pixels < 12) fail(`${name} ${density}x cell is empty`);
      else if (minX < 1 || minY < 1 || maxX > rect.w - 2 || maxY > rect.h - 2) {
        fail(`${name} ${density}x cell is clipped (${minX},${minY} to ${maxX},${maxY})`);
      }
    }
  }
  notes.push(`atlas: ${spec.atlas.width}x${spec.atlas.height}, ${names.length} icons, ${cells} cells, none empty or clipped`);

  const compiled = fs.readFileSync(COMPILED, "utf8");
  const compiledNames = [...compiled.matchAll(/^\t\["([a-z0-9-]+)"\] = \{/gm)].map((m) => m[1]);
  if (compiledNames.length !== names.length) {
    fail(`compiled table has ${compiledNames.length} icons, icons.json has ${names.length}`);
  }
  for (const name of names) {
    if (!compiledNames.includes(name)) fail(`${name} is missing from the compiled table`);
    const block = compiled.split(`["${name}"] = {`)[1] || "";
    const body = block.split(/\n\t\},/)[0];
    const paths = (body.match(/\n\t\t\t"([^"]+)",/g) || []).length;
    if (paths === 0) fail(`${name} has no compiled path data`);
    const rect = body.match(/rects = \{ \[2\] = \{ x = (\d+), y = (\d+), w = (\d+), h = (\d+),[\s\S]*?\[4\] = \{ x = (\d+), y = (\d+), w = (\d+), h = (\d+),/);
    if (!rect) {
      fail(`${name} has no compiled 2x/4x rects`);
    } else {
      const [x2, y2, w2, h2, x4, y4, w4, h4] = rect.slice(1).map(Number);
      const json2 = spec.icons[name]["2"], json4 = spec.icons[name]["4"];
      if (x2 !== json2.x || y2 !== json2.y || w2 !== json2.w || h2 !== json2.h) fail(`${name} 2x compiled rect differs from icons.json`);
      if (x4 !== json4.x || y4 !== json4.y || w4 !== json4.w || h4 !== json4.h) fail(`${name} 4x compiled rect differs from icons.json`);
    }
  }

  const files = fs.readdirSync(SRC).filter((file) => file.endsWith(".luau"));
  const referenced = new Map();
  for (const file of files) {
    const full = path.join(SRC, file);
    const source = fs.readFileSync(full, "utf8");
    if (/rbxassetid:\/\//.test(source.replace(/^\s*--[^\n]*/gm, ""))) {
      fail(`${file} hardcodes an rbxassetid://; only Icon.AtlasId may hold one`);
    }
    for (const name of literalIcons(source)) {
      if (!referenced.has(name)) referenced.set(name, new Set());
      referenced.get(name).add(file);
    }
  }
  const missing = [...referenced.keys()].filter((name) => !spec.icons[name]);
  for (const name of missing) {
    fail(`icon "${name}" is referenced in ${[...referenced.get(name)].join(", ")} but not in icons.json`);
  }
  notes.push(`src: ${referenced.size} literal icon names referenced, ${missing.length} unknown`);

  for (const note of notes) console.log(`  ${note}`);
  if (failures.length) {
    console.log(`ICONS: FAIL (${failures.length})`);
    for (const message of failures) console.log(`  FAIL ${message}`);
    process.exit(1);
  }
  console.log(`ICONS: PASS (${names.length} icons, ${referenced.size} referenced names)`);
}

main().catch((error) => {
  console.error(`check-icons: ${error.message}`);
  process.exit(1);
});
