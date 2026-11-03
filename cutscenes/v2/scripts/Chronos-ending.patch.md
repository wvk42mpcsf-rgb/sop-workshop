# Chronos: the only change (v639)

`StarterPlayerScripts.SOPBlessingCutscenes.Chronos`, in `finishUi()`: before the old "Tap to continue" hint is built, the module now opens the shared reveal screen and returns. If the reveal cannot run, the old hint still appears.

```lua
-- replaced:
	local function finishUi()
		if ended then return end
		ended = true
		local hint = Instance.new("TextLabel")
-- with:
	local function finishUi()
		if ended then return end
		ended = true
		-- v2 (Nov 3, cutscenes v2): the Anime-Adventures-style reveal (real rig idle + name + rarity) instead of the old "Tap to continue"
		local okN, Neo = pcall(function() return require(script.Parent:WaitForChild("Neo", 2)) end)
		if okN and type(Neo) == "table" and Neo.reveal then
			local okR = pcall(Neo.reveal, C, "Chronos", (st.info and st.info.rarity) or "CELESTIAL", { 0.45, 0.72, 1 }, function() C.close() end)
			if okR then return end
		end
		local hint = Instance.new("TextLabel")
```
