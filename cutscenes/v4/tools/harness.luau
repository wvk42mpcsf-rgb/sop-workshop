
local fs=require("@lune/fs"); local luau=require("@lune/luau"); local process=require("@lune/process"); local serde=require("@lune/serde")
local neoSrc=fs.readFile(process.args[1]); local scSrc=fs.readFile(process.args[2])
local Neo=luau.load(neoSrc)()
local S=luau.load(scSrc)()
local fps=tonumber(process.args[4]) or 4
local N=Neo.api(Neo.newState())
S.build(N)
local out={}
local nf=math.floor(S.T*fps)
for f=0,nf do
  local t=f/fps
  S.frame(N,t)
  local list={}
  for _,e in ipairs(N.els) do
    if (e.a or 0)>0.004 then
      table.insert(list,{k=e.k,img=e.img,x=e.x,y=e.y,s=e.s,ar=e.ar,w=e.w,h=e.h,rot=e.rot,col=e.col,a=e.a,z=e.z,i=e.i,screen=e.screen,text=e.text,font=e.font,ts=e.ts,scol=e.scol,sa=e.sa,full=e.full,th=e.th,round=e.round,grad=e.grad})
    end
  end
  table.insert(out,serde.encode("json",{t=t,cam=N.cam,els=list}))
end
fs.writeFile(process.args[3],table.concat(out,"\n"))
print("frames",nf+1,"els",#N.els,"T",S.T)
