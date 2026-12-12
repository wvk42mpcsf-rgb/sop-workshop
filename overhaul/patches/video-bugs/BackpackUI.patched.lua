-- PATCHED COPY (video-bug fixes, Dec 12 2026). Original: live-v1405 pack 33, StarterPlayer/StarterCharacterScripts/BackpackUI.client.lua
-- Apply on import over the live script. See overhaul/patches/video-bugs/FIXES.md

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

-- batch 32 (research §3.3): the hotbar slot border shows the held item's tier
-- (Fortnite rarity colours — the game's own ShopStyle RARITY_PAL, the same
-- palette the roll screen / Index already use; tier data lives in the
-- ItemRoster20 cards, M.get by tool name). Lazy + pcall-guarded like Defs
-- above, so a missing module never stops the hotbar. Non-Roster20 tools
-- (Starter Sword) and unknown tiers keep the plain OUTLINE.
local Roster, rosterTried, Style, styleTried = nil, false, nil, false
local TIER_HEX = { Common = "DCE1EC", Rare = "4FAAF8", Epic = "A95CF5" } -- ShopStyle PAL mid-stops (grey / blue / purple)
local function tierColorFor(tool)
	if not rosterTried then
		rosterTried = true
		pcall(function()
			local is = ReplicatedStorage:FindFirstChild("ItemSystem") or ReplicatedStorage:WaitForChild("ItemSystem", 3)
			local m = is and (is:FindFirstChild("ItemRoster20") or is:WaitForChild("ItemRoster20", 3))
			if m then Roster = require(m) end
		end)
	end
	if not Roster or not Roster.get then return nil end
	local card = nil
	pcall(function() card = Roster.get(tool.Name) end)
	local tier = card and card.tier
	if type(tier) ~= "string" then return nil end
	if not styleTried then
		styleTried = true
		pcall(function() Style = require(ReplicatedStorage:WaitForChild("ShopStyle", 3)) end)
	end
	if Style and Style.PAL and Style.RARITY_PAL then
		local pal = Style.PAL[Style.RARITY_PAL[string.upper(tier)]]
		if pal and pal[2] then return Color3.fromHex(pal[2]) end
	end
	local hex = TIER_HEX[tier]
	return hex and Color3.fromHex(hex) or nil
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
	-- video-bug Dec 12 (real client: the pill jumped 2s -> 4s mid-count): a later deadline landing
	-- mid-countdown (the 5 s extra giver handing RoundSystem's deadline back) reads as the timer
	-- running backwards. A small step later (under 3 s) while this countdown is still live shows
	-- as jitter: keep counting to the earlier deadline and let the reset at 0 pick the new one up.
	-- A real reschedule (3 s or more) still shows immediately.
	if type(at) == "number" and type(niState.curAt) == "number" and at > niState.curAt + 0.05
		and niState.curAt - serverNow > 0.5 and at - niState.curAt < 3 then
		at = niState.curAt
	end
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
			BackgroundTransparency = 0.52, -- the cooldown never erases the silhouette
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
		Position = UDim2.fromScale(0.5, 0.51),
		Size = UDim2.fromOffset(54, 28),
		BackgroundColor3 = SLOT_INK,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextSize = 24,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
		ZIndex = 9,
		Parent = button,
	})
	corner(cdLabel, 7)
	stroke(cdLabel, 1.5, OUTLINE, 0.35)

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
		slotData.holdStart = input.Position
		local heldTool = slotData.Tool
		slotData.held = false
		task.delay(HOLD_T, function()
			if slotData.holdTok ~= tok or slotData.holdInput ~= input or slotData.Tool ~= heldTool or not button.Visible then return end
			slotData.held = true
			showTooltip(slotData)
		end)
	end)
	local function endHold(input)
		if slotData.holdInput == nil or input ~= slotData.holdInput then return end
		if input.UserInputState == Enum.UserInputState.Cancel then
			slotData.cancelHold()
			hideTooltip(slotData)
			return
		end
		slotData.holdInput, slotData.holdStart = nil, nil
		slotData.holdTok = (slotData.holdTok or 0) + 1
		if slotData.held then
			hideTooltip(slotData)
			slotData.suppressClickUntil = os.clock() + 0.25
		end
		slotData.held = false
	end
 slotData.cancelHold = function()
  if slotData.holdInput or slotData.held then slotData.holdCancelled = true end
  slotData.holdInput, slotData.holdStart = nil, nil
  slotData.holdTok = (slotData.holdTok or 0) + 1
  slotData.held = false
 end
	slotData.endHold = endHold
	slotData.moveHold = function(input)
		if slotData.holdInput ~= input or not slotData.holdStart then return end
		if (input.Position - slotData.holdStart).Magnitude >= 12 then
			slotData.cancelHold()
			hideTooltip(slotData)
		end
	end
	button.InputEnded:Connect(endHold)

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
-- One shared touch listener for the whole rack, disposed on respawn. A swipe is
-- not an inspect or a tap, and cannot hand a held card to a replacement tool.
local function routeSlotTouch(input, method)
	if input.UserInputType ~= Enum.UserInputType.Touch then return end
	for _, list in ipairs({ hotbarSlots, invSlots }) do
		for _, slot in ipairs(list) do
			if slot.holdInput == input then slot[method](input) return end
		end
	end
end
local holdFocusConnections = {
 UserInputService.InputEnded:Connect(function(input) routeSlotTouch(input, "endHold") end),
 UserInputService.InputChanged:Connect(function(input) routeSlotTouch(input, "moveHold") end),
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
	local tight = slot.Button.Parent == hotbarContainer and hotbarContainer:GetAttribute("SOPPhoneRackTight")
	local rest = tight and 1 or (slot.liftTarget or 1)
	if slot.popTween then slot.popTween:Cancel() slot.popTween = nil end
	if tight or calmFx() then slot.Pop.Scale = rest return end
	slot.Pop.Scale = from
	slot.popTween = TweenService:Create(slot.Pop, TweenInfo.new(t or 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = rest})
	slot.popTween:Play()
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
		if slot.Tool ~= tool and slot.holdInput and slot.cancelHold then slot.cancelHold() hideTooltip(slot) end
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
		-- batch 32: tier-coloured slot border (§3.3). applyEquipped below owns
		-- the equipped colour; this paints the resting colour in the same update
		slot.Stroke.Color = tierColorFor(tool) or OUTLINE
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
		if slot.holdInput and slot.cancelHold then slot.cancelHold() hideTooltip(slot) end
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
		if slot.popTween then slot.popTween:Cancel() slot.popTween = nil end
		slot.liftTarget, slot.tightRack = 1, nil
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
	local tight = slot.Button.Parent == hotbarContainer and hotbarContainer:GetAttribute("SOPPhoneRackTight") == true
	local lift = (not tight and equipped) and 1.05 or 1
	if slot.Ring.Visible ~= equipped then
		slot.Ring.Visible = equipped
		slot.Stroke.Color = equipped and Color3.fromRGB(154, 204, 242) or (tierColorFor(slot.Tool) or OUTLINE) -- batch 32: unequip restores the tier colour, not plain OUTLINE
		slot.Stroke.Thickness = equipped and 2.5 or 1.5
		stopFillTween(slot)
		slot.Button.BackgroundColor3 = equipped and EQUIP_FILL or SLOT_INK
		if slot.Cover and slot.Cover.Visible then slot.Cover.BackgroundColor3 = slot.Button.BackgroundColor3 end
	end
	if slot.liftTarget ~= lift or slot.tightRack ~= tight then
		slot.liftTarget, slot.tightRack = lift, tight
		if slot.popTween then slot.popTween:Cancel() slot.popTween = nil end
		if tight or calmFx() or instant then
			slot.Pop.Scale = lift
		else
			slot.popTween = TweenService:Create(slot.Pop, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = lift})
			slot.popTween:Play()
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
