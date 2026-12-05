// The release gate (wow-mod-dev "Pipeline automation"): run after the game exits, it reads what the game
// saved and says GREEN or not for the build under test.
//   node tools/release-check.js [--wow <WoW root>] [--require step,step]
// Best started as a background task that waits for the game to exit:
//   node ~/.claude/skills/wow-mod-dev/scripts/wow-env.js watch -- node tools/release-check.js
//
// Checks: the installed copy matches the repo (the .toc Version line aside); the test journal (StandingOrdersVendorDB.journal)
// has the required steps, ok, for the installed version and written after the install; BugGrabber saved no
// Vendor errors since the install. Account folder names are masked in the output.
const fs = require("fs"), path = require("path");
const { lua, lauxlib, lualib, to_luastring } = require("fengari");

const args = process.argv.slice(2);
const opt = (name, dflt) => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : dflt; };
const root = path.join(__dirname, "..");
const wow = opt("--wow", process.env.WOW_ROOT || "C:\\Program Files (x86)\\World of Warcraft");
const client = path.join(wow, "_forever_");
const installed = path.join(client, "Interface", "AddOns", "StandingOrders_Vendor");
const required = opt("--require", "smoke-login,smoke-selftest").split(",").filter(Boolean);

let failed = 0;
const pass = (msg) => console.log("PASS  " + msg);
const fail = (msg) => { failed++; console.log("FAIL  " + msg); };

// 1. Installed copy matches the repo
const src = path.join(root, "StandingOrders_Vendor");
const strip = (s) => s.replace(/\r\n/g, "\n").replace(/^## Version:.*$/m, "");
let installTime = 0, version = null;
for (const f of fs.readdirSync(src)) {
  const dst = path.join(installed, f);
  if (!fs.existsSync(dst)) { fail(`installed copy is missing ${f}`); continue; }
  // When the file landed: its creation time. A zip install (wow-env profile zip) keeps the zip's modified times,
  // which have no time zone, so 00:00 UTC dates can unpack hours in the future; never trust a time past now.
  const st = fs.statSync(dst);
  installTime = Math.max(installTime, Math.min(st.birthtimeMs || st.mtimeMs, Date.now()));
  if (strip(fs.readFileSync(path.join(src, f), "utf8")) !== strip(fs.readFileSync(dst, "utf8"))) fail(`installed ${f} differs from the repo`);
  if (f.endsWith(".toc")) version = (fs.readFileSync(dst, "utf8").match(/^## Version:\s*(.+?)\s*$/m) || [])[1];
}
if (!failed) pass(`installed copy matches the repo (version ${version})`);

// SavedVariables files are Lua; run them in a VM and hand the named global back as JSON.
const TOJSON = String.raw`local function str(s)
  return '"' .. s:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
end
local function enc(v, seen)
  local t = type(v)
  if t == "string" then return str(v) end
  if t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or tostring(v) end
  if t == "boolean" then return tostring(v) end
  if t ~= "table" or seen[v] then return "null" end
  seen[v] = true
  local n, parts = #v, {}
  if n > 0 then for i = 1, n do parts[i] = enc(v[i], seen) end return "[" .. table.concat(parts, ",") .. "]" end
  for k, x in pairs(v) do parts[#parts + 1] = str(tostring(k)) .. ":" .. enc(x, seen) end
  return "{" .. table.concat(parts, ",") .. "}"
end
return enc(__V, {})`;
function readGlobal(file, name) {
  const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
  const src = fs.readFileSync(file, "utf8") + `\n__V = ${name}\n`;
  if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring("sv")) || lua.lua_pcall(L, 0, 0, 0)) return null;
  if (lauxlib.luaL_loadbuffer(L, to_luastring(TOJSON), null, to_luastring("json")) || lua.lua_pcall(L, 0, 1, 0)) return null;
  try { return JSON.parse(lua.lua_tojsstring(L, -1)); } catch (e) { return null; }
}
const accounts = () => {
  const dir = path.join(client, "WTF", "Account");
  return fs.existsSync(dir) ? fs.readdirSync(dir).filter((a) => fs.existsSync(path.join(dir, a, "SavedVariables")))
    .map((a, i) => ({ label: `<account${i + 1}>`, sv: path.join(dir, a, "SavedVariables") })) : [];
};

// 2. Test journal for this build
const proven = {};
for (const acct of accounts()) {
  const file = path.join(acct.sv, "StandingOrders_Vendor.lua");
  if (!fs.existsSync(file)) continue;
  const db = readGlobal(file, "StandingOrdersVendorDB");
  for (const e of (db && db.journal) || []) {
    if (e.v !== version || e.t * 1000 < installTime - 2000) continue;
    const p = proven[e.step] || (proven[e.step] = { ok: true, info: e.info, n: 0 });
    p.n++; p.ok = p.ok && e.ok === true; p.info = e.info;
  }
}
for (const [step, p] of Object.entries(proven).sort()) {
  console.log(`      journal  ${step.padEnd(22)} ${p.ok ? "ok  " : "FAIL"}  ${p.info || ""}${p.n > 1 ? `  (x${p.n})` : ""}`);
  if (!p.ok) fail(`journal step ${step} failed`);
}
for (const step of required) proven[step] ? (proven[step].ok && pass(`journal proves ${step}`)) : fail(`journal has no ${step} for ${version} since the install`);

// 3. BugGrabber errors from Vendor since the install
let errors = 0, sawBugGrabber = false;
for (const acct of accounts()) {
  const file = path.join(acct.sv, "!BugGrabber.lua");
  if (!fs.existsSync(file)) continue;
  sawBugGrabber = true;
  const db = readGlobal(file, "BugGrabberDB");
  const list = Array.isArray(db && db.errors) ? db.errors : Object.values((db && db.errors) || {});
  for (const e of list) {
    const text = `${e.message || ""}\n${e.stack || ""}`;
    const when = Date.parse(String(e.time || "").replace(/\//g, "-").replace(" ", "T"));
    if (/AddOns[\\/]StandingOrders_Vendor[\\/]/i.test(text) && !(when < installTime)) {
      errors++;
      console.log(`      error (${acct.label}): ${String(e.message).split("\n")[0].slice(0, 160)}`);
    }
  }
}
if (!sawBugGrabber) console.log("NOTE  BugGrabber isn't installed: Lua errors can't be checked from disk");
else errors ? fail(`${errors} Vendor Lua error(s) since the install`) : pass("no Vendor Lua errors since the install");

console.log(failed ? `\nGATE NOT GREEN: ${failed} failed` : "\nGATE GREEN");
process.exit(failed ? 1 : 0);
