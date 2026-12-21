// The offline half of a green run: everything that can be checked without the game or Mechanic.
//   node tools/check-all.js            (add --release before a release: warnings become failures)
//   node tools/check-all.js --static   (skip the smoke tests: the pipeline's check stage; its test stage runs them)
// Mechanic's checks (addon.validate, addon.lint, in-game self-tests) are the other half: see RELEASING.md.
const fs = require("fs"), path = require("path"), { spawnSync } = require("child_process");

const root = path.join(__dirname, "..");
const addon = "StandingOrders_Vendor";
const dir = path.join(root, addon);
const release = process.argv.includes("--release");
const staticOnly = process.argv.includes("--static");
const results = [];
const pass = (name, detail = "") => results.push(["PASS", name, detail]);
const fail = (name, detail = "") => results.push(["FAIL", name, detail]);
const warn = (name, detail = "") => results.push([release ? "FAIL" : "WARN", name, detail]);

// 1. TOC
const tocText = fs.readFileSync(path.join(dir, addon + ".toc"), "utf8");
const meta = {};
for (const m of tocText.matchAll(/^##\s*([^:]+):\s*(.*?)\s*$/gm)) meta[m[1].trim()] = m[2];
const files = tocText.split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith("#"));
const version = meta.Version;

(meta.Interface || "").split(",").map((s) => s.trim()).includes("16001")
  ? pass("TOC interface", meta.Interface) : fail("TOC interface", `want 16001, got ${meta.Interface}`);
// The version lives in the release tag; the packager and install.ps1 fill in the token (wow-mod-dev).
version === "@project-version@" ? pass("TOC version is @project-version@")
  : fail("TOC version is @project-version@", `got ${version}: the release tag sets the version`);
const missing = files.filter((f) => !fs.existsSync(path.join(dir, f)));
missing.length ? fail("TOC files exist", missing.join(", ")) : pass("TOC files exist", files.join(", "));
const unlisted = fs.readdirSync(dir).filter((f) => f.endsWith(".lua") && !files.includes(f));
unlisted.length ? fail("Every .lua is in the TOC", unlisted.join(", ")) : pass("Every .lua is in the TOC");
const deps = (meta.OptionalDeps || "").split(",").map((s) => s.trim());
deps.includes("StandingOrders_Custodian") && deps.includes("!Mechanic") && !meta.Dependencies && !meta.RequiredDeps
  ? pass("Custodian and Mechanic are optional", meta.OptionalDeps)
  : fail("Custodian and Mechanic are optional", `OptionalDeps: ${meta.OptionalDeps}, Dependencies: ${meta.Dependencies || meta.RequiredDeps}`);
meta["X-Curse-Project-ID"] ? pass("CurseForge project ID", meta["X-Curse-Project-ID"])
  : warn("CurseForge project ID", "add ## X-Curse-Project-ID once the project exists");
// Keybindings: each CLICK binding names a button the addon creates, and has a name in the Key Bindings list.
const bindFile = path.join(dir, "Bindings.xml");
if (fs.existsSync(bindFile)) {
  const lua = files.filter((f) => f.endsWith(".lua")).map((f) => fs.readFileSync(path.join(dir, f), "utf8")).join("\n");
  const clicks = [...fs.readFileSync(bindFile, "utf8").matchAll(/name="CLICK ([A-Za-z0-9_]+):(\w+)"/g)];
  const bad = clicks.filter(([, btn, mouse]) => !lua.includes(`"${btn}"`) || !lua.includes(`BINDING_NAME_CLICK ${btn}:${mouse}`));
  clicks.length && !bad.length ? pass("Keybindings click real buttons and have names", clicks.map((m) => m[1]).join(", "))
    : fail("Keybindings click real buttons and have names", bad.map((m) => m[1]).join(", ") || "no CLICK bindings");
}

// 2. Changelog: Keep a Changelog headings, which dev-routine's candidate and prep read
const changelog = fs.readFileSync(path.join(root, "CHANGELOG.md"), "utf8");
const heads = [...changelog.matchAll(/^## (.*)$/gm)].map((m) => m[1].trim());
const badHeads = heads.filter((h) => h !== "[Unreleased]" && !/^\[\d+\.\d+\.\d+\] - \d{4}-\d{2}-\d{2}$/.test(h));
heads.length && !badHeads.length ? pass("CHANGELOG headings", heads.slice(0, 3).join(", "))
  : fail("CHANGELOG headings", "want '## [Unreleased]' or '## [X.Y.Z] - YYYY-MM-DD', got: " + (badHeads.join(", ") || "none"));

// 3. Lua blocks and brackets balance
for (const f of files.filter((f) => f.endsWith(".lua"))) {
  const r = spawnSync(process.execPath, [path.join(__dirname, "check.js"), path.join(dir, f)], { encoding: "utf8" });
  r.status === 0 ? pass("Lua structure " + f) : fail("Lua structure " + f, (r.stderr || r.stdout).trim());
}

// 4. Smoke tests in a Lua VM (load, login, vendor, every button and command; with and without Custodian/Mechanic)
if (staticOnly) {
  // the pipeline's test stage runs them
} else if (!fs.existsSync(path.join(__dirname, "node_modules", "fengari"))) {
  fail("Smoke tests", "run (cd tools && npm install) first");
} else {
  const r = spawnSync(process.execPath, [path.join(__dirname, "harness.js"),
    path.join(__dirname, "smoke.lua"), path.join(__dirname, "smoke-custodian.lua"), path.join(__dirname, "smoke-demo.lua"), path.join(__dirname, "smoke-whatsnew.lua"), path.join(__dirname, "smoke-laglens.lua")], { encoding: "utf8" });
  const summary = (r.stdout.match(/(\d+ checks, \d+ failure\(s\))\s*$/) || [])[1] || "no summary";
  if (r.status === 0) pass("Smoke tests", summary);
  else {
    const bad = r.stdout.split(/\r?\n/).filter((l) => /^(ERROR|FAIL|LOAD ERROR|COMPILE ERROR|UNDEFINED|HARNESS)/.test(l));
    fail("Smoke tests", summary + "\n      " + bad.slice(0, 15).join("\n      "));
  }
}

// 5. No debug output left switched on, no stray print debugging
const src = files.filter((f) => f.endsWith(".lua")).map((f) => fs.readFileSync(path.join(dir, f), "utf8")).join("\n");
/db\.debug\s*=\s*true/.test(src) ? fail("Debug off by default") : pass("Debug off by default");

// 6. The demo builds its tooltips from text: a real item's tooltip picks up other addons' data about the player.
const demo = ["Demo.lua", "DemoShots.lua"].filter((f) => fs.existsSync(path.join(dir, f))).map((f) => fs.readFileSync(path.join(dir, f), "utf8")).join("\n");
/:Set(ItemByID|Hyperlink|BagItem|InventoryItem)\(/.test(demo) ? fail("Demo tooltips hold no real item", "use SetText and AddLine") : pass("Demo tooltips hold no real item");

// Report
let failed = 0, warned = 0;
for (const [status, name, detail] of results) {
  if (status === "FAIL") failed++;
  if (status === "WARN") warned++;
  console.log(`${status.padEnd(4)}  ${name}${detail ? "  (" + detail + ")" : ""}`);
}
console.log(failed ? `\nNOT GREEN: ${failed} failed, ${warned} warning(s)` : `\nGREEN (offline)${warned ? `, ${warned} warning(s)` : ""}`);
process.exit(failed ? 1 : 0);
