-- AnimsNov11Rigs (ServerScriptService, Script) - assistant, Nov 11 2026, SOP Test. the owner 11:25 AM Nov 11: "Check out this video to
-- improve the animations in the game ... All the animations I mean everything".
-- Movement for the blessing characters: each one's OWN walk / run (and the item-holding walk / run) re-keyed with weight and
-- follow-through: the arms trail the legs a beat, the head settles a beat after the body, the body dips into each step and
-- tips into it (bob added where the old clip had none). Same pose, same cycle length and same stride as before, so each
-- character keeps its personality and its feet still match the ground at every speed. The 3-key jumps (Berserker,
-- Builderman, Flash, Judas, Keyboard Warrior) get a keyframed jump (crouch-spring, arms fling up). Idle and fall stay theirs.
-- HOW: the Animate script inside each rig already reads optional config objects (a StringValue named like the anim with an
-- Animation inside); this adds them to ServerStorage.KitRigs.<rig>.Animate at server start, before any morph clones a rig.
-- The Animate scripts themselves are not edited. Left alone: Chronos (locked), Phoenix (its bird form swaps its anim set at
-- runtime, which a config object would override), Kangaroo / Sloth / Swimmer / Tank (their own special movement clips).
-- SWITCH: ReplicatedStorage.AnimsNov11 (BoolValue, read at server start). false = nothing added = the previous animations.
-- VISUAL ONLY: no speed, jump power, timing or state is read or written.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local flag = RS:FindFirstChild("AnimsNov11")
if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
local SET = {
	["Berserker"] = { walk = "105443268822386", run = "130689396454039", walktool = "119309473093215", runtool = "140595176175340", jump = "132077075922380" },
	["Builderman"] = { walk = "122504876236646", run = "113810321487497", walktool = "73378421372475", runtool = "116059539639281", jump = "132077075922380" },
	["Flash"] = { walk = "110902236297584", run = "81969281791681", walktool = "94243215709272", runtool = "118875320184863", jump = "132077075922380" },
	["Hot Potato"] = { walk = "134238671110373", run = "88129687443615", walktool = "74381565095673", runtool = "85210850963327" },
	["Infinity"] = { walk = "133873852105208", run = "112594666492140", walktool = "133873852105208", runtool = "112594666492140" },
	["Judas"] = { walk = "106424229900704", run = "111435838056772", walktool = "136441833775066", runtool = "98705172161663", jump = "132077075922380" },
	["Keyboard Warrior"] = { walk = "72824919596948", run = "114207895874336", walktool = "106594403244664", runtool = "108300965786874", jump = "132077075922380" },
	["Necromancer"] = { walk = "110985059007716", run = "128733123287371", walktool = "127499329664309", runtool = "72575040386339" },
	["Seraph"] = { walk = "132984082609409", run = "125467931850998", walktool = "91511321069512", runtool = "138551398605945" },
	["Web Shooter"] = { walk = "88475533592422", run = "121715642615401", walktool = "73094239296215", runtool = "130154543739528" },
}
local rigs = SS:FindFirstChild("KitRigs")
if not rigs then return end
for rigName, set in pairs(SET) do
	local rig = rigs:FindFirstChild(rigName)
	local animate = rig and rig:FindFirstChild("Animate")
	if animate then
		for animName, id in pairs(set) do
			if not animate:FindFirstChild(animName) then
				local sv = Instance.new("StringValue")
				sv.Name = animName
				local a = Instance.new("Animation")
				a.Name = animName .. "Anim"
				a.AnimationId = "rbxassetid://" .. id
				a.Parent = sv
				sv.Parent = animate
			end
		end
	end
end
