-- ExtraDefs_ZZZFXNov12 (assistant, Nov 12 2026 overnight, SOP Test): the owner Nov 11, "Give each item one clear sequence ... the sound,
-- pose, trail and hit feedback need to line up with the real server action". Sorted after ExtraDefs_ZZAnimsNov11, so it sees every
-- item. ONLY swaps which use clip a few kept items play (hand-keyed in Blender on the R6 rig, R15 copies for the R15 bots):
--   Star Shower / Big Gust / Snow Globe / Shuffle: N12Summon (punch the item up at the sky; they all used the "drink" clip)
--   Whale Call: N12HornCall (horn to the lips, blow, point at the target pillar; was "drink")
--   Leaf Blower: N12Blower (a braced 2.6 s two-hand hold for the 2.5 s stream; was a 0.5 s point-and-fire, the arm dropped mid-stream)
--   Boomerang: N12BoomThrow (flat side-arm frisbee whip), Grapple Plunger: N12PlungerShot (aimed shot + recoil),
--   Swap: N12SwapZap (jab + flick)
-- Every clip reaches its release pose by ~0.07 s: the action still fires the instant the clip starts, as before. No stat,
-- cooldown, hitbox or timing is read or written.
-- SWITCH: ReplicatedStorage.ItemFXNov12 (BoolValue). false (or missing) = nothing here changes anything.
return function(Defs)
	local RS = game:GetService("ReplicatedStorage")
	local flag = RS:FindFirstChild("ItemFXNov12")
	if not flag and game:GetService("RunService"):IsClient() then
		pcall(function() flag = RS:WaitForChild("ItemFXNov12", 3) end)
	end
	if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
	local A = "rbxassetid://"
	local NEW = {
		N12Summon = A .. "139038657877621", N12HornCall = A .. "104431210999579", N12Blower = A .. "98025952823539",
		N12BoomThrow = A .. "86595684746444", N12PlungerShot = A .. "135087474153592", N12SwapZap = A .. "102394671366918",
	}
	local NEW15 = {
		N12Summon = A .. "85707533152967", N12HornCall = A .. "116311364197742", N12Blower = A .. "134187235612489",
		N12BoomThrow = A .. "128636687198766", N12PlungerShot = A .. "73424858880470", N12SwapZap = A .. "89848414455150",
	}
	Defs.Anims.R6 = Defs.Anims.R6 or {}
	Defs.Anims.R15 = Defs.Anims.R15 or {}
	for n, v in pairs(NEW) do Defs.Anims.R6[n] = v end
	for n, v in pairs(NEW15) do Defs.Anims.R15[n] = v end
	Defs.ItemFXNov12 = { new = NEW, new15 = NEW15, swapped = {} }
	local USE = { ["Star Shower"] = "N12Summon", ["Big Gust"] = "N12Summon", ["Snow Globe"] = "N12Summon", ["Shuffle"] = "N12Summon",
		["Whale Call"] = "N12HornCall", ["Leaf Blower"] = "N12Blower", ["Boomerang"] = "N12BoomThrow",
		["Grapple Plunger"] = "N12PlungerShot", ["Swap"] = "N12SwapZap" }
	for id, d in pairs(Defs.Items or {}) do
		local nm = d.tool and USE[d.tool]
		if nm and type(d.anims) == "table" then
			local a = table.clone(d.anims)
			Defs.ItemFXNov12.swapped[id] = type(a.swing) == "table" and a.swing[1] or a.swing
			a.swing = { nm }
			d.anims = a
		end
	end
end
