// Lead Dev's Codex, 2026-10-23. Review only; never loads Roblox or changes game source.
const fs = require('node:fs'), path = require('node:path'), crypto = require('node:crypto');
const zlib = require('node:zlib'), cp = require('node:child_process');
const SIZES = ['360x640', '640x360', '812x375'];
const STATES = ['normal', 'pressed', 'disabled', 'locked'];
const LABELS = ['settings.close', 'settings.off', 'settings.minus', 'settings.plus',
  'hud.shop', 'hud.gear', 'picker.back', 'shop.choice'];
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
function digest(root) {
  const out = [];
  function walk(dir) { for (const e of fs.readdirSync(dir, {withFileTypes:true}).sort((a,b)=>a.name.localeCompare(b.name))) {
    const p = path.join(dir,e.name); if(e.isSymbolicLink()) throw Error('symlink');
    if(e.isDirectory()) walk(p); else out.push([path.relative(root,p).replaceAll('\\','/'), sha(fs.readFileSync(p))]);
  }}
  walk(path.join(root,'src')); return sha(JSON.stringify(out));
}
function rect(r) {
  if(!r || !['x','y','w','h'].every(k=>Number.isFinite(r[k])) || r.w<0 || r.h<0) throw Error('invalid rectangle');
  return r;
}
function intersect(a,b) {
  rect(a);rect(b); const x=Math.max(a.x,b.x), y=Math.max(a.y,b.y);
  return {x,y,w:Math.max(0,Math.min(a.x+a.w,b.x+b.w)-x),h:Math.max(0,Math.min(a.y+a.h,b.y+b.h)-y)};
}
function targetFits(t,safe) {
  let r=intersect(t.rect,safe); for(const c of t.clips || []) r=intersect(r,c);
  return t.visible===true && t.occluded===false && r.w+1e-6>=44 && r.h+1e-6>=44;
}
function contrast(a,b) {
  function lum(c) { return c.map(v=>{v/=255;return v<=0.04045?v/12.92:((v+0.055)/1.055)**2.4;})
    .reduce((s,v,i)=>s+v*[0.2126,0.7152,0.0722][i],0); }
  const x=lum(a), y=lum(b); return (Math.max(x,y)+0.05)/(Math.min(x,y)+0.05);
}
// Strict 8-bit non-interlaced RGB/RGBA PNG decoder. Other formats fail closed.
function png(bytes) {
  if(bytes.subarray(0,8).toString('hex')!=='89504e470d0a1a0a') throw Error('PNG required');
  let w,h,channels;const chunks=[];
  for(let p=8;p<bytes.length;) {
    const n=bytes.readUInt32BE(p),type=bytes.toString('ascii',p+4,p+8),b=bytes.subarray(p+8,p+8+n);
    if(b.length!==n)throw Error('short PNG');
    if(type==='IHDR') {w=b.readUInt32BE(0);h=b.readUInt32BE(4);channels=b[9]===6?4:b[9]===2?3:0;
      if(b[8]!==8||!channels||b[10]||b[11]||b[12]||w*h>20000000)throw Error('unsupported PNG');}
    if(type==='IDAT')chunks.push(b);p+=n+12;
  }
  if(!w||!h)throw Error('missing IHDR');
  const raw=zlib.inflateSync(Buffer.concat(chunks),{maxOutputLength:(w*channels+1)*h}),stride=w*channels;
  if(raw.length!==(stride+1)*h)throw Error('PNG length');const pixels=Buffer.alloc(stride*h);
  for(let y=0;y<h;y++) {const filter=raw[y*(stride+1)];if(filter>4)throw Error('PNG filter');
    for(let x=0;x<stride;x++) {const a=x>=channels?pixels[y*stride+x-channels]:0,b=y?pixels[(y-1)*stride+x]:0,
      c=y&&x>=channels?pixels[(y-1)*stride+x-channels]:0,p=a+b-c,pa=Math.abs(p-a),pb=Math.abs(p-b),pc=Math.abs(p-c);
      const predictor=[0,a,b,Math.floor((a+b)/2),pa<=pb&&pa<=pc?a:pb<=pc?b:c][filter];
      pixels[y*stride+x]=(raw[y*(stride+1)+1+x]+predictor)&255;
    }
  }
  return {w,h,pixel(point) {const [x,y]=point;if(!Number.isInteger(x)||!Number.isInteger(y)||x<0||y<0||x>=w||y>=h)throw Error('sample outside PNG');
    const i=(y*w+x)*channels;if(channels===4&&pixels[i+3]!==255)throw Error('use opaque composited screenshot');return [...pixels.subarray(i,i+3)];}};
}
function inspect(e, loadImage) {
  const issues=[], ratios=[];const need=(yes,msg)=>{if(!yes)issues.push(msg);};
  need(/^[a-f0-9]{40}$/.test(e.commit||''),'exact commit required');
  const captures=e.contrast||[];
  for(const size of [...SIZES,'1280x720']) for(const state of STATES) for(const id of LABELS) {
    const rows=captures.filter(c=>c.size===size&&c.state===state&&c.id===id);
    need(rows.length>0,`contrast missing ${size}/${state}/${id}`);
    for(const c of rows) {
      const im=loadImage(c.image);need(typeof c.sampleNote==='string'&&c.sampleNote.length>10,'sample identification note required');
      need(c.pairs?.length>=3,`three interior/stroke and adjacent-background pairs required ${id}`);
      for(const p of c.pairs||[]) {
        // Sample the rendered foreground, button fill and external backdrop, never TextColor3 alone.
        const fg=im.pixel(p.foreground), button=im.pixel(p.button), backdrop=im.pixel(p.backdrop);
        const r=Math.min(contrast(fg,button),contrast(fg,backdrop));ratios.push(r);
        need(r>=4.5,`contrast ${id}/${size}/${state}: ${r.toFixed(5)} < 4.5`);
      }
    }
  }
  const inv=e.shopInventory;
  need(Array.isArray(inv)&&inv.length>=2&&inv.includes('close')&&new Set(inv).size===inv.length,'complete unique Shop control inventory required');
  for(const size of SIZES) for(const state of ['normal','pressed','long-price']) {
    const shots=(e.shop||[]).filter(c=>c.size===size&&c.state===state);
    need(shots.length>0,`Shop missing ${size}/${state}`);const reached=new Set();
    for(const c of shots) {
      const shot=loadImage(c.image);rect(c.safe);need(c.safe.w>0&&c.safe.h>0,'nonempty safe area');
      const [width,height]=size.split('x').map(Number);
      need(c.safe.w<=width&&c.safe.h<=height&&c.safe.x>=0&&c.safe.y>=0&&c.safe.x+c.safe.w<=shot.w&&c.safe.y+c.safe.h<=shot.h,'safe area must match viewport and PNG coordinates');
      rect(c.panel);const panelVisible=intersect(c.panel,c.safe);
      need(Math.abs(panelVisible.w-c.panel.w)<1e-6&&Math.abs(panelVisible.h-c.panel.h)<1e-6,'Shop panel outside safe area');
      need(c.strategy==='refit'||c.strategy==='scroll',`Shop refit/scroll required ${size}`);
      need(targetFits((c.targets||[]).find(t=>t.id==='close')||{rect:{x:0,y:0,w:0,h:0}},c.safe),`fixed close inaccessible ${size}`);
      if(c.strategy==='scroll')need(Number.isFinite(c.scrollY)&&Number.isFinite(c.maxScroll)&&c.scrollY>=0&&c.scrollY<=c.maxScroll,'invalid scroll range');
      for(const t of c.targets||[]) if(targetFits(t,c.safe))reached.add(t.id);
    }
    for(const id of inv||[])need(reached.has(id),`Shop unreachable ${size}/${state}/${id}`);
  }
  for(const [from,to] of [['360x640','640x360'],['640x360','360x640'],['640x360','812x375']]) {
    const r=(e.rotations||[]).find(r=>r.from===from&&r.to===to&&r.sameOpenSession===true);
    need(!!r,`open Shop rotation missing ${from}->${to}`);
    if(r){loadImage(r.before);loadImage(r.after);need((e.shop||[]).some(c=>c.image===r.after&&c.size===to),'rotation after must be checked Shop capture');}
  }
  for(const size of [...SIZES,'1280x720'])for(const phase of ['picker-open','picker-close']) {
    const r=(e.picker||[]).find(c=>c.size===size&&c.phase===phase);
    need(!!r,`picker isolation missing ${size}/${phase}`);
    if(r){loadImage(r.image);need(['bars','touch','skills','combo','surge'].every(k=>typeof r.hud?.[k]==='boolean'),'complete HUD layer inventory');
      need(Object.values(r.hud||{}).every(v=>v===(phase==='picker-close')),`HUD visibility ${size}/${phase}`);
      need(r.inputBlocked===(phase==='picker-open'),`HUD input isolation ${size}/${phase}`);}
  }
  for(const id of ['Steel','Rune','Rift','Claw','Swing','Storm']) {
    const k=(e.kits||[]).find(k=>k.id===id);need(!!k,`kit disposition missing ${id}`);
    if(k){need(['fixed','carried'].includes(k.status)&&k.reason?.length>20&&k.source?.length>0,`kit evidence missing ${id}`);
      if(k.status==='carried')issues.push(`SHOULD FIX carried kit ${id}: ${k.reason}`);}
  }
  need(e.scannerPolicy?.length>40,'scanner scope/common-word context policy required');
  return {ok:issues.length===0,issues,minimumSampleRatio:ratios.length?Math.min(...ratios):null};
}
function run(root, evidencePath, lune) {
  const e=JSON.parse(fs.readFileSync(evidencePath,'utf8')), base=path.dirname(path.resolve(evidencePath));
  const actual=digest(root);if(e.sourceSha256!==actual)throw Error(`source mismatch: actual ${actual}`);
  const cache=new Map();const loadImage=id=>{
    if(cache.has(id))return cache.get(id);const spec=e.images?.[id];if(!spec)throw Error('missing image '+id);
    const bytes=fs.readFileSync(path.resolve(base,spec.file));if(sha(bytes)!==spec.sha256)throw Error('image hash '+id);
    const im=png(bytes);cache.set(id,im);return im;
  };
  const result=inspect(e,loadImage);
  for(const k of e.kits||[])for(const s of k.source||[]) {
    const p=path.resolve(root,s.file);
    if(!p.startsWith(path.resolve(root)+path.sep)||sha(fs.readFileSync(p))!==s.sha256)throw Error('kit source hash '+s.file);
  }
  // Only a disposable reconstruction may be used: copy the probe into its tests directory.
  const destination=path.join(root,'tests/review-r279-acceptance.luau');
  if(fs.existsSync(destination))throw Error('probe path already exists; use fresh scratch tree');
  fs.copyFileSync(path.join(__dirname,'RosterAcceptance.luau'),destination);
  const scan=cp.spawnSync(lune,['run','tests/review-r279-acceptance.luau'],{cwd:root,encoding:'utf8'});
  result.rosterOutput=scan.stdout;result.rosterErrors=scan.stderr;result.rosterExit=scan.status;
  if(scan.error)result.issues.push(scan.error.message);
  if(scan.status!==0)result.issues.push('R271 scanner/names acceptance failed');
  result.ok=result.issues.length===0;return result;
}
module.exports={inspect,contrast,targetFits,png,digest,run,SIZES,STATES,LABELS};
if(require.main===module) {
  try {
    const [root,evidence,lune]=process.argv.slice(2);
    if(root==='--digest')console.log(digest(path.resolve(evidence)));
    else {if(!root||!evidence||!lune)throw Error('Usage: node Acceptance.cjs <NEW disposable source-root> <evidence.json> <lune.exe>; or --digest <source-root>');
      const r=run(path.resolve(root),evidence,lune);console.log(JSON.stringify(r,null,2));process.exitCode=r.ok?0:1;}
  }catch(e){console.error(e.message);process.exitCode=2;}
}
