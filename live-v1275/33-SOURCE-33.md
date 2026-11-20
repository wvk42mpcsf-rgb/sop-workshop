# v1275 source pack 33

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0370-part-1

Path: `StarterPlayer/StarterCharacterScripts/BackpackUI.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `029099e8f1ba06294e67c027d850c122a706314778830f7f9140be4305935dc5`.

````lua
--[[
	BACKPACK / HOTBAR UI  —  pure black & white, transparent, sinks into the bottom.
	LOCATION: StarterPlayer > StarterCharacterScripts
	Items: angled 3D thumbnails (ViewportFrame).
	Features: pulsing RED edge on equipped item, draining cooldown overlay (blocks clicks),
	hover tooltip: item name + what it does (v191). NEXT ITEM timer pill above the hotbar (v193). Logic preserved: strict overflow, relink, hotkeys.
	v326 (items chunk A, the owner Oct 18: "the inventory thing is laggy"): every slot shows the item's flat 2D picture for good
	(no live 3D ViewportFrames, no black 3D shadow copy: the 2D silhouette stays), and the hotbar only does work when something
	changed: one sync per equip, uses / highlight / cooldown updated on events, the NEXT ITEM pill writes a property only when
	its value changes. Look and rules unchanged.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Config = {
	-- v316 (BAG FULL "at 5 items + Sword", seen in every real-app session v307-v309): the server's cap is 6 items PLUS the
	-- starter Sword (ItemCap: SOPStarter not counted) = 7 tools, but only 6 hotbar slots were drawn, so a full bag put its 6th
	-- item behind the "^" button and the bar showed Sword + 5 next to "BAG FULL". The hotbar now draws 7 slots (key 7 too);
	-- the "^" only appears past 7 tools. The cap itself (ItemCap.MAX = 6) is unchanged.
	MaxHotbarSlots = 7,
	BackpackKey = Enum.KeyCode.Backquote,
	SlotSize = 76,
}

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local RED = Color3.fromRGB(255, 60, 60)
-- v272 slot look (house style: plain white box, black outline, BedWars colours)
local INK = Color3.fromRGB(20, 20, 24)
local GOLD = Color3.fromRGB(255, 190, 30)
local BLUE = Color3.fromRGB(33, 150, 243)
local CORAL = Color3.fromRGB(255, 155, 146)
local SLOT_INK = Color3.fromRGB(21, 29, 41)
local HOVER = Color3.fromRGB(39, 56, 73)
local EQUIP_FILL = Color3.fromRGB(41, 62, 80)
local SLOT_R = 12
-- LookFixNov10d (Tab, Nov 10 2026 11:30 PM; the owner 11:29 PM: "THE FUCKING ALIGNMENT AND ORGANIZATION OF GUI"): with
-- ReplicatedStorage.LookFixNov10d = true the bottom-centre cluster is ONE look: every outline in it (hotbar slots, the "^"
-- button, the NEXT ITEM pill) is house navy #1E2A4A instead of black, the NEXT ITEM text is navy and its fill bar gold, and the
-- pill is centred on the screen's own centre line (scale 0.5, the same axis as the hotbar) instead of a computed pixel X.
-- The damage % panel that sat above it is gone (SOPDamagePercentClient: % only above heads). false -> v1014 exactly.
local LOOKD = (function()
	local v = ReplicatedStorage:FindFirstChild("LookFixNov10d")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end)()
local NAVY_D = Color3.fromRGB(30, 42, 74)
local GOLD_D = Color3.fromRGB(245, 183, 59)
local OUTLINE = Color3.fromRGB(104, 131, 157)
local NI_INK = Color3.fromRGB(244, 247, 250)
-- v306 (the owner, Oct 17: "too much layers of the ammo and next item ... like Bedwars, x19 for the ammo", then the v306c
-- tweaks): the uses left is plain bold text "x19" in the slot's free bottom-right corner (white FredokaOne, thin black
-- outline, no box, ~21% of the slot's height; red on the last use; nothing for no-ammo items like the Sword); the item
-- icon sits in the upper-left ~78% of the slot so the two never cover each other; the separate ammo bar is off
-- (ItemsV2Client); the NEXT ITEM countdown is one small compact box centred just above the hotbar.
-- v307 (real Roblox app shots of v306 at 800x600: icons thin / faint / too small, one a tiny dot, one slot blank; the x2 hard
-- to read): the count is bigger with a thick black outline and sits on the slot's bottom-right corner edge; the icon's
-- viewport keeps the upper-left ~78% (never under the count) but the item is now framed to FILL it (fitted on its real
-- on-screen outline, long thin items turned to lie along the diagonal), lit brighter, framed from its visible parts only,
-- and re-drawn whenever the tool's parts arrive / change (a slot can no longer stay blank or tiny).
local USES_TEXT = 20 -- px at hotbar scale 1 (~26% of the 76 px slot; v306: 16)
local USES_STROKE = 2.5 -- thick black outline (v306: 1.5)
local THUMB_FRAC, THUMB_C = 0.84, 0.5 -- v328: item icon box: 84% of the slot, CENTRED (v306-v327: upper-left 77.6%, centre 0.388)
-- v328 (the owner, Oct 18: "don't make it just the top left ... it should evenly spread out the whole box"): every item's picture
-- sits in the middle of its slot and fills it evenly. Two causes were measured: the icon box was the slot's upper-left 77.6%
-- (8.5 px up-left of centre at 76 px), and the uploaded pictures (256x256) have wide empty borders (the item fills only 50-78%
-- of its picture, its centre up to 14 px off the picture's). Now the box is 84% centred and each picture is cropped to its item
-- (ITEM_PIC_RECT: a square around the item's drawn pixels, measured from the uploaded files), so the item's longest side is ~84%
-- of the slot with even space all round. The "xN" count stays on the bottom-right corner, drawn over the icon with its outline.
-- v308 (real Roblox app shots of v307 at 800x600): 1-use items now show a red "x1" (the count used to need MaxUses > 1);
-- counts sit INSIDE the slot's bottom-right corner (v307's hung off the corner edge, near the screen edge on phones);
-- compact / round items (Fireball, bombs, cans) get a bigger icon box (86% of the slot, they leave the count's corner
-- free anyway) and every icon has a soft dark silhouette behind it (a 2nd viewport drawn black, slightly bigger and 1-2 px
-- lower) so light / gold items read on the white slot; a tool whose 3D pieces are still downloading (the starter Sword is
-- handed out AT GO! and its meshes load on first use: blank slot for ~1 s) shows its 2D item icon until they are in.
-- v309 (real Roblox app shots of v308): the 2D stand-in covers until the 3D icon has really drawn (no blank / grey hand-off
-- frame), goes up in the same frame for ANY new item (coloured initial tile if its picture is not in yet), an item's icon
-- keeps the same angle on every re-draw, and NEXT ITEM shows at full size from its first frame.
local THUMB_FRAC_COMPACT, THUMB_C_COMPACT = 0.84, 0.5 -- v328: compact items use the same centred 84% box (v308-v327: upper-left 86%)
local USES_INSET_X, USES_INSET_Y = 5, 3 -- v308: px the count's text box sits inside the slot's right / bottom edge
local SHADOW_GROW, SHADOW_DX, SHADOW_DY, SHADOW_T = 1.07, 1, 2, 0.5 -- v308: icon silhouette: 7% bigger, 1 px right, 2 px down
-- v(Nov 11 bugfix 2, "BAG FULL while slots 1, 2 and 6 look empty"): the bag WAS full (this pill and the server's ItemCap count the
-- same tools: Backpack + hand, minus the starter Sword). On the real client (v1041, 1280x720) a held item's slot was drawn as a
-- plain white box with nothing in it, and a slot whose picture was still loading was hidden (up to 3 s), leaving a gap. The blank
-- box is an item with no picture of its own: its slot hides the initial-letter tile and shows a one-time 3D drawing instead, and
-- when that drawing draws nothing the slot is empty. With ReplicatedStorage BoolValue BugfixNov11 on: such an item always keeps its
-- coloured initial tile underneath (its 3D drawing, when it draws, sits on top of it), and a loading slot shows at once with its
-- initial tile until its picture is in. Nothing is counted differently; the cap stays 6. Off: as before.
local function bugfixNov11() local v = game:GetService("ReplicatedStorage"):FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local FALLBACK_MAX_S = 6 -- v309: the 2D stand-in shows at most this long after a tool arrives (v308: 3; then the 3D icon, whatever)
-- v309 (real Roblox app shots of v308 at 800x600): the 2D->3D hand-off showed 1 blank frame then 1 grey frame (the 3D icon
-- was hidden while its meshes loaded, so it only started drawing - and uploading them - the moment it was shown); in a lagged
-- session the stand-in never showed at all (it waited for a "Loading" fetch status) and a new item's slot was blank ~0.5 s.
-- Now: the 3D icon + silhouette ALWAYS draw, under a cover (the slot's own fill + the 2D stand-in on top) that goes up in the
-- same frame the slot gets its tool and lifts only once the meshes AND textures are in and the icon has drawn for a few frames.
-- No uploaded picture / not loaded yet: a coloured tile with the item's initial. An item already shown this session needs none.
local HANDOFF_TICKS, HANDOFF_MIN_S = 3, 0.1 -- (v309, kept for reference; v310 does not use them)
-- v310 (real Roblox app shots of v309: every new slot still blank 0.1-0.5 s; the cover lifted 1-3 frames before the 3D icon
-- drew, came up late or never, counts on blank slots, the cover picture often the WRONG item - it was the item's mobile ACTION
-- icon - and the 2D Sword pointed the other way from the 3D one; a 1-frame phantom 5th slot "x2"; the selection highlight
-- dropped for a frame when the hotbar was rebuilt). The real client gives no reliable "the ViewportFrame has drawn" signal,
-- so the 2D picture is now the dependable layer:
--  * every item has its OWN 2D picture (ITEM_PICS: rendered from the item's real in-game parts with this script's exact icon
--    camera, so it matches the 3D icon - same angle, same framing), all pictures + every item's meshes preloaded in the lobby
--  * a slot's 2D picture (+ its dark silhouette, over a cover in the slot's fill) is up in the same frame the slot gets its
--    tool, stays at least STANDIN_MIN_S and until the item's meshes are in, then CROSSFADES (FADE_S) to the 3D icon, which
--    has been drawing underneath the whole time; already-shown items too. No picture loaded yet: a coloured initial tile.
--  * the count only shows on a slot that has a picture; a duplicate tool (the server turns it into a refill and deletes it a
--    moment later) is held back DUP_HOLD_S instead of getting a slot; the selection highlight is set in the same update that
--    (re)builds a slot, and checked every frame.
local STANDIN_MIN_S = 1.0 -- v310: the 2D picture stays at least this long after a tool lands in a slot
local FADE_S = 0.15 -- v310: 2D -> 3D crossfade
local REDRAW_HOLD_S = 0.5 -- v310: after a 3D re-draw the 2D picture covers at least this long (then crossfades again)
local REDRAW_DEBOUNCE_S = 1.0 -- v310: a changed part set re-draws the 3D icon only once it has stayed changed this long
local DUP_HOLD_S = 0.6 -- v310: a 2nd copy of an item you already hold waits this long before it may get its own slot
-- v312 (real client, v311 shots: every new slot blank for its FIRST frame, often with its count; the item's initial-letter tile
-- for 0.2-0.6 s; the Sword at GO blank 2 frames; slot-1's highlight off 1-2 frames when an item arrives; 3D -> 2D flick-backs):
--  * the slot was shown in the same frame its 2D picture was first assigned, and the real client needs a frame or more to draw
--    a freshly assigned picture (the fetch status already said "done"); the tile showed while the picture was not fetched yet.
--    Now every item picture is kept drawn (a hidden 2 px strip, SOPPicWarm) from the lobby on, and a new slot - with its count
--    and highlight - only becomes visible in the update its picture reports loaded (the bar keeps its old layout until then);
--    the initial-letter tile only if the picture really failed (PIC_FAIL_S).
--  * a slot follows its tool: when an item is used up, the others no longer slide into a neighbour's slot (each slid slot
--    restarted its 2D cover = the 3D -> 2D flick-back); once a slot shows its 3D icon it is never re-covered or re-drawn.
--  * a new item given into your hand (RoundSystem equips it; ItemsV2Server hands your old tool back a moment later) no longer
--    moves the highlight for those 1-2 frames: the tool you held keeps it (HAND_LATCH_S).
--  * Slam Hammer keeps its 2D picture (its 3D icon drew end-on: a visible change).
local PIC_FAIL_S = 3.0 -- v312: a picture still not loaded after this long counts as failed (initial-letter tile)
local HAND_LATCH_S = 0.6 -- v312: how long a grant's hand swap may last before the highlight follows it
local STAY_2D = { SlamHammer = true } -- v312: items whose slot keeps the 2D picture (no 3D hand-off)
-- v326 (lag fix): ICON_3D = false -> every item keeps its 2D picture (ITEM_PICS) for good: no ViewportFrames in any slot (two
-- live 3D renders per slot was the hotbar's biggest cost on phones), no 3D copy of the tool, no 2D -> 3D hand-off. The 3D
-- path is kept below, switched off, so it can come back with one line.
local ICON_3D = false
-- v326: round / compact items get the bigger icon box (the 3D renderer measured this from the item's outline, elong <= 1.45)
local COMPACT_2D = { Fireball = true, BlackHoleBomb = true, CometGauntlet = true, Shield = true }
-- v310: each item's 2D picture (Open Cloud image assets, uploaded Oct 17 2026, all moderation Approved), by ItemId
local ITEM_PICS = {
	FireworkRocket = "rbxassetid://124650142704739", -- v362 new item (same icon camera as v330)
	RubberBall = "rbxassetid://70972188435587", -- v362 new item
	JellyWall = "rbxassetid://131448358406069", -- v363 new item
	MirrorDecoy = "rbxassetid://132674941478657", -- v363 new item
	ThunderBat = "rbxassetid://108635081888459", -- v330 new model
	FrostAxe = "rbxassetid://87006794026798", -- v330 new model
	ShadowKnife = "rbxassetid://121375880617101", -- v364 Shadow Kunai picture (was v330 knife 90382765356520)
	MagmaWrench = "rbxassetid://71514665217866", -- v330 new model
	WindSword = "rbxassetid://125343427275323", -- v330 new model
	CycloneMachete = "rbxassetid://120338286803321", -- v330 new model
	Sword = "rbxassetid://94660737754801", -- v330 new model
	SlamHammer = "rbxassetid://140052312622403", -- v330 new model
	Longbow = "rbxassetid://128317063784546", -- v330 new model
	Fireball = "rbxassetid://94177406076683", -- v330 new model
	FreezeRay = "rbxassetid://107795595912601", -- v330 new model
	Hookshot = "rbxassetid://86761822400512", -- v330 new model
	SwapBlaster = "rbxassetid://92523804397956", -- v330 new model
	BlackHoleBomb = "rbxassetid://124792379647535", -- v330 new model
	BananaPeel = "rbxassetid://113632807348648", -- v330 new model
	LaunchPad = "rbxassetid://72285610000151", -- v330 new model
	Shield = "rbxassetid://78978216832016", -- v330 new model
	PhoenixFeather = "rbxassetid://98823315060879", -- v330 new model
	GustFan = "rbxassetid://109756522119825", -- v330 new model
	TurboSoda = "rbxassetid://103150669079596", -- v330 new model
	BubbleWand = "rbxassetid://87884579612536", -- v330 new model
	CometGauntlet = "rbxassetid://96487909941142", -- v330 new model
	SpringGlove = "rbxassetid://74434133751503", -- v330 new model
}
-- ovnB qa2: items added after v363 (tonight's movement + combat items, and any later ones) have no hand-made picture above, and with
-- ICON_3D off their slot kept the coloured initial-letter tile for good (e.g. a "K" for Kick Me Sign). Use the flat icon each new
-- item registers in ItemDefs (def.icon = "rbxassetid://..."), shown whole (no crop entry), preloaded with the others below.
pcall(function()
	local is = game:GetService("ReplicatedStorage"):FindFirstChild("ItemSystem")
	local m = is and is:WaitForChild("ItemDefs", 5)
	local D = m and require(m)
	if D and type(D.Items) == "table" then
		for id, d in pairs(D.Items) do
			if ITEM_PICS[id] == nil and type(d) == "table" and type(d.icon) == "string" and string.match(d.icon, "^rbxassetid://%d+$") then
				ITEM_PICS[id] = d.icon
			end
		end
	end
end)
-- ovnB qa2: the item name card (ItemsV2Client, long-press / hover) shows the same picture as the slot
pcall(function() if type(shared) == "table" then shared.SOPItemPics = ITEM_PICS end end)
-- v328: each picture's crop (ImageRectOffset x, y, ImageRectSize side, in the 256x256 picture's pixels): the square around the
-- item's drawn pixels, centred on them, so a centred box shows the item centred and filling it (measured from the uploaded files)
-- v330: all 23 items have their new one-mesh models: new pictures from those models (same icon camera), new crops, new meshes
local ITEM_PIC_RECT = {
	ThunderBat = { 26, 26, 193 }, -- v330
	FrostAxe = { 31, 28, 186 }, -- v330
	ShadowKnife = { 30, 28, 189 }, -- v364 kunai (was v330 27, 27, 189)
	MagmaWrench = { 28, 26, 191 }, -- v330
	WindSword = { 26, 26, 189 }, -- v330
	CycloneMachete = { 28, 28, 188 }, -- v330
	Sword = { 26, 26, 190 }, -- v330
	SlamHammer = { 29, 22, 194 }, -- v330
	Longbow = { 27, 28, 189 }, -- v330
	Fireball = { 18, 23, 212 }, -- v330
	FreezeRay = { 17, 30, 204 }, -- v330
	Hookshot = { 14, 26, 210 }, -- v330
	SwapBlaster = { 18, 23, 209 }, -- v330
	BlackHoleBomb = { 13, 8, 222 }, -- v330
	BananaPeel = { 20, 22, 212 }, -- v330
	LaunchPad = { 30, 29, 205 }, -- v330
	Shield = { 19, 28, 203 }, -- v330
	PhoenixFeather = { 26, 28, 188 }, -- v330
	GustFan = { 20, 26, 198 }, -- v330
	TurboSoda = { 20, 16, 214 }, -- v330
	BubbleWand = { 26, 29, 190 }, -- v330
	CometGauntlet = { 24, 28, 206 }, -- v330
	SpringGlove = { 19, 28, 208 }, -- v330
	FireworkRocket = { 12, 39, 206 }, -- v362
	RubberBall = { 24, 22, 211 }, -- v362
	JellyWall = { 24, 33, 209 }, -- v363
	MirrorDecoy = { 26, 25, 189 }, -- v363
}
local PIC_RECT_BY_IMG = {}
for id, img in pairs(ITEM_PICS) do
	local r = ITEM_PIC_RECT[id]
	if r then PIC_RECT_BY_IMG[img] = { Vector2.new(r[1], r[2]), Vector2.new(r[3], r[3]) } end
end
local NO_RECT = { Vector2.new(0, 0), Vector2.new(0, 0) }
-- v328: show only the item's own square of its picture (an unknown picture is shown whole)
local function setPicRect(lbl, img)
	if not lbl then return end
	local r = PIC_RECT_BY_IMG[img or ""] or NO_RECT
	if lbl.ImageRectOffset ~= r[1] then lbl.ImageRectOffset = r[1] end
	if lbl.ImageRectSize ~= r[2] then lbl.ImageRectSize = r[2] end
end
-- v310: the meshes of each item's visible parts (preloaded in the lobby so a new item's 3D icon draws at once), by ItemId
local ITEM_MESHES = {
	ThunderBat = { "100127242064445", "98094219639600" }, -- v330 new model (mesh, texture)
	FrostAxe = { "85910822510963", "110965932790538" }, -- v330 new model (mesh, texture)
	ShadowKnife = { "92894887032507", "108015336989409" }, -- v364 kunai model (mesh, texture)
	FireworkRocket = { "80162651579625", "113366825611495" }, -- v364: preload the v362/v363 item
	RubberBall = { "74734383540637", "133902837651832" }, -- v364: preload the v362/v363 item
	JellyWall = { "139504871923118", "121939780484085" }, -- v364: preload the v362/v363 item
	MirrorDecoy = { "97184594995677", "70621707763279" }, -- v364: preload the v362/v363 item
	MagmaWrench = { "131362770132793", "127037389315258" }, -- v330 new model (mesh, texture)
	WindSword = { "90212631007912", "112968490378344" }, -- v330 new model (mesh, texture)
	CycloneMachete = { "118912683769704", "112954073891353" }, -- v330 new model (mesh, texture)
	Sword = { "124423311587469", "74319714769008" }, -- v330 new model (mesh, texture)
	SlamHammer = { "138588688131186", "70895007718705" }, -- v330 new model (mesh, texture)
	Longbow = { "91587539813521", "131013507797861" }, -- v330 new model (mesh, texture)
	Fireball = { "84357313457994", "129259949608333" }, -- v330 new model (mesh, texture)
	FreezeRay = { "95483904243593", "130243326187033" }, -- v330 new model (mesh, texture)
	Hookshot = { "79809312318340", "139600737165754" }, -- v330 new model (mesh, texture)
	SwapBlaster = { "121408937362495", "121718580227599" }, -- v330 new model (mesh, texture)
	BlackHoleBomb = { "123482015088500", "110279342837249" }, -- v330 new model (mesh, texture)
	BananaPeel = { "132581757009083", "90294486703139" }, -- v330 new model (mesh, texture)
	LaunchPad = { "103074347607579", "108542791850685" }, -- v330 new model (mesh, texture)
	Shield = { "84377074299867", "83342991907512" }, -- v330 new model (mesh, texture)
	PhoenixFeather = { "72596810538384", "104668851105173" }, -- v330 new model (mesh, texture)
	GustFan = { "74853970381862", "101754804813720" }, -- v330 new model (mesh, texture)
	TurboSoda = { "84769522176377", "126668975130216" }, -- v330 new model (mesh, texture)
	BubbleWand = { "123567568476693", "104714214278559" }, -- v330 new model (mesh, texture)
	CometGauntlet = { "90163425623859", "110287122304598" }, -- v330 new model (mesh, texture)
	SpringGlove = { "81891087470192", "87564819997311" }, -- v330 new model (mesh, texture)
}
-- v310: each item's Handle rotation in its template (ServerStorage.Items, read at build time): every 3D icon is drawn as if the
-- tool sat like its template (the angle the 2D picture was rendered at), wherever the tool is when it is first drawn
local ITEM_BASE = {
	ThunderBat = { 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	FrostAxe = { 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	ShadowKnife = { 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	MagmaWrench = { 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	WindSword = { 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	CycloneMachete = { 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	Sword = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	SlamHammer = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	Longbow = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	Fireball = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	FreezeRay = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	Hookshot = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	SwapBlaster = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	BlackHoleBomb = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	BananaPeel = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	LaunchPad = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	Shield = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	PhoenixFeather = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	GustFan = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	TurboSoda = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	BubbleWand = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	CometGauntlet = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
	SpringGlove = { 1, 0, 0, 0, 1, 0, 0, 0, 1 },
}
local ITEM_BY_NAME = { -- v310: Tool name -> ItemId (a tool without its ItemId attribute yet)
	["Firework Rocket"] = "FireworkRocket", -- v362
	["Rubber Ball"] = "RubberBall", -- v362
	["Jelly Wall"] = "JellyWall", -- v363
	["Mirror Decoy"] = "MirrorDecoy", -- v363
	["Thunder Bat"] = "ThunderBat",
	["Frost Axe"] = "FrostAxe",
	["Shadow Knife"] = "ShadowKnife",
	["Magma Wrench"] = "MagmaWrench",
	["Wind Sword"] = "WindSword",
	["Cyclone Machete"] = "CycloneMachete",
	["Sword"] = "Sword",
	["Slam Hammer"] = "SlamHammer",
	["Longbow"] = "Longbow",
	["Fireball"] = "Fireball",
	["Freeze Ray"] = "FreezeRay",
	["Hookshot"] = "Hookshot",
	["Swap Blaster"] = "SwapBlaster",
	["Black Hole Bomb"] = "BlackHoleBomb",
	["Banana Peel"] = "BananaPeel",
	["Launch Pad"] = "LaunchPad",
	["Shield"] = "Shield",
	["Phoenix Feather"] = "PhoenixFeather",
	["Gust Fan"] = "GustFan",
	["Turbo Soda"] = "TurboSoda",
	["Bubble Wand"] = "BubbleWand",
	["Comet Gauntlet"] = "CometGauntlet",
	["Spring Glove"] = "SpringGlove",
}
local function itemIdOf(tool)
	local id = nil
	pcall(function() id = tool:GetAttribute("ItemId") end)
	if type(id) ~= "string" or ITEM_PICS[id] == nil then id = ITEM_BY_NAME[tool.Name] end
	return id
end
local function sharedTable(key) -- v309: kept for the whole session (this script restarts with every character / kit body)
	local ok, t = pcall(function()
		local sh = shared
		if type(sh) ~= "table" then return nil end
		if type(sh[key]) ~= "table" then sh[key] = {} end
		return sh[key]
	end)
	return (ok and t) or {}
end
local THUMB_SEEN = sharedTable("SOPThumbSeen") -- item names whose 3D icon has already been shown (no stand-in needed again)
local THUMB_BASE = sharedTable("SOPThumbBase") -- item name -> the grip's rotation its icon was first drawn at (same angle on every re-draw)

-- Maps a tool's display name to its server cooldown key
local CD_ALIAS = {} -- v96: the server cooldown key is the item id = the Tool name without spaces ("Energy Drink" -> EnergyDrink)
local function cdKeyFor(toolName)
	local n = string.gsub(toolName, "%s+", "")
	return CD_ALIAS[n] or n
end

local player = Players.LocalPlayer
local function calmFx() -- Low Detail / Visual Effects Off / Reduced Motion: no pops, no lift tweens
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
		or player:GetAttribute("ReducedMotion") == true
end
local character = script:FindFirstAncestorWhichIsA("Model")
if not character or not character:FindFirstChild("Humanoid") then
	error("[BackpackUI] Place this in StarterPlayer > StarterCharacterScripts")
end
local humanoid = character:WaitForChild("Humanoid", 10)
if not humanoid then return end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local playerGui = player:WaitForChild("PlayerGui")
-- v310: the previous life's hotbar stays on screen until this one has drawn its slots (no blank / unselected frame while the
-- hotbar is rebuilt for a new character or kit body); it is renamed so nothing else finds it, and dropped at the first sync
local oldHuds = {}
for _, gui in ipairs(playerGui:GetChildren()) do
	if gui.Name == "BackpackHUD" or gui.Name == "BackpackHUD_old" then
		gui.Name = "BackpackHUD_old"
		table.insert(oldHuds, gui)
	end
end
local function dropOldHuds()
	for _, g in ipairs(oldHuds) do pcall(function() g:Destroy() end) end
	table.clear(oldHuds)
end
task.delay(2, dropOldHuds) -- whatever happens, at most 2 s

local function mk(cls, props)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p, r) return mk("UICorner", {CornerRadius = UDim.new(0, r), Parent = p}) end
local function stroke(p, t, col, trans, mode)
	return mk("UIStroke", {
		Thickness = t,
		Color = col or WHITE,
		Transparency = trans or 0,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = p,
	})
end

local screenGui = mk("ScreenGui", {
	Name = "BackpackHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
	Parent = playerGui,
})

-- ===== BOTTOM FADE =====
local fade = mk("Frame", {
	Name = "BottomFade",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = BLACK,
	BorderSizePixel = 0,
	ZIndex = 1,
	Parent = screenGui,
})
mk("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.45),
	}),
	Parent = fade,
})

-- ===== HOTBAR CONTAINER =====
local hotbarContainer = mk("Frame", {
	Name = "Hotbar",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10), -- v272: was 1,12 (slots sank under the screen edge); the white boxes sit whole on screen
	Size = UDim2.new(0, 0, 0, Config.SlotSize),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 3,
	Parent = screenGui,
})

mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 14), -- v272: 12 -> 14 (room for the equipped gold band)
	Parent = hotbarContainer,
})

-- ===== TOGGLE ARROW =====
-- v307 (real client: the white "^" pill popped up in the middle, between the hotbar and NEXT ITEM, and pushed NEXT ITEM up
-- whenever you held more items than the 6 slots, i.e. a full bag + the Sword): it now sits on the hotbar's top-RIGHT corner
-- (right end of the bar, out of the centre column), in the house look (white, black outline); placed every frame below.
local toggleBtn = mk("TextButton", {
	Name = "Toggle",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(0.5, 0, 1, -88),
	Size = UDim2.fromOffset(40, 20),
	BackgroundColor3 = SLOT_INK,
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	Text = "^",
	Font = Enum.Font.FredokaOne,
	TextSize = 20,
	TextColor3 = NI_INK,
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 4,
	Parent = screenGui,
})
corner(toggleBtn, 8)
stroke(toggleBtn, 2.5, OUTLINE, 0)
local toggleScale = mk("UIScale", { Name = "SOPv307Scale", Scale = 1, Parent = toggleBtn })

-- ===== OVERFLOW PANEL =====
local invContainer = mk("Frame", {
	Name = "Overflow",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -104), -- v272: +8
	Size = UDim2.fromOffset(460, 300),
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 2,
	Parent = screenGui,
})
corner(invContainer, 16)
stroke(invContainer, 2, WHITE, 0.55)
local invScale = mk("UIScale", { Scale = 1, Parent = invContainer })

mk("TextLabel", {
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(1, -36, 0, 22),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "INVENTORY",
	TextColor3 = WHITE,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTransparency = 0.15,
	ZIndex = 3,
	Parent = invContainer,
})

local scrollFrame = mk("ScrollingFrame", {
	Name = "Scroll",
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 1, -48),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = WHITE,
	ScrollBarImageTransparency = 0.5,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
	Parent = invContainer,
})
mk("UIGridLayout", {
	CellSize = UDim2.fromOffset(78, 78),
	CellPadding = UDim2.fromOffset(12, 12),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = scrollFrame,
})

-- ===== HOVER TOOLTIP (matches backpack scheme) =====
-- v191 (the owner 10:38 AM Oct 12): the item's description shows HERE, on hover (PC mouse over a hotbar / inventory slot),
-- instead of popping up when you get the item. Name (item colour) + what it does (ItemDefs desc). Touch: long-press a slot.
-- v192 (the owner 10:49 AM): shorter + smaller: one short line (ItemDefs.ShortDesc), box sized to the text, max 156 px (was 250).
local TIP_W = 156 -- max width (v191 was a fixed 250)
local TIP_MIN_W = 84
local TIP_PAD_X = 7
local TIP_NAME_SIZE = 13
local TIP_DESC_SIZE = 12
local okTS, TextService = pcall(function() return game:GetService("TextService") end)
if not okTS then TextService = nil end
local tooltip = mk("Frame", {
	Name = "Tooltip",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(TIP_W, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 50,
	Parent = screenGui,
})
corner(tooltip, 6)
stroke(tooltip, 1, WHITE, 0.4)
mk("UIPadding", {
	PaddingLeft = UDim.new(0, TIP_PAD_X),
	PaddingRight = UDim.new(0, TIP_PAD_X),
	PaddingTop = UDim.new(0, 3),
	PaddingBottom = UDim.new(0, 4),
	Parent = tooltip,
})
mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 0),
	Parent = tooltip,
})
local tooltipLabel = mk("TextLabel", {
	Name = "Label",
	LayoutOrder = 1,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = WHITE,
	TextSize = TIP_NAME_SIZE,
	TextWrapped = true,
	TextStrokeTransparency = 0.35,
	ZIndex = 51,
	Parent = tooltip,
})
local tooltipDesc = mk("TextLabel", {
	Name = "Desc",
	LayoutOrder = 2,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Font = Enum.Font.GothamMedium,
	Text = "",
	TextColor3 = WHITE,
	TextSize = TIP_DESC_SIZE,
	TextWrapped = true,
	TextTransparency = 0.05,
	TextStrokeTransparency = 0.6,
	Visible = false,
	ZIndex = 51,
	Parent = tooltip,
})

-- item defs (name, colour, desc) for every round item; loaded on first hover so the hotbar never waits on it
local Defs, defsTried = nil, false
local function itemInfo(tool)
	if not defsTried then
		defsTried = true
		pcall(function()
			local is = ReplicatedStorage:FindFirstChild("ItemSystem") or ReplicatedStorage:WaitForChild("ItemSystem", 3)
			local m = is and (is:FindFirstChild("ItemDefs") or is:WaitForChild("ItemDefs", 3))
			if m then Defs = require(m) end
		end)
	end
	local def = nil
	if Defs and Defs.idForTool and Defs.Items then
		pcall(function() local id = Defs.idForTool(tool) def = id and Defs.Items[id] end)
	end
	local name = (def and def.tool) or tool.Name
	-- v192: the tooltip reads the SHORT line (ShortDesc); the long desc is only a fallback
	local short = nil
	if def and Defs.ShortDesc then
		pcall(function() local id = Defs.idForTool(tool) short = id and Defs.ShortDesc[id] end)
	end
	-- Nov 8 (Tab, counter lines): + what it beats / is good for (ReplicatedStorage.ItemSystem.ItemCounters), on its own line
	local desc = short or (def and def.desc)
	pcall(function()
		local is = ReplicatedStorage:FindFirstChild("ItemSystem")
		local m = is and is:FindFirstChild("ItemCounters")
		local id = tool:GetAttribute("ItemId") or (Defs and Defs.idForTool and Defs.idForTool(tool))
		if m and id then
			local line = require(m).lineFor(id)
			if line and line ~= "" then desc = desc and (desc .. "\n" .. line) or line end
		end
	end)
	return name, desc, def and def.color
end

-- v192: width of one line of text (TextService, with a per-character estimate if it is unavailable)
local function textWidth(text, size, font)
	local ok, v = pcall(function()
		if not TextService then return nil end
		return TextService:GetTextSize(text, size, font, Vector2.new(1000, 100)).X
	end)
	if ok and typeof(v) == "number" and v > 0 then return v end
	return #text * size * 0.55
end
local function tipWidth(name, desc)
	local w = textWidth(string.upper(name), TIP_NAME_SIZE, Enum.Font.FredokaOne)
	if desc and desc ~= "" then w = math.max(w, textWidth(desc, TIP_DESC_SIZE, Enum.Font.GothamMedium)) end
	return math.clamp(math.ceil(w) + TIP_PAD_X * 2 + 2, TIP_MIN_W, TIP_W)
end

local tooltipSlot, tipTok = nil, 0
-- v254: a round item (ItemId) shows its big name card (ItemsV2Client, _G.SOPItemCard) while hovered / held, instead of
-- this small tooltip; the small tooltip stays for any other tool. Nothing pops up on pickup.
local function cardApi() local api = _G.SOPItemCard return (api and api.show and api.hide) and api or nil end
local function showTooltip(slot)
	if not slot or not slot.Tool or not slot.Button.Visible then return end
	tipTok += 1
	tooltipSlot = slot
	local api = cardApi()
	if api then
		local ok, shown = pcall(api.show, slot.Tool, "Hotbar")
		if ok and shown then tooltip.Visible = false return end
	end
	local name, desc, col = itemInfo(slot.Tool)
	tooltipLabel.Text = string.upper(name)
	-- the item colour lifted toward white (dark items stay readable on the dark card)
	tooltipLabel.TextColor3 = (typeof(col) == "Color3" and col or WHITE):Lerp(WHITE, 0.5)
	tooltipDesc.Text = desc or ""
	tooltipDesc.Visible = desc ~= nil and desc ~= ""
	local w = tipWidth(name, desc)
	tooltip.Size = UDim2.fromOffset(w, 0)
	local absPos = slot.Button.AbsolutePosition
	local absSize = slot.Button.AbsoluteSize
	local vw = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X) or 1280
	local x = math.clamp(absPos.X + absSize.X * 0.5, w * 0.5 + 6, math.max(w * 0.5 + 6, vw - w * 0.5 - 6))
	tooltip.Position = UDim2.fromOffset(x, absPos.Y - 5)
	tooltip.Visible = true
end
local function hideTooltip(slot)
	if slot and slot ~= tooltipSlot then return end
	tooltipSlot = nil
	tooltip.Visible = false
	local api = cardApi()
	if api then pcall(api.hide, "Hotbar") end
end
local function lastInputWasTouch()
	local ok, t = pcall(function() return UserInputService:GetLastInputType() end)
	return ok and t == Enum.UserInputType.Touch
end

-- ===== 3D THUMBNAIL RENDERER =====
local THUMB_DIR = Vector3.new(1.8, 1.4, -3.6).Unit
local THUMB_FOV = 26
local THUMB_FILL = 0.97 -- v307: the item's on-screen outline fills 97% of the icon box (v306: 1 / 1.3 = 77% of the longest side)
local THUMB_HIDE_T = 0.9 -- parts at least this see-through are hidden in the icon and left out of its framing (Handle, hit boxes)
local THUMB_MAX_R = 9 -- studs: a visible part farther than this from the tool's grip (mid-throw / flung piece) is left out of the framing

-- the transparency a part shows in the icon (v105 ThumbShow / v106 SOPBaseT rules)
local function thumbT(d)
	if d:GetAttribute("ThumbShow") then return 0 end
	local bt = d:GetAttribute("SOPBaseT")
	if bt ~= nil then return bt end
	return d.Transparency
end

-- world-axis-aligned bounding box. Model:GetBoundingBox() is pivot-aligned (it does
-- NOT change when you rotate the model), so we measure our own from all 8 part corners.
local function worldAABB(model, onlyVisible)
	local min = Vector3.new(math.huge, math.huge, math.huge)
	local max = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (not onlyVisible or d:GetAttribute("SOPThumbFrame") == true) then
			local h = d.Size * 0.5
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local c = d.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						min = Vector3.new(math.min(min.X, c.X), math.min(min.Y, c.Y), math.min(min.Z, c.Z))
						max = Vector3.new(math.max(max.X, c.X), math.max(max.Y, c.Y), math.max(max.Z, c.Z))
					end
				end
			end
		end
	end
	if min.X == math.huge then return Vector3.new(), Vector3.new() end
	return (min + max) * 0.5, max - min
end

-- every corner of the parts that frame the icon (world space)
local function frameCorners(model)
	local pts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("SOPThumbFrame") == true then
			local h = d.Size * 0.5
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						table.insert(pts, d.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
					end
				end
			end
		end
	end
	return pts
end

-- how many parts a tool has and how many of them show in an icon (the signature a slot re-draws on)
local function thumbSig(tool)
	local n, v = 0, 0
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
			if thumbT(d) < THUMB_HIDE_T then v += 1 end
		end
	end
	return n .. ":" .. v
end

local function renderThumb(view, tool)
	view:ClearAllChildren()
	local function transform(model, cf)
		for _,part in ipairs(model:GetChildren()) do if part:IsA("BasePart") then part.CFrame = cf * part.CFrame end end
	end

	-- build a clean Model from just the tool's parts (no scripts; safe to pivot)
	local model = Instance.new("Model")
	model.Name = tool.Name
	local hasPart = false
	-- the item's own spot: the median position of its visible parts (a piece flung far away mid-use, or a stray part,
	-- cannot drag the framing; v306 framed every part, so one far part shrank the item to a dot)
	local xs, ys, zs = {}, {}, {}
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and thumbT(d) < THUMB_HIDE_T then
			local p = d.CFrame.Position
			table.insert(xs, p.X) table.insert(ys, p.Y) table.insert(zs, p.Z)
		end
	end
	local gripPos = nil
	if #xs > 0 then
		table.sort(xs) table.sort(ys) table.sort(zs)
		local m = math.floor((#xs + 1) / 2)
		gripPos = Vector3.new(xs[m], ys[m], zs[m])
	end
	local visible = 0
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d:Clone()
			for _, ch in ipairs(p:GetChildren()) do
				if not (ch:IsA("SpecialMesh") or ch:IsA("Decal") or ch:IsA("Texture") or ch:IsA("SurfaceAppearance")) then ch:Destroy() end
			end
			local t = thumbT(d)
			p.Transparency = (t >= THUMB_HIDE_T) and 1 or t
			-- Display copies must not inherit temporary first-person / item-effect hiding.
			p.LocalTransparencyModifier = 0
			for _, child in ipairs(p:GetDescendants()) do
				if child:IsA("Decal") or child:IsA("Texture") then child.LocalTransparencyModifier = 0 end
			end
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			-- v307: only the parts you can see (and that sit with the item, not a piece flung away mid-use) set the framing
			local frames = t < THUMB_HIDE_T and (not gripPos or (d.CFrame.Position - gripPos).Magnitude <= THUMB_MAX_R)
			p:SetAttribute("SOPThumbFrame", frames)
			if frames then visible += 1 end
			p.Parent = model
			hasPart = true
		end
	end
	view:SetAttribute("SOPThumbFor", tool.Name)
	view:SetAttribute("SOPThumbVisible", visible)
	if not hasPart then
		model:Destroy()
		return false
	end
	if visible == 0 then -- nothing you can see yet (parts still arriving): frame all of them; the slot re-draws when they show
		for _, p in ipairs(model:GetChildren()) do p:SetAttribute("SOPThumbFrame", true) end
	end
	model.Parent = view

	-- v309 (real client: after a swap the Sword's icon re-drew end-on): the copy is built from the tool's parts where they are
	-- NOW, so a tool that has been held (grip-rotated in your hand, then back in the backpack) gave a re-draw from another angle.
	-- Turn the copy so its grip has the rotation the item was first drawn at: every re-draw frames the same view.
	pcall(function()
		local ref = tool:FindFirstChild("Handle")
		if not (ref and ref:IsA("BasePart")) then
			ref = nil
			for _, d in ipairs(tool:GetDescendants()) do if d:IsA("BasePart") then ref = d break end end
		end
		if not ref then return end
		local cf = ref.CFrame
		local rot = cf - cf.Position
		local base = THUMB_BASE[tool.Name]
		-- v310: the template's own Handle rotation (baked) wins, so the 3D icon always has the 2D picture's angle
		local b = ITEM_BASE[itemIdOf(tool) or ""]
		if b and ref.Name == "Handle" then base = CFrame.new(0, 0, 0, b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9]) end
		if not base then THUMB_BASE[tool.Name] = rot return end
		local fix = base * rot:Inverse()
		transform(model, fix)
		view:SetAttribute("SOPThumbBaseFixed", true)
	end)

	-- center the visible bounding box on the origin
	local center = worldAABB(model, true)
	transform(model, CFrame.new(-center))

	-- if the longest axis points into the screen, rotate 90 so we see its full length
	-- instead of a tiny end-on view
	local _, size = worldAABB(model, true)
	if size.Z > size.X and size.Z > size.Y then
		transform(model, CFrame.Angles(0, math.rad(90), 0))
		local c2 = worldAABB(model, true)
		transform(model, CFrame.new(-c2))
	end

	-- v307: fit the camera on the item's real on-screen outline (its corners projected on the camera's right / up axes),
	-- with the camera rolled so a long thin item lies along the diagonal (the roll that gives the smallest square wins)
	local look = CFrame.lookAt(THUMB_DIR, Vector3.new())
	local right, up = look.RightVector, look.UpVector
	local pts = frameCorners(model)
	local best, bestRoll, bestC = math.huge, 0, Vector2.new()
	local elong = 1 -- v308: the item's most stretched outline over all the rolls (long thin item = big, round item ~1)
	for step = 0, 11 do
		local a = math.rad(step * 15)
		local ca, sa = math.cos(a), math.sin(a)
		local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
		for _, p in ipairs(pts) do
			local x0, y0 = p:Dot(right), p:Dot(up)
			local x, y = x0 * ca - y0 * sa, x0 * sa + y0 * ca
			if x < minX then minX = x end
			if x > maxX then maxX = x end
			if y < minY then minY = y end
			if y > maxY then maxY = y end
		end
		local side = math.max(maxX - minX, maxY - minY)
		local thin = math.min(maxX - minX, maxY - minY)
		if side > 0 then elong = math.max(elong, side / math.max(thin, side * 0.01)) end
		if side < best - 1e-3 then
			best, bestRoll = side, a
			-- the centre of that square, back in camera (unrolled) right / up coordinates
			local cx, cy = (minX + maxX) * 0.5, (minY + maxY) * 0.5
			bestC = Vector2.new(cx * ca + cy * sa, -cx * sa + cy * ca)
		end
	end
	if best == math.huge or best <= 0 then best = 1 end
	local _, size2 = worldAABB(model, true)
	local depth = math.max(size2.X, size2.Y, size2.Z) * 0.5
	-- v308: compact / round items (outline never more than 1.45x as long as it is wide, whatever the roll) are drawn in
	-- the bigger 86% icon box (drawSlotIcon) and fill all of it
	local compact = elong <= 1.45
	view:SetAttribute("SOPThumbCompact", compact)
	view:SetAttribute("SOPThumbElong", math.floor(elong * 100 + 0.5) / 100)
	local fill = compact and 1.0 or THUMB_FILL
	local dist = (best * 0.5 / fill) / math.tan(math.rad(THUMB_FOV * 0.5)) + depth
	local aim = right * bestC.X + up * bestC.Y

	local cam = mk("Camera", { Parent = view })
	cam.FieldOfView = THUMB_FOV
	view:SetAttribute("SOPThumbRoll", math.floor(math.deg(bestRoll) + 0.5)) -- (v310: set first)
	cam.CFrame = CFrame.lookAt(aim + THUMB_DIR * dist, aim) * CFrame.Angles(0, 0, -bestRoll)
	view.CurrentCamera = cam
	return visible > 0
end

-- Nov 12 (the owner 7:52 AM: "the item previews rn are legit js text ... it should be a 3d preview of the actual item"):
-- with RS.ItemIcon3DNov12 on, every item that has its new one-mesh model (N11Mesh / N12Mesh) gets ONE still 3D drawing of the
-- real tool in its slot (same framing as before), the coloured initial-letter tile and any old 2D picture are hidden as soon as
-- that drawing is up, and the drawing is redone once the mesh has downloaded. Off = exactly the v1107 behaviour.
local function icon3DNov12()
	local v = game:GetService("ReplicatedStorage"):FindFirstChild("ItemIcon3DNov12")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
local function hasNewModelNov12(tool)
 -- The preview is the actual Tool, not an asset naming convention. Covers old/multipart models too.
 if not tool then return false end
 for _,d in ipairs(tool:GetDescendants()) do
  if d:IsA("BasePart") and thumbT(d) < THUMB_HIDE_T then return true end
 end
 return false
end
local function wants3DStill(tool)
	if not ITEM_PICS[itemIdOf(tool) or ""] then return true end
	return icon3DNov12()
end
local function still3DShown(slot)
	return slot._noPicView ~= nil and slot._noPicView.Visible and slot._noPicFor ~= nil and slot._noPicFor == slot.Tool
end
local applyLayer -- v310: sets a slot's 2D / 3D layers (defined below, with the stand-in)
-- v308: draw a slot's icon: the 3D item (renderThumb), its box sized for the item's shape, and its dark silhouette
local drawSlotIcon
local function stopThumbWatch(slot)
 slot._thumbWatchToken = (slot._thumbWatchToken or 0) + 1
 for _,c in ipairs(slot._thumbConnections or {}) do c:Disconnect() end
 slot._thumbConnections = nil slot._thumbWatchFor = nil
end
local function watchThumb(slot, tool)
 if slot._thumbWatchFor == tool then return end
 stopThumbWatch(slot)
 slot._thumbWatchFor = tool
 local token = slot._thumbWatchToken
 local connections = {} slot._thumbConnections = connections
 local queued = false
 local function redraw()
  if queued then return end
  queued = true
  task.delay(.08,function()
   queued = false
   if slot._thumbWatchToken ~= token or slot.Tool ~= tool or not slot.Button.Parent then return end
   slot._noPicFor = nil slot._noPicLoadFor = nil
   drawSlotIcon(slot,tool)
  end)
 end
 local watched = setmetatable({}, {__mode="k"})
 local function part(d)
  if not d:IsA("BasePart") or watched[d] then return end
  watched[d] = true
  -- Temporary tool hiding must not rebuild an unchanged display copy or preload its assets.
  -- renderThumb reads thumbT, not raw Transparency, when SOPBaseT/ThumbShow is present.
  local displayedTransparency=thumbT(d)
  local function transparencyChanged()
   local value=thumbT(d)
   if value==displayedTransparency then return end
   displayedTransparency=value
   redraw()
  end
  table.insert(connections,d:GetPropertyChangedSignal("Transparency"):Connect(transparencyChanged))
  for _,property in ipairs({"Size","MeshId","TextureID","MeshContent","TextureContent"}) do
   pcall(function() table.insert(connections,d:GetPropertyChangedSignal(property):Connect(redraw)) end)
  end
  table.insert(connections,d:GetAttributeChangedSignal("SOPBaseT"):Connect(transparencyChanged))
  table.insert(connections,d:GetAttributeChangedSignal("ThumbShow"):Connect(transparencyChanged))
 end
 for _,d in ipairs(tool:GetDescendants()) do part(d) end
 table.insert(connections,tool.DescendantAdded:Connect(function(d) part(d) redraw() end))
 table.insert(connections,tool.DescendantRemoving:Connect(redraw))
 local flags = setmetatable({}, {__mode="k"})
 local function flag(v)
  if v.Name == "ItemIcon3DNov12" and v:IsA("BoolValue") and not flags[v] then
   flags[v] = true table.insert(connections,v.Changed:Connect(redraw)) redraw()
  end
 end
 local v = ReplicatedStorage:FindFirstChild("ItemIcon3DNov12")
 if v then flag(v) end
 table.insert(connections,ReplicatedStorage.ChildAdded:Connect(flag))
end
drawSlotIcon = function(slot, tool)
 watchThumb(slot,tool)
	local view = slot.View
	if not ICON_3D then
		-- v326: 2D only: size the picture's box for the item's shape (no 3D copy of the tool is made)
		local frac, c = THUMB_FRAC, THUMB_C
		if COMPACT_2D[itemIdOf(tool) or ""] then frac, c = THUMB_FRAC_COMPACT, THUMB_C_COMPACT end
		local box, at = UDim2.fromScale(frac, frac), UDim2.fromScale(c, c)
		if view.Size ~= box then view.Size = box end
		if view.Position ~= at then view.Position = at end
		if slot.Fallback then slot.Fallback.Size = box slot.Fallback.Position = at end
		if slot.Tile then slot.Tile.Size = UDim2.fromScale(frac * 0.82, frac * 0.82) slot.Tile.Position = at end
		if slot.PicShadow then
			slot.PicShadow.Size = UDim2.fromScale(frac * SHADOW_GROW, frac * SHADOW_GROW)
			slot.PicShadow.Position = UDim2.new(c, SHADOW_DX, c, SHADOW_DY)
		end
		-- (the slot's item + box shape, kept on the placeholder as before: tests and tools read them there)
		view:SetAttribute("SOPThumbFor", tool.Name)
		view:SetAttribute("SOPThumbCompact", COMPACT_2D[itemIdOf(tool) or ""] == true)
		view:SetAttribute("SOPThumbVisible", 0)
		slot._thumbVis = false
		slot._drawnAt = os.clock()
		-- Nov 8 (job B): an item with no picture of its own (the Nov 7 Lily Pad, Paper Glider, Bubble Shield, Short Dash) showed
		-- only a coloured initial-letter tile ("L", "P", "B", "S"). It now gets ONE still 3D drawing of the tool (renderThumb, the
		-- same framing the 3D icons used), made once when the tool lands in the slot: no per-frame work, ICON_3D stays off.
		pcall(function()
			local vf = slot._noPicView
			if wants3DStill(tool) then
				if not vf then
					vf = mk("ViewportFrame", {
						Name = "NoPicThumb", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
						Ambient = Color3.fromRGB(215, 215, 215), LightColor = Color3.fromRGB(255, 255, 255),
						LightDirection = Vector3.new(-1.0, -2.0, 3.0), ZIndex = 5, Visible = false, Parent = view.Parent,
					})
					slot._noPicView = vf
				end
				vf.Size, vf.Position = box, at
				if slot._noPicFor ~= tool then
					local okT, shows = pcall(renderThumb, vf, tool)
     vf:SetAttribute("SOPThumbError", not okT and tostring(shows) or nil)
					slot._noPicFor = (okT and shows) and tool or nil
				end
				vf.Visible = slot._noPicFor == tool
				if icon3DNov12() and slot._noPicLoadFor ~= tool then
					-- Nov 12: redo the still drawing once the mesh is downloaded (and retry if it did not show)
					slot._noPicLoadFor = tool
     slot._thumbLoadToken = (slot._thumbLoadToken or 0) + 1
     local loadToken = slot._thumbLoadToken
					task.spawn(function()
						pcall(function() game:GetService("ContentProvider"):PreloadAsync({ tool }) end)
						for _ = 1, 8 do
							if slot.Tool ~= tool or not vf.Parent or slot._thumbLoadToken ~= loadToken then return end
							local okT, shows = pcall(renderThumb, vf, tool)
							slot._noPicFor = (okT and shows) and tool or nil
							vf.Visible = slot._noPicFor == tool
							if applyLayer then applyLayer(slot) end
							if slot._noPicFor == tool then return end
							task.wait(0.5)
						end
					end)
				end
			elseif vf then
				vf.Visible = false
				vf:ClearAllChildren()
				slot._noPicFor = nil
			end
		end)
		if applyLayer then applyLayer(slot) end
		return true
	end
	local okR, vis = pcall(renderThumb, view, tool)
	-- v309: the copy is in and has parts you can see (what the cover waits for before it may lift)
	local hasModel = view:FindFirstChildOfClass("Model") ~= nil and (view:GetAttribute("SOPThumbVisible") or 0) > 0
	local compact = view:GetAttribute("SOPThumbCompact") == true
	local frac, c = THUMB_FRAC, THUMB_C
	if compact then frac, c = THUMB_FRAC_COMPACT, THUMB_C_COMPACT end
	view.Size = UDim2.fromScale(frac, frac)
	view.Position = UDim2.fromScale(c, c)
	if slot.Fallback then
		slot.Fallback.Size = UDim2.fromScale(frac, frac)
		slot.Fallback.Position = UDim2.fromScale(c, c)
	end
	if slot.Tile then -- v309
		slot.Tile.Size = UDim2.fromScale(frac * 0.82, frac * 0.82)
		slot.Tile.Position = UDim2.fromScale(c, c)
	end
	if slot.PicShadow then -- v310: the 2D picture's silhouette sits exactly where the 3D one does
		slot.PicShadow.Size = UDim2.fromScale(frac * SHADOW_GROW, frac * SHADOW_GROW)
		slot.PicShadow.Position = UDim2.new(c, SHADOW_DX, c, SHADOW_DY)
	end
	-- v309: a fresh copy has to draw before the cover may lift
	slot._thumbVis = hasModel
	slot._readyTicks, slot._readyAt = 0, nil
	-- v310: a fresh copy is a new drawing the real client may take a few frames to show: the 2D picture covers again (same
	-- frame) and stays at least REDRAW_HOLD_S after the latest re-draw before it crossfades back
	slot._drawnAt = os.clock()
	-- v312: no re-cover: a slot past its 2D phase is not re-drawn at all (see canRedraw), so nothing flicks back to 2D
	if applyLayer then applyLayer(slot) end
	local sh = slot.Shadow
	if sh then
		sh.Size = UDim2.fromScale(frac * SHADOW_GROW, frac * SHADOW_GROW)
		sh.Position = UDim2.new(c, SHADOW_DX, c, SHADOW_DY)
		sh:ClearAllChildren()
		pcall(function()
			local m = view:FindFirstChildOfClass("Model")
			local cam = view:FindFirstChildOfClass("Camera")
			if m and cam then
				m:Clone().Parent = sh
				local c2 = mk("Camera", { Parent = sh })
				c2.FieldOfView = cam.FieldOfView
				c2.CFrame = cam.CFrame
				sh.CurrentCamera = c2
			end
		end)
	end
	return okR and vis
end

-- v308: are this tool's visible 3D pieces downloaded yet? (MeshPart meshes load on first use; until then the icon is blank)
-- "loading" = at least one is being fetched right now, "done" = all fetched, "unknown" otherwise (not asked for yet, failed,
-- or no fetch status on this client).
-- v309: the textures count too (a mesh drawn before its texture is in is the grey frame seen at the hand-off): MeshPart
-- MeshId + TextureID, a SpecialMesh's MeshId + TextureId, Decal / Texture pictures.
local ContentProvider = game:GetService("ContentProvider")
local function thumbAssetIds(tool)
	local ids = {}
	local function add(id) if type(id) == "string" and id ~= "" then table.insert(ids, id) end end
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and thumbT(d) < THUMB_HIDE_T then
			if d:IsA("MeshPart") then
				add(d.MeshId)
				pcall(function() add(d.TextureID) end)
			end
			for _, ch in ipairs(d:GetChildren()) do
				pcall(function()
					if ch:IsA("SpecialMesh") then add(ch.MeshId) add(ch.TextureId)
					elseif ch:IsA("Decal") or ch:IsA("Texture") then add(ch.Texture) end
				end)
			end
		end
	end
	return ids
end
local function meshState(tool)
	local okAll, st = pcall(function()
		local S = Enum.AssetFetchStatus
		local all = true
		for _, id in ipairs(thumbAssetIds(tool)) do
			local f = ContentProvider:GetAssetFetchStatus(id)
			if f == S.Loading then return "loading" end
			if f ~= S.Success then all = false end
		end
		return all and "done" or "unknown"
	end)
	return okAll and st or "unknown"
end
-- v308: the item's flat 2D icon (the same picture as its mobile ITEM button), "" if it has none
-- v310: the item's OWN picture (ITEM_PICS), never another item's: the mobile ACTION icons v308/v309 used (anchor, crosshair,
-- sword...) were per action, so several items showed a wrong picture. No picture of its own: "" (coloured initial tile).
local function fallbackImage(tool)
	local id = itemIdOf(tool)
	return (id and ITEM_PICS[id]) or ""
end
-- v310: every item's 2D picture, then every item's meshes, are fetched in the LOBBY, once per session (this script restarts
-- with every character / kit body), so a new item's picture and its 3D icon are cached before any round
-- v312: every item picture stays DRAWN from here on (2 px, nearly clear, bottom-left: never seen) so a slot that takes one shows
-- it in its first frame; each label's IsLoaded is the "picture is ready" signal. The Sword's picture is fetched first (GO).
local PIC_WARM = {}
do
	local strip = mk("Frame", { Name = "SOPPicWarm", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Parent = screenGui })
	for id, img in pairs(ITEM_PICS) do
		PIC_WARM[img] = mk("ImageLabel", { Name = id, Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1,
			Image = img, ImageTransparency = 0.98, ZIndex = 1, Parent = strip })
	end
end
-- v310: every item's 2D picture, then every item's meshes, are fetched in the LOBBY, once per session (this script restarts
-- with every character / kit body), so a new item's picture and its 3D icon are cached before any round
do
	local PRE = sharedTable("SOPV310Preload")
	if not PRE.started then
		PRE.started = true
		task.spawn(function()
			local t0 = os.clock()
			local pics, meshes = {}, {}
			for _, img in pairs(ITEM_PICS) do if img ~= ITEM_PICS.SpringGlove then table.insert(pics, img) end end
			-- v395 (playtest bug: 27 "Asset type does not match" errors on every join): a bare id string is fetched as an IMAGE,
			-- so each list's first id (the mesh) went in as an image and failed. The mesh now goes in as a SpecialMesh (fetched as
			-- a mesh); the texture id after it stays a string (it is an image).
			for _, list in pairs(ITEM_MESHES) do
				for i, mid in ipairs(list) do
					if i == 1 then
						local okM, sm = pcall(function()
							local m = Instance.new("SpecialMesh")
							m.MeshType = Enum.MeshType.FileMesh
							m.MeshId = "rbxassetid://" .. mid
							return m
						end)
						if okM and sm then table.insert(meshes, sm) end
					else
						table.insert(meshes, "rbxassetid://" .. mid)
					end
				end
			end
			local okN = 0
			local function cb(_, st) if st == Enum.AssetFetchStatus.Success then okN += 1 end end
			pcall(function() ContentProvider:PreloadAsync({ ITEM_PICS.SpringGlove }, cb) end) -- v312: the starter first (GO); v360: the Spring Glove
			pcall(function() ContentProvider:PreloadAsync(pics, cb) end)
			PRE.pics = true
			PRE.picsOk = okN
			print(("[SOP] hotbar item pictures loaded: %d/%d in %.1f s"):format(okN, #pics + 1, os.clock() - t0)) -- v312: once a session
			pcall(function() ContentProvider:PreloadAsync(meshes) end)
			PRE.meshes = true
		end)
	end
end
-- v309: is a stand-in picture downloaded (else the coloured initial tile shows under it)
local function imageReady(img)
	if type(img) ~= "string" or img == "" then return false end
	local ok, f = pcall(function() return ContentProvider:GetAssetFetchStatus(img) end)
	if not ok or f == nil then return true end -- no fetch status on this client: trust the picture
	return f == Enum.AssetFetchStatus.Success
end
-- v310: is the slot's 2D picture on screen (its ImageLabel reports it loaded, or the picture is fetched)
local function picLoaded(img)
	if type(img) ~= "string" or img == "" then return false end
	-- v312: the always-drawn copy's IsLoaded (the real client's own "this picture draws" word); a client without IsLoaded
	-- falls back to the fetch status
	local w = PIC_WARM[img]
	if w then
		local ok, loaded = pcall(function() return w.IsLoaded end)
		if ok and type(loaded) == "boolean" then return loaded end
	end
	return imageReady(img)
end
local function picShown(slot)
	local fb = slot.Fallback
	if not fb or fb.Image == "" then return false end
	return picLoaded(fb.Image)
end
-- v310: the 2D layer at opacity `a` (1 = the 2D picture over a cover in the slot's fill, 0 = only the 3D icon). The 3D icon and
-- its silhouette ALWAYS draw underneath (never hidden), so the crossfade never shows an empty slot.
local function setLayer2D(slot, a)
	local cv, fb, tile, ps = slot.Cover, slot.Fallback, slot.Tile, slot.PicShadow
	slot._alpha = a
	local on = a > 0.001
	local tr = 1 - a
	if cv then
		local cvOn = on and ICON_3D -- v326: the cover only hid the 3D icon drawing underneath; 2D only = no cover
		if cv.Visible ~= cvOn then cv.Visible = cvOn end
		if cvOn then
			if cv.BackgroundColor3 ~= slot.Button.BackgroundColor3 then cv.BackgroundColor3 = slot.Button.BackgroundColor3 end
			if cv.BackgroundTransparency ~= tr then cv.BackgroundTransparency = tr end
		end
	end
	local img = slot._fbImage or ""
	if fb then
		if fb.Image ~= img then fb.Image = img end
		setPicRect(fb, img) -- v328
		local v = on and img ~= ""
		if fb.Visible ~= v then fb.Visible = v end
		if v and fb.ImageTransparency ~= tr then fb.ImageTransparency = tr end
	end
	if ps then
		if ps.Image ~= img then ps.Image = img end
		setPicRect(ps, img) -- v328
		local v = on and img ~= ""
		if ps.Visible ~= v then ps.Visible = v end
		local st = 1 - (1 - SHADOW_T) * a
		if v and ps.ImageTransparency ~= st then ps.ImageTransparency = st end
	end
	if icon3DNov12() and still3DShown(slot) then -- Nov 12: the real 3D drawing is up: no old 2D picture under it
		if fb and fb.Visible then fb.Visible = false end
		if ps and ps.Visible then ps.Visible = false end
	end
	if tile then
		local fixOn = bugfixNov11()
		local t = on and (img == "" or slot._picFailed == true or (fixOn and slot._pending == true)) -- v312: the letter tile only for no picture / a failed one (Nov 11 bugfix 2: or while it loads)
		if t and not fixOn and slot._noPicView and slot._noPicView.Visible and slot._noPicFor == slot.Tool then t = false end -- Nov 8: its 3D drawing shows instead
		if t and icon3DNov12() and still3DShown(slot) then t = false end -- Nov 12: never the letter tile for a new-model item (blank for the moment its mesh loads)
		if fixOn and slot._noPicView and slot._noPicView.ZIndex ~= 8 then slot._noPicView.ZIndex = 8 end -- Nov 11 bugfix 2: the 3D drawing over the tile
		if tile.Visible ~= t then tile.Visible = t end
		if t then
			if tile.BackgroundTransparency ~= tr then tile.BackgroundTransparency = tr end
			local tl = tile:FindFirstChild("Initial")
			if tl and tl.TextTransparency ~= tr then tl.TextTransparency = tr end
			for _, s in ipairs(tile:GetDescendants()) do
				if s:IsA("UIStroke") and s.Transparency ~= tr then s.Transparency = tr end
			end
		end
	end
	if ICON_3D then
		if not slot.View.Visible then slot.View.Visible = true end
		if slot.Shadow and not slot.Shadow.Visible then slot.Shadow.Visible = true end
	end
end
-- (v309 name kept: true = the 2D layer fully up, false = 3D only)
local function setCover(slot, on) setLayer2D(slot, on and 1 or 0) end
-- v309: a tool just landed in this slot: the stand-in goes up NOW (same frame)
-- v310: for EVERY tool, already-shown items too (2D first, then a crossfade; never both hidden)
local DROP_MONOGRAMS = { -- temporary icon fallback only; the names, tool grants and art refs are unchanged
	["Bonk Hammer"] = "BH",
	["Boom Blaster"] = "BB",
	["Punch Glove Gun"] = "PG",
	["Thunder Staff"] = "TS",
	["Stomp Boots"] = "SB",
	["Rocket Dash"] = "RD",
	["Grapple Hook"] = "GH",
	["Bounce Pad"] = "BP",
	["Blink Crystal"] = "BC",
	["Banana Peel"] = "BN",
	["Snap Trap"] = "ST",
	["Spring Mine"] = "SM",
	["Fake Item Box"] = "FB",
	["Giant Potion"] = "GP",
	["Tornado Fan"] = "TF",
}
local function startStandIn(slot, tool)
	slot._arrivedAt = os.clock()
	slot._meshesIn = false
	slot._preloaded = false
	slot._readyTicks, slot._readyAt = 0, nil
	slot._phase = "2d"
	slot._holdUntil = slot._arrivedAt + STANDIN_MIN_S
	slot._fbImage = fallbackImage(tool)
	slot._pending = true -- v312: not shown until its picture is ready (tryReveal)
	slot._picFailed = false
	slot._nextPicRetry = nil
	slot._picOk = false
	slot._stay2D = (not ICON_3D) or STAY_2D[itemIdOf(tool) or ""] == true -- v326: every item stays 2D
	if slot.Tile then
		local okI, nm, _, c2 = pcall(itemInfo, tool)
		local mono = DROP_MONOGRAMS[tool.Name]
		local letter = mono or string.upper(string.sub(tostring(okI and nm or tool.Name), 1, 1))
		local tl = slot.Tile:FindFirstChild("Initial")
		if tl and tl.Text ~= letter then tl.Text = letter end
		local cc = (okI and typeof(c2) == "Color3") and c2 or BLUE
		slot.Tile.BackgroundColor3 = mono and INK:Lerp(cc, 0.26) or cc
	end
	setLayer2D(slot, 1)
	task.spawn(function()
		pcall(function() ContentProvider:PreloadAsync({ tool }) end)
		if slot.Tool == tool then slot._preloaded = true end
	end)
end
-- v310: the slot's 2D picture holds while the tool is new (at least STANDIN_MIN_S, or REDRAW_HOLD_S after a re-draw) and
-- until its meshes are in and its 3D copy has visible parts; then it crossfades out over FADE_S. With no visible 3D copy, or
-- meshes still downloading, the 2D picture simply stays (never fades to an empty slot).
local function updateFallback(slot, tick)
	if not slot.Fallback then return end
	if not slot.Tool then
		slot._phase = nil
		setLayer2D(slot, 0)
		return
	end
	local now = os.clock()
	local ph = slot._phase or "3d"
	if ph == "2d" then
		if slot._stay2D then setLayer2D(slot, 1) return end -- v312
		local held = now >= (slot._holdUntil or 0)
		local ready = false
		if held and slot._thumbVis == true then
			local ms = meshState(slot.Tool)
			-- (still downloading = the 3D copy cannot draw yet: the 2D picture stays, however long; an unknown / failed fetch
			-- state gives way once the tool's preload is done, or after FALLBACK_MAX_S)
			ready = ms == "done" or (ms ~= "loading" and (slot._preloaded == true or (now - (slot._arrivedAt or now)) >= FALLBACK_MAX_S))
		end
		if ready then
			slot._phase = "fade"
			slot._fadeAt = now
			ph = "fade"
		else
			setLayer2D(slot, 1)
			return
		end
	end
	if ph == "fade" then
		local a = 1 - (now - (slot._fadeAt or now)) / FADE_S
		if a <= 0 then
			slot._phase = "3d"
			slot._meshesIn = true
			THUMB_SEEN[slot.Tool.Name] = true
			setLayer2D(slot, 0)
		else
			setLayer2D(slot, math.min(1, a))
		end
		return
	end
	if (slot._alpha or 0) ~= 0 then setLayer2D(slot, 0) end
end
applyLayer = function(slot) updateFallback(slot) end
-- v312: a 3D icon is only (re)drawn while the 2D picture still covers it (or when it shows nothing at all)
-- A slow PNG isn't permanently missing. Check only timed-out slots, at most once per 0.4 s.
-- Once ready, replace the stand-in in place: no new pop, equip, load request or input change.
local function recoverLateArt(slot)
	if not slot._stay2D then return end
	local now = os.clock()
	if now < (slot._nextPicRetry or 0) then return end
	slot._nextPicRetry = now + 0.4
	if picLoaded(slot._fbImage) then
		slot._picFailed, slot._picOk, slot._nextPicRetry = false, true, nil
		setLayer2D(slot, 1)
	end
end
local function canRedraw(slot)
	return slot._phase == "2d" or slot._phase == nil or slot._thumbVis ~= true
end
local applyEquipped, updateUses -- v310 (defined with the per-frame update below)
local isHeld -- v312 (defined with the hand watch below)
-- v312: a slot with a new tool becomes visible - picture, count and highlight in the same update - only once its picture is
-- loaded (or has no picture of its own / failed after PIC_FAIL_S: the initial tile); until then the bar keeps its layout
local function tryReveal(slot)
	if not slot.Tool then return false end
	if not slot._pending then
		if not slot.Button.Visible then slot.Button.Visible = true end
		return true
	end
	local img = slot._fbImage or ""
	local now = os.clock()
	local ready = img == "" or picLoaded(img)
	if not ready and now - (slot._arrivedAt or now) >= PIC_FAIL_S then
		ready = true
		slot._picFailed = true
	end
	if not ready then
		if bugfixNov11() then -- v(Nov 11 bugfix 2): no gap in the bar: the slot shows its initial tile while the picture loads
			setLayer2D(slot, 1)
			if not slot.Button.Visible then slot.Button.Visible = true end
			return false
		end
		if slot.Button.Visible then slot.Button.Visible = false end
		return false
	end
	slot._pending = false
	slot._picOk = not slot._picFailed and img ~= ""
	slot._shownAt = now
	slot._holdUntil = math.max(slot._holdUntil or 0, now + STANDIN_MIN_S) -- the 2D picture's time counts from when it shows
	setLayer2D(slot, 1)
	if applyEquipped then applyEquipped(slot, true) end
	if updateUses then updateUses(slot) end
	slot.Button.Visible = true
	return true
end
-- v310: does the slot show a picture right now (2D picture / initial tile up, or the 3D copy showing)?
local function slotHasPicture(slot)
	if not slot.Tool then return false end
	if still3DShown(slot) then return true end
	local a = slot._alpha or 0
	if a > 0.001 then
		if slot.Tile and slot.Tile.Visible then return true end
		if slot._picOk then return true end -- v312: shown with its loaded picture (the always-drawn copy keeps it drawn)
		if picShown(slot) then return true end
		if a < 0.999 and slot._thumbVis == true then return true end
		return false
	end
	return slot._thumbVis == true
end

-- ===== NEXT ITEM TIMER (v193) =====
-- the owner 11:19 AM Oct 12: "during rounds ... a timer somewhere that shows every player their next item in the seconds".
-- A small pill docked right above the hotbar: gift icon + "NEXT ITEM IN" + big seconds + a bar that fills over the interval.
-- Last 3 s: the number turns gold and pops each second, the gift wiggles. At 0 it just resets (v265: the "NEW ITEM!" flash is off).
-- Sync: RoundSystem sets player attribute SOPNextItemAt = server time of this player's next give (nil = not getting items);
-- the pill counts to it with workspace:GetServerTimeNow(), so it hits 0 when the server gives, with no drift.
-- Shown only mid-round while alive (attribute set + InRound); this gui is destroyed on death like the hotbar.
-- Docking: it sits above the hotbar and glides up over anything else in that column (hover tooltip, inventory arrow,
-- kit water/air meter, item name card) so it never covers them; hidden while the inventory panel is open.
local NI_ATTR = "SOPNextItemAt"
-- v307 (real Roblox app, v306: big yellow number, a tiny lowered "s", a smaller label, all in a see-through dark box): ONE
-- line of text, one size, one colour - "NEXT ITEM 6s" - in the game's own look (white box, thick black outline, FredokaOne,
-- like the hotbar slots), small and centred right above the hotbar; the thin fill along its bottom edge stays.
local NI_W, NI_H = 170, 32
local NI_TEXT = 17 -- every character of the line, one size
local NI_GAP = 8
local NI_INTERVAL = 10 -- bar length (RoundSystem ITEM_INTERVAL); the deadline itself always comes from the server
local NI_MAX_ITEMS = 6 -- v307: ItemCap.MAX (the server's cap is 6 items, the starter Sword not counted; v306 still said 20)
local NI_GOLD = Color3.fromRGB(243, 201, 131)
local NI_FULL = Color3.fromRGB(190, 206, 220)
local NI_URGENT = NI_GOLD -- last 3 s: the whole line turns red (one colour, no size change)
local NI_POP_T = 0.6

local niPill = mk("Frame", {
	Name = "NextItemTimer",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -76),
	Size = UDim2.fromOffset(NI_W, NI_H),
	BackgroundColor3 = SLOT_INK,
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 40,
	Parent = screenGui,
})
corner(niPill, 10)
local niStroke = stroke(niPill, 1.5, OUTLINE, 0) -- the house outline (same as a hotbar slot)
local niScale = mk("UIScale", { Name = "NiScale", Scale = 1, Parent = niPill })
local niFlash = mk("Frame", {
	Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NI_GOLD, BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 41, Parent = niPill,
})
corner(niFlash, 10)
-- gift icon (built from frames: gold box + lid, red ribbon + bow, ink edges) so it reads on the white box
local niGift = mk("Frame", {
	Name = "Gift", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(18, 15), Size = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 1, ZIndex = 42, Parent = niPill,
})
local function niPart(name, x, y, w, h, col, r, rot)
	local f = mk("Frame", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col,
		BorderSizePixel = 0, Rotation = rot or 0, ZIndex = 43, Parent = niGift })
	if r then corner(f, r) end
	return f
end
local niBox = niPart("Box", 2, 9, 16, 11, GOLD, 3)
local niLid = niPart("Lid", 0, 5, 20, 6, GOLD, 2)
stroke(niBox, 1.5, INK, 0)
stroke(niLid, 1.5, INK, 0)
local niRibbon = niPart("Ribbon", 8, 5, 4, 15, RED)
local niBowL = niPart("BowL", 3, 0, 7, 6, RED, 3, -25)
local niBowR = niPart("BowR", 10, 0, 7, 6, RED, 3, 25)
-- the one line: "NEXT ITEM 6s" (or "BAG FULL"), centred in the room right of the gift
local niLabel = mk("TextLabel", {
	Name = "Label", Position = UDim2.fromOffset(31, 2), Size = UDim2.fromOffset(NI_W - 37, NI_H - 8), BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne, Text = "NEXT ITEM", TextColor3 = NI_INK, TextSize = NI_TEXT,
	TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 42, Parent = niPill,
})
-- Num / Sec: kept (hidden) so older checks can still read the seconds; the line above is what shows
local niNum = mk("TextLabel", {
	Name = "Num", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(NI_W - 20, 15), Size = UDim2.fromOffset(30, 24),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "10", TextColor3 = INK, TextSize = NI_TEXT,
	TextTransparency = 1, Visible = false, ZIndex = 42, Parent = niPill,
})
local niNumScale = mk("UIScale", { Scale = 1, Parent = niNum })
local niSec = mk("TextLabel", {
	Name = "Sec", Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "s",
	TextColor3 = INK, TextSize = NI_TEXT, TextTransparency = 1, Visible = false, ZIndex = 42, Parent = niPill,
})
local niTrack = mk("Frame", {
	Name = "Track", Position = UDim2.fromOffset(12, NI_H - 6), Size = UDim2.fromOffset(NI_W - 24, 3), BackgroundColor3 = NI_INK,
	BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 42, Parent = niPill,
})
corner(niTrack, 2)
local niFill = mk("Frame", {
	Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = OUTLINE, BorderSizePixel = 0, ZIndex = 43, Parent = niTrack,
})
corner(niFill, 2)
local niPop = mk("TextLabel", {
	Name = "Pop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(NI_W * 0.5 + 12, 14), Size = UDim2.fromOffset(NI_W - 36, NI_H - 8),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "NEW ITEM", TextColor3 = NI_INK, TextSize = NI_TEXT,
	Visible = false, ZIndex = 44, Parent = niPill,
})

local niState = { shown = false, showAt = 0, curAt = nil, poppedFor = nil, popAt = -100, popFull = false, y = nil, mode = "hidden", sec = nil }
local function niToolCount()
	-- v307: counted the way the server's ItemCap counts: the starter Sword (SOPStarter) is not one of the 6
	local n = 0
	for _, c in ipairs({ player:FindFirstChild("Backpack"), character }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") and not t:GetAttribute("SOPStarter") then n += 1 end end end
	end
	return n
end
local function niHudScale()
	-- DeviceLayout puts a DeviceScale UIScale on the hotbar (phone ~0.7); the pill follows it, but stays readable on phones
	local sc = hotbarContainer:FindFirstChild("DeviceScale")
	local s = (sc and sc:IsA("UIScale") and sc.Scale) or 1
	return math.clamp(s, 0.82, 1.25)
end
local function niRect(g)
	if not g or not g.Visible then return nil end
	local ok, p, s = pcall(function() return g.AbsolutePosition, g.AbsoluteSize end)
	if not ok or not p or s.X <= 0 or s.Y <= 0 then return nil end
	return p, s
end
-- everything that lives in the pill's column; the pill docks above whichever of them overlaps it
local function niBlockers()
	local list = { tooltip } -- v307: the "^" button lives on the hotbar's top-right corner now, never in this column
	if hotbarContainer.Visible then table.insert(list, hotbarContainer) end
	local ka = playerGui:FindFirstChild("KitAbilityUI")
	if ka and ka.Enabled ~= false then
		for _, n in ipairs({ "WaterMeter", "AirMeter" }) do local m = ka:FindFirstChild(n) if m then table.insert(list, m) end end
	end
	local note = playerGui:FindFirstChild("SOPItemNote")
	local hint = note and note:FindFirstChild("ItemHint")
	if hint and (hint.BackgroundTransparency < 0.95) then table.insert(list, hint) end
	local v2gui = playerGui:FindFirstChild("SOPItemsV2") -- v286: the ammo bar docks on the hotbar; this pill docks above it
	local ammo = v2gui and v2gui:FindFirstChild("Pips")
	if ammo and ammo.Visible then table.insert(list, ammo) end
	return list
end
-- where the pill's bottom edge goes (absolute Y) for a pill of abs size w x h centred at cx
local function niDockBottom(cx, w, h)
	local hp, hs = hotbarContainer.AbsolutePosition, hotbarContainer.AbsoluteSize
	local bottom = hp.Y - NI_GAP * (hs.Y / Config.SlotSize)
	local blockers = niBlockers()
	for _ = 1, 6 do
		local moved = false
		for _, b in ipairs(blockers) do
			local p, s = niRect(b)
			if p and p.X < cx + w * 0.5 + 4 and p.X + s.X > cx - w * 0.5 - 4 and p.Y < bottom and p.Y + s.Y > bottom - h then
				bottom = p.Y - NI_GAP
				moved = true
			end
		end
		if not moved then break end
	end
	local top = screenGui.AbsolutePosition.Y
	return math.max(bottom, top + h + 64)
end

local function niHide()
	if niState.shown then niPill.Visible = false end
	niState.shown = false
	niState.mode = "hidden"
end
local placeToggle -- v307 (defined with the slot loop below)
-- v326 (lag fix): the pill writes a property only when its value changes (it rewrote ~25 every frame), counts your items at
-- most 5x a second, and works out its docking spot (which reads the layout of everything in its column) at most 10x a second;
-- the "^" button is placed by the slot loop, and only while it shows (this ran it every frame too)
local function setp(o, k, v) if o[k] ~= v then o[k] = v end end
local niCountAt, niCountV = -1, 0
local function niToolCountSoft()
	local t = os.clock()
	if t - niCountAt >= 0.2 then niCountAt = t niCountV = niToolCount() end
	return niCountV
end
local niDockAt, niDockV = -1, nil
local function niUpdate(dt)
	local now = os.clock()
	local at = player:GetAttribute(NI_ATTR)
	local serverNow = workspace:GetServerTimeNow()
	-- a new give cycle arrived before our own countdown reached 0 (clock a hair behind): still pop for the one that landed
	if niState.curAt and at ~= niState.curAt then
		if niState.poppedFor ~= niState.curAt and type(at) == "number" and niState.curAt - serverNow < 1 then
			niState.poppedFor = niState.curAt
			niState.popFull = niToolCount() >= NI_MAX_ITEMS
			niState.popAt = -100 -- v265 (the owner: getting an item shows NOTHING): no "NEW ITEM!" flash, the countdown just restarts
		end
	end
	niState.curAt = type(at) == "number" and at or nil
	local alive = humanoid.Parent ~= nil and humanoid.Health > 0
	if type(at) ~= "number" or player:GetAttribute("InRound") ~= true or not alive or (at - serverNow) < -3 or invContainer.Visible then
		niHide()
		return
	end
	local r = at - serverNow
	if r <= 0 and niState.poppedFor ~= at then
		niState.poppedFor = at
		niState.popFull = niToolCount() >= NI_MAX_ITEMS
		niState.popAt = -100 -- v265 (the owner: getting an item shows NOTHING): no "NEW ITEM!" flash, the countdown just restarts
	end
	if not niState.shown then
		niState.shown = true
		niState.showAt = now
		niState.y = nil
		-- v309 (real client: the first frame drew the text tiny): the pill is made visible only at the end of this update,
		-- after its text, size, colour and spot are final
	end
	local s = niHudScale()
	local pt = now - niState.popAt
	local popping = pt >= 0 and pt < NI_POP_T
	local full = niToolCountSoft() >= NI_MAX_ITEMS
	-- v299 (real client: the pill read "-0s"): ceil of a tiny negative is -0 and tostring(-0) is "-0"; + 0 turns -0 into 0
	local sec = math.clamp(math.ceil(r - 1e-6), 0, 99) + 0
	local urgent = (not popping) and r > 0 and r <= 3
	local ph = sec - r -- 0 right when the number ticks down
	-- scale: pop-in when it first shows, a bump on "NEW ITEM!"
	local appear = math.clamp((now - niState.showAt) / 0.22, 0, 1)
	local back = 1 + 2.2 * (appear - 1) ^ 3 + 1.2 * (appear - 1) ^ 2 -- easeOutBack 0->1
	local bump = popping and (0.14 * math.sin(math.pi * math.clamp(pt / 0.3, 0, 1))) or 0
	-- v307: the last 3 ticks give the whole box a small bump (the one line never changes size)
	local tick = (urgent and ph < 0.25 and not calmFx()) and (0.08 * (1 - ph / 0.25)) or 0
	-- v309: no 60% pop-in on the first frame (that was the tiny-text frame on the real client); full size from frame 1
	setp(niScale, "Scale", s * (1 + bump + tick))
	-- text
	setp(niPop, "Visible", popping)
	setp(niLabel, "Visible", not popping)
	setp(niNum, "Visible", false) -- v307: the seconds live in the one line (Num / Sec stay hidden)
	setp(niSec, "Visible", false)
	if popping then
		setp(niPop, "Text", niState.popFull and "BAG FULL" or "NEW ITEM")
		setp(niPop, "TextColor3", niState.popFull and NI_FULL or NI_INK)
		setp(niFlash, "BackgroundColor3", niState.popFull and NI_FULL or NI_GOLD)
		setp(niFlash, "BackgroundTransparency", 0.6 + 0.4 * math.clamp(pt / NI_POP_T, 0, 1))
	else
		setp(niFlash, "BackgroundTransparency", 1)
		-- a full bag (6) skips gives until you use one: say so instead of counting to an item that will not come
		setp(niNum, "Text", tostring(math.max(0, sec) + 0)) -- (v299: never "-0")
		local secTxt = niNum.Text
		local line = full and "BAG FULL" or ("NEXT ITEM " .. secTxt .. "s") -- v307: one line, one size, one colour
		setp(niLabel, "Text", line)
		local col = full and NI_FULL or (urgent and NI_URGENT or NI_INK)
		setp(niLabel, "TextColor3", col)
		setp(niLabel, "TextSize", NI_TEXT)
		setp(niNum, "TextColor3", col)
		setp(niNumScale, "Scale", 1)
	end
	niState.sec = sec
	niState.mode = popping and (niState.popFull and "full-pop" or "pop") or (urgent and "urgent" or "normal")
	-- bar fills 0 -> 100% over the interval (stays full through the pop)
	-- Nov 8 (items every 5 s): the bar's length is this give's own wait (read when the deadline changes), not a fixed 10 s
	if niState.spanFor ~= at then niState.spanFor = at niState.span = math.clamp(math.floor(r + 0.5), 1, NI_INTERVAL) end
	local frac = popping and 1 or math.clamp(1 - r / (niState.span or NI_INTERVAL), 0, 1)
	setp(niFill, "Size", UDim2.fromScale(frac, 1))
	setp(niFill, "BackgroundColor3", (popping or urgent) and NI_URGENT or (full and NI_FULL or OUTLINE))
	setp(niStroke, "Color", OUTLINE) -- v307: always the house's thick black outline
	setp(niStroke, "Transparency", 0)
	-- gift: wiggles on each of the last 3 ticks, hops when the item lands
	local rot, hop = 0, 0
	if urgent and ph < 0.4 then rot = math.sin(ph * 42) * 16 * (1 - ph / 0.4) end
	if popping then hop = -5 * math.sin(math.pi * math.clamp(pt / 0.3, 0, 1)) end
	setp(niGift, "Rotation", rot)
	setp(niGift, "Position", UDim2.fromOffset(18, 15 + hop))
	local ribbonCol = (popping or urgent) and NI_GOLD or Color3.fromRGB(154, 204, 242)
	setp(niRibbon, "BackgroundColor3", ribbonCol)
	setp(niBowL, "BackgroundColor3", ribbonCol)
	setp(niBowR, "BackgroundColor3", ribbonCol)
	-- dock: centred over the hotbar, glides above whatever is in the way (v306: the ammo bar is gone, so this is now
	-- right on top of the hotbar: one small box)
	local sg = screenGui.AbsolutePosition
	local cx = sg.X + screenGui.AbsoluteSize.X * 0.5
	local w, h = NI_W * s, NI_H * s
	local target = niDockV
	if target == nil or now - niDockAt >= 0.1 or niState.y == nil then
		target = niDockBottom(cx, w, h)
		niDockV, niDockAt = target, now
	end
	if not niState.y then niState.y = target else niState.y += (target - niState.y) * math.clamp((dt or 0.016) * 16, 0, 1) end
	if math.abs(niState.y - target) < 0.5 then niState.y = target end
	if LOOKD then -- LookFixNov10d: on the screen's own centre line, the hotbar's axis (its Position is scale 0.5 too)
		setp(niPill, "Position", UDim2.new(0.5, 0, 0, math.floor(niState.y - sg.Y + 0.5)))
	else
		setp(niPill, "Position", UDim2.fromOffset(math.floor(cx - sg.X + 0.5), math.floor(niState.y - sg.Y + 0.5)))
	end
	if not niPill.Visible then niPill.Visible = true end -- v309: shown only now, fully laid out
end
local niConn = RunService.RenderStepped:Connect(function(dt)
	local ok, err = pcall(niUpdate, dt)
	if not ok then niHide() warn("[BackpackUI] v193 next-item timer: " .. tostring(err)) end
end)
humanoid.Died:Connect(function() if niConn then niConn:Disconnect() niConn = nil end end)

-- ===== SLOTS =====
local function createSlotUI(parentFrame, index, isHotbar)
	-- v272: white box + black outline (was a black see-through tile with a thin white edge)
	local button = mk("ImageButton", {
		Name = "Slot" .. index,
		BackgroundColor3 = SLOT_INK,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(Config.SlotSize, Config.SlotSize),
		AutoButtonColor = false,
		LayoutOrder = index,
		ZIndex = 3,
		Parent = parentFrame,
	})
	corner(button, SLOT_R)
	local st = stroke(button, 1.5, OUTLINE, 0)
	local pop = mk("UIScale", {Name = "Pop", Scale = 1, Parent = button}) -- gain pop / ready pop / equipped lift

	-- equipped highlight: the outline turns gold, the box goes pale gold, and a thin black line runs just outside the gold
	local ring = mk("Frame", {
		Name = "EquipRing",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 1, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
		Parent = button,
	})
	corner(ring, SLOT_R + 4)
	stroke(ring, 1.5, OUTLINE, 0)

	local view, shadow
	if ICON_3D then
		view = mk("ViewportFrame", {
			Name = "Thumb",
			Size = UDim2.fromScale(THUMB_FRAC, THUMB_FRAC), -- v328: centred 84% (v306-v327: upper-left)
			Position = UDim2.fromScale(THUMB_C, THUMB_C),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			-- v307: lit from the camera's side (v306's light came from behind the camera's view, so the faces you see were
			-- in shadow: thin / faint icons on the real client)
			Ambient = Color3.fromRGB(215, 215, 215),
			LightColor = Color3.fromRGB(255, 255, 255),
			LightDirection = Vector3.new(-1.0, -2.0, 3.0),
			ZIndex = 4,
			Parent = button,
		})
		-- v308: the icon's soft dark silhouette (same model, drawn black, a touch bigger + lower) under the icon
		shadow = mk("ViewportFrame", {
			Name = "ThumbShadow",
			Size = UDim2.fromScale(THUMB_FRAC * SHADOW_GROW, THUMB_FRAC * SHADOW_GROW),
			Position = UDim2.new(THUMB_C, SHADOW_DX, THUMB_C, SHADOW_DY),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ImageColor3 = Color3.fromRGB(0, 0, 0),
			ImageTransparency = SHADOW_T,
			Ambient = Color3.fromRGB(255, 255, 255),
			LightColor = Color3.fromRGB(255, 255, 255),
			ZIndex = 3, -- under the icon (4); the slot is a Sibling-ZIndex gui, so it still draws over the slot's white box
			Parent = button,
		})
	else
		-- v326: no 3D icon: a plain, never-shown placeholder keeps the slot's "Thumb" (sized like the icon box)
		view = mk("Frame", {
			Name = "Thumb",
			Size = UDim2.fromScale(THUMB_FRAC, THUMB_FRAC),
			Position = UDim2.fromScale(THUMB_C, THUMB_C),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 4,
			Parent = button,
		})
	end
	-- v308: 2D stand-in while a new tool's 3D pieces are still downloading (never a blank white slot)
	-- v309: over a cover (the slot's own fill, whole slot, rounded like it) so the 3D icon + silhouette can draw underneath
	-- before they show; a coloured tile with the item's initial stands in while the picture itself is not loaded
	local cover = mk("Frame", {
		Name = "IconCover",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = SLOT_INK,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
		Parent = button,
	})
	corner(cover, SLOT_R)
	local tile = mk("Frame", {
		Name = "IconTile",
		Size = UDim2.fromScale(THUMB_FRAC * 0.82, THUMB_FRAC * 0.82),
		Position = UDim2.fromScale(THUMB_C, THUMB_C),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = BLUE,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 6,
		Parent = button,
	})
	corner(tile, 10)
	stroke(tile, 2, INK, 0)
	local tileTxt = mk("TextLabel", {
		Name = "Initial",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextScaled = true,
		ZIndex = 7,
		Parent = tile,
	})
	mk("UIStroke", { Thickness = 2, Color = INK, Parent = tileTxt })
	mk("UIPadding", { PaddingTop = UDim.new(0.14, 0), PaddingBottom = UDim.new(0.14, 0), Parent = tileTxt })
	-- v310: the 2D picture's dark silhouette (same picture drawn black, a touch bigger + lower: matches ThumbShadow)
	local picShadow = mk("ImageLabel", {
		Name = "IconPicShadow",
		Size = UDim2.fromScale(THUMB_FRAC * SHADOW_GROW, THUMB_FRAC * SHADOW_GROW),
		Position = UDim2.new(THUMB_C, SHADOW_DX, THUMB_C, SHADOW_DY),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = "",
		ImageColor3 = Color3.fromRGB(0, 0, 0),
		ImageTransparency = SHADOW_T,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		ZIndex = 6,
		Parent = button,
	})
	local fallback = mk("ImageLabel", {
		Name = "IconFallback",
		Size = UDim2.fromScale(THUMB_FRAC, THUMB_FRAC),
		Position = UDim2.fromScale(THUMB_C, THUMB_C),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		ZIndex = 7,
		Parent = button,
	})

	-- Cooldown: a clockwise radial sweep (two clipped halves of a rounded dark fill, each turned by a hard-edged UIGradient)
	local cdOverlay = mk("Frame", {
		Name = "Cooldown",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
		Parent = button,
	})
	local sweep = mk("Frame", {Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8, Parent = cdOverlay})
	local SWEEP_T = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(0.501, 0), NumberSequenceKeypoint.new(1, 0),
	})
	local halves = {}
	for h = 1, 2 do
		local clip = mk("Frame", {
			Name = h == 1 and "Right" or "Left",
			Position = UDim2.fromScale(h == 1 and 0.5 or 0, 0),
			Size = UDim2.fromScale(0.5, 1),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 8,
			Parent = sweep,
		})
		local fill = mk("Frame", {
			Name = "Fill",
			Position = UDim2.fromScale(h == 1 and -1 or 0, 0),
			Size = UDim2.fromScale(2, 1),
			BackgroundColor3 = INK,
			BackgroundTransparency = 0.32,
			BorderSizePixel = 0,
			ZIndex = 8,
			Parent = clip,
		})
		corner(fill, SLOT_R)
		halves[h] = mk("UIGradient", {Transparency = SWEEP_T, Rotation = 0, Parent = fill})
	end

	-- seconds left, centred over the sweep
	local cdLabel = mk("TextLabel", {
		Name = "CooldownLabel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
		ZIndex = 9,
		Parent = button,
	})
	mk("UIStroke", {Thickness = 2.5, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = cdLabel})

	if isHotbar then
		mk("TextLabel", {
			Name = "Key",
			Position = UDim2.fromOffset(6, 3),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			Text = tostring(index),
			TextColor3 = Color3.fromRGB(244, 247, 250),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Visible = UserInputService.KeyboardEnabled == true, -- number keys only mean something with a keyboard
			ZIndex = 11, -- v328: over the (now centred, bigger) icon (v327: 5, under it)
			Parent = button,
		})
		-- Dark hotbar: a pale number reads on the empty tile; the ink edge keeps it legible over light art.
		local keyLbl = button:FindFirstChild("Key")
		if keyLbl then mk("UIStroke", { Name = "KeyEdge", Thickness = 1.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = keyLbl }) end
	end

	-- uses left: a small white box with a black outline, bottom-right inside the slot (v286 ammo lab: was a blue pill;
	-- the number + outline go red on the last use and at 0, the same state words as the ammo bar: SOPAmmoCore.state)
	-- v306: no box any more (BedWars style): a see-through holder in the corner, the "x3" text right-aligned on its bottom
	-- v307: bigger (20 px), thick black outline, sitting on the slot's bottom-right corner edge (its baseline 3 px into the
	-- slot's black outline, BedWars style) so the icon's box ends right above it
	local usesBadge = mk("Frame", {
		Name = "UsesBadge",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -USES_INSET_X, 1, -USES_INSET_Y), -- v308: inside the slot (v307: 1, -3, 1, 3 hung off the corner)
		Size = UDim2.fromOffset(46, USES_TEXT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
		Parent = button,
	})
	local usesLabel = mk("TextLabel", {
		Name = "Uses",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextSize = USES_TEXT,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 11,
		Parent = usesBadge,
	})
	local usesStroke = mk("UIStroke", {Name = "Ink", Thickness = USES_STROKE, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = usesLabel})

	local slotData = {Button = button, Stroke = st, View = view, Shadow = shadow, Fallback = fallback, PicShadow = picShadow, Cover = cover, Tile = tile, Cooldown = cdOverlay, CooldownLabel = cdLabel, Uses = usesLabel, UsesBadge = usesBadge, UsesStroke = usesStroke,
		Pop = pop, Ring = ring, SweepR = halves[1], SweepL = halves[2], Tool = nil, onCooldown = false}

	-- v274 (bug sweep): the hover fill tween is kept so the equip/unequip update can cancel it. A tween keeps writing
	-- BackgroundColor3 for its 0.15 s even after the 30 Hz update set the equipped fill, so a tap (which fakes
	-- MouseEnter on phones) or a quick click left an equipped slot on the hover tint, or an unequipped one pale gold.
	local function fillTo(col)
		if slotData.fillTween then slotData.fillTween:Cancel() end
		slotData.fillTween = TweenService:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundColor3 = col})
		slotData.fillTween:Play()
	end
	button.MouseEnter:Connect(function()
		fillTo(slotData.Ring.Visible and EQUIP_FILL or HOVER)
		if lastInputWasTouch() then return end -- v191: a tap fakes MouseEnter on phones; touch uses long-press below
		showTooltip(slotData)
	end)
	button.MouseLeave:Connect(function()
		fillTo(slotData.Ring.Visible and EQUIP_FILL or SLOT_INK)
		hideTooltip(slotData)
	end)
	-- v254 touch: press and HOLD a slot (0.35 s) to read what the item does; it hides when the finger lifts. A quick tap
	-- still equips / unequips as before; a hold that showed the card doesn't also equip on release.
	local HOLD_T = 0.35
 button.InputBegan:Connect(function(input)
  if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
  if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
   slotData.holdCancelled = nil
  end
		if input.UserInputType ~= Enum.UserInputType.Touch then return end
		slotData.holdTok = (slotData.holdTok or 0) + 1
		local tok = slotData.holdTok
		slotData.holdInput = input
		slotData.held = false
		task.delay(HOLD_T, function()
			if slotData.holdTok ~= tok or slotData.holdInput ~= input then return end
			slotData.held = true
			showTooltip(slotData)
		end)
	end)
	local function endHold(input)
		if slotData.holdInput == nil or input ~= slotData.holdInput then return end
		slotData.holdInput = nil
		slotData.holdTok = (slotData.holdTok or 0) + 1
		if slotData.held then
			hideTooltip(slotData)
			slotData.suppressClickUntil = os.clock() + 0.25
		end
		slotData.held = false
	end
 slotData.cancelHold = function()
  if slotData.holdInput or slotData.held then slotData.holdCancelled = true end
  slotData.holdInput = nil
  slotData.holdTok = (slotData.holdTok or 0) + 1
  slotData.held = false
 end
	button.InputEnded:Connect(endHold)
	UserInputService.InputEnded:Connect(endHold) -- (finger lifted off the slot)

	button.MouseButton1Click:Connect(function()
		-- v292 (bug lab): `held` too: when the button's click lands before the finger's InputEnded, a hold that showed the card
		-- also equipped / unequipped the item on release (suppressClickUntil was only set in InputEnded)
  if slotData.holdCancelled or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
		if slotData.held or (slotData.suppressClickUntil and os.clock() < slotData.suppressClickUntil) then return end -- v254: that was a hold
		if slotData.onCooldown then return end
		if slotData.Tool then
			if slotData.Tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(slotData.Tool)
			end
		end
	end)
	return slotData
end

local hotbarSlots = {}
local invSlots = {}
local function cancelSlotHolds()
 for _, list in ipairs({ hotbarSlots, invSlots }) do
  for _, slot in ipairs(list) do
   if slot.cancelHold then slot.cancelHold() end
  end
 end
 hideTooltip()
end
local holdFocusConnections = {
 UserInputService.WindowFocusReleased:Connect(cancelSlotHolds),
 UserInputService.TextBoxFocused:Connect(cancelSlotHolds),
 GuiService.MenuOpened:Connect(cancelSlotHolds),
}
screenGui.Destroying:Connect(function()
 cancelSlotHolds()
 for _, connection in ipairs(holdFocusConnections) do connection:Disconnect() end
end)
local cdActive = true -- v326: the 30 Hz slot overlay pass runs only while a cooldown may show (cooldown event, refresh, panel open)
local InventoryData = {}
local isInvOpen = false
local cooldowns = {}

for i = 1, Config.MaxHotbarSlots do
	hotbarSlots[i] = createSlotUI(hotbarContainer, i, true)
	hotbarSlots[i].Button.Visible = false
end

local function toggleInventory()
	isInvOpen = not isInvOpen
	toggleBtn.Text = isInvOpen and "v" or "^"
	cdActive = true -- v326
	if isInvOpen then
		invContainer.Visible = true
		local dps = invContainer:GetAttribute("DP_Scale") or 1 -- device fit (Tab)
		invScale.Scale = 0.9 * dps
		TweenService:Create(invScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = dps}):Play()
	else
		invContainer.Visible = false
		hideTooltip()
	end
end
toggleBtn.MouseButton1Click:Connect(toggleInventory)

-- v272: a subtle pop on the slot (item gained / cooldown ready); settles on the slot's resting scale (1, or the equipped lift)
local seenTools = setmetatable({}, {__mode = "k"})
local function popSlot(slot, from, t)
	local rest = slot.liftTarget or 1
	if calmFx() then slot.Pop.Scale = rest return end
	slot.Pop.Scale = from
	TweenService:Create(slot.Pop, TweenInfo.new(t or 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = rest}):Play()
end
-- v312: show the slot once its picture is ready (pop then)
local function revealSlot(slot)
	if tryReveal(slot) and slot._wantPop then
		slot._wantPop = nil
		popSlot(slot, 1.18, 0.34)
	end
end
local function anyPending()
	for _, s in ipairs(hotbarSlots) do if s.Tool and s._pending then return true end end
	return false
end
local function stopFillTween(slot) -- v274: a direct fill write must win over a hover tween still running
	if slot.fillTween then slot.fillTween:Cancel() slot.fillTween = nil end
end
local function applySlotVisual(slot, data)
	if data and data.Tool then
		local tool = data.Tool
		-- (v312: shown by revealSlot below, once its picture is ready)
		if slot.Tool ~= nil and slot.Tool ~= tool and slot.onCooldown then
			-- v274 (bug sweep): another tool slid into this slot (the old one was used up / moved). Its cooldown state is
			-- not the new tool's: without this the next update saw "was on cooldown, now not" and played the
			-- ready-again pop on a tool that never had a cooldown. The update re-reads the new tool's cooldown.
			slot.onCooldown = false
			slot.Cooldown.Visible = false
			slot.CooldownLabel.Visible = false
		end
		if slot.Tool ~= tool and not seenTools[tool] then
			seenTools[tool] = true
			slot._wantPop = true -- the item just appears in its slot with a little pop; no name, no card (v312: when it shows)
		end
		seenTools[tool] = true
		if slot._usesFor ~= tool then -- v326: the "xN" count follows the tool's own attribute changes (was re-read 30x a second)
			if slot._usesConn then slot._usesConn:Disconnect() end
			slot._usesFor = tool
			local okC, conn = pcall(function() -- (pcall: a tool stand-in without the signal never stops the hotbar; the 4x/s pass still updates the count)
				return tool.AttributeChanged:Connect(function(name)
					if slot.Tool == tool and (name == "Uses" or name == "MaxUses" or name == "UsedUp") and updateUses then updateUses(slot) end
				end)
			end)
			slot._usesConn = okC and conn or nil
		end
		slot.Tool = tool
		-- v307 (real client: one slot stayed blank, one showed a tiny dot): the icon used to be drawn ONCE per item name, so a
		-- tool whose parts had not all arrived yet (or that was mid-use) kept that first, empty / tiny drawing for good. It is
		-- now drawn per tool and re-drawn whenever the tool's parts change (count or which ones show; checked every 0.5 s).
		local sig = ICON_3D and thumbSig(tool) or "" -- v326: no 3D icon to re-draw: no part walk per refresh
		-- v310: a changed part set on the SAME tool re-draws here only if its icon shows nothing yet; otherwise the per-frame
		-- check re-draws it once the change has lasted REDRAW_DEBOUNCE_S (a part hidden for a moment mid-use: no re-draw)
		if slot._renderedTool ~= tool or (ICON_3D and slot._thumbSig ~= sig and slot._thumbVis ~= true and canRedraw(slot)) then
			local fresh = slot._renderedTool ~= tool
			if fresh then
				-- v308: a new tool in this slot: its 3D pieces may still be downloading (2D stand-in until they are in)
				-- v309: the stand-in goes up right here, in the frame the slot gets its tool (no wait on anything)
				startStandIn(slot, tool)
			end
			slot._renderedTool = tool
			slot._renderedFor = tool.Name
			slot._thumbSig = sig
			drawSlotIcon(slot, tool)
		end
		updateFallback(slot)
		-- v310: the selection highlight + count are set in this same update (a rebuilt / shifted slot never shows a frame
		-- without its highlight, or a count before its picture)
		if applyEquipped then applyEquipped(slot, slot._eqTool ~= tool) end
		if updateUses then updateUses(slot) end
		revealSlot(slot) -- v312
	else
		stopThumbWatch(slot)
  slot._thumbLoadToken = (slot._thumbLoadToken or 0) + 1
		if slot._noPicView then slot._noPicView.Visible = false slot._noPicView:ClearAllChildren() slot._noPicFor = nil end -- Nov 8
		slot._noPicLoadFor = nil -- Nov 12
		slot._pending = false
		slot._wantPop = nil
		slot.Button.Visible = false
		slot.Tool = nil
		if slot._usesConn then slot._usesConn:Disconnect() slot._usesConn = nil end -- v326
		slot._usesFor = nil
		slot._renderedFor = nil
		slot._renderedTool = nil
		slot._thumbSig = nil
		slot.View:ClearAllChildren()
		if slot.Shadow then slot.Shadow:ClearAllChildren() end -- v308
		slot._arrivedAt = nil
		slot._phase = nil
		updateFallback(slot)
		slot.Cooldown.Visible = false
		slot.CooldownLabel.Visible = false
		slot.onCooldown = false
		if slot.UsesBadge then slot.UsesBadge.Visible = false end
		if slot.Ring then slot.Ring.Visible = false end
		slot.Stroke.Color = OUTLINE
		slot.Stroke.Thickness = 1.5
		stopFillTween(slot)
		slot.Button.BackgroundColor3 = SLOT_INK
		slot.liftTarget = 1
		slot.Pop.Scale = 1
	end
	-- v191: the hovered slot changed under the mouse (item used up / moved): refresh or hide its tooltip
	if tooltipSlot == slot then
		if slot.Tool and slot.Button.Visible then showTooltip(slot) else hideTooltip(slot) end
	end
end

local function refreshVisuals()
	if #InventoryData == 0 then
		-- day 3 (real client v617): with every item gone the slots kept their old, destroyed tools, so a number key tried to
		-- equip one ("The Parent property of <item> is locked" in the log on every press). Empty them.
		for i = 1, Config.MaxHotbarSlots do if hotbarSlots[i] and hotbarSlots[i].Tool then applySlotVisual(hotbarSlots[i], nil) end end
		for _, s in ipairs(invSlots) do if s.Tool then applySlotVisual(s, nil) end end
		hotbarContainer.Visible = false
		hideTooltip() -- v191: no items left, no tooltip
		if isInvOpen then toggleInventory() end
		return
	end
	hotbarContainer.Visible = true

	-- v312: a slot follows its tool (an item used up no longer slides the others into a neighbour's slot, which re-started
	-- each slid slot's 2D cover); the slot objects are re-ordered instead, with their place, name and key number
	-- v312: the mouse stays over the same PLACE in the hotbar while the slot objects re-order: remember which place the
	-- tooltip was on so it can follow the item that moves into that place (v191 behaviour), or hide when none does
	local hoveredSlot, hoverIdx = tooltipSlot, nil
	if hoveredSlot then
		for i = 1, Config.MaxHotbarSlots do if hotbarSlots[i] == hoveredSlot then hoverIdx = i break end end
	end
	do
		local n = Config.MaxHotbarSlots
		local order, used = {}, {}
		for i = 1, n do
			local d = InventoryData[i]
			if d and d.Tool then
				for _, s in ipairs(hotbarSlots) do
					if not used[s] and s.Tool == d.Tool then order[i] = s used[s] = true break end
				end
			end
		end
		for i = 1, n do
			if not order[i] and hotbarSlots[i] and not used[hotbarSlots[i]] then order[i] = hotbarSlots[i] used[hotbarSlots[i]] = true end
		end
		for i = 1, n do
			if not order[i] then
				for _, s in ipairs(hotbarSlots) do if not used[s] then order[i] = s used[s] = true break end end
			end
		end
		for i = 1, n do
			local s = order[i]
			if s and hotbarSlots[i] ~= s then
				hotbarSlots[i] = s
				s.Button.LayoutOrder = i
				s.Button.Name = "Slot" .. i
				local key = s.Button:FindFirstChild("Key")
				if key then key.Text = tostring(i) end
			end
		end
	end

	cdActive = true -- v326: one overlay pass for whatever just changed (a cooldown already running on a new slot's tool)
	for i = 1, Config.MaxHotbarSlots do
		applySlotVisual(hotbarSlots[i], InventoryData[i])
	end
	if hoverIdx and hotbarSlots[hoverIdx] ~= hoveredSlot then
		local now = hotbarSlots[hoverIdx]
		hideTooltip()
		if now and now.Tool and now.Button.Visible then showTooltip(now) end
	end

	local overflowCount = math.max(0, #InventoryData - Config.MaxHotbarSlots)
	while #invSlots < overflowCount do
		table.insert(invSlots, createSlotUI(scrollFrame, Config.MaxHotbarSlots + #invSlots + 1, false))
	end
	for i, slot in ipairs(invSlots) do
		applySlotVisual(slot, InventoryData[Config.MaxHotbarSlots + i])
	end

	toggleBtn.Visible = (#InventoryData > Config.MaxHotbarSlots)
	if toggleBtn.Visible then pcall(placeToggle) end
	if not toggleBtn.Visible and isInvOpen then toggleInventory() end
end

local pendingDup = {} -- v310: duplicate tool -> when it was first seen (held back from the hotbar)
local triggerSync
local syncQueued = false -- v326
function triggerSync()
	-- v326 (lag fix): one sync per frame. An equip moves the tool Backpack -> Character, which fires Backpack.ChildRemoved AND
	-- Character.ChildAdded: that used to run the whole slot rebuild twice per tap
	if syncQueued then return end
	syncQueued = true
	task.defer(function()
		syncQueued = false
		if not screenGui.Parent then return end -- v230: an old copy (previous life) no longer touches its destroyed hotbar
		local allTools = {}
		local backpack = player:FindFirstChild("Backpack")
		if backpack then
			for _, child in ipairs(backpack:GetChildren()) do
				if child:IsA("Tool") then table.insert(allTools, child) end
			end
		end
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") then table.insert(allTools, child) end
		end

		local assignedTools = {}
		for _, slot in ipairs(InventoryData) do
			if slot.Tool and not table.find(allTools, slot.Tool) then
				local found = false
				for _, liveTool in ipairs(allTools) do
					if liveTool.Name == slot.Name and not assignedTools[liveTool] then
						slot.Tool = liveTool
						assignedTools[liveTool] = true
						found = true
						break
					end
				end
				if not found then slot.Tool = nil end
			elseif slot.Tool then
				assignedTools[slot.Tool] = true
			end
		end

		-- v310 (real client: a phantom 5th slot "x2" for 1 frame): a copy of an item you already hold is turned into a
		-- "+REFILL" by the server and deleted a moment later (ItemsV2Server, task.defer), so the client briefly sees two.
		-- Such a duplicate is held back (no slot) for up to DUP_HOLD_S; only one that is still there after that gets a slot.
		local now = os.clock()
		for t in pairs(pendingDup) do
			if not table.find(allTools, t) then pendingDup[t] = nil end
		end
		local heldIds = {}
		for t in pairs(assignedTools) do
			local hid = itemIdOf(t)
			if hid then heldIds[hid] = true end
		end
		for _, liveTool in ipairs(allTools) do
			if not assignedTools[liveTool] then
				local lid = itemIdOf(liveTool)
				local dup = false
				pcall(function() dup = lid ~= nil and heldIds[lid] == true and not liveTool:GetAttribute("UsedUp") end)
				if dup then
					pendingDup[liveTool] = pendingDup[liveTool] or now
					if now - pendingDup[liveTool] < DUP_HOLD_S then
						dup = "wait"
					else
						pendingDup[liveTool] = nil
					end
				end
				if dup == "wait" then
					task.delay(DUP_HOLD_S + 0.05, triggerSync)
				else
					table.insert(InventoryData, {Tool = liveTool, Name = liveTool.Name})
					assignedTools[liveTool] = true
					if lid then heldIds[lid] = true end
				end
			end
		end

		local compressed = {}
		for _, slot in ipairs(InventoryData) do
			if slot.Tool then table.insert(compressed, slot) end
		end
		InventoryData = compressed

		refreshVisuals()
		if not anyPending() then dropOldHuds() end -- v310: this life's hotbar is drawn: the previous one can go (v312: once shown)
	end)
end

-- v312 (real client: slot-1's highlight off 1-2 frames when an item arrives): RoundSystem gives a timed item by putting it in
-- your hand (your tool goes to the backpack) and ItemsV2Server swaps your tool back a moment later (task.defer). A tool this
-- life has never seen arriving in the hand while another was just held = that swap: the held tool keeps the highlight and
-- the new one gets none, for up to HAND_LATCH_S (or until the old tool is back in hand).
local seenEver = setmetatable({}, { __mode = "k" })
local heldTool, heldGoneAt, handLatch = nil, -1e9, nil
local function noteHandAdd(c)
	local now = os.clock()
	if handLatch and c == handLatch.prev then handLatch = nil end
	local prev = heldTool
	if not seenEver[c] and prev and prev ~= c and prev.Parent ~= nil
		and (prev.Parent == character or now - heldGoneAt <= 0.25) then
		handLatch = { prev = prev, fresh = c, untilT = now + HAND_LATCH_S }
	else
		heldTool = c
	end
	seenEver[c] = true
end
local function noteHandRemove(c)
	if c == heldTool then heldGoneAt = os.clock() end
end
isHeld = function(tool)
	if handLatch then
		if os.clock() > handLatch.untilT or handLatch.prev.Parent == nil then
			if handLatch.fresh.Parent == character then heldTool = handLatch.fresh end
			handLatch = nil
		elseif tool == handLatch.prev then
			return true
		elseif tool == handLatch.fresh then
			return false
		end
	end
	return tool.Parent == character
end
for _, c in ipairs(character:GetChildren()) do if c:IsA("Tool") then seenEver[c] = true heldTool = c end end
do
	local bp0 = player:FindFirstChild("Backpack")
	if bp0 then for _, c in ipairs(bp0:GetChildren()) do if c:IsA("Tool") then seenEver[c] = true end end end
end
character.ChildAdded:Connect(function(c) if c:IsA("Tool") then noteHandAdd(c) triggerSync() end end)
character.ChildRemoved:Connect(function(c) if c:IsA("Tool") then noteHandRemove(c) triggerSync() end end)

local function hookBackpack(bp)
	bp.ChildAdded:Connect(function(c) if c:IsA("Tool") then seenEver[c] = true triggerSync() end end)
	bp.ChildRemoved:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
	triggerSync()
end

if player:FindFirstChild("Backpack") then hookBackpack(player.Backpack) end
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then hookBackpack(child) end
end)

triggerSync()

-- ===== COOLDOWN EVENT =====
local cdEvent = ReplicatedStorage:WaitForChild("ItemCooldown", 8)
if cdEvent then
	cdEvent.OnClientEvent:Connect(function(itemName, duration, deadline)
  local start=os.clock()
  if not Defs and type(deadline)=="number" then
   pcall(function() Defs=require(ReplicatedStorage:WaitForChild("ItemSystem"):WaitForChild("ItemDefs")) end)
  end
  local d=Defs and Defs.Items and Defs.Items[itemName]
  if d and d.roster20 and type(duration)=="number" and duration>=0 and duration<1e12 and type(deadline)=="number" and deadline==deadline and math.abs(deadline)<1e12 then
   local remaining=math.clamp(deadline-workspace:GetServerTimeNow(),0,duration)
   start=start-(duration-remaining)
  end
		cooldowns[itemName] = { start = start, duration = duration or 5 }
		cdActive = true -- v326: wake the slot overlay pass (it sleeps while no cooldown runs)
	end)
end

-- ===== PER-FRAME UPDATE (cooldown overlays + equipped pulse) =====
-- v286 melee rule (the owner 4:05 PM Oct 15): an item with NO ammo (ItemDefs uses = 0: Sword, Wind Sword, Cyclone Machete,
-- Spring Glove) never shows a uses badge, even when a server copy carries a stray Uses attribute (the forge / +1 rules);
-- the slot's cooldown sweep is its timer
local noAmmoCache = {}
local function noAmmoItem(tool)
	local id = tool:GetAttribute("ItemId")
	if type(id) ~= "string" then return false end
	if noAmmoCache[id] ~= nil then return noAmmoCache[id] end
	if not Defs then pcall(itemInfo, tool) end
	local def = Defs and Defs.Items and Defs.Items[id]
	if not def then return false end
	noAmmoCache[id] = (def.uses or 0) <= 0
	return noAmmoCache[id]
end
-- v310: the uses count, only on a slot that shows a picture (never "x2" on an empty slot)
updateUses = function(slot)
	if not slot.UsesBadge then return end
	if not slot.Tool then slot.UsesBadge.Visible = false return end
	local u = slot.Tool:GetAttribute("Uses")
	local mx = slot.Tool:GetAttribute("MaxUses")
	-- v308: every item that runs out shows its count, 1-use items too (red "x1"); v286-v307 needed MaxUses > 1, so the
	-- 1-use items (Launch Pad, Swap Blaster, Turbo Soda, Black Hole Bomb) showed nothing. No-ammo items still show nothing.
	local show = type(u) == "number" and (type(mx) ~= "number" or mx >= 1) and not noAmmoItem(slot.Tool) -- (v286)
	show = show and slotHasPicture(slot) -- v310
	if slot.UsesBadge.Visible ~= show then slot.UsesBadge.Visible = show end
	if show then
		local txt = "x" .. tostring(math.max(0, math.floor(u))) -- v306: "x19" (was "19" in a box)
		if slot.Uses.Text ~= txt then slot.Uses.Text = txt end
		local last = (u <= 1) -- v286: last use / empty = red number; v306: white otherwise, always a thin black outline
		local col = last and CORAL or WHITE
		if slot.Uses.TextColor3 ~= col then slot.Uses.TextColor3 = col end -- v326: write only on a change
	end
end
-- equipped: gold band around the black outline + a small lift (v310: its own function, run every frame and in the same
-- update that (re)builds a slot; `instant` = no lift tween, for a slot that was just rebuilt)
applyEquipped = function(slot, instant)
	if not slot.Tool then return end
	slot._eqTool = slot.Tool
	local equipped = isHeld(slot.Tool) -- v312 (was Tool.Parent == character)
	if slot.Ring.Visible ~= equipped then
		slot.Ring.Visible = equipped
		slot.Stroke.Color = equipped and Color3.fromRGB(154, 204, 242) or OUTLINE
		slot.Stroke.Thickness = equipped and 2.5 or 1.5
		stopFillTween(slot)
		slot.Button.BackgroundColor3 = equipped and EQUIP_FILL or SLOT_INK
		if slot.Cover and slot.Cover.Visible then slot.Cover.BackgroundColor3 = slot.Button.BackgroundColor3 end
		slot.liftTarget = equipped and 1.05 or 1
		if calmFx() or instant then
			slot.Pop.Scale = slot.liftTarget
		else
			TweenService:Create(slot.Pop, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = slot.liftTarget}):Play()
		end
	end
end
local function updateSlotDynamic(slot, pulseAlpha)
	if not slot.Tool then if slot.UsesBadge then slot.UsesBadge.Visible = false end return end
	updateFallback(slot, true) -- v310: the 2D -> 3D hand-off (also run every frame below)
	updateUses(slot)
	applyEquipped(slot)
	-- Cooldown: radial sweep clears clockwise from 12 o'clock + seconds left
	-- ovnB qa2: the servers send the ItemId ("CloudBottle"), which is not always the tool name without spaces ("Cloud in a Bottle"
	-- -> "CloudinaBottle"): use the tool's ItemId when it has one, so every item's cooldown sweep shows
	local idAttr = slot.Tool:GetAttribute("ItemId")
	local key = (type(idAttr) == "string" and idAttr ~= "") and idAttr or cdKeyFor(slot.Tool.Name)
	local cd = cooldowns[key]
	local remaining = cd and (cd.duration - (os.clock() - cd.start)) or 0
	if cd and remaining > 0 then
		local frac = math.clamp(remaining / math.max(cd.duration, 0.01), 0, 1)
		local S = 360 * (1 - frac)
		slot.SweepR.Rotation = math.min(S, 180)
		slot.SweepL.Rotation = math.max(S, 180)
		slot.Cooldown.Visible = true
		-- countdown in decimals, one place (e.g. 2, 1.9, 1.8)
		local shown = math.ceil(remaining * 10) / 10
		slot.CooldownLabel.Text = (shown >= 10) and tostring(math.ceil(remaining)) or string.format("%.1f", shown)
		slot.CooldownLabel.Visible = true
		slot.onCooldown = true
	else
		local was = slot.onCooldown
		slot.Cooldown.Visible = false
		slot.CooldownLabel.Visible = false
		slot.onCooldown = false
		if was then popSlot(slot, 1.1, 0.26) end -- ready again
	end
end
-- v198 (iPad perf): the slot overlays (cooldown fill, x-uses, equipped pulse) refresh 30x a second instead of every
-- frame; the cooldown text is in tenths of a second and the pulse is a slow 0.8 Hz wave, so it looks the same.
-- v307: the "^" inventory button rides the hotbar's top-right corner (DeviceLayout's centred spot is overridden here)
function placeToggle()
	if not toggleBtn.Visible or not hotbarContainer.Visible then return end
	-- the bar's right end / top from its visible slots (AutomaticSize can lag a frame behind a new slot)
	local right, topY, k = nil, nil, nil
	for _, s in ipairs(hotbarSlots) do
		local b = s.Button
		if b.Visible then
			local p, z = b.AbsolutePosition, b.AbsoluteSize
			if z.X > 1 then
				right = math.max(right or -math.huge, p.X + z.X)
				topY = math.min(topY or math.huge, p.Y)
				k = k or (z.Y / Config.SlotSize)
			end
		end
	end
	if not right then return end
	local hp = Vector2.new(right, topY)
	local hs = Vector2.new(0, 0)
	k = math.clamp(k or 1, 0.6, 1.4)
	if math.abs(toggleScale.Scale - k) > 0.001 then toggleScale.Scale = k end
	local sg = screenGui.AbsolutePosition
	local pos = UDim2.fromOffset(math.floor(hp.X + hs.X - sg.X + 0.5), math.floor(hp.Y - sg.Y - 8 * k + 0.5)) -- clears the equipped lift
	if toggleBtn.Position ~= pos then toggleBtn.Position = pos end
	if toggleBtn.AnchorPoint ~= Vector2.new(1, 1) then toggleBtn.AnchorPoint = Vector2.new(1, 1) end
end
local slotAcc = 0
local thumbAcc = 0
local eqAcc = 0
RunService.RenderStepped:Connect(function(dt)
	if not ICON_3D then
		-- v326 (lag fix): nothing is rewritten when nothing changed. Every frame only: a slot waiting for its picture (shown the
		-- frame it is ready). The highlight is set by each sync (equip / unequip) and re-checked every frame only while a
		-- grant's hand swap runs (HAND_LATCH_S), else 4x a second as a safety net. The cooldown sweep / "ready" pop pass runs
		-- 30x a second only while a cooldown runs. The "x3" count follows the tool's attribute events.
		local hadPending = false
		for _, list in ipairs({ hotbarSlots, invSlots }) do
			for _, slot in ipairs(list) do
				if slot.Tool and slot._pending then
					hadPending = true
					revealSlot(slot)
				elseif slot.Tool and slot._picFailed then
					recoverLateArt(slot)
				end
			end
		end
		if hadPending and not anyPending() then dropOldHuds() end
		eqAcc += dt
		if handLatch ~= nil or eqAcc >= 0.25 then
			eqAcc = 0
			for _, list in ipairs({ hotbarSlots, invSlots }) do
				for _, slot in ipairs(list) do
					if slot.Tool and slot.Button.Visible then
						applyEquipped(slot)
						updateUses(slot) -- v326: safety net for the "xN" count (writes only on a change); the tool's attribute events update it at once
					end
				end
			end
		end
		slotAcc += dt
		if slotAcc < 1 / 30 then return end
		slotAcc = 0
		if toggleBtn.Visible then pcall(placeToggle) end
		if not cdActive then return end
		local busy = false
		for _, slot in ipairs(hotbarSlots) do
			if slot.Button.Visible then
				updateSlotDynamic(slot, 0)
				if slot.onCooldown then busy = true end
			end
		end
		if isInvOpen then
			for _, slot in ipairs(invSlots) do
				if slot.Button.Visible then
					updateSlotDynamic(slot, 0)
					if slot.onCooldown then busy = true end
				end
			end
		end
		if not busy then
			local t = os.clock()
			for _, cd in pairs(cooldowns) do
				if cd.duration - (t - cd.start) > 0 then busy = true break end
			end
		end
		cdActive = busy
		return
	end
	slotAcc += dt
	thumbAcc += dt
	-- v310: every frame (not 30x a second): the 2D -> 3D crossfade and the selection highlight (no dropped frame)
	local hadPending = false
	for _, list in ipairs({ hotbarSlots, invSlots }) do
		for _, slot in ipairs(list) do
			if slot.Tool and slot._pending then
				hadPending = true
				revealSlot(slot) -- v312: shows it (picture + count + highlight) the frame its picture is ready
			end
			if slot.Tool and slot.Button.Visible then
				if slot._phase == "2d" or slot._phase == "fade" then updateFallback(slot, true) end
				applyEquipped(slot)
			end
		end
	end
	if hadPending and not anyPending() then dropOldHuds() end
	if slotAcc < 1 / 30 then return end
	slotAcc = 0
	pcall(placeToggle)
	-- v307: every 0.5 s, re-draw an icon whose tool's parts changed since it was drawn (late-arriving parts, mid-use hides)
	if thumbAcc >= 0.5 then
		thumbAcc = 0
		for _, list in ipairs({ hotbarSlots, invSlots }) do
			for _, slot in ipairs(list) do
				local tool = slot.Tool
				if tool and slot.Button.Visible then
					local sig = thumbSig(tool)
					local now = os.clock()
					if sig ~= slot._thumbSig or slot._renderedTool ~= tool then
						-- v310: re-draw at once only if the icon shows nothing (or the tool changed); a changed part set
						-- otherwise has to last REDRAW_DEBOUNCE_S (a part hidden for a moment mid-use is not worth a re-draw)
						if slot._sigPending ~= sig then slot._sigPending, slot._sigSince = sig, now end
						if slot._renderedTool ~= tool or (canRedraw(slot) and (slot._thumbVis ~= true or (now - (slot._sigSince or now)) >= REDRAW_DEBOUNCE_S)) then
							slot._renderedTool = tool
							slot._thumbSig = sig
							slot._sigPending = nil
							drawSlotIcon(slot, tool) -- v308 (icon + its box + silhouette)
						end
					else
						slot._sigPending = nil
					end
				end
			end
		end
	end
	local pulseAlpha = (math.sin(os.clock() * 5) + 1) * 0.5
	for _, slot in ipairs(hotbarSlots) do
		if slot.Button.Visible then updateSlotDynamic(slot, pulseAlpha) end
	end
	if isInvOpen then
		for _, slot in ipairs(invSlots) do
			if slot.Button.Visible then updateSlotDynamic(slot, pulseAlpha) end
		end
	end
end)

-- ===== KEYBINDS =====
local keybinds = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7, -- v316: 7 slots (Sword + the 6-item cap)
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Config.BackpackKey and #InventoryData > Config.MaxHotbarSlots then
		toggleInventory()
		return
	end
	local slotIndex = keybinds[input.KeyCode]
	if slotIndex and slotIndex <= Config.MaxHotbarSlots then
		local targetSlot = hotbarSlots[slotIndex]
		if targetSlot and targetSlot.Tool and targetSlot.Tool.Parent and not targetSlot.onCooldown then -- day 3: never a gone tool
			if targetSlot.Tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(targetSlot.Tool)
			end
		end
	end
end)

humanoid.Died:Connect(function()
	screenGui:Destroy()
end)
````

## s0371-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `fe39602c72583e373c9da96b8636b9348dc4fd8094c084020d283bb1632922db`.

````lua
--!strict

const RunService = game:GetService("RunService")

const Modules = script:WaitForChild("Modules")
const Packages = script:WaitForChild("Packages")

-- v311: only what every character needs is loaded up front: the replication that draws OTHER players' Seraph trails / float /
-- fly-forward VFX (Config, Trails, VFXReplication, Trove, Log). Everything for flying yourself (camera step, Heartbeat,
-- input, sounds, screen effects, preload) waits below until YOUR kit is the Seraph.
const Config = require(Modules:WaitForChild("Config"))
const Trails = require(Modules:WaitForChild("Trails"))
const VFXReplication = require(Modules:WaitForChild("VFXReplication"))
const Trove = require(Packages:WaitForChild("Trove"))
const Log = require(Packages:WaitForChild("Log"))

const Logger = Log.new()

const function Warn(Message: string)
	Logger:AtWarning():Log(Message:lower())
end

const Character = script.Parent :: Model
const Humanoid = Character:WaitForChild("Humanoid") :: Humanoid
const RootPart = Character:WaitForChild("HumanoidRootPart") :: BasePart
const Animator = Humanoid:WaitForChild("Animator") :: Animator
const Camera = workspace.CurrentCamera :: Camera

const MainTrove = Trove.new()
const FlightTrove = MainTrove:Extend()
const ShakeTrove = MainTrove:Extend()

local TrailNetwork: VFXReplication.Trail? = nil

do
	const Success, Result = pcall(function(): any
		return MainTrove:Construct(VFXReplication.Trail, Config.VFX.TrailLimbs)
	end)

	if Success and Result then
		TrailNetwork = Result
	else
		Warn(`trail replication unavailable: {Result}`)
	end
end

local FloatVFXNetwork: VFXReplication.Float? = nil

do
	const Success, Result = pcall(function(): any
		return MainTrove:Construct(VFXReplication.Float)
	end)

	if Success and Result then
		FloatVFXNetwork = Result
	else
		Warn(`float vfx replication unavailable: {Result}`)
	end
end

local FlyForwardVFXNetwork: VFXReplication.FlyForward? = nil

do
	const Success, Result = pcall(function(): any
		return MainTrove:Construct(VFXReplication.FlyForward)
	end)

	if Success and Result then
		FlyForwardVFXNetwork = Result
	else
		Warn(`fly forward vfx replication unavailable: {Result}`)
	end
end

-- v311 (audit Oct 17): this whole flight system used to run in EVERY character for every kit - a camera RenderStep and a
-- Heartbeat each frame, ~50 modules loaded on every spawn and on every kit-body swap at the pillar (the moment the hotbar is
-- loading its icons). The kit check was only inside StartFlight. Now a non-Seraph character stops here (the replication
-- above keeps drawing other players' flight VFX) and only goes on if its kit turns into the Seraph in place.
do
	const LP = game:GetService("Players").LocalPlayer
	if LP and LP:GetAttribute("CurrentKit") ~= "Seraph" then
		local dead = false
		const DiedConn = Humanoid.Died:Once(function()
			dead = true
			MainTrove:Destroy()
		end)
		while LP:GetAttribute("CurrentKit") ~= "Seraph" do
			LP:GetAttributeChangedSignal("CurrentKit"):Wait()
			if dead or not Character.Parent then return end
		end
		DiedConn:Disconnect()
		if dead then return end
	end
end

const AnimationIDs = require(Modules:WaitForChild("AnimationIDs"))
const Util = require(Modules:WaitForChild("Util"))
const Preload = require(Modules:WaitForChild("Preload"))
const BarrelRoll = require(Modules:WaitForChild("BarrelRoll"))
const DampedSpring = require(Modules:WaitForChild("DampedSpring"))
const SoundHandler = require(Modules:WaitForChild("SoundHandler"))
const InputActionService = require(Modules:WaitForChild("InputActionService"))
const Signal = require(Packages:WaitForChild("Signal"))
const Shake = require(Packages:WaitForChild("Shake"))
const Spring = require(Packages:WaitForChild("Spring"))

task.spawn(Preload.Run)

const LimbTrails = MainTrove:Construct(Trails, Character, Config.VFX.TrailLimbs) :: Trails.Trails

const SoundPlayer = MainTrove:Construct(SoundHandler, RootPart, Config.Sounds) :: SoundHandler.SoundHandler
const WindSound = SoundPlayer:Get("Wind")

local FlyEffect: any = nil
local ToggleEffect: any = nil

do
	const Success, Result = pcall(function(): any
		const ScreenEffect = require(Modules:WaitForChild("ScreenEffect")) :: any
		const Screens = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):WaitForChild("Screens")

		return {
			Fly = ScreenEffect.new(Config.VFX.ScreenEffectDepth, Screens:WaitForChild("Fly")),
			Toggle = ScreenEffect.new(Config.VFX.ScreenEffectDepth, Screens:WaitForChild("DiagonalLines")),
		}
	end)

	if Success and Result then
		FlyEffect = Result.Fly
		ToggleEffect = Result.Toggle

		MainTrove:Add(function()
			Result.Fly:Stop()
			Result.Toggle:Stop()
		end)
	else
		Warn(`screen effects unavailable: {Result}`)
	end
end

const FlightStarted = MainTrove:Construct(Signal) :: Signal.Signal<()>
const FlightEnded = MainTrove:Construct(Signal) :: Signal.Signal<boolean>

const InputService = MainTrove:Construct(InputActionService, script) :: InputActionService.InputActionService
const BarrelRollState = BarrelRoll.new()

local IsFlying = false
local FlightStartTime = 0
-- (Tab, Oct 31; owner 10:01 AM: "Seraph's flight should have a limit") a flight lasts at most SERAPH_FLIGHT_MAX s, and she can take off
-- again SERAPH_FLIGHT_COOLDOWN s after the last take-off (the same 15 s the blessing button counts down from her Q)
local SERAPH_FLIGHT_MAX = 6
local SERAPH_FLIGHT_COOLDOWN = 15
local NextTakeOffAt = 0
local CurrentSpeed = 0
local CurrentVerticalSpeed = 0
local ForwardAcceleration = 0
local PreviousVelocity = Vector3.zero
local GroundProximity = 0
local BlockedFrames = 0
local IsBoosting = false
local ForwardBlend = 0

local LastFacing = Vector3.zAxis
local FlightVelocity: LinearVelocity? = nil
local FlightOrientation: AlignOrientation? = nil
local FlightShake: Shake.Shake? = nil

const VelocitySpring = Spring.new(Vector3.zero, Config.Physics.AccelerationSmoothTime)
const FacingSpring = Spring.new(Vector3.zAxis, Config.Physics.FacingSmoothTime, Config.Physics.FacingSmoothMaxSpeed)
const TurnRateSpring = Spring.new(0, Config.Physics.TurnRateSmoothTime, math.huge)
const AccelerationSpring = Spring.new(0, Config.Physics.AccelerationLeanSmoothTime, math.huge)
const BankSpring = DampedSpring.new(0, Config.Physics.BankFrequency, Config.Physics.BankDamping)
const PitchSpring = DampedSpring.new(0, Config.Physics.PitchFrequency, Config.Physics.PitchDamping)
const BlendSpring = Spring.new(0, Config.VFX.AnimationBlendSmoothTime)

const RollSpring = Spring.new(0, Config.Camera.CameraRollSmoothTime, Config.Camera.CameraRollMaxSpeed)
const CameraOffsetSpring =
	Spring.new(Vector3.zero, Config.Camera.CameraOffsetSmoothTime, Config.Camera.CameraOffsetMaxSpeed)
const FovSpring = Spring.new(0, Config.Camera.FovSmoothTime, Config.Camera.FovMaxSpeed)
const BaseFov = Camera.FieldOfView
const FovRange = math.max(Config.Camera.MaxFov - BaseFov, 0)
const FovFloor = math.min(Config.Camera.MinFov - BaseFov, 0)

const GroundParams = RaycastParams.new()
GroundParams.FilterType = Enum.RaycastFilterType.Exclude
GroundParams.FilterDescendantsInstances = { Character }
GroundParams.IgnoreWater = true

local MutedSounds: { Sound } = {}

const function MuteCharacterSounds()
	table.clear(MutedSounds)

	for _, Child in RootPart:GetChildren() do
		if not Child:IsA("Sound") or Child.Name:sub(1, 6) == "Flight" then
			continue
		end

		const Original = Child.Volume
		Child:Stop()
		Child.Volume = 0
		table.insert(MutedSounds, Child)

		FlightTrove:Add(function()
			if Child.Parent then
				Child.Volume = Original
			end
		end)
	end
end

const function KeepCharacterSoundsMuted()
	for _, MutedSound in MutedSounds do
		if MutedSound.Playing then
			MutedSound:Stop()
		end

		if MutedSound.Volume ~= 0 then
			MutedSound.Volume = 0
		end
	end
end

local GroundDistance = math.huge

const function UpdateGroundDistance()
	const Result = workspace:Raycast(
		RootPart.Position,
		Vector3.new(0, -Config.Physics.ProximityCheckDistance, 0),
		GroundParams
	)

	GroundDistance = if Result then Result.Distance else math.huge
end

const function IsNearGround(): boolean
	return GroundDistance <= Config.Physics.GroundCheckDistance
end

const function GetGroundProximity(): number
	if GroundDistance == math.huge then
		return 0
	end

	return math.clamp(1 - GroundDistance / math.max(Config.Physics.ProximityCheckDistance, 1), 0, 1)
end

const function GetFlightDirection(): Vector3
	if InputService.AscendHeld or InputService.DescendHeld then
		const Vertical = (if InputService.AscendHeld then 1 else 0) - (if InputService.DescendHeld then 1 else 0)
		return Vector3.yAxis * Vertical
	end

	const Move = InputService:GetMoveVector()
	local Direction = Vector3.zero

	if Vector2.new(Move.X, Move.Z).Magnitude > Config.Inputs.MoveDeadzone then
		const CameraCFrame = Camera.CFrame
		Direction += CameraCFrame.LookVector * -Move.Z + CameraCFrame.RightVector * Move.X
	end

	return if Direction.Magnitude > 1e-4 then Direction.Unit else Vector3.zero
end

const function LoadAnimation(Name: string, Id: number): AnimationTrack?
	if Id == 0 then
		return nil -- no animation assigned; fly without a pose
	end

	const Track = Util.LoadAnimation(Animator, Id, Enum.AnimationPriority.Action, true)

	if not Track then
		Warn(`failed to load animation "{Name}" ({Id})`)
	end

	return Track
end

const IdleTrack = LoadAnimation("FlyIdle", AnimationIDs.FlyIdle)
const ForwardTrack = LoadAnimation("FlyForward", AnimationIDs.FlyForward)

const function StartTracks()
	if IdleTrack then
		IdleTrack:Play(Config.VFX.AnimationFadeTime)
		IdleTrack:AdjustWeight(1, Config.VFX.AnimationFadeTime)
	end

	if ForwardTrack then
		ForwardTrack:Play(Config.VFX.AnimationFadeTime)
		ForwardTrack:AdjustWeight(0.001, Config.VFX.AnimationFadeTime)
	end
end

const function StopTracks()
	if IdleTrack then
		IdleTrack:Stop(Config.VFX.AnimationFadeTime)
	end

	if ForwardTrack then
		ForwardTrack:AdjustSpeed(1)
		ForwardTrack:Stop(Config.VFX.AnimationFadeTime)
	end
end

const function UpdateTracks(DeltaTime: number)
	BlendSpring.Target = math.clamp(CurrentSpeed / math.max(Config.Physics.CruiseSpeed * 0.6, 1), 0, 1)

	const Blend = math.clamp(BlendSpring:Update(DeltaTime), 0, 1)
	ForwardBlend = Blend

	if IdleTrack then
		IdleTrack:AdjustWeight(math.max(1 - Blend, 0.001), 0)
	end

	if ForwardTrack then
		ForwardTrack:AdjustWeight(math.max(Blend, 0.001), 0)
		ForwardTrack:AdjustSpeed(
			math.clamp(
				CurrentSpeed / Config.VFX.ForwardAnimationReferenceSpeed,
				Config.VFX.MinAnimationSpeed,
				Config.VFX.MaxAnimationSpeed
			)
		)
	end
end

local TrailsSustained = false

const function SetTrails(Enabled: boolean)
	TrailsSustained = Enabled
	LimbTrails:SetActive(Enabled)

	if TrailNetwork then
		TrailNetwork:SendActive(Enabled)
	end
end

const function BurstTrails()
	LimbTrails:Burst(Config.VFX.TrailLaunchBurstDuration)

	if TrailNetwork then
		TrailNetwork:SendBurst(Config.VFX.TrailLaunchBurstDuration)
	end
end

const function StopTrails()
	TrailsSustained = false
	LimbTrails:Stop()

	if TrailNetwork then
		TrailNetwork:SendActive(false)
	end
end

local FloatVFXActive = false

const function SetFloatVFX(Enabled: boolean)
	if FloatVFXActive == Enabled then
		return
	end

	FloatVFXActive = Enabled

	if FloatVFXNetwork then
		FloatVFXNetwork:SendActive(Enabled)
	end
end

local FlyForwardVFXActive = false

const function SetFlyForwardVFX(Enabled: boolean)
	if FlyForwardVFXActive == Enabled then
		return
	end

	FlyForwardVFXActive = Enabled

	if FlyForwardVFXNetwork then
		FlyForwardVFXNetwork:SendActive(Enabled)
	end
end

local ForwardHoldStartTime = -math.huge

const function UpdateScreenEffect()
	if not FlyEffect then
		return
	end

	if ForwardBlend >= Config.VFX.ScreenEffectStartBlend then
		if ForwardHoldStartTime == -math.huge then
			ForwardHoldStartTime = os.clock()
		end

		if os.clock() - ForwardHoldStartTime >= Config.VFX.ScreenEffectStartDelay then
			FlyEffect:Start()
			SetFlyForwardVFX(true)
		end
	elseif ForwardBlend <= Config.VFX.ScreenEffectStopBlend then
		ForwardHoldStartTime = -math.huge
		FlyEffect:Stop()
		SetFlyForwardVFX(false)
	end
end

const function StopScreenEffect()
	ForwardHoldStartTime = -math.huge
	SetFlyForwardVFX(false)

	if FlyEffect then
		FlyEffect:Stop()
	end
end

const ToggleEffectTrove = MainTrove:Extend()

const function PlayToggleEffect()
	if not ToggleEffect then
		return
	end

	ToggleEffectTrove:Clean()
	ToggleEffect:Stop()
	ToggleEffect:Start()

	ToggleEffectTrove:Add(task.delay(Config.VFX.ToggleScreenEffectDuration, function()
		ToggleEffect:Stop()
	end))
end

const CameraBindName = "FlightCameraEffects"
local FlightOwnsFov = false -- v276: true only while this script's flight FOV is on the camera

RunService:BindToRenderStep(CameraBindName, Enum.RenderPriority.Camera.Value + 1, function(DeltaTime: number)
	if IsFlying then
		const SpeedAlpha = math.clamp(CurrentSpeed / math.max(Config.Camera.FovMaxSpeedReference, 1), 0, 1)
		local Target = SpeedAlpha * FovRange

		const VerticalAlpha =
			math.clamp(CurrentVerticalSpeed / math.max(Config.Camera.VerticalFovReferenceSpeed, 1), -1, 1)

		if VerticalAlpha < 0 then
			Target += -VerticalAlpha * Config.Camera.DiveFovAmount
		end

		local LookUpAlpha = 0

		if ForwardBlend >= Config.Camera.LookUpFovMinForwardBlend then
			LookUpAlpha = math.clamp(
				(Camera.CFrame.LookVector.Y - Config.Camera.LookUpFovStart) / math.max(1 - Config.Camera.LookUpFovStart, 1e-3),
				0,
				1
			)
		end

		if LookUpAlpha > 0 then
			Target += (FovFloor - Target) * LookUpAlpha
		end

		Target += GroundProximity * Config.Camera.ProximityFovBonus

		if InputService.BrakeHeld then
			Target -= Config.Camera.BrakeFovPunch
		end

		FovSpring.Target = math.clamp(Target, FovFloor, FovRange)
			+ (if BarrelRollState.Active then Config.Camera.BarrelRollFovBonus else 0)
		RollSpring.Target = BankSpring.Current * Config.Camera.CameraRollFactor
			+ math.sin(BarrelRollState.Progress * math.pi)
				* Config.Camera.BarrelRollCameraRoll
				* Config.Physics.BankDirection

		const ClimbAlpha =
			math.clamp(CurrentVerticalSpeed / math.max(Config.Camera.CameraOffsetReferenceSpeed, 1), -1, 1)
		const TurnAlpha = math.clamp(BankSpring.Current / math.max(Config.Physics.MaxBankAngle, 1), -1, 1)

		const VerticalOffset = if ClimbAlpha >= 0
			then ClimbAlpha * Config.Camera.CameraOffsetClimb
			else -ClimbAlpha * Config.Camera.CameraOffsetDive

		const ThrustAlpha =
			math.clamp(ForwardAcceleration / math.max(Config.Camera.CameraThrustReference, 1), -1, 1)

		CameraOffsetSpring.Target = Vector3.new(
			TurnAlpha * Config.Camera.CameraOffsetHorizontal
				+ math.sin(BarrelRollState.Progress * math.pi) * Config.Camera.BarrelRollCameraOffset,
			VerticalOffset,
			ThrustAlpha * Config.Camera.CameraThrustPull
		)
	else
		FovSpring.Target = 0
		RollSpring.Target = 0
		CameraOffsetSpring.Target = Vector3.zero
	end

	FovSpring.SmoothTime = if FovSpring.Target >= FovSpring.Current
		then Config.Camera.FovSmoothTime
		else Config.Camera.FovReturnSmoothTime

	const Roll = RollSpring:Update(DeltaTime)
	const FovOffset = FovSpring:Update(DeltaTime)
	const CameraOffset = CameraOffsetSpring:Update(DeltaTime)

	if CameraOffset.Magnitude > 0.001 then
		Camera.CFrame = Camera.CFrame * CFrame.new(CameraOffset)
	end

	if math.abs(Roll) > 0.01 then
		Camera.CFrame = Camera.CFrame * CFrame.Angles(0, 0, math.rad(Roll))
	end

	if math.abs(FovOffset) > 0.01 then
		Camera.FieldOfView = math.clamp(
			BaseFov + FovOffset,
			math.max(math.min(Config.Camera.MinFov, BaseFov), 1),
			math.max(Config.Camera.MaxFov + Config.Camera.BarrelRollFovBonus, BaseFov)
		)
		FlightOwnsFov = true
	elseif FlightOwnsFov then
		-- v276: hand the FOV back once, then leave it alone. This step runs in EVERY character (not only a flying Seraph) and
		-- used to force the spawn-time FOV on every frame, which wiped the sprint FOV kick, the bow's aim zoom and the
		-- winner slow-mo FOV punch.
		FlightOwnsFov = false
		Camera.FieldOfView = BaseFov
	end
end)

MainTrove:Add(function()
	RunService:UnbindFromRenderStep(CameraBindName)
	if FlightOwnsFov then
		FlightOwnsFov = false
		Camera.FieldOfView = BaseFov
	end
end)

const function StartFlightShake()
	ShakeTrove:Clean()

	const CameraShake = Util.CreateCameraShake(Camera, {
		Amplitude = 0,
		Frequency = Config.Camera.ShakeFrequency,
		FadeInTime = Config.Camera.ShakeFadeInTime,
		FadeOutTime = Config.Camera.ShakeFadeOutTime,
		Sustain = true,
		PositionInfluence = Config.Camera.ShakePositionInfluence,
		RotationInfluence = Config.Camera.ShakeRotationInfluence,
	})

	FlightShake = CameraShake
	ShakeTrove:Add(CameraShake)
end

const LandShakeTrove = MainTrove:Extend()

const function ShakeOnLand()
	LandShakeTrove:Clean()

	const CameraShake = Util.CreateCameraShake(Camera, {
		Amplitude = Config.Camera.LandShakeAmplitude,
		Frequency = Config.Camera.LandShakeFrequency,
		FadeInTime = 0,
		FadeOutTime = Config.Camera.LandShakeFadeOutTime,
		PositionInfluence = Config.Camera.LandShakePositionInfluence,
		RotationInfluence = Config.Camera.LandShakeRotationInfluence,
	})

	LandShakeTrove:Add(CameraShake)
end

const function StopFlightShake()
	const CameraShake = FlightShake
	FlightShake = nil

	if not CameraShake then
		return
	end

	CameraShake.Amplitude = 0
	CameraShake:StopSustain()
end

const function StopFlight(Landed: boolean)
	if not IsFlying then
		return
	end

	IsFlying = false
	IsBoosting = false
	CurrentSpeed = 0
	BlockedFrames = 0
	GroundProximity = 0
	Character:SetAttribute("Flying", false)

	FlightTrove:Clean()
	FlightVelocity = nil
	FlightOrientation = nil

	BarrelRollState:Cancel()
	SetFloatVFX(false)
	StopTracks()
	StopFlightShake()
	StopScreenEffect()
	ShakeOnLand()

	if WindSound then
		WindSound:Stop()
	end

	StopTrails()
	SoundPlayer:Play("Land")

	Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

	FlightEnded:Fire(Landed)
end

const function CanStartFlight(): boolean
	const State = Humanoid:GetState()

	return Humanoid.Health > 0
		and not Humanoid.Sit
		and not Humanoid.PlatformStand
		and State ~= Enum.HumanoidStateType.Dead
end

local _Players = game:GetService("Players")
local _LocalPlayer = _Players.LocalPlayer
local function IsFrozenByItem(): boolean
	return (Character:GetAttribute("SOPFrozenUntil") or 0) > 0
end
local function HasSeraph(): boolean
	return _LocalPlayer:GetAttribute("CurrentKit") == "Seraph"
end

const function StartFlight()
	if IsFlying or not CanStartFlight() or not HasSeraph() then
		return
	end
	-- v276: nothing before GO! (RoundSystem v58). The 3-2-1 freeze only zeroes WalkSpeed/JumpPower, which flight ignores,
	-- so a Seraph could fly off the pillar during the countdown while abilities, items and sprint were all blocked.
	if _LocalPlayer:GetAttribute("RoundFrozen") then
		return
	end
	-- (Tab, Oct 31 sweep) no flight in the lobby (every other blessing is round-only; the server already refuses her Q there),
	-- and no take-off while Chronos holds her in time (same rule as the Freeze Ray / Frost Axe below)
	if _LocalPlayer:GetAttribute("InRound") ~= true then
		return
	end
	if type(Character:GetAttribute("ChronosStasis")) == "number" then
		return
	end
	-- v280 (the owner OK'd, Oct 15): no take-off while frozen by the Freeze Ray / Frost Axe (server sets SOPFrozenUntil on the
	-- character for exactly the freeze; it's cleared on thaw or when a hit shatters the ice). After that, normal rules.
	if IsFrozenByItem() then
		return
	end

	if os.clock() < NextTakeOffAt then
		return
	end
	IsFlying = true
	FlightStartTime = os.clock()
	NextTakeOffAt = FlightStartTime + SERAPH_FLIGHT_COOLDOWN
	BlockedFrames = 0
	PreviousVelocity = RootPart.AssemblyLinearVelocity
	Character:SetAttribute("Flying", true)

	const Existing = RootPart.AssemblyLinearVelocity
	const FlatLook = Util.Flatten(RootPart.CFrame.LookVector)
	LastFacing = if FlatLook.Magnitude > 1e-3 then FlatLook.Unit else Vector3.zAxis

	VelocitySpring:Reset(Existing + Vector3.yAxis * Config.Physics.LaunchUpwardImpulse)
	VelocitySpring.Target = Vector3.zero
	FacingSpring:Reset(LastFacing)
	BankSpring:Reset(0)
	PitchSpring:Reset(0)
	BlendSpring:Reset(0)

	Humanoid.AutoRotate = false
	FlightTrove:Add(function()
		Humanoid.AutoRotate = true
	end)

	const DisabledStates = {
		Enum.HumanoidStateType.Jumping,
		Enum.HumanoidStateType.Climbing,
		Enum.HumanoidStateType.GettingUp,
		Enum.HumanoidStateType.FallingDown,
		Enum.HumanoidStateType.Ragdoll,
	}

	for _, State in DisabledStates do
		Humanoid:SetStateEnabled(State, false)
	end

	FlightTrove:Add(function()
		for _, State in DisabledStates do
			Humanoid:SetStateEnabled(State, true)
		end
	end)

	Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	const FlightAttachment = FlightTrove:Construct(Instance, "Attachment") :: Attachment
	FlightAttachment.Name = "FlightAttachment"
	FlightAttachment.Parent = RootPart

	const Velocity = FlightTrove:Construct(Instance, "LinearVelocity") :: LinearVelocity
	Velocity.Attachment0 = FlightAttachment
	Velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	Velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	Velocity.ForceLimitsEnabled = false
	Velocity.MaxForce = math.huge
	Velocity.MaxAxesForce = Vector3.new(math.huge, math.huge, math.huge)
	Velocity.VectorVelocity = Existing
	Velocity.Parent = RootPart
	FlightVelocity = Velocity

	const Orientation = FlightTrove:Construct(Instance, "AlignOrientation") :: AlignOrientation
	Orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	Orientation.Attachment0 = FlightAttachment
	Orientation.MaxTorque = math.huge
	Orientation.MaxAngularVelocity = math.huge
	Orientation.Responsiveness = Config.Physics.OrientationResponsiveness
	Orientation.CFrame = CFrame.lookAt(RootPart.Position, RootPart.Position + LastFacing)
	Orientation.Parent = RootPart
	FlightOrientation = Orientation

	StartTracks()
	StartFlightShake()
	MuteCharacterSounds()
	PlayToggleEffect()
	SetFloatVFX(true)

	FovSpring:Impulse(Config.Camera.FovLaunchImpulse)
	BurstTrails()
	SoundPlayer:Play("Launch")

	if WindSound then
		WindSound.Volume = 0
		SoundPlayer:Play("Wind")
	end

	FlightStarted:Fire()
end

const function UpdateFlight(DeltaTime: number)
	KeepCharacterSoundsMuted()

	local Direction = GetFlightDirection()
	const HasInput = Direction.Magnitude > 0.5
	const Boosting = InputService.BoostHeld and HasInput

	if Boosting and not IsBoosting then
		SoundPlayer:Play("Boost")
		FovSpring:Impulse(Config.Camera.FovLaunchImpulse * 0.5)
		BurstTrails()
	end
	IsBoosting = Boosting

	VelocitySpring.SmoothTime = if not HasInput
		then Config.Physics.DecelerationSmoothTime
		elseif Boosting then Config.Physics.BoostAccelerationSmoothTime
		else Config.Physics.AccelerationSmoothTime

	const BaseSpeed = if Boosting then Config.Physics.BoostSpeed else Config.Physics.CruiseSpeed

	const EnergyTrade = if Direction.Y < 0
		then -Direction.Y * Config.Physics.DiveSpeedBonus
		else -Direction.Y * Config.Physics.ClimbSpeedPenalty

	VelocitySpring.Target = if HasInput
		then Direction * (BaseSpeed * (1 + EnergyTrade))
		else Vector3.zero

	if InputService.BrakeHeld then
		VelocitySpring.SmoothTime = Config.Physics.BrakeSmoothTime
		VelocitySpring.Target = Vector3.zero
	end

	BarrelRollState:Update()

	if BarrelRollState.Active then
		const RollDirection = if HasInput then Direction else LastFacing
		VelocitySpring.SmoothTime = Config.Physics.BarrelRollAccelerationSmoothTime
		VelocitySpring.Target = RollDirection * Config.Physics.BarrelRollSpeed
	end

	const Velocity = VelocitySpring:Update(DeltaTime)
	CurrentSpeed = Velocity.Magnitude
	CurrentVerticalSpeed = Velocity.Y

	if DeltaTime > 0 and CurrentSpeed > 1e-3 then
		AccelerationSpring.Target = ((Velocity - PreviousVelocity) / DeltaTime):Dot(Velocity.Unit)
	else
		AccelerationSpring.Target = 0
	end

	PreviousVelocity = Velocity
	ForwardAcceleration = AccelerationSpring:Update(DeltaTime)

	const HoverPhase = (os.clock() - FlightStartTime) * Config.Physics.HoverBobFrequency * math.pi * 2
	const HoverStrength =
		math.clamp(1 - CurrentSpeed / math.max(Config.Physics.HoverSpeedThreshold, 1e-3), 0, 1)
	const Bob = math.sin(HoverPhase) * Config.Physics.HoverBobSpeed * HoverStrength

	const SwayPhase = os.clock() * Config.Physics.ForwardSwayFrequency * math.pi * 2
	const SwayStrength = if BarrelRollState.Active then 0 else ForwardBlend
	local Sway = Vector3.zero

	if SwayStrength > 0 then
		const SwayRight = LastFacing:Cross(Vector3.yAxis)

		if SwayRight.Magnitude > 1e-3 then
			const SwayAmount = Config.Physics.ForwardSwaySpeed * SwayStrength

			Sway = SwayRight.Unit * (math.cos(SwayPhase) * SwayAmount)
				+ Vector3.yAxis * (math.sin(SwayPhase) * SwayAmount)
		end
	end

	local Centrifugal = Vector3.zero

	if Config.Physics.CentrifugalDrift > 0 and CurrentSpeed > 1e-3 then
		const DriftRight = LastFacing:Cross(Vector3.yAxis)

		if DriftRight.Magnitude > 1e-3 then
			Centrifugal = DriftRight.Unit
				* (
					-TurnRateSpring.Current
					* Config.Physics.CentrifugalDrift
					* math.clamp(CurrentSpeed / math.max(Config.Physics.CruiseSpeed, 1), 0, 1)
				)
		end
	end

	if FlightVelocity then
		FlightVelocity.VectorVelocity = Velocity + Vector3.new(0, Bob, 0) + Sway + Centrifugal
	end

	const FlatVelocity = Util.Flatten(Velocity)
	const IsIdling = FlatVelocity.Magnitude <= Config.Physics.OrientationSpeedThreshold
	local FacingTarget: Vector3

	if not IsIdling then
		FacingTarget = FlatVelocity.Unit
	else
		const CameraFlat = Util.Flatten(Camera.CFrame.LookVector)
		FacingTarget = if CameraFlat.Magnitude > 1e-3 then CameraFlat.Unit else LastFacing
	end

	const FloatExitSpeed = Config.Physics.OrientationSpeedThreshold * Config.VFX.FloatVFXExitSpeedFactor
	SetFloatVFX(
		if FloatVFXActive
			then FlatVelocity.Magnitude <= FloatExitSpeed
			else FlatVelocity.Magnitude <= Config.Physics.OrientationSpeedThreshold
	)

	FacingSpring.Target = FacingTarget
	FacingSpring.SmoothTime = Config.Physics.FacingSmoothTime
		+ math.clamp(CurrentSpeed / math.max(Config.Physics.BoostSpeed, 1), 0, 1)
			* Config.Physics.TurnAgilitySmoothTime

	const Smoothed = FacingSpring:Update(DeltaTime)
	const Facing = if Smoothed.Magnitude > 1e-4 then Smoothed.Unit else FacingTarget

	local TurnRate = 0
	if DeltaTime > 0 then
		TurnRate = math.asin(math.clamp(LastFacing:Cross(Facing).Y, -1, 1)) / DeltaTime
	end
	LastFacing = Facing

	TurnRateSpring.Target = TurnRate
	const SmoothedTurnRate = TurnRateSpring:Update(DeltaTime)

	const SpeedAlpha = math.clamp(CurrentSpeed / math.max(Config.Physics.CruiseSpeed, 1), 0, 1)
	const TurbulencePhase = os.clock() * Config.Physics.TurbulenceFrequency
	const TurbulenceAlpha = 0.3 + 0.7 * SpeedAlpha

	BankSpring.Target = math.clamp(
		SmoothedTurnRate * Config.Physics.BankPerTurnRate * Config.Physics.BankDirection * SpeedAlpha,
		-Config.Physics.MaxBankAngle,
		Config.Physics.MaxBankAngle
	) + math.noise(TurbulencePhase, 0) * Config.Physics.TurbulenceBankAmount * TurbulenceAlpha
		+ math.cos(SwayPhase) * Config.Physics.ForwardSwayBankAmount * Config.Physics.BankDirection * SwayStrength
		+ math.cos(HoverPhase) * Config.Physics.HoverRockAmount * HoverStrength

	local PitchTarget: number

	if not IsIdling then
		const ClimbAlpha = if CurrentSpeed > 1e-3 then math.clamp(Velocity.Unit.Y, -1, 1) else 0
		PitchTarget = ClimbAlpha * Config.Physics.MaxPitchAngle
	else
		const CameraPitch = math.deg(math.asin(math.clamp(Camera.CFrame.LookVector.Y, -1, 1)))
		PitchTarget = math.clamp(CameraPitch, -Config.Physics.MaxPitchAngle, Config.Physics.MaxPitchAngle)
	end

	if InputService.AscendHeld then
		PitchTarget = Config.Physics.AscendPitchAngle
	else
		PitchTarget += math.noise(0, TurbulencePhase) * Config.Physics.TurbulencePitchAmount * TurbulenceAlpha
			+ math.sin(SwayPhase) * Config.Physics.ForwardSwayPitchAmount * SwayStrength
			- math.clamp(ForwardAcceleration / math.max(Config.Physics.AccelerationReference, 1), -1, 1)
				* Config.Physics.AccelerationPitchAmount
	end

	PitchSpring.Target = PitchTarget

	const Bank = BankSpring:Update(DeltaTime)
	const Pitch = PitchSpring:Update(DeltaTime)

	if FlightOrientation then
		FlightOrientation.Responsiveness = if BarrelRollState.Active
			then Config.Physics.BarrelRollOrientationResponsiveness
			else Config.Physics.OrientationResponsiveness

		const Yaw = math.noise(TurbulencePhase, 100) * Config.Physics.TurbulenceYawAmount * TurbulenceAlpha

		FlightOrientation.CFrame = CFrame.lookAt(RootPart.Position, RootPart.Position + Facing)
			* CFrame.Angles(math.rad(Pitch), math.rad(Yaw), math.rad(Bank + BarrelRollState.Angle))
	end

	UpdateTracks(DeltaTime)
	UpdateScreenEffect()

	UpdateGroundDistance()
	GroundProximity = GetGroundProximity()

	if FlightShake then
		const ShakeAlpha = math.clamp(
			(CurrentSpeed - Config.Camera.ShakeSpeedThreshold) / math.max(Config.Physics.BoostSpeed - Config.Camera.ShakeSpeedThreshold, 1),
			0,
			1
		)
		FlightShake.Amplitude = ShakeAlpha
			* (Config.Camera.ShakeMaxAmplitude + GroundProximity * Config.Camera.ProximityShakeBonus)
	end

	if WindSound then
		const Loudness = math.clamp(CurrentSpeed / math.max(Config.Physics.BoostSpeed, 1), 0, 1)
		WindSound.Volume = Config.Sounds.Wind.Volume * Loudness
		WindSound.PlaybackSpeed = 0.8 + Loudness * 0.6
	end

	const TrailThreshold = if TrailsSustained
		then Config.VFX.TrailSpeedThreshold * Config.VFX.TrailStopSpeedFactor
		else Config.VFX.TrailSpeedThreshold

	SetTrails(CurrentSpeed >= TrailThreshold)

	if
		Config.Physics.AutoLandOnGround
		and not InputService.AscendHeld
		and Velocity.Y <= 0.5
		and os.clock() - FlightStartTime > Config.Physics.LandGraceTime
		and IsNearGround()
	then
		StopFlight(true)
		return
	end

	const Airborne = os.clock() - FlightStartTime > Config.Physics.LandGraceTime
	const Blocked = Airborne
		and CurrentSpeed >= Config.Physics.ImpactMinSpeed
		and RootPart.AssemblyLinearVelocity.Magnitude < CurrentSpeed * Config.Physics.ImpactSpeedRatio

	BlockedFrames = if Blocked then BlockedFrames + 1 else 0

	if BlockedFrames >= Config.Physics.ImpactFrames then
		const Knockback = -LastFacing * Config.Physics.ImpactKnockback + Vector3.yAxis * (Config.Physics.ImpactKnockback * 0.3)

		StopFlight(false)
		FovSpring:Impulse(Config.Camera.FovLaunchImpulse)
		RootPart.AssemblyLinearVelocity = Knockback
		SoundPlayer:Play("Land")
	end
end

InputService.Toggled:Connect(function()
	if IsFlying then
		StopFlight(false)
	else
		StartFlight()
	end
end)

InputService.BarrelRollTriggered:Connect(function()
	if not IsFlying or ForwardBlend < Config.Physics.BarrelRollMinForwardBlend then
		return
	end

	if not BarrelRollState:Trigger() then
		return
	end

	SoundPlayer:Play("Boost")
	FovSpring:Impulse(Config.Camera.FovLaunchImpulse * 0.5)
	BurstTrails()
end)

InputService.MobileHoldTriggered:Connect(StartFlight)

InputService.MobileDoubleTap:Connect(function()
	if IsFlying then
		StopFlight(false)
	end
end)

MainTrove:Connect(RunService.Heartbeat, function(DeltaTime: number)
	if IsFlying then
		if os.clock() - FlightStartTime > SERAPH_FLIGHT_MAX then
			StopFlight(false) -- flight time is up: she drops
			return
		end
		UpdateFlight(DeltaTime)
	end
end)

-- v280: frozen mid-air by the Freeze Ray / Frost Axe: the flight ends (the Seraph drops and the normal freeze applies)
MainTrove:Connect(Character:GetAttributeChangedSignal("SOPFrozenUntil"), function()
	if IsFlying and IsFrozenByItem() then
		StopFlight(false)
	end
end)

-- (Tab, Oct 31 sweep) a Chronos freeze ends the flight too (owner's v280 rule: a freeze stops Seraph flight); so does leaving the round
MainTrove:Connect(Character:GetAttributeChangedSignal("ChronosStasis"), function()
	if IsFlying and type(Character:GetAttribute("ChronosStasis")) == "number" then
		StopFlight(false)
	end
end)
MainTrove:Connect(_LocalPlayer:GetAttributeChangedSignal("InRound"), function()
	if IsFlying and _LocalPlayer:GetAttribute("InRound") ~= true then
		StopFlight(false)
	end
end)

_LocalPlayer:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	if IsFlying and not HasSeraph() then
		StopFlight(false)
	end
end)

Humanoid.Died:Once(function()
	StopFlight(false)
	MainTrove:Destroy()
end)

-- v575 (Gritz): a body swap / respawn without a death (morph, round teleport) also removes the camera step,
-- otherwise the old render bind keeps running against a destroyed character
Character.AncestryChanged:Connect(function(_, parent)
	if parent ~= nil then return end
	pcall(StopFlight, false)
	pcall(function() MainTrove:Destroy() end)
end)
````

## s0372-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/AnimationIDs.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `8b23473b575edcda57e08a744da4fdacf5da06b1aff01848e96f096c574d857e`.

````lua
--!strict

export type AnimationIDs = { [string]: number }

-- v336 (Tab): the Seraph's own flight animations (hover + forward flight). Only the Seraph flies. 0 = no animation (procedural pose).
local AnimationIDs: AnimationIDs = {
	FlyForward = 99783545562837,
	FlyIdle = 75946249870857,
}

return AnimationIDs
````

## s0373-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/BarrelRoll.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f5d0255587d4e7b772b03037bc6fde9dcaef61199b697655cd2a3636030850ba`.

````lua
--!strict

const TweenService = game:GetService("TweenService")

const Config = require(script.Parent:WaitForChild("Config"))

const BarrelRoll = {}
BarrelRoll.__index = BarrelRoll

export type BarrelRoll = typeof(setmetatable(
	{} :: {
		Active: boolean,
		Angle: number,
		Progress: number,
		StartTime: number,
		LastRollTime: number,
	},
	BarrelRoll
))

function BarrelRoll.new(): BarrelRoll
	const self = setmetatable({}, BarrelRoll)

	self.Active = false
	self.Angle = 0
	self.Progress = 0
	self.StartTime = 0
	self.LastRollTime = -math.huge

	return self
end

function BarrelRoll.Trigger(self: BarrelRoll): boolean
	if self.Active then
		return false
	end

	if os.clock() - self.LastRollTime < Config.Physics.BarrelRollCooldown then
		return false
	end

	self.Active = true
	self.Angle = 0
	self.Progress = 0
	self.StartTime = os.clock()
	self.LastRollTime = self.StartTime

	return true
end

function BarrelRoll.Update(self: BarrelRoll)
	if not self.Active then
		self.Angle = 0
		self.Progress = 0
		return
	end

	const Elapsed = os.clock() - self.StartTime
	const Alpha = math.clamp(Elapsed / math.max(Config.Physics.BarrelRollDuration, 1e-3), 0, 1)
	self.Progress = Alpha
	const Eased = TweenService:GetValue(
		Alpha,
		Config.Physics.BarrelRollEasingStyle,
		Config.Physics.BarrelRollEasingDirection
	)

	self.Angle = Eased * 360 * Config.Physics.BarrelRollTurns

	if Alpha >= 1 then
		self:Cancel()
	end
end

function BarrelRoll.Cancel(self: BarrelRoll)
	self.Active = false
	self.Angle = 0
	self.Progress = 0
end

return BarrelRoll
````

## s0374-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Config.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d4b4b084b062e349d14e698350a4e39b6445e2fcdc3d97ca67fb8b54801fb7bc`.

````lua
--!strict

const SoundIDs = require(script.Parent:WaitForChild("SoundIDs"))

local Inputs = require(script:WaitForChild("Inputs"))
local Physics = require(script:WaitForChild("Physics"))
local Camera = require(script:WaitForChild("Camera"))
local VFX = require(script:WaitForChild("VFX"))

export type ConfigType = {
	Inputs: Inputs.InputsConfig,
	Physics: Physics.PhysicsConfig,
	Camera: Camera.CameraConfig,
	VFX: VFX.VFXConfig,

	Sounds: SoundIDs.SoundIDs,
}

local Config: ConfigType = {
	Inputs = Inputs,
	Physics = Physics,
	Camera = Camera,
	VFX = VFX,

	Sounds = SoundIDs,
}

return Config
````

## s0375-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Config/Camera.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `92d0b70d56d1680c7eff9750b6a596320563224e771e88d5ce20b13a807f4f58`.

````lua
--!strict

export type CameraConfig = {
	MaxFov: number,
	MinFov: number,
	FovMaxSpeedReference: number,
	VerticalFovReferenceSpeed: number,
	LookUpFovStart: number,
	LookUpFovMinForwardBlend: number,
	DiveFovAmount: number,
	FovSmoothTime: number,
	FovReturnSmoothTime: number,
	FovMaxSpeed: number,
	FovLaunchImpulse: number,
	CameraRollFactor: number,
	CameraRollSmoothTime: number,
	CameraRollMaxSpeed: number,
	BarrelRollFovBonus: number,
	BarrelRollCameraRoll: number,
	BarrelRollCameraOffset: number,

	CameraOffsetClimb: number,
	CameraOffsetDive: number,
	CameraOffsetHorizontal: number,
	CameraThrustPull: number,
	CameraThrustReference: number,

	ProximityShakeBonus: number,
	ProximityFovBonus: number,
	BrakeFovPunch: number,
	CameraOffsetReferenceSpeed: number,
	CameraOffsetSmoothTime: number,
	CameraOffsetMaxSpeed: number,

	ShakeSpeedThreshold: number,
	ShakeMaxAmplitude: number,
	ShakeFrequency: number,
	ShakeFadeInTime: number,
	ShakeFadeOutTime: number,
	ShakePositionInfluence: Vector3,
	ShakeRotationInfluence: Vector3,

	LandShakeAmplitude: number,
	LandShakeFrequency: number,
	LandShakeFadeOutTime: number,
	LandShakePositionInfluence: Vector3,
	LandShakeRotationInfluence: Vector3,
}

local Camera: CameraConfig = {
	MaxFov = 100,
	MinFov = 40,
	FovMaxSpeedReference = 95,
	VerticalFovReferenceSpeed = 60,
	LookUpFovStart = 0.35,
	LookUpFovMinForwardBlend = 0.6,
	DiveFovAmount = 34,
	FovSmoothTime = 0.28,
	FovReturnSmoothTime = 0.8,
	FovMaxSpeed = 400,
	FovLaunchImpulse = 22,
	CameraRollFactor = 0.65,
	CameraRollSmoothTime = 0.2,
	CameraRollMaxSpeed = 400,
	BarrelRollFovBonus = 20,
	BarrelRollCameraRoll = 38,
	BarrelRollCameraOffset = -4,

	CameraOffsetClimb = 2,
	CameraOffsetDive = 2.5,
	CameraOffsetHorizontal = 1.5,
	CameraThrustPull = 3,
	CameraThrustReference = 300,

	ProximityShakeBonus = 0.9,
	ProximityFovBonus = 10,
	BrakeFovPunch = 14,
	CameraOffsetReferenceSpeed = 70,
	CameraOffsetSmoothTime = 0.35,
	CameraOffsetMaxSpeed = 40,

	ShakeSpeedThreshold = 15,
	ShakeMaxAmplitude = 1.2,
	ShakeFrequency = 0.08,
	ShakeFadeInTime = 0.35,
	ShakeFadeOutTime = 0.35,
	ShakePositionInfluence = Vector3.new(0.3, 0.3, 0.3),
	ShakeRotationInfluence = Vector3.new(0.07, 0.07, 0.07),

	LandShakeAmplitude = 1.8,
	LandShakeFrequency = 0.09,
	LandShakeFadeOutTime = 0.35,
	LandShakePositionInfluence = Vector3.new(0.35, 0.35, 0.35),
	LandShakeRotationInfluence = Vector3.new(0.09, 0.09, 0.09),
}

return Camera
````

## s0376-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Config/Inputs.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a28b30c96591f37b53aeead8ad1921dad4412ab4da12cc0d942e75c50a74bcbd`.

````lua
--!strict

export type InputsConfig = {
	ToggleKey: Enum.KeyCode,
	ToggleGamepadKey: Enum.KeyCode,
	ToggleCooldown: number,
	AscendKey: Enum.KeyCode,
	AscendGamepadKey: Enum.KeyCode,
	DescendKey: Enum.KeyCode,
	DescendGamepadKey: Enum.KeyCode,
	BoostKey: Enum.KeyCode,
	BoostGamepadKey: Enum.KeyCode,
	BarrelRollKey: Enum.KeyCode,
	BarrelRollGamepadKey: Enum.KeyCode,
	BrakeKey: Enum.KeyCode,
	BrakeGamepadKey: Enum.KeyCode,
	MoveDeadzone: number,
	MobileFlightHoldDuration: number,
	MobileDoubleTapWindow: number,
}

local Inputs: InputsConfig = {
	ToggleKey = Enum.KeyCode.Q,
	ToggleGamepadKey = Enum.KeyCode.ButtonY,
	ToggleCooldown = 0.21,
	AscendKey = Enum.KeyCode.Space,
	AscendGamepadKey = Enum.KeyCode.ButtonR1,
	DescendKey = Enum.KeyCode.LeftControl,
	DescendGamepadKey = Enum.KeyCode.ButtonL1,
	BoostKey = Enum.KeyCode.LeftShift,
	BoostGamepadKey = Enum.KeyCode.ButtonL2,
	BarrelRollKey = Enum.KeyCode.E,
	BarrelRollGamepadKey = Enum.KeyCode.ButtonX,
	BrakeKey = Enum.KeyCode.LeftAlt,
	BrakeGamepadKey = Enum.KeyCode.ButtonR2,
	MoveDeadzone = 0.05,
	MobileFlightHoldDuration = 0.21,
	MobileDoubleTapWindow = 0.3,
}

return Inputs
````

## s0377-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Config/Physics.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `eb0ec539bfb66b798b3c6ba0a228401f6d73020ded07ca059760e94970fdadc2`.

````lua
--!strict

export type PhysicsConfig = {
	AutoLandOnGround: boolean,
	GroundCheckDistance: number,
	LandGraceTime: number,

	CruiseSpeed: number,
	BoostSpeed: number,
	AccelerationSmoothTime: number,
	BoostAccelerationSmoothTime: number,
	DecelerationSmoothTime: number,
	LaunchUpwardImpulse: number,
	HoverSpeedThreshold: number,
	HoverBobSpeed: number,
	HoverBobFrequency: number,
	HoverRockAmount: number,

	OrientationResponsiveness: number,
	FacingSmoothTime: number,
	FacingSmoothMaxSpeed: number,
	OrientationSpeedThreshold: number,
	TurnRateSmoothTime: number,
	MaxBankAngle: number,
	BankPerTurnRate: number,
	BankDirection: number,
	BankFrequency: number,
	BankDamping: number,
	MaxPitchAngle: number,
	AscendPitchAngle: number,
	PitchFrequency: number,
	PitchDamping: number,

	DiveSpeedBonus: number,
	ClimbSpeedPenalty: number,
	TurnAgilitySmoothTime: number,
	CentrifugalDrift: number,

	ProximityCheckDistance: number,

	ImpactMinSpeed: number,
	ImpactSpeedRatio: number,
	ImpactFrames: number,
	ImpactKnockback: number,

	BrakeSmoothTime: number,
	TurbulenceFrequency: number,
	TurbulenceBankAmount: number,
	TurbulencePitchAmount: number,
	TurbulenceYawAmount: number,
	AccelerationReference: number,
	AccelerationPitchAmount: number,
	AccelerationLeanSmoothTime: number,
	ForwardSwaySpeed: number,
	ForwardSwayFrequency: number,
	ForwardSwayBankAmount: number,
	ForwardSwayPitchAmount: number,

	BarrelRollDuration: number,
	BarrelRollTurns: number,
	BarrelRollEasingStyle: Enum.EasingStyle,
	BarrelRollEasingDirection: Enum.EasingDirection,
	BarrelRollSpeed: number,
	BarrelRollAccelerationSmoothTime: number,
	BarrelRollCooldown: number,
	BarrelRollOrientationResponsiveness: number,
	BarrelRollMinForwardBlend: number,
}

local Physics: PhysicsConfig = {
	AutoLandOnGround = true,
	GroundCheckDistance = 4,
	LandGraceTime = 0.6,

	CruiseSpeed = 100,
	BoostSpeed = 200,
	AccelerationSmoothTime = 0.22,
	BoostAccelerationSmoothTime = 0.16,
	DecelerationSmoothTime = 0.3,
	LaunchUpwardImpulse = 26,
	HoverSpeedThreshold = 6,
	HoverBobSpeed = 5.5,
	HoverBobFrequency = 0.45,
	HoverRockAmount = 4,

	OrientationResponsiveness = 30,
	FacingSmoothTime = 0.12,
	FacingSmoothMaxSpeed = 30,
	OrientationSpeedThreshold = 4,
	TurnRateSmoothTime = 0.12,
	MaxBankAngle = 38,
	BankPerTurnRate = 11,
	BankDirection = 1,
	BankFrequency = 2.6,
	BankDamping = 0.55,
	MaxPitchAngle = 55,
	AscendPitchAngle = 89,
	PitchFrequency = 2.2,
	PitchDamping = 0.6,

	DiveSpeedBonus = 0.65,
	ClimbSpeedPenalty = 0.4,
	TurnAgilitySmoothTime = 0.22,
	CentrifugalDrift = 14,

	ProximityCheckDistance = 35,

	ImpactMinSpeed = 55,
	ImpactSpeedRatio = 0.35,
	ImpactFrames = 3,
	ImpactKnockback = 45,

	BrakeSmoothTime = 0.08,
	TurbulenceFrequency = 0.5,
	TurbulenceBankAmount = 4.5,
	TurbulencePitchAmount = 3,
	TurbulenceYawAmount = 3.5,
	AccelerationReference = 300,
	AccelerationPitchAmount = 9,
	AccelerationLeanSmoothTime = 0.12,
	ForwardSwaySpeed = 18,
	ForwardSwayFrequency = 0.3,
	ForwardSwayBankAmount = 12,
	ForwardSwayPitchAmount = 7,

	BarrelRollDuration = 1.0,
	BarrelRollTurns = 1,
	BarrelRollEasingStyle = Enum.EasingStyle.Sine,
	BarrelRollEasingDirection = Enum.EasingDirection.InOut,
	BarrelRollSpeed = 260,
	BarrelRollAccelerationSmoothTime = 0.2,
	BarrelRollCooldown = 2,
	BarrelRollOrientationResponsiveness = 85,
	BarrelRollMinForwardBlend = 0.5,
}

return Physics
````

## s0378-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Config/VFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `04c4086076c14134e05ac356543fa655e96c755ed13397c392a56c9975e98200`.

````lua
--!strict

export type VFXConfig = {
	AnimationFadeTime: number,
	AnimationBlendSmoothTime: number,
	ForwardAnimationReferenceSpeed: number,
	MinAnimationSpeed: number,
	MaxAnimationSpeed: number,

	ScreenEffectDepth: number,
	ScreenEffectStartBlend: number,
	ScreenEffectStopBlend: number,
	ScreenEffectStartDelay: number,
	ToggleScreenEffectDuration: number,

	TrailSpeedThreshold: number,
	TrailStopSpeedFactor: number,
	FloatVFXExitSpeedFactor: number,
	TrailStateAttribute: string,
	FloatVFXStateAttribute: string,
	FlyForwardVFXStateAttribute: string,
	FlyForwardVFXDistance: number,
	TrailMaxEventsPerSecond: number,
	TrailMaxBurstDuration: number,
	TrailLaunchBurstDuration: number,
	TrailLimbs: { string },
}

local VFX: VFXConfig = {
	AnimationFadeTime = 0.25,
	AnimationBlendSmoothTime = 0.18,
	ForwardAnimationReferenceSpeed = 95,
	MinAnimationSpeed = 0.7,
	MaxAnimationSpeed = 1.6,

	ScreenEffectDepth = 0,
	ScreenEffectStartBlend = 0.6,
	ScreenEffectStopBlend = 0.35,
	ScreenEffectStartDelay = 1.5,
	ToggleScreenEffectDuration = 0.65,

	TrailSpeedThreshold = 35,
	TrailStopSpeedFactor = 0.8,
	FloatVFXExitSpeedFactor = 1.6,

	TrailStateAttribute = "FlightTrailActive",
	FloatVFXStateAttribute = "FlightFloatVFXActive",
	FlyForwardVFXStateAttribute = "FlightForwardVFXActive",
	FlyForwardVFXDistance = 4,
	TrailMaxEventsPerSecond = 12,
	TrailMaxBurstDuration = 3,
	TrailLaunchBurstDuration = 0.7,
	TrailLimbs = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" },
}

return VFX
````

## s0379-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/DampedSpring.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d5aea8673c50860657841664e26f4102a2544c9e83aaedb64c7c7658d4480227`.

````lua
--!strict

const DampedSpring = {}
DampedSpring.__index = DampedSpring

export type DampedSpring<T> = typeof(setmetatable(
	{} :: {
		Current: T,
		Target: T,
		Velocity: T,
		Frequency: number,
		Damping: number,
	},
	DampedSpring
))

function DampedSpring.new<T>(Initial: T, Frequency: number, Damping: number): DampedSpring<T>
	const self = setmetatable({
		Current = Initial,
		Target = Initial,
		Velocity = (Initial :: any) * 0,
		Frequency = Frequency,
		Damping = Damping,
	}, DampedSpring)

	return self :: any
end

function DampedSpring.Update<T>(self: DampedSpring<T>, DeltaTime: number): T
	if DeltaTime <= 0 then
		return self.Current
	end

	const Omega = 2 * math.pi * self.Frequency
	const F = 1 + 2 * DeltaTime * self.Damping * Omega
	const OO = Omega * Omega
	const HOO = DeltaTime * OO
	const HHOO = DeltaTime * HOO
	const DetInv = 1 / (F + HHOO)

	const Position = self.Current :: any
	local Velocity = self.Velocity :: any
	local Target = self.Target :: any

	const DetX = Position * F + Velocity * DeltaTime + Target * HHOO
	const DetV = Velocity + (Target - Position) * HOO

	self.Current = (DetX * DetInv) :: any
	self.Velocity = (DetV * DetInv) :: any

	return self.Current
end

function DampedSpring.Reset<T>(self: DampedSpring<T>, Value: T)
	self.Current = Value
	self.Target = Value
	self.Velocity = (Value :: any) * 0
end

function DampedSpring.Impulse<T>(self: DampedSpring<T>, Velocity: T)
	self.Velocity = ((self.Velocity :: any) + (Velocity :: any)) :: any
end

return DampedSpring
````

## s0380-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `593d89def476bb2d48bc398a741bbeccf83850932c3b304d704a185212911fe4`.

````lua
-- The license is placed inside a string in order for it to be preserved when the code is decompiled
-- Even if the engine retains the entire string in memory, it's only around 3.5kB
local _ = [[
Preamble.
Disclaimer: nothing stated in this preamble is legal advice.

This is a simple license that allows anyone to use the emit module in their Roblox games.

1. You cannot use the module in anything that isn't a Roblox game. For example, it means
that you cannot create a plugin using this module.

2. You are allowed to use the module commercially in your games.

3. You are free to share the module with other developers so they can use it in their games,
as long as the license is retained.

4. You can modify and share the module as long as you follow the terms of the license. All
derivates of the module must have the same license.

5. If you break the terms and conditions of the license, you are required to stop the use and
distribution of the module immediately.

End of preamble.

VFX Forge Developer License (VFX-DL) Version 1.1

Copyright (c) 2025 zilibobi

1. Definitions.
   - "Module" means the source code and any compiled form of the Emit Module.
   - "You" means any individual or organization exercising the rights granted herein.
   - "Derivative Work" means any work based upon or incorporating the Module.
   - "Roblox Experience" means a user-facing game or simulation that runs on the
   Roblox platform, created using Roblox Studio and played via the Roblox client.

2. Grant of Rights.
   Permission is hereby granted, free of charge, to You to use, reproduce,
   prepare Derivative Works of, publicly display, publicly perform, sublicense,
   and distribute the Module, **solely when embedded in the runtime environment of
   a Roblox Experience** (including playtesting in Roblox Studio), and **not** when
   loaded by any Roblox Studio plugin or other developer tool, running in any context
   that has access to API methods or permissions unavailable to runtime scripts within
   Roblox Experiences (excluding the Roblox Studio command bar feature, when used for
   the purpose of viewing finished effects). You may distribute the Module or Derivative
   Work to other developers, provided they use it only within the permitted runtime
   context described above.

3. Conditions.
   a. Copyleft.
       Any Derivative Work, including modified or extended versions of the Module, that
       You distribute must be licensed under the exact same terms as this VFX-DL.
   b. Redistribution.
       You must include a copy of this license text with any distribution of the Module or Derivative Work.
   c. No Other Contexts.
       You may not embed, load, or distribute the Module within any Roblox Studio
       plugin, editor extension, command-line tool, test harness, or any code running
       under Studio outside of normal game runtime.

4. Disclaimer of Warranty.
    The Module is provided "AS IS," without warranty of any kind, express or implied,
    including but not limited to the warranties of merchantability, fitness for a
    particular purpose, and noninfringement.

5. Limitation of Liability.
    In no event shall the authors or copyright holders be liable for any claim,
    damages, or other liability arising from, out of, or in connection with the
    Module or the use or other dealings in the Module.

6. Termination.
    If You violate the terms of this License, Your rights under this VFX-DL will
    terminate automatically. Upon termination, You must cease all use and distribution
    of the Module and any Derivative Works.

7. Versioning.
    This license applies to Version 1.0 of the VFX-DL. Future versions may be published
    by the copyright holder.

8. Commercial use.
    This License permits commercial use within the scope defined in Section 2.

9. Trademarks and branding.
    Nothing in this License grants permission to use the trade names, trademarks, service marks,
    or product names of the Licensor.
]]

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local logger = require("@self/mod/logger")
local utility = require("@self/mod/utility")
local attributes = require("@self/mod/attributes")

local Sound = require("@self/effects/sound")
local Bezier = require("@self/effects/bezier")
local Lightning = require("@self/effects/lightning")
local CameraShake = require("@self/effects/camera_shake")
local ShockwaveRing = require("@self/effects/shockwave_ring")
local ShockwaveLine = require("@self/effects/shockwave_line")
local ShockwaveDebris = require("@self/effects/shockwave_debris")

local caches = require("@self/services/caches")
local effects = require("@self/services/effects")
local texture_loader = require("@self/services/texture_loader")
local enabled_effects = require("@self/services/enabled_effects")

local PluginContext = utility.PLUGIN_CONTEXT
local ServerContext = utility.SERVER_CONTEXT

type params = {}

local api = {}

api.scope = {}
api.setup = false

function api.init(params: params?)
  if api.setup then
    return
  end

  if ServerContext then
    task.spawn(function()
      local done = false
      local tries = 0

      local lastErr

      repeat
        tries += 1

        local ok, err = pcall(utility.setCollisionGroups, utility.COLLISION_GROUPS)

        done = ok
        lastErr = err

        if not done then
          task.wait(tries)
        end
      until done or tries >= 5

      if not done then
        logger.warn(
          `couldn't register necessary collision groups after {tries} tries with the last error being: {lastErr}`
        )
      end
    end)
  end

  api.setup = true

  if RunService:IsServer() and not PluginContext then
    return
  end

  api.caches = caches.init(api.scope)

  shared.vfx = api

  -- init services
  effects.init(api)

  texture_loader.init(api.scope)
  enabled_effects.init(api.scope, api.caches.shared_part, effects)

  -- init effects
  Sound.init()
  CameraShake.init()

  Bezier.init(api.caches.shared_part)
  Lightning.init(api.caches.shared_part)
  ShockwaveRing.init(api.caches.shared_part)
  ShockwaveLine.init(api.caches.shared_part)
  ShockwaveDebris.init(api.caches.shared_part)
end

function api.deinit()
  if not api.setup then
    return
  end

  api.setup = false

  shared.vfx = nil

  if RunService:IsServer() and not PluginContext then
    return
  end

  utility.cleanupScope(api.scope)

  effects.deinit()

  Sound.deinit()
  Bezier.deinit()
  Lightning.deinit()
  CameraShake.deinit()
  ShockwaveRing.deinit()
  ShockwaveLine.deinit()
  ShockwaveDebris.deinit()

  local cleanupObjects = CollectionService:GetTagged(utility.CLEANUP_TAG)

  for _, obj in cleanupObjects do
    obj:Destroy()
  end
end

local function fullEmit(scale: number, depth: number, ...: Instance)
  if not api.setup then
    logger.error("not initialized")
  end

  return effects.emit(depth, ...)
end

function api.emit(vfxOrScale: number | Instance, ...: Instance)
  if typeof(vfxOrScale) ~= "number" then
    return fullEmit(1, 0, vfxOrScale, ...)
  else
    return fullEmit(vfxOrScale, 0, ...)
  end
end

function api.emitWithDepth(depth: number, ...: Instance)
  return fullEmit(1, depth, ...)
end

function api.enable(obj: Instance)
  if obj:IsA("ParticleEmitter") or obj:IsA("Beam") then
    obj.Enabled = true
    return
  end

  if attributes.isCached(obj) then
    attributes.trigger(obj, "Enabled", true)
  else
    obj:SetAttribute("Enabled", true)
  end
end

function api.disable(obj: Instance)
  if obj:IsA("ParticleEmitter") or obj:IsA("Beam") then
    obj.Enabled = false
    return
  end

  if attributes.isCached(obj) then
    attributes.trigger(obj, "Enabled", false)
  else
    obj:SetAttribute("Enabled", false)
  end
end

function api.cacheAttributes(obj: Instance)
  if utility.SERVER_CONTEXT then
    logger.error("attributes can only be cached in a client-side context")
  end

  if not obj:IsDescendantOf(ReplicatedStorage) then
    logger.error("attributes can only be cached for VFX inside ReplicatedStorage")
  end

  for _, v in obj:GetDescendants() do
    attributes.cache(v)
  end
end

function api.restoreAttributes(obj: Instance)
  if utility.SERVER_CONTEXT then
    logger.error("attributes can only be restored in a client-side context")
  end

  for _, v in obj:GetDescendants() do
    attributes.restore(v)
  end
end

return api
````

## s0381-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/beam.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `fe3484c29afd37fe8ae8dbcbdf9941ca9b3aa1dc8dd86f1194cb02d9ffaf547b`.

````lua
--!nolint LocalShadow
local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")
local flipbook_common = require("../mod/common/flipbook")

local Promise = require("../pkg/Promise")

local rng = Random.new()

local function getLegacyWidths(obj: Beam, scale: number)
  local w0 = attr.get(obj, "Width0", obj.Width0, true) * scale
  local w1 = attr.get(obj, "Width1", obj.Width1, true) * scale

  local s_w0 = attr.get(obj, "StartWidth0", obj.Width0, true) * scale
  local s_w1 = attr.get(obj, "StartWidth1", obj.Width1, true) * scale

  return w0, w1, s_w0, s_w1
end

local beam = {}

function beam.emit(ref: Beam, obj: Beam, scope: types.scope, scale: number)
  local emitOnFinish = scope.effects.prepareEmitOnFinish(obj, scope)

  local a1, a2, a3, a4 = getLegacyWidths(ref, scale)

  local w1 = attr.get(ref, "Width0_Start", a3)
  local w2 = attr.get(ref, "Width0_End", a1)
  local w3 = attr.get(ref, "Width1_Start", a4)
  local w4 = attr.get(ref, "Width1_End", a2)

  local c1 = attr.get(ref, "CurveSize0_Start", obj.CurveSize0)
  local c2 = attr.get(ref, "CurveSize0_End", obj.CurveSize0)
  local c3 = attr.get(ref, "CurveSize1_Start", obj.CurveSize1)
  local c4 = attr.get(ref, "CurveSize1_End", obj.CurveSize1)

  local emitDelay = attr.get(ref, "EmitDelay", 0)

  local legacy_duration = attr.get(ref, "Duration", 1, true)
  local legacy_tpScale = attr.get(ref, "EndTransparencyScale", 1, true)

  local durationRange = attr.getRange(
    ref,
    "EffectDuration",
    NumberRange.new(legacy_duration, legacy_duration),
    NumberRange.new(0, math.huge)
  )

  local lengthScaleRangeStart = attr.get(ref, "Length_Scale_Start", NumberRange.new(1, 1))
  local lengthScaleRangeEnd = attr.get(ref, "Length_Scale_End", NumberRange.new(1, 1))

  local texLengthStart = attr.get(ref, "Length_Texture_Start", ref.TextureLength)
  local textLengthEnd = attr.get(ref, "Length_Texture_End", ref.TextureLength)

  local duration = rng:NextNumber(durationRange.Min, durationRange.Max)

  local lengthScaleEnd = rng:NextNumber(lengthScaleRangeEnd.Min, lengthScaleRangeEnd.Max)
  local lengthScaleStart = rng:NextNumber(lengthScaleRangeStart.Min, lengthScaleRangeStart.Max)

  local tStart, tEnd =
    attr.get(ref, "Transparency_Scale_Start", 1), attr.get(ref, "Transparency_Scale_End", legacy_tpScale)

  local texSpeedStart = attr.get(ref, "Speed_Texture_Start", ref.TextureSpeed)
  local texSpeedEnd = attr.get(ref, "Speed_Texture_End", ref.TextureSpeed)

  local speedStart = attr.get(ref, "Speed_Start", 1)
  local speedEnd = attr.get(ref, "Speed_End", 1)

  local baseTexSpeed = obj.TextureSpeed

  task.wait(emitDelay)

  obj.Enabled = true

  local promises = {}
  local currentSpeed = 1

  local speedTween

  local env = scope.effects.emitNested(obj, scope.depth + 1)
  table.insert(promises, env.Finished)

  if texSpeedStart ~= texSpeedEnd then
    tween.fromParams(attr.get(ref, "Speed_Texture_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
      baseTexSpeed = utility.lerp(texSpeedStart, texSpeedEnd, alpha)
      obj.TextureSpeed = baseTexSpeed * currentSpeed

      return deltaTime
    end)
  end

  if speedStart ~= speedEnd then
    speedTween = tween.fromParams(
      attr.get(ref, "Speed_Curve", utility.default_bezier),
      attr.get(obj, "Speed_Duration", 0.1),
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)

        obj.TextureSpeed = baseTexSpeed * currentSpeed

        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  end

  local refTpKp = ref.Transparency.Keypoints

  local numKeypoints = #refTpKp
  local scaledKeypoints = table.create(numKeypoints)

  local keypointData = table.create(numKeypoints)

  for i, kp in refTpKp do
    keypointData[i] = {
      time = kp.Time,
      value = kp.Value,
      envelope = kp.Envelope,
    }
  end

  local lastTScale = nil

  local function setTScale(tscale: number)
    if lastTScale and math.abs(tscale - lastTScale) < 0.001 then
      return
    end

    lastTScale = tscale

    local offset = tscale > 1 and tscale - 1 or 1 - tscale

    for i, kd in keypointData do
      local value = kd.value
      local base = tscale > 1 and (1 - value) or -value

      scaledKeypoints[i] = NumberSequenceKeypoint.new(kd.time, value + base * offset, kd.envelope)
    end

    obj.Transparency = NumberSequence.new(scaledKeypoints)
  end

  local att0, att1 = obj.Attachment0, obj.Attachment1
  local cf0, cf1 = att0 and att0.CFrame, att1 and att1.CFrame

  local function setLengthScale(scale: number)
    if not cf0 or not cf1 then
      return
    end

    -- calculate the original offset vector from att0 to att1
    local offset = cf1.Position - cf0.Position
    local halfOffset = offset * 0.5

    -- calculate center point
    local center = cf0.Position + halfOffset

    -- scale the half-offsets and apply from center
    local scaledHalfOffset = halfOffset * scale

    att0.CFrame = CFrame.new(center - scaledHalfOffset) * (cf0 - cf0.Position)
    att1.CFrame = CFrame.new(center + scaledHalfOffset) * (cf1 - cf1.Position)
  end

  table.insert(scope, function()
    setLengthScale(1)
  end)

  if tStart ~= tEnd then
    table.insert(
      scope,
      tween.fromParams(
        attr.get(ref, "Transparency_Scale_Curve", utility.default_bezier),
        duration,
        function(alpha, deltaTime)
          setTScale(utility.lerp(tStart, tEnd, alpha))
          return deltaTime * currentSpeed
        end,
        speedTween
      )
    )
  elseif tStart ~= 1 then
    setTScale(tStart)
  end

  if texLengthStart ~= textLengthEnd then
    table.insert(
      scope,
      tween.fromParams(
        attr.get(ref, "Length_Texture_Curve", utility.default_bezier),
        duration,
        function(alpha, deltaTime)
          obj.TextureLength = utility.lerp(texLengthStart, textLengthEnd, alpha)
          return deltaTime * currentSpeed
        end,
        speedTween
      )
    )
  end

  if lengthScaleStart ~= lengthScaleEnd then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Length_Scale_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        local x = utility.lerp(lengthScaleStart, lengthScaleEnd, alpha)

        setLengthScale(x)

        return deltaTime * currentSpeed
      end, speedTween)
    )
  elseif texLengthStart ~= 1 then
    setLengthScale(lengthScaleStart)
  end

  if w1 ~= w2 then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Width0_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        obj.Width0 = utility.lerp(w1, w2, alpha)
        return deltaTime * currentSpeed
      end, speedTween)
    )
  else
    obj.Width0 = w1
  end

  if w3 ~= w4 then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Width1_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        obj.Width1 = utility.lerp(w3, w4, alpha)
        return deltaTime * currentSpeed
      end, speedTween)
    )
  else
    obj.Width1 = w3
  end

  if c1 ~= c2 then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "CurveSize0_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        obj.CurveSize0 = utility.lerp(c1, c2, alpha)
        return deltaTime * currentSpeed
      end, speedTween)
    )
  else
    obj.Width0 = w1
  end

  if c3 ~= c4 then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "CurveSize1_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        obj.CurveSize1 = utility.lerp(c3, c4, alpha)
        return deltaTime * currentSpeed
      end, speedTween)
    )
  else
    obj.Width1 = w3
  end

  -- flipbook support
  local flipbookDuration = 0
  local flipbook = flipbook_common.getFlipbookData(ref)

  if flipbook then
    local config = {
      ref = ref,
      frames = flipbook,
      speedTween = speedTween,
      effectDuration = duration,

      curve = attr.get(ref, "Flipbook_Change_Curve", utility.linear_bezier),
      duration = attr.get(ref, "Flipbook_Change_Duration", duration),

      getSpeed = function()
        return currentSpeed
      end,

      setTexture = function(texture)
        obj.Texture = texture
      end,
    }

    flipbookDuration = flipbook_common.getChangeDuration(config)

    table.insert(
      scope,
      tween.fromParams(config.curve, flipbookDuration, flipbook_common.createUpdateCallback(config), speedTween)
    )
  end

  tween.timer(math.max(duration, flipbookDuration), function(deltaTime, elapsed)
    return if currentSpeed > 0 or (elapsed > 0 and speedTween and speedTween.Connected)
      then deltaTime * currentSpeed
      else nil
  end, speedTween, scope)

  if emitOnFinish then
    local env = scope.effects.emitOnFinish(emitOnFinish, obj.Parent or workspace.Terrain, scope.depth + 1)
    table.insert(promises, env.Finished)
  end

  Promise.all(promises):await()
end

return beam
````

## s0382-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/bezier.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0492bd748eef3d1319139515d28dfddac1b5f75211ed0a04655625d4dea1e60d`.

````lua
--!nolint LocalShadow
local RunService = game:GetService("RunService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")
local bezier_common = require("../mod/common/bezier")

local Bezier = require("../obj/Bezier")
local Promise = require("../pkg/Promise")
local ObjectCache = require("../obj/ObjectCache")

local bezier = {}

local part_cache: ObjectCache.ObjectCache?

function bezier.init(cache)
  part_cache = cache
end

function bezier.deinit()
  part_cache = nil
end

local function readBezierAttributes(ref: Attachment)
  return {
    -- animation
    facePath = attr.get(ref, "FacePath", false),
    arcSpace = attr.get(ref, "ArcSpace", false),

    -- rotation
    rotSpeedStart = attr.getRange(ref, "RotSpeed_Start", NumberRange.new(0, 0)),
    rotSpeedEnd = attr.getRange(ref, "RotSpeed_End", NumberRange.new(0, 0)),
    minInitRot = attr.get(ref, "MinInitRot", vector.zero),
    maxInitRot = attr.get(ref, "MaxInitRot", vector.zero),

    -- curves
    speedCurve = attr.get(ref, "Speed_Curve", utility.default_bezier),
    speedDuration = attr.get(ref, "Speed_Duration", 0.1),
    easingCurve = attr.get(ref, "Easing_Curve", utility.linear_bezier),
  }
end

function bezier.emit(ref: Attachment, refObj: Part, scope: types.scope, mustEmit: boolean?)
  local root = ref:FindFirstChild("Points")

  if not root or not root:IsA("Attachment") or not part_cache then
    return
  end

  local common = bezier_common.readCommonAttributes(ref)
  local attrs = readBezierAttributes(ref)

  local drawFunc = bezier_common.drawFuncMap[common.shapeType]
    and bezier_common.drawFuncMap[common.shapeType][common.shapeStyle]

  if not drawFunc then
    return
  end

  local useDuration = common.emitDuration > 0

  task.wait(common.emitDelay)

  if useDuration and not mustEmit then
    attr.trigger(ref, "Enabled", true)

    if common.speedStart ~= common.speedEnd then
      attr.setState(ref, "SpeedTweening", true)

      table.insert(
        scope,
        tween.fromParams(
          attrs.speedCurve,
          attrs.speedDuration,
          function(alpha, deltaTime)
            attr.setState(ref, "SpeedOverride", utility.lerp(common.speedStart, common.speedEnd, alpha))
            return deltaTime
          end,
          nil,
          function()
            attr.setState(ref, "SpeedTweening", nil)
          end
        )
      )
    end

    task.wait(common.emitDuration)

    attr.trigger(ref, "Enabled", false)
    attr.clearState(ref)

    return
  end

  if common.emitCount <= 0 then
    return
  end

  local parent = bezier_common.validateParent(ref)

  if not parent then
    return
  end

  local originCFrame, originSize = utility.getTransformedOriginExtents(parent)

  if not originCFrame then
    return
  end

  local endPoint, endT1 = bezier_common.findEndAttachments(ref)
  local points = utility.getBezierPoints(root)

  local rng = Random.new()
  local baseBezier = not endPoint and Bezier.new(points)

  -- Hitbox params
  local hitboxParams = bezier_common.createHitboxParams({
    enabled = common.hitboxEnabled,
    collisionGroup = common.hitboxCollisionGroup,
    filterTag = common.hitboxFilterTag,
    filterType = common.hitboxFilterType,
    ignoreCanCollide = common.hitboxIgnoreCanCollide,
  }, parent, root)

  local promises = {}

  for _ = 1, common.emitCount do
    local rotSpeedStart = rng:NextNumber(attrs.rotSpeedStart.Min, attrs.rotSpeedStart.Max)
    local rotSpeedEnd = rng:NextNumber(attrs.rotSpeedEnd.Min, attrs.rotSpeedEnd.Max)

    local initRot = vector.create(
      rng:NextNumber(attrs.minInitRot.x, attrs.maxInitRot.x),
      rng:NextNumber(attrs.minInitRot.y, attrs.maxInitRot.y),
      rng:NextNumber(attrs.minInitRot.z, attrs.maxInitRot.z)
    )

    local duration = rng:NextNumber(common.duration.Min, common.duration.Max)
    local lifetime = common.projectileEnabled
      and rng:NextNumber(common.projectileLifetime.Min, common.projectileLifetime.Max)

    table.insert(
      promises,
      Promise.new(function(resolve)
        -- Calculate emission CFrame
        local cf = bezier_common.calculateEmissionCFrame(originCFrame, originSize, {
          face = common.face,
          spreadAngle = common.spreadAngle,
          mirror = common.mirror,
          mirrorRot = common.mirrorRot,
          partial = common.partial,
          emissionDirection = common.emissionDirection,
        }, drawFunc, rng, endPoint, parent:IsA("Attachment"))

        -- create bezier
        local pathBezier = baseBezier or bezier_common.createBezierWithEndpoint(points, cf, endPoint, endT1)
        local getPos = bezier_common.createPosGetter(pathBezier, points, cf, endPoint, attrs.arcSpace)

        -- get part from cache
        local cacheId = utility.getRandomId()

        if not part_cache then
          resolve()
          return
        end

        local objAbstr = part_cache:get(cacheId)
        objAbstr.CFrame = CFrame.new(getPos(0))

        local obj = objAbstr._getReal()

        utility.copyProperties(refObj, obj, utility.COPY_PART_PROPERTIES)
        utility.copyProperties(refObj, obj, utility.COPY_EXTENDED_PART_PROPERTIES)

        -- clone children from reference
        do
          local clone = refObj:Clone()
          for _, child in clone:GetChildren() do
            child.Parent = obj
          end
          clone:Destroy()
        end

        local emitOnFinish = scope.effects.prepareEmitOnFinish(obj, scope)
        local env = scope.effects.emitNested(obj, scope.depth + 1)

        table.insert(promises, env.Finished)

        table.insert(scope, function()
          if part_cache then
            part_cache:free(cacheId)
          end
        end)

        -- animation state
        local lastPos = Vector3.zero
        local lastVelocity = Vector3.zero

        local didHit = false
        local finished = false

        local prevCF = CFrame.identity
        local currentSpeed = common.speedStart

        local currentRot = CFrame.fromOrientation(initRot.x, initRot.y, initRot.z)
        local currentRotSpeed = rotSpeedStart

        local function onFinish()
          if finished then
            return
          end

          if common.syncPosition then
            local initOrigin = utility.getTransformedOriginExtents(parent)
            local initPartPos = objAbstr.CFrame

            local function updatePos()
              objAbstr.CFrame = utility.getTransformedOriginExtents(parent) * initOrigin:ToObjectSpace(initPartPos)
            end

            local id = utility.getRandomId()

            RunService:BindToRenderStep(id, utility.RENDER_PRIORITY + scope.depth, updatePos)

            table.insert(scope, function()
              RunService:UnbindFromRenderStep(id)
            end)
          end

          finished = true

          local finishEnv = scope.effects.emitOnFinish(emitOnFinish, obj, scope.depth + 1)
          finishEnv.Finished:finally(function()
            resolve()
          end)
        end

        local function shapecast()
          if not common.hitboxEnabled then
            return false
          end

          local result = workspace:GetPartsInPart(obj, hitboxParams)
          return result[1] ~= nil
        end

        -- Speed tween
        local speedTween

        if common.speedStart ~= common.speedEnd and not attr.getState(ref, "SpeedOverride", nil) then
          speedTween = tween.fromParams(attrs.speedCurve, attrs.speedDuration, function(alpha, deltaTime)
            currentSpeed = utility.lerp(common.speedStart, common.speedEnd, alpha)
            return deltaTime
          end)

          table.insert(scope, speedTween)
        end

        local function getEffectiveSpeed()
          return attr.getState(ref, "SpeedOverride", currentSpeed)
        end

        local function isSpeedTweening()
          return if speedTween then speedTween.Connected else attr.getState(ref, "SpeedTweening", false)
        end

        -- Rotation speed tween
        bezier_common.createPropertyTween(scope, ref, "RotSpeed", duration, rotSpeedStart, rotSpeedEnd, function(v)
          currentRotSpeed = v
        end, function()
          return getEffectiveSpeed()
        end, speedTween)

        -- main animation
        table.insert(
          scope,
          tween.fromParams(
            attrs.easingCurve,
            duration,
            function(alpha, deltaTime, elapsed)
              local pos1 = getPos(alpha)
              local newCF = CFrame.new(pos1)

              if attrs.facePath then
                local pos2 = getPos(math.clamp((elapsed + (1 / 60)) / duration, 0, 1))

                if pos1 ~= pos2 then
                  newCF = CFrame.lookAt(pos1, pos2)
                else
                  newCF *= prevCF.Rotation
                end
              end

              local add = initRot:Sign() * currentRotSpeed * utility.DEG_TO_RAD * deltaTime
              currentRot *= CFrame.fromOrientation(add.x, add.y, add.z)

              -- save current cframe before applying rotation
              prevCF = newCF
              newCF *= currentRot

              if common.syncPosition then
                objAbstr.CFrame = utility.getTransformedOriginExtents(parent) * originCFrame:ToObjectSpace(newCF)
              else
                objAbstr.CFrame = newCF
              end

              lastVelocity = (pos1 - lastPos) / deltaTime
              lastPos = pos1

              if shapecast() then
                onFinish()
                didHit = true
                return nil
              end

              local speed = getEffectiveSpeed()
              currentSpeed = speed

              if speed == 0 and not isSpeedTweening() then
                return nil
              end

              if (common.projectileEnabled and alpha * duration < lifetime) or not common.projectileEnabled then
                return deltaTime * speed
              else
                onFinish()
                return nil
              end
            end,
            speedTween,
            function(organic)
              if not common.projectileEnabled or didHit then
                if organic then
                  onFinish()
                end
                return
              end

              -- Projectile mode
              local dir = if common.projectileMatchEnd and endPoint
                then endPoint.WorldCFrame.LookVector
                else lastVelocity.Unit

              if dir ~= dir then
                dir = Vector3.zero
              end

              lastVelocity = dir * common.projectileSpeed

              local projectileOrigin = obj.Position
              local originCFrameAtProjectileInit = utility.getTransformedOriginExtents(parent)

              tween.timer(lifetime, function(deltaTime, elapsed)
                if common.syncPosition then
                  objAbstr.CFrame = utility.getTransformedOriginExtents(parent)
                    * originCFrameAtProjectileInit:ToObjectSpace(CFrame.new(projectileOrigin + lastVelocity * elapsed))
                else
                  objAbstr.CFrame = CFrame.new(projectileOrigin + lastVelocity * elapsed) * obj.CFrame.Rotation
                end

                if shapecast() then
                  onFinish()
                  didHit = true
                  return nil
                end

                local speed = getEffectiveSpeed()
                currentSpeed = speed

                return if speed > 0 or (elapsed > 0 and isSpeedTweening()) then deltaTime * speed else nil
              end, speedTween, scope, utility.RENDER_PRIORITY + scope.depth)

              if not didHit then
                onFinish()
              end
            end,
            true, -- start at zero, important for facepath to work on short durations
            utility.RENDER_PRIORITY + scope.depth
          )
        )
      end)
    )
  end

  Promise.all(promises):await()

  task.wait(common.destroyDelay)
end

return bezier
````

## s0383-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/camera_shake.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `02d100fbbbdab266da00c9c44942e3fed6e1d21d02582c3850506bd880c2ae8f`.

````lua
local RunService = game:GetService("RunService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local Shake = require("../pkg/Shake")

local activeShakes = {}
local totalShakeCF = CFrame.identity

local function updateCamera()
  if #activeShakes == 0 then
    return
  end

  local camera = workspace.CurrentCamera

  if not RunService:IsRunning() then
    camera.CFrame *= totalShakeCF:Inverse()

    -- I <3 THE STUDIO CAMERA SYSTEM !!!! YAYAY AIHU;S H;GDFAH GSDFL
    local cf = camera.CFrame
    local rx, ry = cf:ToOrientation()

    -- NO HAX ALLOWED!!!!!!!
    camera.CFrame = CFrame.new(cf.Position) * CFrame.fromOrientation(rx, ry, 0)
  end

  local totalPos = vector.zero
  local totalRot = CFrame.identity

  local stillActive = {}

  for _, v in activeShakes do
    if v.done then
      continue
    end

    totalPos += v.pos
    totalRot *= CFrame.Angles(v.rot.x, v.rot.y, v.rot.z)

    table.insert(stillActive, v)
  end

  activeShakes = stillActive

  local total = CFrame.new(totalPos) * totalRot

  if not RunService:IsRunning() then
    totalShakeCF = total
  end

  camera.CFrame *= total
end

local camera_shake = {}

local conn
local lastCameraCf

function camera_shake.init()
  if conn then
    return
  end

  if RunService:IsRunning() then
    conn = RunService.Heartbeat:Connect(function()
      if not lastCameraCf then
        return
      end

      workspace.CurrentCamera.CFrame = lastCameraCf
    end)
  end

  RunService:BindToRenderStep("forge_updateCameraShake", Enum.RenderPriority.Last.Value + 1, updateCamera)
end

function camera_shake.deinit()
  if conn then
    conn:Disconnect()
    conn = nil
  end

  RunService:UnbindFromRenderStep("forge_updateCameraShake")
end

function camera_shake.emit(ref: RayValue, scope: types.scope)
  local emitDelay = attr.get(ref, "EmitDelay", 0)
  local emitDuration = attr.get(ref, "EmitDuration", 0)

  local falloff = attr.get(ref, "Falloff", 30)

  local amplitude = attr.get(ref, "Amplitude", 2.5)
  local frequency = attr.get(ref, "Frequency", 0.2)

  local fadeInTime = attr.get(ref, "FadeInTime", 0.3)
  local fadeOutTime = attr.get(ref, "FadeOutTime", 2)
  local sustainTime = attr.get(ref, "SustainTime", 1)

  local posInfluence = attr.get(ref, "PositionInfluence", vector.one)
  local rotInfluence = attr.get(ref, "RotationInfluence", vector.one * 0.2)

  local speedStart = attr.get(ref, "Speed_Start", 1)
  local speedEnd = attr.get(ref, "Speed_End", 1)

  local sustained = emitDuration > 0

  local shake = Shake.new()
  shake.Sustain = sustained
  shake.Amplitude = amplitude
  shake.Frequency = frequency
  shake.FadeInTime = fadeInTime
  shake.FadeOutTime = fadeOutTime
  shake.SustainTime = sustainTime
  shake.PositionInfluence = posInfluence
  shake.RotationInfluence = rotInfluence

  local currentSpeed = 1

  local elapsed = 0

  shake.TimeFunction = function()
    return elapsed
  end

  if speedStart ~= speedEnd then
    local speedTween = tween.fromParams(
      attr.get(ref, "Speed_Curve", utility.default_bezier),
      attr.get(ref, "Speed_Duration", 0.1),
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)
        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  end

  table.insert(
    scope,
    RunService.RenderStepped:Connect(function(deltaTime)
      elapsed += deltaTime * currentSpeed
    end)
  )

  local obj = {
    done = false,
    pos = vector.zero,
    rot = vector.zero,
  }

  task.wait(emitDelay)

  table.insert(activeShakes, obj)

  local thread = coroutine.running()

  shake:BindToRenderStep(Shake.NextRenderName(), utility.RENDER_PRIORITY + scope.depth, function(pos, rot, isDone)
    local camera = workspace.CurrentCamera

    lastCameraCf = camera.CFrame

    local origin = ref:FindFirstAncestorOfClass("Attachment") or ref:FindFirstAncestorWhichIsA("BasePart")

    if origin then
      local originCFrame = utility.getTransformedOriginExtents(origin)
      local originPosition = originCFrame and originCFrame.Position or origin.Position

      local alpha = 1 - math.clamp((camera.CFrame.Position - originPosition).Magnitude / falloff, 0, 1)

      pos *= alpha
      rot *= alpha
    end

    obj.pos = pos
    obj.rot = rot
    obj.done = isDone

    if isDone then
      lastCameraCf = nil
      task.spawn(thread)
    end
  end)

  shake:Start()

  if sustained then
    task.wait(emitDuration)
    shake:StopSustain()
  end

  if not obj.done then
    coroutine.yield()
  end
end

return camera_shake
````

