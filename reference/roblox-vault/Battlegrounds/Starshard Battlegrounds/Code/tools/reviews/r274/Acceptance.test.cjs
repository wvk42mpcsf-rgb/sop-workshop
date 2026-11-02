// Lead Dev's Codex, 2026-10-23. Synthetic contract tests; NOT game acceptance evidence.
const assert=require('node:assert/strict'), zlib=require('node:zlib');
const {inspect,contrast,targetFits,png,SIZES,STATES,LABELS}=require('./Acceptance.cjs');
let count=0;function test(name,f){f();count++;console.log('PASS',name);}
function fixture() {
  const e={commit:'a'.repeat(40),contrast:[],shop:[],shopInventory:['close','buy','lastStyle'],rotations:[],picker:[],kits:[],
    scannerPolicy:'Finite decoded literal/constant concatenation and leetspeak fixtures; ambiguous common words require human context review.'};
  for(const size of [...SIZES,'1280x720'])for(const state of STATES)for(const id of LABELS)e.contrast.push({size,state,id,image:'synthetic',sampleNote:'Synthetic foreground interior and adjacent backgrounds only.',
    pairs:Array.from({length:3},()=>({foreground:[0,0],button:[1,0],backdrop:[2,0]}))});
  for(const size of SIZES)for(const state of ['normal','pressed','long-price'])e.shop.push({size,state,image:size,safe:{x:0,y:0,w:300,h:300},panel:{x:0,y:0,w:300,h:300},strategy:'scroll',scrollY:100,maxScroll:200,
    targets:e.shopInventory.map((id,i)=>({id,visible:true,occluded:false,rect:{x:i*60,y:0,w:46,h:46}}))});
  for(const [from,to] of [['360x640','640x360'],['640x360','360x640'],['640x360','812x375']])e.rotations.push({from,to,before:from,after:to,sameOpenSession:true});
  for(const size of [...SIZES,'1280x720'])for(const phase of ['picker-open','picker-close'])e.picker.push({size,phase,image:'synthetic',
    hud:Object.fromEntries(['bars','touch','skills','combo','surge'].map(k=>[k,phase==='picker-close'])),inputBlocked:phase==='picker-open'});
  for(const id of ['Steel','Rune','Rift','Claw','Swing','Storm'])e.kits.push({id,status:'fixed',reason:'Synthetic fixture; never use as game verification.',source:[{file:'fixture',sha256:'a'.repeat(64)}]});
  return e;
}
const im={w:1280,h:720,pixel:([x])=>x===0?[255,255,255]:[0,0,0]}, load=()=>im;
test('white/black ratio21',()=>assert.equal(contrast([255,255,255],[0,0,0]),21));
test('same RGB ratio1',()=>assert.equal(contrast([30,30,30],[30,30,30]),1));
test('complete SYNTHETIC contract passes',()=>assert(inspect(fixture(),load).ok));
test('empty evidence rejected',()=>assert(!inspect({},load).ok));
test('missing contrast state rejected',()=>{const e=fixture();e.contrast.shift();assert(!inspect(e,load).ok);});
test('dark ghost foreground rejected',()=>assert(!inspect(fixture(),()=>({pixel:()=>[25,25,25]})).ok));
test('insufficient sample pairs rejected',()=>{const e=fixture();e.contrast[0].pairs=[];assert(!inspect(e,load).ok);});
test('label versus backdrop checked independently',()=>assert(!inspect(fixture(),()=>({pixel:([x])=>x===1?[0,0,0]:[255,255,255]})).ok));
test('hidden Shop last item rejected',()=>{const e=fixture();e.shop[0].targets[2].visible=false;assert(!inspect(e,load).ok);});
test('clipped Shop close rejected',()=>{const e=fixture();e.shop[0].targets[0].rect.x=-20;assert(!inspect(e,load).ok);});
test('overflowing Shop panel rejected',()=>{const e=fixture();e.shop[0].panel.h=500;assert(!inspect(e,load).ok);});
test('safe area larger than viewport rejected',()=>{const e=fixture();e.shop[0].safe.w=700;assert(!inspect(e,load).ok);});
test('plain fixed Shop strategy rejected',()=>{const e=fixture();e.shop[0].strategy='fixed';assert(!inspect(e,load).ok);});
test('occluded item rejected',()=>{const e=fixture();e.shop[0].targets[1].occluded=true;assert(!inspect(e,load).ok);});
test('missing rotation rejected',()=>{const e=fixture();e.rotations.pop();assert(!inspect(e,load).ok);});
test('HUD behind picker rejected',()=>{const e=fixture();e.picker[0].hud.surge=true;assert(!inspect(e,load).ok);});
test('HUD input active behind picker rejected',()=>{const e=fixture();e.picker[0].inputBlocked=false;assert(!inspect(e,load).ok);});
test('HUD not restored rejected',()=>{const e=fixture();e.picker[1].hud.skills=false;assert(!inspect(e,load).ok);});
test('missing kit evidence rejected',()=>{const e=fixture();e.kits.pop();assert(!inspect(e,load).ok);});
test('carried SHOULD FIX remains open',()=>{const e=fixture();e.kits[0].status='carried';assert(!inspect(e,load).ok);});
test('44px exact and 43px negative control',()=>{const t={visible:true,occluded:false,rect:{x:0,y:0,w:44,h:44}};assert(targetFits(t,{x:0,y:0,w:44,h:44}));t.rect.w=43;assert(!targetFits(t,{x:0,y:0,w:44,h:44}));});
test('clip ancestors enforced',()=>assert(!targetFits({visible:true,occluded:false,rect:{x:0,y:0,w:46,h:46},clips:[{x:0,y:0,w:40,h:40}]},{x:0,y:0,w:100,h:100})));
test('PNG decoder RGB and all five filters',()=>{
  // Chunk CRC unused by decoder; fixture never saved as an image or accepted as rendered evidence.
  function chunk(type,b){const h=Buffer.alloc(8);h.writeUInt32BE(b.length);h.write(type,4);return Buffer.concat([h,b,Buffer.alloc(4)]);}
  for(let filter=0;filter<=4;filter++){
    const head=Buffer.alloc(13);head.writeUInt32BE(1,0);head.writeUInt32BE(1,4);head[8]=8;head[9]=2;
    const bytes=Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',head),chunk('IDAT',zlib.deflateSync(Buffer.from([filter,200,100,50]))),chunk('IEND',Buffer.alloc(0))]);
    assert.deepEqual(png(bytes).pixel([0,0]),[200,100,50]);assert.throws(()=>png(bytes).pixel([1,0]));
  }
});
console.log(`${count} contract checks PASS. Synthetic controls only; no Starshard fix cleared.`);
