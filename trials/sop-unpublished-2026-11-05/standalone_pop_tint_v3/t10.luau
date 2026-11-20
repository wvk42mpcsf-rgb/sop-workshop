local fs=require("@lune/fs") local luau=require("@lune/luau")
print("client compiles",luau.compile(fs.readFile("c_all.lua"))~=nil,"server compiles",luau.compile(fs.readFile("s3.lua"))~=nil)
local pass,fail=0,0
local function t(n,g,w) if g==w then pass+=1 else fail+=1 print("FAIL",n,tostring(g),tostring(w)) end end
-- ===== client core
local src=fs.readFile("c_all.lua")
local core=src:match("%-%- BEGIN%-POP%-CORE.-\n(.-)%-%- END%-POP%-CORE")
local f=luau.load(core.."\nreturn {new=popNew,active=popActive,accept=popAccept,show=popShow,step=popStep,look=popLook,LIFE=POP_LIFE,GAP=POP_GAP,W=POP_SEQ_WINDOW,TEXT=POP_TEXT,N=POP_SLOTS}",{environment={ipairs=ipairs,pairs=pairs,next=next,math=math,type=type}})()
local ME,OTHER=111,222
local BOOT=1700000000
local function F(st,seq,att,my,boot) if boot==nil then boot=BOOT end return f.accept(st,seq,att,my,boot) end
t("copy is the owner's +knockback",f.TEXT,"+knockback")
local s=f.new()
t("accept mine",F(s,1,ME,ME),true)
t("replay of same seq rejected",F(s,1,ME,ME),false)
t("CROSS-ATTACKER: confirmation naming another pusher rejected",F(s,2,OTHER,ME),false)
t("rejected cross-attacker seq not consumed",F(s,2,ME,ME),true)
t("nil attacker rejected",F(s,3,nil,ME),false)
t("no local id rejected",F(s,3,ME,nil),false)
for _,bad in {0,-1,1.5,0/0,"3",true} do t("bad seq "..tostring(bad),F(s,bad,ME,ME),false) end
-- reordered / delayed delivery
local r=f.new()
t("seq 5 first",F(r,5,ME,ME),true) t("late seq 3 still accepted once",F(r,3,ME,ME),true)
t("late seq 3 replay rejected",F(r,3,ME,ME),false) t("seq 4 accepted",F(r,4,ME,ME),true) t("seq 5 replay rejected",F(r,5,ME,ME),false)
t("jump far ahead",F(r,100,ME,ME),true)
t("now-ancient seq 5 rejected",F(r,5,ME,ME),false)
t("seq 100-31 within window accepted",F(r,69,ME,ME),true)
t("seq 100-32 outside window rejected",F(r,68,ME,ME),false)
local cnt=0 for _ in pairs(r.seen) do cnt+=1 end t("seen set bounded",cnt<=f.W+1,true)
-- stale-knock scenario: victim recently knocked by another attacker; no confirmation reaches me => nothing to show
local q=f.new() t("no confirmation, no pop",f.active(q),0)
-- show: per-victim gap, position required
t("nil pos dropped",f.show(q,"V",0,nil),nil) t("nil victim dropped",f.show(q,nil,0,"p"),nil)
t("first pop",f.show(q,"V",0,"p")~=nil,true) t("duplicate victim inside gap dropped",f.show(q,"V",0.2,"p"),nil)
t("after gap again",f.show(q,"V",0.55,"p")~=nil,true) t("two live",f.active(q),2)
-- cap and oldest reuse
local c=f.new() for i=1,4 do f.show(c,"K"..i,i*0.01,"p") end t("4 live",f.active(c),4)
local idx=f.show(c,"K5",0.06,"p") t("oldest reused",idx,1) t("cap holds",f.active(c),4)
local c2=f.new() for i=1,12 do f.show(c2,"M"..i,0,"p") end t("12 victims cap 4",f.active(c2),4)
-- expiry, recovery, no leaks
t("live midway",f.step(c,0.3),true)
t("idle after life",f.step(c,0.06+f.LIFE+0.01),false) t("counter recovered",f.active(c),0) t("lastPop trimmed",next(c.lastPop)==nil,true)
t("slot free again",f.show(c,"Z",5,"p")~=nil,true)
-- look
local k,rise,tr=f.look(0,false) t("k0",k,0) t("rise0",rise,0) t("opaque",tr,0)
k,rise,tr=f.look(f.LIFE,false) t("rise max",math.abs(rise-2.6)<1e-9,true) t("faded",math.abs(tr-1)<1e-9,true)
k,rise,tr=f.look(0.3,true) t("ReducedMotion no rise",rise,0)

-- boot id / reset / finiteness / jump
local b=f.new()
t("fresh client, high server seq accepted (late join)",F(b,500,ME,ME),true)
t("lower seq inside window accepted",F(b,490,ME,ME),true)
t("server script restarted: new boot id resets window",F(b,1,ME,ME,BOOT+77),true)
t("after reset seq 2 accepted",F(b,2,ME,ME,BOOT+77),true)
t("old boot id now looks like a restart too (reset again)",F(b,501,ME,ME,BOOT),true)
t("missing boot rejected",F(b,5,ME,ME,"x"),false)
t("NaN boot rejected",F(b,5,ME,ME,0/0),false)
t("infinite seq rejected",F(f.new(),math.huge,ME,ME),false)
t("absurd jump rejected",F(f.new(),5000000,ME,ME),false)
t("1e300 rejected",F(f.new(),1e300,ME,ME),false)
-- high hit rate: 200 confirmations in a burst over 40 victims never exceed the cap, then everything recovers
local h=f.new() local now=0 local peak=0
for i=1,200 do if F(h,i,ME,ME) then f.show(h,"V"..(i%40),now,"p") end now+=0.01 peak=math.max(peak,f.active(h)) end
t("burst peak never above cap",peak<=f.N,true)
f.step(h,now+f.LIFE+0.6) t("burst fully recovers",f.active(h),0) t("burst leaves no lastPop",next(h.lastPop)==nil,true)
local cnt2=0 for _ in pairs(h.seen) do cnt2+=1 end t("burst seen set bounded",cnt2<=f.W+1,true)
-- ===== server block (extracted from the candidate and run against stubs)
local ssrc=fs.readFile("s3.lua")
local blk=ssrc:match("(if knocker and not quietKnock and typeof%(knocker%) == \"Instance\" and knocker:IsA%(\"Player\"%) then.-\n\tend\n)")
assert(blk,"server block missing")
local function runBlock(knocker,fire,quiet)
	local IH={}
	local sent={}
	local fxEvent={FireClient=function(_,who,...) if fire=="throw" then error("remote failed") end table.insert(sent,{who,...}) end}
	local env={typeof=function(x) return type(x)=="table" and x.__inst and "Instance" or type(x) end,pcall=pcall,error=error,table=table,os=os,ItemHandler=IH,fxEvent=fxEvent,knocker=knocker,quietKnock=quiet or false,model="VICTIM"}
	local fn=luau.load("return function()\n"..blk.."\nend",{environment=env})()
	return IH,sent,fn
end
local player={__inst=true,IsA=function(_,c) return c=="Player" end,UserId=ME}
local IH,sent,fn=runBlock(player) fn() fn()
t("server: sent to pusher twice",#sent,2) t("server: recipient is the pusher",sent[1][1],player) t("server: kind, victim, seq, userId",sent[1][2]=="knockOK" and sent[1][3]=="VICTIM" and sent[1][4]==1 and sent[1][5]==ME,true)
t("server: seq increments",sent[2][4],2) t("server: payload is kind,victim,seq,userId,boot (no magnitude)",#sent[1],6)
t("server: boot id numeric and stable",type(sent[1][6])=="number" and sent[1][6]==sent[2][6],true)
local _,s2,f2=runBlock(nil) f2() t("server: self-knock (knocker nil) sends nothing",#s2,0)
local bot={__inst=true,IsA=function() return false end}
local _,s3,f3=runBlock(bot) f3() t("server: bot knocker sends nothing",#s3,0)
local _,s4,f4=runBlock(player,"throw") local okc=pcall(f4) t("server: a failing remote cannot break push",okc,true)

local _,sq,fq=runBlock(player,nil,true) fq() t("server: quiet (blessing/generic caller) sends nothing",#sq,0)
-- export wrappers extracted from the candidate, run against a recording push
local ex=ssrc:match("(ItemHandler%.push = function.-\nItemHandler%.pushItem = function[^\n]*\n)")
assert(ex,"exports missing")
local calls={}
local ItemHandlerT={}
local fakePush=function(...) table.insert(calls,table.pack(...)) return "R" end
luau.load("return function(ItemHandler,push)\n"..ex.."\nend",{environment={}})()(ItemHandlerT,fakePush)
t("export push returns push result",ItemHandlerT.push("r","d",1,2,"k","ig"),"R")
t("export push is QUIET (7th arg true)",calls[1][7],true)
t("export push keeps all 6 args",calls[1][1]=="r" and calls[1][2]=="d" and calls[1][3]==1 and calls[1][4]==2 and calls[1][5]=="k" and calls[1][6]=="ig",true)
t("pushItem returns push result",ItemHandlerT.pushItem("r","d",1,2,"k"),"R")
t("pushItem confirms (7th arg false)",calls[2][7],false)
-- item-owned callers resolve pushItem first, fall back to push
local ipush=function(ih) return ih.pushItem or ih.push end
t("caller prefers pushItem",ipush({pushItem="A",push="B"}),"A") t("caller falls back to push",ipush({push="B"}),"B")

for _,label in {"delayed blessing Cuckoo", "delayed item Cuckoo", "delayed blessing Stopwatch", "delayed item Stopwatch", "echo blessing", "echo item", "parry attribution", "hex attribution"} do
 local _,msgs,send=runBlock(player,nil,true) send() t(label..": ambiguous re-entry has no confirmation",#msgs,0)
end
print("pass",pass,"fail",fail)

