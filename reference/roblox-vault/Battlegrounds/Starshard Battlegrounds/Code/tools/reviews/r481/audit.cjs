// Author: Lead Dev's Codex, 2026-10-24. Read-only literal-table audit; never executes Luau.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const root = path.resolve(__dirname, '../../..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8');
const sha = s => crypto.createHash('sha256').update(s).digest('hex');
function table(source, offset) {
  let i = offset;
  function skip() { while (true) { const m = /^(?:\s+|--[^\r\n]*)/.exec(source.slice(i)); if (!m) break; i += m[0].length; } }
  function value() {
    skip();
    if (source[i] === '{') {
      i++; const array = [], object = {}; let keyed = false;
      while (true) {
        skip(); if (source[i] === '}') { i++; return keyed ? object : array; }
        const key = /^([A-Za-z_]\w*)\s*=/.exec(source.slice(i));
        if (key) { keyed = true; i += key[0].length; object[key[1]] = value(); }
        else array.push(value());
        skip(); if (source[i] === ',' || source[i] === ';') i++; else if (source[i] !== '}') throw Error('separator at ' + i);
      }
    }
    const str = /^"(?:[^"\\]|\\.)*"/.exec(source.slice(i));
    if (str) { i += str[0].length; return JSON.parse(str[0]); }
    const atom = /^(?:-?\d+(?:\.\d+)?|true|false)\b/.exec(source.slice(i));
    if (!atom) throw Error('nonliteral at ' + i);
    i += atom[0].length; return JSON.parse(atom[0]);
  }
  return value();
}
function field(source, key) { const m = new RegExp('\\b' + key + '\\s*=\\s*\\{').exec(source); if (!m) throw Error(key); return table(source, m.index + m[0].lastIndexOf('{')); }
const file = 'drops/2026-10-24-hero-avatars/HeroLooksV3.luau';
const source = read(file), rows = [], errors = [];
const allowed = new Set(['attach','shape','size','offset','rotation','color','neon','transparency']);
const anchors = new Set(['Head','HumanoidRootPart','UpperTorso','LowerTorso', ...['Left','Right'].flatMap(s => ['UpperArm','LowerArm','Hand','UpperLeg','LowerLeg','Foot'].map(p => s+p))]);
for (const m of source.matchAll(/Looks\.(\w+)\s*=\s*\{/g)) {
  const id = m[1]; if (id === 'SteelSafePalette') continue; const look = table(source, m.index + m[0].lastIndexOf('{'));
  const old = read('Mirror/src/shared/Data/Heroes/' + id + '.luau');
  const v2Source = read('drops/2026-10-24-hero-avatars/HeroLooksV2.luau'); const v2Match = new RegExp('Looks\\.'+id+'\\s*=\\s*\\{').exec(v2Source); const v2 = table(v2Source, v2Match.index + v2Match[0].lastIndexOf('{')); const oldPalette = v2.palette, oldGear = v2.gear; if (JSON.stringify(look.palette)!==JSON.stringify(oldPalette)) errors.push(id+':palette differs from v2');
  for (const key of ['primary','secondary','trim','glow','skin','aura']) {
    const rgb = look.palette[key];
    if (!Array.isArray(rgb) || rgb.length !== 3 || rgb.some(n => !Number.isInteger(n) || n<0 || n>255)) errors.push(id + ':' + key);
  }
  for (const [i,g] of look.gear.entries()) {
    const fail = msg => errors.push(id + ':' + (i+1) + ':' + msg);
    if (Object.keys(g).some(k => !allowed.has(k))) fail('unknown field');
    if (!anchors.has(g.attach)) fail('anchor');
    if (!['Block','Ball','Cylinder','Wedge'].includes(g.shape)) fail('shape');
    if (!['primary','secondary','trim','glow'].includes(g.color)) fail('color');
    for (const k of ['size','offset', ...(g.rotation ? ['rotation'] : [])]) if (!Array.isArray(g[k]) || g[k].length !== 3 || g[k].some(n => !Number.isFinite(n))) fail(k);
    if (g.size.some(n => n<=0)) fail('nonpositive size');
    if (g.transparency !== undefined && (g.transparency<0 || g.transparency>1)) fail('transparency');
    if (g.neon !== undefined && typeof g.neon !== 'boolean') fail('neon');
  }
  const neon = look.gear.filter(g => g.neon), thin = neon.filter(g => Math.min(...g.size)<=0.35);
  rows.push({id, old: oldGear.length, parts: look.gear.length, delta: look.gear.length-oldGear.length,
    requestedNeon: neon.length, thinNeon: thin.length, r15Lit: Math.min(thin.length,Math.floor((15+look.gear.length)*0.1+1e-9)),
    r6Lit: Math.min(thin.length,Math.floor((6+look.gear.length)*0.1+1e-9)),
    auraUnchanged: JSON.stringify(look.palette.aura)===JSON.stringify(oldPalette.aura),
    glowChanged: JSON.stringify(look.palette.glow)!==JSON.stringify(oldPalette.glow),
    transparent: look.gear.filter(g => g.transparency>0).length,
    thickNeonIndices: look.gear.flatMap((g,i) => g.neon && Math.min(...g.size)>0.35 ? [i+1] : [])});
}
if (rows.length!==15 || new Set(rows.map(r=>r.id)).size!==15) errors.push('roster count');
const manifest = read('Mirror/MANIFEST.txt');
const relevant = ['src/shared/Data/Types.luau','src/shared/Visual/HeroLook.luau',...rows.map(r=>'src/shared/Data/Heroes/'+r.id+'.luau')];
for (const p of relevant) { const line=manifest.split(/\r?\n/).find(l=>l.endsWith('  '+p)); if (!line || sha(fs.readFileSync(path.join(root,'Mirror',p)))!==line.slice(0,64)) errors.push('manifest:'+p); }
const result = {source:file, sha256:sha(fs.readFileSync(path.join(root,file))), baseline:'V2 palette/gear comparison; Mirror master 5c8a078 schema dependencies (17 files checked against MANIFEST)',
  targetV40SnapshotPresent:fs.readdirSync(path.join(root,'Branches')).some(n=>/v40.*pose|pose.*joint/.test(n)),
  rows, totals:{old:rows.reduce((s,r)=>s+r.old,0),parts:rows.reduce((s,r)=>s+r.parts,0),neon:rows.reduce((s,r)=>s+r.r15Lit,0)}, errors,
  scope:'Static literal/schema/material inventory only; no Luau, engine, performance or branch-runtime clearance.'};
fs.writeFileSync(path.join(__dirname,'audit-result.json'),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result,null,2));
process.exitCode=errors.length?1:0;

