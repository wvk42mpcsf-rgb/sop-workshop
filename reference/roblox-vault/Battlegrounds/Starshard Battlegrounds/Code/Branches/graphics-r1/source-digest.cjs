// Source digest used for sourceSha256 in the Starshard evidence JSON (R294 / R298 note).
// It is the same algorithm as Lead Dev's Codex r274 Acceptance.cjs `digest(root)` (`node Acceptance.cjs --digest <root>`):
//   * files: every regular file under <root>/src, recursively; nothing outside src (no tests/, tools/, project JSON)
//   * order: depth-first walk, each directory's entries sorted by name with String.prototype.localeCompare
//   * path: relative to <root>, "\" replaced by "/" (e.g. "src/client/Main.client.luau")
//   * bytes: the raw file bytes as on disk, NO line-ending normalization (a CRLF checkout gives a different digest)
//   * per file: sha256(bytes) as lowercase hex
//   * whole: sha256 of JSON.stringify([[path, fileSha], ...]) (UTF-8, no spaces), lowercase hex
// Usage:
//   node tools/source-digest.cjs <root>               # a directory containing src/
//   node tools/source-digest.cjs --commit <rev>       # git archive <rev> src into a temp dir (LF blobs as committed)
//   add --list to print the [path, sha] entries as well
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const crypto = require("node:crypto");
const cp = require("node:child_process");

const sha = (b) => crypto.createHash("sha256").update(b).digest("hex");

function entries(root) {
	const out = [];
	function walk(dir) {
		const list = fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
		for (const e of list) {
			const p = path.join(dir, e.name);
			if (e.isSymbolicLink()) throw Error(`symlink: ${p}`);
			if (e.isDirectory()) walk(p);
			else out.push([path.relative(root, p).replaceAll("\\", "/"), sha(fs.readFileSync(p))]);
		}
	}
	walk(path.join(root, "src"));
	return out;
}

const digest = (root) => sha(JSON.stringify(entries(root)));

if (require.main === module) {
	const args = process.argv.slice(2);
	const list = args.includes("--list");
	const rest = args.filter((a) => a !== "--list");
	let root = rest[0];
	let temp = null;
	if (rest[0] === "--commit") {
		temp = fs.mkdtempSync(path.join(os.tmpdir(), "starshard-digest-"));
		const tar = cp.execFileSync("git", ["archive", "--format=tar", rest[1], "src"], { maxBuffer: 1 << 28 });
		cp.execFileSync("tar", ["-x", "-C", temp], { input: tar });
		root = temp;
	}
	if (!root) throw Error("usage: node tools/source-digest.cjs <root> | --commit <rev> [--list]");
	const e = entries(root);
	if (list) for (const [p, h] of e) console.log(`${h}  ${p}`);
	console.log(`${sha(JSON.stringify(e))}  (${e.length} files)`);
	if (temp) fs.rmSync(temp, { recursive: true, force: true });
}

module.exports = { entries, digest };
