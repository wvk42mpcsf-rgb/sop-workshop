// Lead Dev's Codex, 2026-10-23. R282 review only: reads trees/receipts, never builds or runs Studio.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const A=require('./Acceptance.cjs');
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const MODES=['normal','low','reduced-effects','reduced-motion','flashing-off'];
const CUES=['light','heavy','ender','guard-break','parry','blocked','immune','remote-smear','burst-stress','cancel'];
function files(root){const out={};function walk(d){for(const e of fs.readdirSync(d,{withFileTypes:true})){
  const p=path.join(d,e.name);if(e.isSymbolicLink())throw Error('symlink');
  if(e.isDirectory())walk(p);else if(/\.(luau|lua|json)$/.test(e.name))out[path.relative(root,p).replaceAll('\\','/')]=fs.readFileSync(p,'utf8');
}}walk(path.join(root,'src'));out['default.project.json']=fs.readFileSync(path.join(root,'default.project.json'),'utf8');return out;}
// Conservative lexical leads, including raw numeric constants. Reviewed runtime inventory catches computed IDs.
function assets(tree){const out=new Set();for(const text of Object.values(tree)){
  for(const m of text.matchAll(/rbxassetid:\/\/(\d+)|(?:[?&]id=)(\d+)|\b(\d{6,})\b/g))out.add(m[1]||m[2]||m[3]);
}return [...out].sort();}
function inspect(e,baseTree,tree,loadImage,verify){
  const issues=[],need=(v,m)=>{if(!v)issues.push(m);};
  need(/^[a-f0-9]{40}$/.test(e.commit||''),'full candidate commit required');
  need(e.baseCommit==='1ce7c82c6e44e73d527c55ed4d0d40b2dd5cb357','graphics baseline must be reviewed v26');
  function receipt(r,label){need(!!r&&typeof r.note==='string'&&r.note.length>20,`${label}: reviewed observation note required`);
    need(Array.isArray(r?.artifacts)&&r.artifacts.length>0,`${label}: hashed artifacts required`);
    for(const s of r?.artifacts||[])verify(s);}
  const old=new Set(assets(baseTree)),approved=new Map((e.approvedAssets||[]).map(a=>[String(a.id),a]));
  for(const id of new Set([...assets(tree),...(e.runtimeAssetIds||[]).map(String)]))if(!old.has(id)){
    const a=approved.get(id);need(!!a&&a.approvedBy==='Lead Dev'&&a.approvalRef?.length>10&&a.purpose?.length>5,`unapproved new asset lead ${id}`);
  }
  receipt(e.assetInventory,'complete runtime content/dependency inventory');
  need(Array.isArray(e.runtimeAssetIds),'explicit runtime asset inventory required (empty allowed)');
  need(e.heroIds?.length===15&&new Set(e.heroIds).size===15,'exact 15-hero registry inventory required');
  for(const id of e.heroIds||[])for(const rig of ['R6','R15']){
    const r=(e.heroLooks||[]).find(x=>x.id===id&&x.rig===rig);receipt(r,`HeroLook ${id}/${rig}`);
    need(r?.complete===true&&r?.partCount>0&&r?.classes?.length>0,`complete gear descendants ${id}/${rig}`);
    const allowed=['Folder','Model','Part','WedgePart','CornerWedgePart','WeldConstraint','Motor6D','Attachment'];
    need(r?.classes?.every(c=>allowed.includes(c)),`parts-only gear violated ${id}/${rig}`);
    need(r?.neonParts>=0&&r.neonParts/r.partCount<=0.1,`Neon >10% ${id}/${rig}`);
  }
  const look=Object.entries(tree).filter(([p])=>/HeroLook\.(lua|luau)$/.test(p)).map(([,s])=>s).join('\n');
  need(look.length>0,'HeroLook source required');
  need(!/Instance\.new\s*\(\s*["'](?:MeshPart|SpecialMesh|Decal|Texture|SurfaceAppearance|Shirt|Pants)["']/.test(look),'HeroLook forbidden constructor');
  const project=JSON.parse(tree['default.project.json']),lighting=project.tree?.Lighting?.$properties;
  need(['Realistic','Soft'].includes(lighting?.LightingStyle),'LightingStyle must be explicit project enum');
  need(typeof lighting?.PrioritizeLightingQuality==='boolean','PrioritizeLightingQuality must be explicit project boolean');
  // R300: the pinned serializer needs a reviewed migration compatibility shim.
  // Engine readbacks below remain mandatory even when the project/XML looks correct.
  if(lighting?.Technology!==undefined){
    const attrs=project.tree?.Lighting?.$attributes;
    need(lighting.Technology==='Future'&&lighting.LightingStyle==='Realistic'&&lighting.PrioritizeLightingQuality===true,'legacy lighting shim must map Future to Realistic/true');
    need(attrs?.RBX_LightingTechnologyUnifiedMigration?.Bool===true&&attrs?.RBX_LightingCompatibilityMigrated?.Bool===true&&attrs?.RBX_OriginalTechnologyOnFileLoad?.Int32===4,'typed R300 migration markers required for legacy shim');
  }
  for(const [p,s] of Object.entries(tree))if(/\.lua[u]?$/.test(p)){
    // Conservative: any mention outside a line comment requires inspection; rejects aliases/bracket setters too.
    const code=s.replace(/--[^\n]*/g,'');
    need(!/LightingStyle|PrioritizeLightingQuality/.test(code),`non-scriptable lighting runtime lead ${p}`);
  }
  receipt(e.lighting,'pinned Rojo serialization');
  need(e.lighting?.rojoVersion==='7.7.1'&&e.lighting?.serializedStyle===lighting?.LightingStyle&&e.lighting?.serializedPriority===lighting?.PrioritizeLightingQuality,'pinned serializer round-trip values required');
  const place=e.lighting?.place;
  need(!!place&&/\.rbxlx$/i.test(place.file||'')&&/^[a-f0-9]{64}$/.test(place.sha256||''),'lighting requires hashed candidate place artifact');
  if(place)verify(place);
  for(const phase of ['Edit','Play']){
    const r=(e.lighting?.engineReadbacks||[]).find(x=>x.phase===phase);
    receipt(r,'Studio lighting '+phase);
    need(typeof r?.studioVersion==='string'&&/^0\.\d+\.\d+\.\d+$/.test(r.studioVersion),'Studio version required '+phase);
    need(!!place&&r?.placeSha256===place.sha256,'Studio readback candidate hash mismatch '+phase);
    need(r?.lightingStyle===lighting?.LightingStyle&&r?.prioritizeLightingQuality===lighting?.PrioritizeLightingQuality,'Studio imported lighting mismatch '+phase);
  }
  receipt(e.pickerBackdrop,'picker backdrop');
  need(e.pickerBackdrop?.gradient===true&&e.pickerBackdrop?.uploadedImages===0,'picker requires UIGradient and no uploaded image');
  for(const mode of ['normal','low'])for(const size of [...A.SIZES,'1280x720']){
    const r=(e.palette||[]).find(x=>x.mode===mode&&x.size===size);receipt(r,`palette ${mode}/${size}`);
    if(r)loadImage(r.image);
    need(r?.labels?.length>=10,'HUD/ghost label inventory too small');
    for(const id of ['hp','surge','combo','skill1','skill2','skill3','skill4','shop','gear','ghost'])need(r?.labels?.includes(id),`palette label missing ${id}`);
  }
  for(const c of e.contrast||[]){const im=loadImage(c.image);need(c.pairs?.length>=3&&c.sampleNote?.length>10,'contrast samples/identification missing');
    for(const p of c.pairs||[]){const f=im.pixel(p.foreground);need(A.contrast(f,im.pixel(p.button))>=4.5&&A.contrast(f,im.pixel(p.backdrop))>=4.5,`graphics contrast <4.5 ${c.id}`);}}
  for(const mode of ['normal','low'])for(const size of [...A.SIZES,'1280x720'])for(const id of ['hp','surge','combo','skill1','skill2','skill3','skill4','shop','gear','ghost'])
    need((e.contrast||[]).some(c=>c.mode===mode&&c.size===size&&c.id===id),`graphics contrast missing ${mode}/${size}/${id}`);
  for(const mode of MODES)for(const cue of CUES){
    const r=(e.phoneFx||[]).find(x=>x.mode===mode&&x.cue===cue);receipt(r,`phone FX ${mode}/${cue}`);
    need(r?.phone===true&&r?.duration>=2,`phone sampled >=2s ${mode}/${cue}`);
    for(const k of ['particlesEmitted','peakLiveParticles','peakNewParts','peakSlots','flashStartsPerRollingSecond','residualParts','residualSlots'])need(Number.isFinite(r?.[k])&&r[k]>=0,`missing FX metric ${k}/${mode}/${cue}`);
    for(const k of ['particlesEmitted','peakLiveParticles','peakNewParts']){
      need(Number.isFinite(r?.baseline?.[k])&&r.baseline[k]>=0,`baseline metric missing ${k}/${mode}/${cue}`);
      need(r?.[k]<=r?.baseline?.[k],`phone FX regression ${k}/${mode}/${cue}`);
    }
    need(['Low','Medium','High'].includes(r?.tier)&&(mode!=='low'||r?.tier==='Low'),'explicit actual graphics tier required');
    need(r?.peakSlots<=({Low:24,Medium:48,High:96}[r?.tier]??0),'shared slot cap exceeded');
    need(r?.flashStartsPerRollingSecond<=2,'shared flash rolling cap exceeded');
    if(['reduced-effects','flashing-off'].includes(mode))need(r?.flashStartsPerRollingSecond===0,'forbidden flash');
    if(mode==='reduced-motion')need(r?.whiteFlashStarts===0,'RM white flash');
    if(cue==='remote-smear')need(r?.peakNewParts===0&&r?.particlesEmitted===0,'phone remote smear forbidden');
    need(r?.residualParts===0&&r?.residualSlots===0,'FX cleanup leak');
    need(r?.budgetOwner==='VfxBudget'&&r?.sharedFlashCounter===true,'bypassed VfxBudget/shared flash counter');
  }
  receipt(e.fxSourceReview,'ImpactFrames/HitFx allocation, cancellation and gate review');
  return {ok:issues.length===0,issues,newAssetLeads:assets(tree).filter(id=>!old.has(id)),scope:'Receipt/source acceptance only; human evidence verification required.'};
}
function run(base,root,file){const e=JSON.parse(fs.readFileSync(file,'utf8')),dir=path.dirname(path.resolve(file));
  if(e.sourceSha256!==A.digest(root)||e.baseSourceSha256!==A.digest(base))throw Error('source digest mismatch');
  function verify(s){const p=path.resolve(dir,s.file);if(!p.startsWith(dir+path.sep)||sha(fs.readFileSync(p))!==s.sha256)throw Error('artifact path/hash '+s.file);}
  function load(id){const s=e.images?.[id];if(!s)throw Error('missing image '+id);verify(s);return A.png(fs.readFileSync(path.resolve(dir,s.file)));}
  return inspect(e,files(base),files(root),load,verify);
}
module.exports={inspect,assets,files,run,MODES,CUES};
if(require.main===module){try{const [base,root,file]=process.argv.slice(2);if(!file)throw Error('Usage: node GraphicsAcceptance.cjs <reviewed-v26-root> <candidate-root> <graphics-evidence.json>');const r=run(base,root,file);console.log(JSON.stringify(r,null,2));process.exitCode=r.ok?0:1;}catch(e){console.error(e.message);process.exitCode=2;}}
