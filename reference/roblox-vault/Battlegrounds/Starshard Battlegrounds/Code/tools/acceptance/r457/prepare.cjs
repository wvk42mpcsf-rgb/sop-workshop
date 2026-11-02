// Lead Dev's Codex. Generates only TEMP telemetry from the exact delivered Feel bytes.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const nativeAssert = require('node:assert/strict');
let checks = 0;
const assert = Object.assign((value, message) => { nativeAssert(value, message); checks++; }, {
 equal: (a, b, message) => { nativeAssert.equal(a, b, message); checks++; },
});
const here = __dirname;
const root = path.resolve(here, '../../..');
const source = path.join(root, 'Branches/v39h-r442-instrumentation/src/src/client/Vfx/Feel.luau');
const raw = fs.readFileSync(source);
const sha = x => crypto.createHash('sha256').update(x).digest('hex');
assert.equal(sha(raw), '405b138490fb15481d280f0ef387c11ab8254cb68474d5a4e770662c6ea03bf4', 'refresh/review newer source; do not guess anchors');
const original = raw.toString('utf8').replace(/\r\n/g, '\n');
let output = original;
const edits = [
 ['local Feel = {}', 'local ReplayProbe = if RunService:IsStudio() and workspace:GetAttribute("R457ReplayProbe") == true\n\tthen require(script.Parent.Parent.Test.ReplayProbe) else nil\n\nlocal Feel = {}'],
 ['\tfrozenUntil[model] = untilTime', '\tfrozenUntil[model] = untilTime\n\tif ReplayProbe then ReplayProbe.mark("deadline", model, nil, nil, untilTime, Config.Feel.HitStopResume.Enabled) end'],
 ['\t\t\t\tsaved[track] = track.Speed\n\t\t\t\ttrack:AdjustSpeed(0)', '\t\t\t\tsaved[track] = track.Speed\n\t\t\t\tif ReplayProbe then ReplayProbe.mark("pause_before", model, track, saved[track], frozenUntil[model], preserveResume) end\n\t\t\t\ttrack:AdjustSpeed(0)\n\t\t\t\tif ReplayProbe then ReplayProbe.mark("pause_after", model, track, saved[track], frozenUntil[model], preserveResume) end'],
 ['\t\tlocal played = animator.AnimationPlayed:Connect(function(track: AnimationTrack)\n\t\t\tif Feel.frozen(model) then', '\t\tlocal played = animator.AnimationPlayed:Connect(function(track: AnimationTrack)\n\t\t\tif ReplayProbe then ReplayProbe.mark("replay_entry", model, track, saved[track], frozenUntil[model], preserveResume) end\n\t\t\tif Feel.frozen(model) then'],
 ['\t\t\tplayed:Disconnect()', '\t\t\tif ReplayProbe then ReplayProbe.mark("worker_release", model, nil, nil, frozenUntil[model], preserveResume) end\n\t\t\tplayed:Disconnect()'],
 ['\t\t\t\t\ttrack:AdjustSpeed(speed)', '\t\t\t\t\tif ReplayProbe then ReplayProbe.mark("restore_before", model, track, speed, frozenUntil[model], preserveResume) end\n\t\t\t\t\ttrack:AdjustSpeed(speed)\n\t\t\t\t\tif ReplayProbe then ReplayProbe.mark("restore_after", model, track, speed, frozenUntil[model], preserveResume) end'],
];
for (const [before, after] of edits) {
 assert.equal(output.split(before).length - 1, 1, 'unique forward anchor');
 output = output.replace(before, after);
}
let reversed = output;
for (const [before, after] of [...edits].reverse()) {
 assert.equal(reversed.split(after).length - 1, 1, 'unique inverse anchor');
 reversed = reversed.replace(after, before);
}
assert.equal(reversed, original, 'instrumentation round trip');
assert.equal((output.match(/track:AdjustSpeed\(/g) || []).length, (original.match(/track:AdjustSpeed\(/g) || []).length);
assert(output.includes('local preserveResume = Config.Feel.HitStopResume.Enabled'));
assert(output.includes('played:Disconnect()'));
const probe = fs.readFileSync(path.join(here, 'ReplayProbe.luau'), 'utf8');
assert(probe.includes('RunService:IsStudio() and RunService:IsClient()'));
assert(probe.includes('#row.events >= 512'));
assert(probe.includes('track ~= row.track'));
assert(probe.includes('row.mode == "owned_zero"'));
assert(probe.includes('row.model = nil'));
const receipt = JSON.parse(fs.readFileSync(path.join(here, 'receipt.not_run.json')));
assert.equal(receipt.status, 'not_run');
assert.equal(receipt.runs.length, 12);
assert(receipt.runs.every(x => x.status === 'not_run' && x.observed === null));
fs.mkdirSync(path.join(here, 'temp/src/client/Vfx'), {recursive: true});
fs.writeFileSync(path.join(here, 'temp/src/client/Vfx/Feel.luau'), output);
const report = {
 sourceHead: '4f05cbf304e02dcd15bdbc1ca9b3902db2cff64f', sourceSha256: sha(raw),
 tempSha256: sha(output), probeSha256: sha(probe), checks, passed: true,
 checksScope: 'source SHA, six unique edits/inverses, roundtrip, unchanged AdjustSpeed count, policy/disconnect, probe guards/bounds/identity/mode/privacy, receipt state/inventory',
 luau: 'not_run', strict: 'not_run', studio: 'not_run',
};
fs.writeFileSync(path.join(here, 'verification-result.json'), JSON.stringify(report, null, 2) + '\n');
console.log(JSON.stringify(report, null, 2));
