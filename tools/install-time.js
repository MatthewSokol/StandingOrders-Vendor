// When an installed file landed, for the release gate (tools/release-check.js), from its fs.Stats:
// - creation time, for a fresh copy;
// - modified time, for a copy that overwrote an existing file (Windows keeps the old file's creation time then),
//   but only when it isn't in the future: a zip install (wow-env profile zip) keeps the zip's zone-less times, so
//   00:00 UTC dates can unpack hours ahead.
// The newest of the two wins. wow-mod-dev 1.18.1 (Bargain Basement PR #22 does the same).
function fileInstallTime(st, now = Date.now()) {
  return Math.max(st.birthtimeMs || 0, st.mtimeMs <= now ? st.mtimeMs : 0);
}
module.exports = { fileInstallTime };
