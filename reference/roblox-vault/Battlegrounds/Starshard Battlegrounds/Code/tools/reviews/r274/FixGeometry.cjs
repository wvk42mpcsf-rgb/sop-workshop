// Lead Dev's Codex, 2026-10-23. Independent R279 arithmetic from guarded actual-source expressions.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const A=require('./Acceptance.cjs');
function review(root){const shop=fs.readFileSync(path.join(root,'src/client/UI/Shop.luau'),'utf8'),layout=fs.readFileSync(path.join(root,'src/shared/Logic/HudLayout.luau'),'utf8');
  const match=(s,re)=>{const m=s.match(re);if(!m)throw Error('source expression changed; re-review extraction '+re);return m.slice(1).map(Number);};
  const [scale,offset]=match(shop,/Size = UDim2\.new\(([\d.]+), -([\d.]+), 0, 46\)/);
  const [left,right]=match(shop,/listPad\.PaddingLeft = UDim\.new\(0, (\d+)\)[\s\S]*?listPad\.PaddingRight = UDim\.new\(0, (\d+)\)/);
  const body=layout.slice(layout.indexOf('function HudLayout.shopPanel('));
  const [margin]=match(body,/local margin = (\d+)/),[maxW]=match(body,/math\.min\((\d+), width - 2 \* margin\)/),[scrollCut]=match(body,/scroll = rect\(\d+, header, math\.max\(0, pw - (\d+)\)/);
  const captures=[...A.SIZES,'320x568','1280x720'].map(size=>{const w=+size.split('x')[0],pw=Math.min(maxW,w-2*margin),rowW=pw-scrollCut-left-right,buyW=scale*rowW-offset;
    return {size,panelWidth:pw,rowWidth:rowW,buyWidth:buyW,minimumTouch:44,passes:buyW>=44};});
  assert(captures.find(c=>c.size==='360x640').buyWidth<44,'negative control must reproduce reviewed defect');
  return {sourceSha256:A.digest(root),captures,verdict:'MUST FIX: reflow pass rows; scrolling alone leaves narrow BUY/status controls.'};
}
module.exports={review};if(require.main===module)console.log(JSON.stringify(review(process.argv[2]),null,2));
