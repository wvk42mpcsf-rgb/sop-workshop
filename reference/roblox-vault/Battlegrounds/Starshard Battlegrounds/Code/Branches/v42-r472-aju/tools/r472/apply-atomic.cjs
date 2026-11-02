// Build-time only: stage the generated server Net through Codex R472 atomic(). Net.luau is generated/gitignored.
// usage: node tools/r472/apply-atomic.cjs PATH_TO_GENERATED_SERVER_NET EXACT_PRISTINE_SHA256
const fs = require("node:fs"), crypto = require("node:crypto");
const { atomic } = require("./prepare.cjs");
const [file, expected] = process.argv.slice(2);
const sha = (x) => crypto.createHash("sha256").update(x).digest("hex");
const bytes = fs.readFileSync(file);
if (!/^[a-f0-9]{64}$/.test(expected || "") || sha(bytes) !== expected) throw Error("pristine Net SHA mismatch: " + sha(bytes));
const r = atomic(bytes.toString("utf8").replace(/\r\n/g, "\n"));
fs.writeFileSync(file, r.source);
console.log(JSON.stringify({ inputSha256: sha(bytes), outputSha256: sha(r.source), dispatches: r.dispatches, ids: r.ids }));
