// Builds docs/curseforge-description.md, the paste for CurseForge's description editor, from README.md, so the
// two never drift apart. CurseForge can't see the repo's relative paths, so images point at the public repo's raw
// files; the logo is dropped (it's the project's own logo), and so are the Screenshots section (CurseForge's
// Images tab shows them) and Development (repo-only). Usage: node tools/curseforge-description.js [--check]
// --check writes nothing and fails if the committed file is out of date with the README (the Checks workflow runs it).
const fs = require("fs");
const path = require("path");
const root = path.join(__dirname, "..");
const RAW = "https://raw.githubusercontent.com/MatthewSokol/StandingOrders-Vendor/main/";

let t = fs.readFileSync(path.join(root, "README.md"), "utf8").replace(/\r\n/g, "\n");
t = t.replace(/<img src="docs\/logo\.png"[^\n]*\n\n/, "")
  .replace(/## Screenshots\n[\s\S]*?(?=\n## )/, "")
  .replace(/\n## Development\n[\s\S]*$/, "\n")
  .replace("MIT (see `LICENSE`).", "MIT")
  .replace(/\]\((docs\/[^)]+)\)/g, (m, p) => "](" + RAW + p + ")")
  .replace(/\n{3,}/g, "\n\n").trimEnd() + "\n";
const relative = t.match(/\]\((?!https?:)[^)]*\)/);
if (relative) { console.error("relative link left: " + relative[0]); process.exit(1); }
const out = path.join(root, "docs", "curseforge-description.md");
const header = "<!-- Generated from README.md by tools/curseforge-description.js. Paste below this line into CurseForge's\n" +
  "     description (Markdown editor). Don't edit by hand: change README.md and run the script. -->\n\n";
if (process.argv.includes("--check")) {
  const have = fs.existsSync(out) ? fs.readFileSync(out, "utf8").replace(/\r\n/g, "\n") : "";
  if (have !== header + t) {
    console.error("docs/curseforge-description.md is out of date with README.md: run node tools/curseforge-description.js");
    process.exit(1);
  }
  console.log("docs/curseforge-description.md is up to date with README.md");
} else {
  fs.writeFileSync(out, header + t);
  console.log("wrote docs/curseforge-description.md (" + t.split("\n").length + " lines)");
}
