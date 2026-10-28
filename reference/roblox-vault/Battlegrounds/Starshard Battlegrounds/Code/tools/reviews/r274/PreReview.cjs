// Lead Dev's Codex, 2026-10-23. R287 read-only source arithmetic and embedded-script audit.
// Usage: node PreReview.cjs <f8104d9-scratch-root> <place-evidence.json>
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const G=require('./GraphicsAcceptance.cjs'),A=require('./Acceptance.cjs');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
function review(root,file){
 const place=JSON.parse(fs.readFileSync(file,'utf8')),base=G.files(root),source={};
 const roots=[['ReplicatedStorage/Shared/','src/shared/'],['ServerScriptService/Server/','src/server/'],['StarterPlayer/StarterPlayerScripts/Client/','src/client/']];
 for(const s of place.scripts){const r=roots.find(([p])=>s.path.startsWith(p));if(!r)continue;
  const stem=r[1]+s.path.slice(r[0].length),choices=[stem+'.luau',stem+'.client.luau',stem+'.server.luau',stem+'/init.luau',stem+'/init.client.luau',stem+'/init.server.luau'];
  const dest=choices.find(p=>Object.hasOwn(base,p))||choices[0];if(Object.hasOwn(source,dest))throw Error('duplicate script path');source[dest]=s.source;
 }
 const read=p=>fs.readFileSync(path.join(root,p),'utf8'),layout=read('src/shared/Logic/HudLayout.luau'),shop=read('src/client/UI/Shop.luau');
 for(const fragment of ['local pad, chipW, chipH = 10, 84, 34','w * 0.3, 120, 170','w - 2 * pad - chipW - GAP, HudLayout.MIN_TOUCH, 170','local top = 56','local pw = math.max(0, math.min(640, width - 2 * margin))','HudLayout.PASS_ROW_WIDE = 480'])if(!layout.includes(fragment))throw Error('unsupported layout source: '+fragment);
 if(!shop.includes('HudLayout.shopPassRow(plan.scroll.w - (listPad.PaddingLeft.Offset + listPad.PaddingRight.Offset))'))throw Error('Shop wiring changed');
 const num=k=>{const m=layout.match(new RegExp('(?:local )?'+k+' = (\\d+(?:\\.\\d+)?)'));if(!m)throw Error(k);return +m[1];};
 const gap=num('GAP'),target=num('HudLayout\\.MENU_TARGET'),sizes=[[320,568],[360,640],[640,360],[812,375],[568,320],[844,390],[1280,720]],rows=[];
 for(const [w,h] of sizes){const rw=Math.min(640,w-20)-28-18,wide=rw>=480,bw=Math.floor(Math.max(wide?120:44,Math.min(170,wide?rw*.3:rw-20-84-gap))),bx=wide?rw-10-bw:Math.max(10,rw-10-bw),cx=wide?bx-gap-84:10;
  const minPressed=target*.96*Math.max(.94,44/(target*.96));
  if(bw<44||target<44||bx+bw>rw||cx+84>bx||minPressed<44-1e-8)throw Error('row/press failure');
  rows.push({size:`${w}x${h}`,rowWidth:rw,stacked:!wide,button:[bw,target],minimumPressedShortSide:minPressed});
 }
 const looks=[];
 for(const [p,s] of Object.entries(source).filter(([p,s])=>p.includes('/Data/Heroes/')&&/\bgear\s*=/.test(s))){
  const gear=s.slice(s.indexOf('gear = {'),s.indexOf('\n\tm1 =')),entries=gear.split(/\battach\s*=/).slice(1);
  const eligible=entries.filter(e=>{const m=e.match(/size\s*=\s*\{([^}]+)\}/);if(!m)throw Error('unparsed gear '+p);return /neon\s*=\s*true/.test(e)&&Math.min(...m[1].split(',').map(Number))<=.35;}).length;
  const neon=Math.min(eligible,Math.max(1,Math.floor(.1*(15+entries.length))));
  looks.push({hero:path.basename(p,'.luau'),gear:entries.length,eligible,neon,r15Ratio:neon/(15+entries.length),r6Ratio:neon/(6+entries.length)});
 }
 return {scope:'Source-guarded arithmetic and embedded bytes; no Luau execution, rendered measurements or Git ancestry.',placeSha256:place.placeSha256,embeddedScripts:place.scripts.length,mappedScripts:Object.keys(source).length,fixSourceSha256:A.digest(root),scriptChangesVsFix:Object.keys(source).filter(p=>!base[p]||base[p].replaceAll('\r\n','\n')!==source[p].replaceAll('\r\n','\n')),newAssetLeads:G.assets(source).filter(id=>!G.assets(base).includes(id)),lightingXml:place.lightingXml,sourceHashes:Object.fromEntries(Object.entries(source).map(([p,s])=>[p,sha(s)])),shopRows:rows,heroNeon:looks};
}
module.exports={review};
if(require.main===module){try{console.log(JSON.stringify(review(...process.argv.slice(2)),null,2));}catch(e){console.error(e.message);process.exitCode=1;}}
