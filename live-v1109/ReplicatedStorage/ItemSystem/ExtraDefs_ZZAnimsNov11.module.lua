-- ExtraDefs_ZZAnimsNov11 (assistant, Nov 11 2026, SOP Test): the owner 11:25 AM Nov 11, "Check out this video to improve the animations in the
-- game ... All the animations I mean everything". The item animations are now hand-keyed in Blender (anticipation, overshoot,
-- follow-through, eased arcs) and uploaded as Roblox Animations. This module only swaps animation ids / names:
--   * the shared item hold + equip (every item) get the new keyframed versions (the hold still keys ONLY the right shoulder,
--     same base pose, so every item's grip sits exactly where it did);
--   * the shared use clips every other item plays (throw, place, self-use, point-and-fire, bat swing, feather flick) are
--     redone, each reaching its release / hit frame when the item's action actually happens;
--   * the five Nov 11 remodeled items get their own use animation (soap side-arm throw, board hop-on, duck set-down,
--     bridge bowl-out, two-handed log shove). The ridden board's stance loop is played by StarterPlayerScripts.AnimsNov11Client.
-- Sorted last of the ExtraDefs_ modules (ItemDefs requires them by name order), so it sees every item.
-- VISUAL ONLY: the action still fires at the same instant (each new clip reaches its release frame by ~0.07 s); no stat,
-- cooldown, hitbox or timing is read or written. Bots are R15 and read Defs.Anims.R15: they get R15 copies of the same clips.
-- SWITCH: ReplicatedStorage.AnimsNov11 (BoolValue). false (or missing) = this module changes nothing (the previous anims).
return function(Defs)
	local RS = game:GetService("ReplicatedStorage")
	local flag = RS:FindFirstChild("AnimsNov11")
	if not flag and game:GetService("RunService"):IsClient() then
		pcall(function() flag = RS:WaitForChild("AnimsNov11", 3) end)
	end
	if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
	local A = "rbxassetid://"
	local NEW = {
		HoldShared = A .. "80563186066122",
		HoldSharedEquip = A .. "90376935517192",
		N11BoardHop = A .. "97475921576977",
		N11BoardRide = A .. "83648326123763",
		N11BridgeRoll = A .. "95666199011213",
		N11DuckPlace = A .. "101949966469409",
		N11HammerSlam = A .. "70829818410008",
		N11LogShove = A .. "90959656752124",
		N11OrbSlam = A .. "96445609116628",
		N11SoapThrow = A .. "104385907717272",
		N11TossMitts = A .. "100992739421904",
		N11Uppercut = A .. "118185866181589",
		N11HitFront = A .. "87957147753638", -- hit reactions (played by AnimsNov11Client)
		N11HitBack = A .. "118123483482186",
		N11KeyCatch = A .. "112015316866163", -- Keyboard Warrior lands on her key caps (AnimsNov11Client)
		RvDrink = A .. "100221713054253",
		RvGunFire = A .. "107312028947329",
		RvPlace = A .. "78318981959446",
		RvSwordSlash1 = A .. "99071429110768",
		RvSwordSlash2 = A .. "114907188335459",
		RvThrowRelease = A .. "121006268121739",
	}
	local NEW15 = { -- R15 copies (retargeted from the same keys; elbows/knees left to the base anim) for the R15 bots
		HoldShared = A .. "87250400695556",
		HoldSharedEquip = A .. "129658125712662",
		N11BoardHop = A .. "94517744186599",
		N11BoardRide = A .. "118129831116797",
		N11BridgeRoll = A .. "102194391813552",
		N11DuckPlace = A .. "70562274710508",
		N11HammerSlam = A .. "88562752618867",
		N11LogShove = A .. "81316058021755",
		N11OrbSlam = A .. "89514852205738",
		N11SoapThrow = A .. "90043377798780",
		N11TossMitts = A .. "107799960418670",
		N11Uppercut = A .. "77299809049841",
		N11HitFront = A .. "86271912440466",
		N11HitBack = A .. "128202757162326",
		N11KeyCatch = A .. "127539433209333",
		RvDrink = A .. "130869266013501",
		RvGunFire = A .. "133833405512564",
		RvPlace = A .. "107426403658611",
		RvSwordSlash1 = A .. "76548215172591",
		RvSwordSlash2 = A .. "96085082388796",
		RvThrowRelease = A .. "140485159852856",
	}
	Defs.AnimsNov11 = { new = NEW, new15 = NEW15, old = {}, old15 = {} }
	Defs.Anims.R15 = Defs.Anims.R15 or {}
	for name, idv in pairs(NEW15) do
		Defs.AnimsNov11.old15[name] = Defs.Anims.R15[name]
		Defs.Anims.R15[name] = idv
	end
	Defs.Anims.R6 = Defs.Anims.R6 or {}
	for name, idv in pairs(NEW) do
		Defs.AnimsNov11.old[name] = Defs.Anims.R6[name]
		Defs.Anims.R6[name] = idv
	end
	-- the five remodeled items: their own use clip (by tool name, so the item ids can stay whatever they are)
	local USE = { ["Soap Bar"] = "N11SoapThrow", ["Hover Board"] = "N11BoardHop", ["Decoy Duck"] = "N11DuckPlace",
		["Bridge Roll"] = "N11BridgeRoll", ["Rolling Log"] = "N11LogShove",
		-- the four "slam" items each hit at their own moment, so each gets a clip with its impact on that frame
		["Squeaky Hammer"] = "N11HammerSlam", -- hit at 0.28 s (its windup)
		["Toss Mitts"] = "N11TossMitts", -- grab at 0.20 s
		["Uppercut Mitt"] = "N11Uppercut", -- hit at 0.15 s
		["Shockwave Orb"] = "N11OrbSlam" } -- blasts at once
	for _, d in pairs(Defs.Items or {}) do
		local nm = d.tool and USE[d.tool]
		if nm and type(d.anims) == "table" then
			local a = table.clone(d.anims)
			-- bots are R15 and read Defs.Anims.R15[name]: until an R15 copy of the new clip exists there, the bot keeps the
			-- old swing clip under the new name (so it still swings exactly as before)
			local was = type(a.swing) == "table" and a.swing[1] or a.swing
			Defs.Anims.R15 = Defs.Anims.R15 or {}
			if not Defs.Anims.R15[nm] and type(was) == "string" and Defs.Anims.R15[was] then Defs.Anims.R15[nm] = Defs.Anims.R15[was] end
			a.swing = { nm }
			d.anims = a
		end
	end
end
