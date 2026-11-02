--!strict
-- Stormanvil: heavy maul bruiser. First-pass data from the design roster; all values are server-owned.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")
local hero: Types.Hero = {
 id="Storm", name=HeroNames.Storm, role="Bruiser", tagline="Make every impact count.", difficulty=2, walkSpeed=16, weight="Heavy", tier=2, motif="Sunburst",
 palette={primary={112,120,132},secondary={65,78,96},trim={182,192,205},glow={70,225,255},skin={199,165,135},aura={190,244,255}}, gear={},
 m1=Common.m1({prefix="Storm",names={"Maul Swing","Maul Swing","Chain Sweep","Thunder Clap"},damage={4,4,4,5},box={x=6,y=6,z=7,forward=4},speed=1.12,finisherArmor=0.2}),
 skills={
  {id="Storm.AnvilToss",name="Anvil Toss",kind="Projectile",hint="Throw the maul, then recall it.",duration=0.55,cooldown=10,projectiles={{at=0.25,speed=90,range=48,radius=2.5,damage=9,stun=0.55,knockback=22,returns=true,maxTargets=1}},glyph="M"},
  {id="Storm.Skybolt",name="Skybolt",kind="Melee",hint="Call a lightning strike at the aimed spot.",duration=0.9,cooldown=12,hits={{at=0.6,damage=11,stun=0.7,knockback=35}},box={x=9,y=8,z=9,forward=8},glyph="*"},
  {id="Storm.ThunderHop",name="Thunder Hop",kind="Self",hint="Leap and stun nearby fighters on landing.",duration=0.7,cooldown=9,effect="ThunderHop",glyph="^"},
  {id="Storm.StaticGrab",name="Static Grab",kind="Grab",hint="Catch and release with a guard-breaking spin.",duration=0.8,cooldown=14,guardBreak=true,unblockable=true,box={x=5,y=6,z=5,forward=3},hits={{at=0.35,damage=12,stun=0.5,knockback=38,ragdoll=0.7}},glyph="G"},
 }, surge={name="Storm Crown",m1Multiplier=1.25,skills={
  {id="Storm.ChainGale",name="Chain Gale",kind="Projectile",hint="Send a branching gust of lightning.",duration=0.55,cooldown=9,projectiles={{at=0.2,speed=110,range=55,radius=2,damage=6,stun=0.45,bounces=1,maxTargets=2}},glyph="*"},
  {id="Storm.RollingThunder",name="Rolling Thunder",kind="Rush",hint="Dash through the line with the maul.",duration=0.5,cooldown=10,rush=18,box={x=6,y=6,z=8,forward=3},hits={{at=0.25,damage=9,stun=0.55,knockback=32}},glyph=">"},
  {id="Storm.Stormwall",name="Stormwall",kind="Self",hint="Brace behind a short-lived shield.",duration=0.3,cooldown=14,selfStatus={kind="Shield",duration=4,value=24},glyph="#"},
  {id="Storm.HeavensAnvil",name="Heaven's Anvil",kind="Melee",hint="Call down a focused maul strike.",duration=1,cooldown=16,box={x=10,y=8,z=10,forward=8},hits={{at=0.65,damage=25,stun=0.8,knockback=45,lift=18,ragdoll=1.2,ender=true}},glyph="!"},
 }}, counters={strong="Groups that stay within maul range.",weak="Fast fighters who punish slow wind-ups."}
}
return table.freeze(hero)
