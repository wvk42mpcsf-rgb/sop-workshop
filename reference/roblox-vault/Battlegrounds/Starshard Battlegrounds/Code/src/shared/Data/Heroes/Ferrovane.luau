--!strict
-- Ferrovane: heavy iron-blue controller with server-owned magnetic pull and push effects.
local Common=require("./Common"); local HeroNames=require("../HeroNames"); local Types=require("../Types")
local hero: Types.Hero={id="Ferrovane",name=HeroNames.Ferrovane,role="Controller",tagline="Every piece finds its place.",difficulty=3,walkSpeed=15,weight="Heavy",tier=2,motif="Stone",palette={primary={74,91,112},secondary={47,61,78},trim={148,169,190},glow={82,183,232},skin={194,157,130},aura={176,218,241}},gear={},
 m1=Common.m1({prefix="Ferrovane",names={"Plate Jab","Plate Jab","Magnet Sweep","Iron Pulse"},damage={3,3,3,4},box={x=5.5,y=6,z=7,forward=4.2},speed=1.05}),
 skills={
  {id="Ferrovane.Pull",name="Pull",kind="Melee",hint="Yank a nearby fighter into range.",duration=0.5,cooldown=9,box={x=8,y=7,z=13,forward=6},hits={{at=0.3,damage=6,stun=0.55,pull=32}},glyph="<"},
  {id="Ferrovane.Push",name="Push",kind="Melee",hint="Repel nearby fighters with a magnetic pulse.",duration=0.5,cooldown=10,box={x=10,y=7,z=10,forward=2},hits={{at=0.28,damage=8,stun=0.5,knockback=38}},glyph=">"},
  {id="Ferrovane.PlateShield",name="Plate Shield",kind="Self",hint="Magnetic plates absorb incoming damage.",duration=0.3,cooldown=12,selfStatus={kind="Shield",duration=2,value=20},glyph="#"},
  {id="Ferrovane.ScrapStorm",name="Scrap Storm",kind="Projectile",hint="Hurl three server-shaped metal shards.",duration=0.6,cooldown=14,projectiles={{at=0.25,speed=90,range=42,radius=1.4,damage=5,stun=0.4,count=3,spread=22}},glyph="✦"},
 },surge={name="Polarity",m1Multiplier=1.2,skills={
  {id="Ferrovane.IronRain",name="Iron Rain",kind="Projectile",hint="Drop a short volley of metal shards.",duration=0.6,cooldown=10,projectiles={{at=0.25,speed=85,range=40,radius=1.5,damage=5,stun=0.4,count=5,spread=32}},glyph="✦"},
  {id="Ferrovane.MagnetLock",name="Magnet Lock",kind="Melee",hint="Root a target briefly; unblockable.",duration=0.65,cooldown=14,unblockable=true,box={x=8,y=7,z=14,forward=6},hits={{at=0.35,damage=8,stun=1.2,onHit={kind="Slow",duration=1.5,value=0.95}}},glyph="X"},
  {id="Ferrovane.FieldFlip",name="Field Flip",kind="Self",hint="Reflect projectiles for a short window.",duration=0.3,cooldown=14,selfStatus={kind="Reflect",duration=2},glyph="↔"},
  {id="Ferrovane.FerroCrush",name="Ferro Crush",kind="Melee",hint="Collapse the field into a heavy finisher.",duration=0.8,cooldown=16,box={x=12,y=8,z=12,forward=3},hits={{at=0.48,damage=25,stun=0.8,knockback=45,lift=15,ragdoll=1,ender=true}},glyph="!"},
 }},counters={strong="Heavy or armored opponents.",weak="Speedsters who avoid the field."}}
return table.freeze(hero)
