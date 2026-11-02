--!strict
-- Talonix: aerial pressure fighter. Drone tags and wall-running require lead-side server services.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")
local hero: Types.Hero = {
 id="Talonix", name=HeroNames.Talonix, role="Striker", tagline="Tag the skyline. Own the chase.", difficulty=2, walkSpeed=19, weight="Light", tier=2, motif="Prism",
 palette={primary={39,48,65},secondary={22,31,47},trim={153,179,205},glow={81,224,235},skin={190,150,124},aura={114,238,232}}, gear={},
 m1=Common.m1({prefix="Talonix",names={"Talon Claw","Talon Claw","Drone Sweep","Divebreaker"},damage={3,3,3,4},speed=0.94}),
 skills={
  {id="Talonix.Wallrun",name="Wallrun",kind="Self",hint="Skim along a nearby wall, then vault forward.",duration=0.45,cooldown=10,rush=17,effect="Wallrun",glyph="W"},
  {id="Talonix.TagDrone",name="Tag Drone",kind="Projectile",hint="Tag a fighter; the next chain dash tracks that mark.",duration=0.35,cooldown=8,projectiles={{at=0.16,speed=105,range=42,radius=1,damage=3,stun=0.25,onHit={kind="Mark",duration=4,value=0.1}}},glyph="T"},
  {id="Talonix.ChainDash",name="Chain Dash",kind="Rush",hint="Dash through tagged foes in a quick aerial chain.",duration=0.6,cooldown=12,rush=22,box={x=6,y=7,z=8,forward=4},hits={{at=0.22,damage=7,stun=0.45,knockback=18}},effect="ChainDash",glyph=">"},
  {id="Talonix.DroneDive",name="Drone Dive",kind="Melee",hint="Dive from above with a wide finishing strike.",duration=0.75,cooldown=15,box={x=10,y=7,z=10,forward=3},hits={{at=0.48,damage=15,stun=0.65,knockback=38,lift=20,ragdoll=0.8,ender=true}},glyph="V"},
 },
 surge={name="Predator Circuit",m1Multiplier=1.2,skills={
  {id="Talonix.DroneSwarmCage",name="Drone Swarm Cage",kind="Melee",hint="A swarm closes a marked arena pocket, then strikes together.",duration=0.7,cooldown=11,box={x=18,y=11,z=18,forward=1},hits={{at=0.42,damage=12,stun=0.55,onHit={kind="Slow",duration=1.4,value=0.55}}},effect="DroneSwarmCage",glyph="▦"},
  {id="Talonix.SurgeTag",name="Hunter Drones",kind="Projectile",hint="Launch a three-drone tag volley.",duration=0.45,cooldown=11,projectiles={{at=0.2,speed=110,range=48,radius=1.2,damage=4,stun=0.3,count=3,spread=12,onHit={kind="Mark",duration=4,value=0.1}}},glyph="T"},
  {id="Talonix.SurgeChain",name="Raptor Circuit",kind="Rush",hint="Chain between marked targets; server validates each hop.",duration=0.7,cooldown=13,rush=28,box={x=7,y=8,z=9,forward=4},hits={{at=0.2,damage=8,stun=0.5,knockback=20}},effect="ChainDash",glyph="↗"},
  {id="Talonix.SurgeFinisher",name="Nightfall Pounce",kind="Melee",hint="A cinematic dive ends the chase with a ground burst.",duration=0.9,cooldown=16,box={x=12,y=8,z=12,forward=3},hits={{at=0.58,damage=24,stun=0.8,knockback=46,lift=16,ragdoll=1,ender=true}},glyph="!"},
 }}, counters={strong="Ranged fighters caught by a tag-and-chase.",weak="Wide area attacks that deny wall routes."}
}
return table.freeze(hero)
