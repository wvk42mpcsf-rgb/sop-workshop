--!strict
-- Hexcharge: sticky/bouncing chips are represented as bounce shots pending a dedicated detonation service.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")
local chip = {at=0.2,speed=88,range=38,radius=1.4,damage=5,stun=0.35,bounces=1,maxTargets=2,onHit={kind="Mark",duration=2,value=0.08}}
local hero: Types.Hero = {
 id="Hexcharge", name=HeroNames.Hexcharge, role="Blaster", tagline="Plant a spark. Pick the moment.", difficulty=2, walkSpeed=17, weight="Light", tier=2, motif="Ember",
 palette={primary={78,55,92},secondary={42,34,62},trim={188,138,206},glow={255,121,75},skin={196,153,128},aura={255,151,105}},gear={},
 m1=Common.m1({prefix="Hexcharge",names={"Chip Jab","Chip Jab","Fuse Sweep","Flashpoint"},damage={3,3,3,4},speed=0.98}),
 skills={
  {id="Hexcharge.StickyChip",name="Sticky Chip",kind="Projectile",hint="Stick a charge to the first fighter hit; detonation is lead-service work.",duration=0.4,cooldown=8,projectiles={table.clone(chip)},effect="StickyChip",glyph="●"},
  {id="Hexcharge.BounceBurst",name="Bounce Burst",kind="Projectile",hint="A bouncing chip hops to a second nearby foe.",duration=0.45,cooldown=10,projectiles={{at=0.22,speed=82,range=42,radius=1.5,damage=7,stun=0.45,bounces=2,maxTargets=3}},glyph="↗"},
  {id="Hexcharge.FuseFeint",name="Fuse Feint",kind="Self",hint="Fade briefly while leaving a charge marker.",duration=0.3,cooldown=11,selfStatus={kind="Fade",duration=0.6},effect="FuseFeint",glyph="~"},
  {id="Hexcharge.Detonate",name="Detonate",kind="Melee",hint="Trigger a compact burst around marked opponents.",duration=0.55,cooldown=13,box={x=10,y=7,z=10,forward=2},hits={{at=0.32,damage=11,stun=0.6,knockback=30,lift=8}},effect="Detonate",glyph="✹"},
 },surge={name="Chain Reaction",m1Multiplier=1.2,skills={
  {id="Hexcharge.SurgeSticky",name="Cluster Charge",kind="Projectile",hint="Scatter sticky chips across a lane.",duration=0.5,cooldown=9,projectiles={{at=0.2,speed=92,range=40,radius=1.5,damage=5,stun=0.35,count=3,spread=28,bounces=1,maxTargets=2}},effect="StickyChip",glyph="●"},
  {id="Hexcharge.SurgeBounce",name="Pinball Chips",kind="Projectile",hint="Bouncing chips ricochet through a tight group.",duration=0.5,cooldown=11,projectiles={{at=0.2,speed=90,range=48,radius=1.8,damage=7,stun=0.45,bounces=3,maxTargets=4}},glyph="↗"},
  {id="Hexcharge.SurgeTrap",name="Fusefield",kind="Self",hint="Arm a brief counter that bursts at the attacker.",duration=0.3,cooldown=13,selfStatus={kind="Counter",duration=1.2,value=8},glyph="⌁"},
  {id="Hexcharge.SurgeDetonate",name="Grand Detonation",kind="Melee",hint="A bright, bounded blast ends the setup.",duration=0.9,cooldown=16,box={x=13,y=8,z=13,forward=2},hits={{at=0.58,damage=24,stun=0.8,knockback=44,lift=18,ragdoll=1,ender=true}},glyph="!"},
 }},counters={strong="Predictable approaches into a prepared lane.",weak="Mobile foes who leave before chips can chain."}
}
return table.freeze(hero)
