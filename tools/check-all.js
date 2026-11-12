// The offline half of a green run: everything that can be checked without the game or Mechanic.
//   node tools/check-all.js            (add --release before a release: warnings become failures)
// Mechanic's checks (addon.validate, addon.lint, in-game self-tests) are the other half: see RELEASING.md.
const fs = require("fs"), path = require("path"), { spawnSync } = require("child_process");

const root = path.join(__dirname, "..");
const addon = "SellAll";
const dir = path.join(root, addon);
const release = process.argv.includes("--release");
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
/^\d+\.\d+\.\d+$/.test(version || "") ? pass("TOC version", version) : fail("TOC version", `not x.y.z: ${version}`);
const missing = files.filter((f) => !fs.existsSync(path.join(dir, f)));
missing.length ? fail("TOC files exist", missing.join(", ")) : pass("TOC files exist", files.join(", "));
const unlisted = fs.readdirSync(dir).filter((f) => f.endsWith(".lua") && !files.includes(f));
unlisted.length ? fail("Every .lua is in the TOC", unlisted.join(", ")) : pass("Every .lua is in the TOC");
const deps = (meta.OptionalDeps || "").split(",").map((s) => s.trim());
deps.includes("Faves") && deps.includes("!Mechanic") && !meta.Dependencies && !meta.RequiredDeps
  ? pass("Faves and Mechanic are optional", meta.OptionalDeps)
  : fail("Faves and Mechanic are optional", `OptionalDeps: ${meta.OptionalDeps}, Dependencies: ${meta.Dependencies || meta.RequiredDeps}`);
meta["X-Curse-Project-ID"] ? pass("CurseForge project ID", meta["X-Curse-Project-ID"])
  : warn("CurseForge project ID", "add ## X-Curse-Project-ID once the project exists");

// 2. Changelog has this version (bump .toc and CHANGELOG.md together)
const changelog = fs.readFileSync(path.join(root, "CHANGELOG.md"), "utf8");
new RegExp(`^##\\s*\\[?${(version || "").replace(/\./g, "\\.")}\\]?\\b`, "m").test(changelog)
  ? pass("CHANGELOG has " + version) : fail("CHANGELOG has " + version, "add a '## " + version + "' section");

// 3. Lua blocks and brackets balance
for (const f of files.filter((f) => f.endsWith(".lua"))) {
  const r = spawnSync(process.execPath, [path.join(__dirname, "check.js"), path.join(dir, f)], { encoding: "utf8" });
  r.status === 0 ? pass("Lua structure " + f) : fail("Lua structure " + f, (r.stderr || r.stdout).trim());
}

// 4. Smoke tests in a Lua VM (load, login, vendor, every button and command; with and without Faves/Mechanic)
if (!fs.existsSync(path.join(__dirname, "node_modules", "fengari"))) {
  fail("Smoke tests", "run (cd tools && npm install) first");
} else {
  const r = spawnSync(process.execPath, [path.join(__dirname, "harness.js"),
    path.join(__dirname, "smoke.lua"), path.join(__dirname, "smoke-faves.lua")], { encoding: "utf8" });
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

// Report
let failed = 0, warned = 0;
for (const [status, name, detail] of results) {
  if (status === "FAIL") failed++;
  if (status === "WARN") warned++;
  console.log(`${status.padEnd(4)}  ${name}${detail ? "  (" + detail + ")" : ""}`);
}
console.log(failed ? `\nNOT GREEN: ${failed} failed, ${warned} warning(s)` : `\nGREEN (offline)${warned ? `, ${warned} warning(s)` : ""}`);
process.exit(failed ? 1 : 0);
