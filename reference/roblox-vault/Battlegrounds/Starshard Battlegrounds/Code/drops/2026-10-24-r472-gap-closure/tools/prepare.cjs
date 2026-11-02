// Author: Lead Dev's Codex. Writes candidates only inside this drop, never the input repository.
const fs = require('node:fs'), path = require('node:path'), crypto = require('node:crypto');
const base = path.resolve(__dirname, '..');
const sha = x => crypto.createHash('sha256').update(x).digest('hex');
function atomic(source) {
  if (source.includes('R472_ATOMIC')) throw Error('already instrumented');
  const begin = 'Reliable.OnServerEvent:Connect(function(Player: Player, Buffer: buffer, Instances: {Instance})';
  const start = source.indexOf(begin);
  if (start < 0 || source.indexOf(begin, start + 1) >= 0) throw Error('need pristine generated reliable callback');
  const end = source.indexOf('\nUnreliable.OnServerEvent:Connect(', start);
  if (end < 0) throw Error('callback end missing');
  const original = source.slice(start, end) + '\n';
  let count = 0;
  const ids = [];
  let parsed = original.replace(/\t\t\tif Events\.Reliable\[(\d+)\] ~= nil then\n[\s\S]*?\t\t\t\ttable\.insert\(Queue\.Reliable\[\1\], \{Player, Value\} :: \{any\}\)\n\t\t\tend/g, (_, id) => {
    count++; ids.push(Number(id)); return `\t\t\ttable.insert(pending, { id = ${id}, value = Value })`;
  });
  const reads = [...original.matchAll(/local Value: .*? = SerdesFunctions\.ReadEVENT_\w+\(\)/g)].length;
  if (!count || count !== reads || new Set(ids).size !== ids.length) throw Error('unrecognized dispatch shape');
  if (!parsed.endsWith('\t\tend\n\tend\nend)\n')) throw Error('unrecognized tail');
  parsed = parsed.slice(begin.length, -'\t\tend\n\tend\nend)\n'.length) +
    '\t\telse\n\t\t\terror("unknown inbound event")\n\t\tend\n\tend\n\tassert(RecieveCursor == Size, "packet trailing bytes")\n';
  if (/task\.spawn|table\.insert\(Queue|coroutine\.yield|task\.wait/.test(parsed)) throw Error('side effect in parse');
  // Snapshot flag once per packet. OFF is the original generated function byte-for-byte.
  const replacement = `-- R472_ATOMIC: build-time postprocess; regenerate and reapply, never hand-edit generated code.
local AtomicEnabled = require(game:GetService("ReplicatedStorage").Shared.Config).NetAtomic.Enabled
local function R472Original(Player: Player, Buffer: buffer, Instances: {Instance})${original.slice(begin.length, -2)}
Reliable.OnServerEvent:Connect(function(Player: Player, Buffer: buffer, Instances: {Instance})
\tif not AtomicEnabled then R472Original(Player, Buffer, Instances); return end
\tif typeof(Buffer) ~= "buffer" or type(Instances) ~= "table" then return end
\tif buffer.len(Buffer) > 65536 then return end
\tlocal pending: { { id: number, value: any } } = {}
\tlocal ok = pcall(function()
${parsed}
\tend)
\tif not ok then return end
\t-- Commit only after the entire packet parsed. No handler/queue mutation above this point.
\tfor _, entry in pending do
\t\tlocal listener = Events.Reliable[entry.id]
\t\tif listener ~= nil then
\t\t\ttask.spawn(listener, Player, entry.value)
\t\telseif #Queue.Reliable[entry.id] < 256 then
\t\t\ttable.insert(Queue.Reliable[entry.id], { Player, entry.value } :: {any})
\t\tend
\tend
end)
`;
  return { source: source.slice(0, start) + replacement + source.slice(end), ids, dispatches: count };
}
function ragdoll(source) {
  const token = 'local Ragdoll = {}';
  if (source.split(token).length !== 2 || source.includes('AjuRagdoll')) throw Error('unexpected ragdoll base');
  let out = source.replace(token, 'local Config = require(game:GetService("ReplicatedStorage").Shared.Config)\nlocal AjuRagdoll = require(script.Parent.AjuRagdoll)\n' + token);
  const hook = '\tmodel:SetAttribute("Ragdolled", on)';
  if (out.split(hook).length !== 2) throw Error('unexpected ragdoll exit');
  return out.replace(hook, '\t-- Always release an owned hold even if the feature is flipped OFF mid-ragdoll.\n\tif not on or Config.AjuRagdoll.Enabled then\n\t\tAjuRagdoll.set(model, on)\n\tend\n' + hook);
}
function config(source) {
  const marker = 'local Config = {';
  if (source.split(marker).length !== 2 || /NetAtomic\s*=|AjuRagdoll\s*=/.test(source)) throw Error('config drift');
  return source.replace(marker, marker + '\n\t-- R472: private acceptance candidates; never enable implicitly.\n\tNetAtomic = { Enabled = false },\n\tAjuRagdoll = { Enabled = false },');
}
module.exports = { atomic, ragdoll, config };
if (require.main === module) {
  const repo = path.resolve(process.argv[2] || '');
  const expected = process.argv[3];
  if (!/^[a-f0-9]{64}$/.test(expected || '')) throw Error('usage: node prepare.cjs REPO EXACT_SERVER_NET_SHA256');
  if (repo === base || repo.startsWith(base + path.sep)) throw Error('input must be separate');
  const report = { author: "Lead Dev's Codex", runtime: 'NOT RUN', files: [] };
  for (const [rel, transform] of [['src/server/Net.luau', atomic], ['src/server/Combat/Ragdoll.luau', s => ({source: ragdoll(s)})], ['src/shared/Config.luau', s => ({source:config(s)})]]) {
    const bytes = fs.readFileSync(path.join(repo, rel));
    if (rel.endsWith('/Net.luau') && sha(bytes) !== expected) throw Error('endpoint SHA mismatch');
    const result = transform(bytes.toString('utf8').replace(/\r\n/g, '\n'));
    const target = path.join(base, 'candidate', rel);
    fs.mkdirSync(path.dirname(target), {recursive:true}); fs.writeFileSync(target, result.source);
    report.files.push({path:rel, inputSha256:sha(bytes), outputSha256:sha(result.source), dispatches:result.dispatches, ids:result.ids});
  }
  fs.writeFileSync(path.join(base, 'provenance.json'), JSON.stringify(report, null, 2) + '\n');
  console.log(JSON.stringify(report));
}
