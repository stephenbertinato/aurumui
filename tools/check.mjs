// tools/check.mjs - the project gate. Run: node tools/check.mjs
//
// 1. dist is byte-for-byte the build of src (build.mjs --check)
// 2. every .luau file parses; the built file has no unresolved globals
// 3. no TweenService, no clone, no hex colour outside tokens, no emoji,
//    no pixel literal outside the token tables
// 4. spacing, type and radius tokens are on their scales
// 5. contrast pairs are all >= 4.5:1
// 6. the layout harness passes at 1280x720, 1920x1080, 2560x1440
//
// No dependencies. Node 18+.

import { readFileSync, readdirSync, existsSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { resolve, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const failures = [];
const notes = [];
let checks = 0;

function fail(message) {
  failures.push(message);
}
function check(condition, message) {
  checks += 1;
  if (!condition) fail(message);
}
function run(command, args) {
  return spawnSync(command, args, { cwd: root, encoding: "utf8", maxBuffer: 32 * 1024 * 1024 });
}
function rel(path) {
  return path.slice(root.length + 1).replace(/\\/g, "/");
}

const LUAU = resolve(root, ".tools/luau.exe");
const ANALYZE = resolve(root, ".tools/luau-analyze.exe");
if (!existsSync(LUAU) || !existsSync(ANALYZE)) {
  console.error("check: Luau binaries missing from .tools/");
  console.error("check: unzip luau.exe and luau-analyze.exe from https://github.com/luau-lang/luau/releases into .tools/");
  process.exit(2);
}

const sourceFiles = readdirSync(resolve(root, "src"))
  .filter((name) => name.endsWith(".luau"))
  .sort()
  .map((name) => resolve(root, "src", name));
const exampleFiles = existsSync(resolve(root, "examples"))
  ? readdirSync(resolve(root, "examples"))
      .filter((name) => name.endsWith(".luau"))
      .sort()
      .map((name) => resolve(root, "examples", name))
  : [];
const harnessFiles = ["tests/run-layout.luau", "tests/mock/roblox.luau", "tests/mock/layout.luau", "tests/selftest.luau"]
  .map((path) => resolve(root, path))
  .filter((path) => existsSync(path));
const luauFiles = [...sourceFiles, ...exampleFiles, ...harnessFiles];

// 1 -------------------------------------------------------------------------
const build = run(process.execPath, ["build.mjs", "--check"]);
check(build.status === 0, "dist is stale: " + (build.stderr || build.stdout).trim());

// 2 -------------------------------------------------------------------------
const ROBLOX_GLOBALS = new Set([
  "Color3", "ColorSequence", "ColorSequenceKeypoint", "Enum", "Instance",
  "NumberSequence", "NumberSequenceKeypoint", "UDim", "UDim2", "Vector2",
  "game", "getgenv", "gethui", "loadstring", "readfile", "task", "warn",
  "workspace", "writefile", "isfile", "makefolder", "syn", "request",
  "AssetService", "Content", "ContentProvider", "typeof",
]);

// Every file must parse. src modules share one scope in the build, so their
// cross-module names are only resolved in dist; unresolved globals are
// enforced on the built file and on the examples below.
for (const file of luauFiles) {
  const result = run(ANALYZE, ["--formatter=plain", rel(file)]);
  const output = (result.stdout || "") + (result.stderr || "");
  for (const line of output.split("\n")) {
    if (line.includes("SyntaxError")) fail(`syntax: ${rel(file)}: ${line.trim()}`);
  }
  check(true, `parsed ${rel(file)}`);
}

for (const file of exampleFiles) {
  const result = run(ANALYZE, ["--formatter=plain", rel(file)]);
  const output = (result.stdout || "") + (result.stderr || "");
  for (const line of output.split("\n")) {
    const globalMatch = line.match(/Unknown global '([A-Za-z0-9_]+)'/);
    if (globalMatch && !ROBLOX_GLOBALS.has(globalMatch[1])) {
      fail(`unresolved global '${globalMatch[1]}' in ${rel(file)}`);
    }
  }
}

const distAnalysis = run(ANALYZE, ["--formatter=plain", "dist/AurumUI.luau"]);
const distLines = ((distAnalysis.stdout || "") + (distAnalysis.stderr || "")).split("\n").filter((line) => line.trim());
for (const line of distLines) {
  const globalMatch = line.match(/Unknown global '([A-Za-z0-9_]+)'/);
  if (globalMatch) {
    check(ROBLOX_GLOBALS.has(globalMatch[1]), `unresolved global '${globalMatch[1]}': ${line.trim()}`);
    continue;
  }
  fail(`analysis: ${line.trim()}`);
}
notes.push(`dist: ${distLines.length} diagnostics, all unknown globals are Roblox/executor APIs`);

// 3 -------------------------------------------------------------------------
const codeFiles = [...sourceFiles, ...exampleFiles, resolve(root, "dist/AurumUI.luau")];
const TOKENS = resolve(root, "src/01-tokens.luau");
const DIST = resolve(root, "dist/AurumUI.luau");
const EMOJI = /[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{1F1E6}-\u{1F1FF}\u{2B00}-\u{2BFF}]/u;

function callArguments(code, name) {
  const results = [];
  let index = 0;
  while ((index = code.indexOf(name + "(", index)) !== -1) {
    let depth = 0;
    const start = index + name.length;
    for (let i = start; i < code.length; i++) {
      if (code[i] === "(") depth += 1;
      if (code[i] === ")") {
        depth -= 1;
        if (depth === 0) {
          results.push(code.slice(start + 1, i));
          index = i;
          break;
        }
      }
    }
    index += 1;
  }
  return results;
}

function splitArgs(text) {
  const parts = [];
  let depth = 0;
  let current = "";
  for (const char of text) {
    if (char === "(" || char === "{" || char === "[") depth += 1;
    if (char === ")" || char === "}" || char === "]") depth -= 1;
    if (char === "," && depth === 0) {
      parts.push(current);
      current = "";
      continue;
    }
    current += char;
  }
  parts.push(current);
  return parts.map((part) => part.trim());
}

// A standalone number in a pixel slot is a hardcoded value. Numbers used as a
// multiplier or divisor are derived from tokens. Count arithmetic such as
// (count - 1) is allowed.
function checkPixelSlot(expression, file, context) {
  const numbers = expression.match(/(?<![\w.])-?\d+(?:\.\d+)?/g) || [];
  for (const number of numbers) {
    const at = expression.indexOf(number);
    const before = expression.slice(0, at).replace(/\s+$/, "");
    const previous = before.slice(-1);
    if (previous === "*" || previous === "/") continue;
    if (number === "0") continue;
    if ((number === "1" || number === "2") && /(?<!\.)\b[A-Za-z_][A-Za-z0-9_]*\s*[-+]$/.test(before)) continue;
    fail(`pixel value ${number} at ${rel(file)} (${context})`);
  }
}

function scanNumbers(file, code) {
  if (file === TOKENS) return;
  for (const args of callArguments(code, "UDim2.fromOffset")) {
    for (const slot of splitArgs(args)) checkPixelSlot(slot, file, "UDim2.fromOffset");
  }
  for (const args of callArguments(code, "Vector2.fromOffset")) {
    for (const slot of splitArgs(args)) checkPixelSlot(slot, file, "Vector2.fromOffset");
  }
  for (const args of callArguments(code, "UDim2.new")) {
    const parts = splitArgs(args);
    checkPixelSlot(parts[1] || "", file, "UDim2.new x offset");
    checkPixelSlot(parts[3] || "", file, "UDim2.new y offset");
  }
  for (const args of callArguments(code, "UDim.new")) {
    const parts = splitArgs(args);
    checkPixelSlot(parts[1] || "", file, "UDim.new offset");
  }
  for (const match of code.matchAll(/TextSize\s*=\s*(-?\d+(?:\.\d+)?)/g)) {
    fail(`hardcoded TextSize ${match[1]} at ${rel(file)} - use Theme.Type`);
  }
}

for (const file of codeFiles) {
  const code = readFileSync(file, "utf8");
  const name = rel(file);
  check(!/TweenService|TweenSize|TweenPosition|TweenInfo/.test(code), `TweenService or a Tween* call at ${name}`);
  check(!/[:.]Clone\(/.test(code), `Clone call at ${name}`);
  check(!EMOJI.test(code), `emoji at ${name}`);
  if (file !== TOKENS && file !== DIST) {
    const hex = code.match(/#[0-9a-fA-F]{3,8}|(?<![0-9A-Za-z_.])[0-9a-fA-F]{6}(?![0-9A-Za-z_.])/g) || [];
    check(hex.length === 0, `hex colour outside tokens at ${name}: ${hex.slice(0, 3).join(", ")}`);
  }
  scanNumbers(file, code);
}

// 4 -------------------------------------------------------------------------
const tokens = readFileSync(TOKENS, "utf8");
function tableValues(name) {
  const match = tokens.match(new RegExp(`Theme\\.${name} = \\{([\\s\\S]*?)\\n\\}`));
  if (!match) return {};
  const values = {};
  for (const line of match[1].split("\n")) {
    const entry = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(-?\d+(?:\.\d+)?),/);
    if (entry) values[entry[1]] = Number(entry[2]);
  }
  return values;
}

const space = tableValues("Space");
const spaceExpected = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 };
check(JSON.stringify(space) === JSON.stringify(spaceExpected), `Theme.Space must be exactly 4/8/12/16/24/32, got ${JSON.stringify(space)}`);

const lineWeights = new Set(["hairline", "indicator", "iconStroke", "knobInset"]);
const sizes = tableValues("Size");
for (const [key, value] of Object.entries(sizes)) {
  if (lineWeights.has(key)) {
    check(value === 1 || value === 2, `line weight ${key}=${value} must be 1-2px`);
    continue;
  }
  check(value % 4 === 0, `Theme.Size.${key}=${value} is not on the 4px grid`);
  check(value > 0, `Theme.Size.${key} must be positive`);
}

const type = tableValues("Type");
check(
  JSON.stringify(type) === JSON.stringify({ title: 20, section: 14, body: 13, muted: 12 }),
  `type scale must be exactly 20/14/13/12, got ${JSON.stringify(type)}`
);

const lines = tableValues("Line");
for (const [key, value] of Object.entries(lines)) {
  check(value % 4 === 0, `Theme.Line.${key}=${value} is not on the 4px grid`);
}

const radii = tableValues("Radius");
for (const [key, value] of Object.entries(radii)) {
  check(value === 4 || value === 6 || value === 8 || value >= 100, `radius ${key}=${value} is outside 4/6/8/pill`);
}

// 5 + 6 ---------------------------------------------------------------------
const bundle = run(process.execPath, ["tests/build-bundle.mjs", "--quiet"]);
check(bundle.status === 0, "cannot build the test bundle: " + (bundle.stderr || "").trim());

if (bundle.status === 0) {
  const selftest = run(LUAU, ["tests/selftest.luau"]);
  check(selftest.status === 0, "harness selftest failed:\n" + (selftest.stdout || "") + (selftest.stderr || ""));

  const contrast = run(LUAU, ["tools/contrast.luau"]);
  check(contrast.status === 0, "contrast check failed:\n" + (contrast.stdout || "") + (contrast.stderr || ""));

  const icons = run(process.execPath, ["tools/check-icons.mjs"]);
  const iconOutput = (icons.stdout || "") + (icons.stderr || "");
  const iconSummary = iconOutput.split("\n").find((line) => line.startsWith("ICONS:")) || "no ICONS summary";
  notes.push(iconSummary.trim());
  check(icons.status === 0, "icon gate failed:\n" + iconOutput);

  const themeTest = run(LUAU, ["tests/run-theme.luau"]);
  const themeOutput = (themeTest.stdout || "") + (themeTest.stderr || "");
  const themeSummary = themeOutput.split("\n").find((line) => line.startsWith("THEME:")) || "no THEME summary";
  notes.push(themeSummary.trim());
  check(themeTest.status === 0, "theme test failed:\n" + themeOutput);

  const configTest = run(LUAU, ["tests/run-config.luau"]);
  const configOutput = (configTest.stdout || "") + (configTest.stderr || "");
  const configSummary = configOutput.split("\n").find((line) => line.startsWith("CONFIG:")) || "no CONFIG summary";
  notes.push(configSummary.trim());
  check(configTest.status === 0, "config test failed:\n" + configOutput);

  const interactions = run(LUAU, ["tests/run-interactions.luau"]);
  const interactionOutput = (interactions.stdout || "") + (interactions.stderr || "");
  const interactionSummary = interactionOutput
    .split("\n")
    .find((line) => line.startsWith("INTERACTIONS:")) || "no interaction summary";
  notes.push(interactionSummary.trim());
  check(interactions.status === 0, "interaction test failed:\n" + interactionOutput);

  const everything = run(process.execPath, ["tests/run-everything.mjs"]);
  const everythingOutput = (everything.stdout || "") + (everything.stderr || "");
  const everythingSummary = everythingOutput.split("\n").find((line) => line.startsWith("EVERYTHING:")) || "no EVERYTHING summary";
  notes.push(everythingSummary.trim());
  check(everything.status === 0 && / 0 failed/.test(everythingSummary), "end-to-end test failed:\n" + everythingOutput);

  const layout = run(LUAU, ["tests/run-layout.luau"]);
  const output = (layout.stdout || "") + (layout.stderr || "");
  const summary = output.split("\n").find((line) => line.startsWith("LAYOUT:")) || "no LAYOUT summary";
  notes.push(summary.trim());
  check(layout.status === 0 && /0 failures/.test(summary), "layout test failed:\n" + output.trim());
}

// report --------------------------------------------------------------------
console.log("AurumUI check");
console.log(`  scanned: ${luauFiles.length} luau files, ${codeFiles.length} for style`);
for (const note of notes) console.log("  " + note);
if (failures.length === 0) {
  console.log(`CHECK: PASS (${checks} checks)`);
  process.exit(0);
}
console.log(`CHECK: FAIL (${failures.length} of ${checks})`);
for (const message of failures.slice(0, 40)) console.log("  FAIL " + message);
if (failures.length > 40) console.log(`  ... ${failures.length - 40} more`);
process.exit(1);
