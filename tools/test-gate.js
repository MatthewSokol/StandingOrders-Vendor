// Tests tools/release-check.js against a fake WoW folder: one green case and four that must fail.
//   node tools/test-gate.js
const fs = require("fs"), path = require("path"), os = require("os"), { spawnSync } = require("child_process");

const root = path.join(__dirname, "..");
const now = Math.floor(Date.now() / 1000);
const pad = (n) => String(n).padStart(2, "0");
const bgTime = (d) => `${d.getFullYear()}/${pad(d.getMonth() + 1)}/${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;

function fakeWow({ journal, errors = [] }) {
  const wow = fs.mkdtempSync(path.join(os.tmpdir(), "sellall-gate-"));
  const addon = path.join(wow, "_forever_", "Interface", "AddOns", "StandingOrders_Vendor");
  fs.mkdirSync(addon, { recursive: true });
  for (const f of fs.readdirSync(path.join(root, "StandingOrders_Vendor"))) {
    let text = fs.readFileSync(path.join(root, "StandingOrders_Vendor", f), "utf8");
    if (f.endsWith(".toc")) text = text.replace("@project-version@", "v9.9.9-test");
    fs.writeFileSync(path.join(addon, f), text);
  }
  const sv = path.join(wow, "_forever_", "WTF", "Account", "ACCOUNT1", "SavedVariables");
  fs.mkdirSync(sv, { recursive: true });
  const entry = (e) => `{ t = ${e.t || now + 5}, v = "${e.v || "v9.9.9-test"}", step = "${e.step}", ok = ${e.ok !== false}, info = "a\\"b" },`;
  fs.writeFileSync(path.join(sv, "StandingOrders_Vendor.lua"), `StandingOrdersVendorDB = {\n  autopilot = "junk",\n  journal = {\n${journal.map(entry).join("\n")}\n  },\n}\n`);
  const err = (e) => `{ message = [[${e.message}]], stack = [[${e.stack || ""}]], time = "${e.time || bgTime(new Date((now + 5) * 1000))}", session = 1 },`;
  fs.writeFileSync(path.join(sv, "!BugGrabber.lua"), `BugGrabberDB = { session = 1, errors = {\n${errors.map(err).join("\n")}\n} }\n`);
  return wow;
}

const good = [{ step: "smoke-login" }, { step: "smoke-selftest" }, { step: "acc-sell-all" }];
const otherError = { message: "Interface/AddOns/OtherAddon/x.lua:1: oops", stack: "Interface/AddOns/OtherAddon/x.lua:1" };
const cases = [
  ["green: journal for this build, only other addons' errors", { journal: good, errors: [otherError] }, 0],
  ["red: journal only from an older version", { journal: good.map((e) => ({ ...e, v: "v1.0.0" })) }, 1],
  ["red: journal written before the install", { journal: good.map((e) => ({ ...e, t: now - 3600 })) }, 1],
  ["red: self-test failed", { journal: [{ step: "smoke-login" }, { step: "smoke-selftest", ok: false }] }, 1],
  ["red: a SellAll Lua error since the install", { journal: good,
    errors: [{ message: "Interface/AddOns/StandingOrders_Vendor/Vendor.lua:10: attempt to index nil", stack: "" }] }, 1],
];

let failed = 0;
for (const [name, setup, want] of cases) {
  const wow = fakeWow(setup);
  const r = spawnSync(process.execPath, [path.join(__dirname, "release-check.js"), "--wow", wow], { encoding: "utf8" });
  const ok = r.status === want;
  if (!ok) failed++;
  console.log(`${ok ? "ok  " : "FAIL"}  ${name} (exit ${r.status}, want ${want})`);
  if (!ok) console.log(r.stdout + r.stderr);
  fs.rmSync(wow, { recursive: true, force: true });
}
console.log(`\n${cases.length} gate cases, ${failed} failure(s)`);
process.exit(failed ? 1 : 0);
