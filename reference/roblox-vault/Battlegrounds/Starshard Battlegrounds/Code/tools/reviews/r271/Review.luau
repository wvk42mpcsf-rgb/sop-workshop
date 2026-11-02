-- Lead Dev's Codex, 2026-10-23. Read-only R271 probes; copy to tests/review-r271.luau in scratch.
-- Reports known blocklist gaps as observations, never as acceptance successes.
local Blocklist = require("./lib/ipBlocklist")
local Registry = require("../src/shared/Data/HeroRegistry")
local Stance = require("../src/shared/Logic/StanceLogic")
local Before = require("./review-r271-before")
local Config = require("../src/shared/Config")
local Layout = require("../src/shared/Logic/HudLayout")
local Card = require("../src/shared/Logic/HeroCard")
local Probe = require("./review-r271-probe")

local counts = { blocked = 0, clean = 0, stanceSamples = 0, pickerTargets = 0 }
for _, entry in Blocklist.BLOCKED do
	assert(Blocklist.find(entry) ~= nil, entry)
	assert(Blocklist.find(string.upper(entry)) ~= nil, entry)
	assert(Blocklist.find((string.gsub(entry, " ", "-"))) ~= nil, entry)
	assert(Blocklist.find((string.gsub(entry, " ", "_"))) ~= nil, entry)
	assert(Blocklist.find((string.gsub(entry, " ", ""))) ~= nil, entry)
	counts.blocked += 5
end
for _, text in
	{
		"Thorn",
		"Thorax",
		"Starkly lit",
		"Doomsday clock",
		"iron",
		"Ironclad",
		"Steel Genius",
		"Star Soldier",
		"Storm King",
		"Rift Sage",
		"Rune Emperor",
		"Wild Claw",
		"Sky Swinger",
		"The thing is",
	}
do
	assert(Blocklist.find(text) == nil, text)
	counts.clean += 1
end
for _, text in { "Spiderman", "Spider--Man", "Spider_Man", "Doctor  Doom", "X-Men" } do
	assert(Blocklist.find(text) ~= nil, text)
	counts.blocked += 1
end
-- Deliberately report limitations. These strings are test-only and never enter src or a place.
for _, text in
	{
		"Sp1der-Man",
		"Wolver1ne",
		"Ir0n Man",
		"Doctor Strange's",
		"Doom",
		"Sentry",
		"the thing",
		"Scarlet Witch",
		"Winter Soldier",
		"Captain Marvel",
	}
do
	print("MATCHER OBSERVATION", text, Blocklist.find(text))
end
local function scan(label, src)
	local literals = Blocklist.stringLiterals(src)
	local hit = nil
	for _, text in literals do
		hit = hit or Blocklist.find(text)
	end
	print("SCANNER OBSERVATION", label, hit, literals)
end
scan("decimal escape renders Iron Man", [=[local name = "Iron\32Man"]=])
scan("unicode escape renders Thor", [=[local name = "\u{54}hor"]=])
scan("constant concat renders Iron Man", [=[local name = "Iron" .. " Man"]=])
scan("nested interpolation renders Thor", [=[local name = `hello {"Thor"}`]=])
scan("nested backtick interpolation renders Thor", [==[local name = `hello {`Thor`}`]==])
scan(
	"long quote and comment controls",
	[==[--[=[ Thor ]=]
local name = [=[Iron Man]=]]==]
)

local function finite(v)
	assert(v == v and math.abs(v) < math.huge, "non-finite pose")
end
local function sample(s, t)
	for _, angles in Stance.sample(s, t, Config.Feel.Stance) do
		finite(angles.x)
		finite(angles.y)
		finite(angles.z)
		finite(angles.lift or 0)
	end
	counts.stanceSamples += 1
end
assert(#Registry.order == 15)
local beforeCrashes = 0
for _, hero in Registry.order do
	local s = Stance.forHero(hero.id)
	assert(s ~= Stance.DEFAULT)
	for i = 0, 1000 do
		for _, delta in { -1e-12, 0, 1e-12 } do
			sample(s, i * s.loop + delta)
		end
	end
	sample(s, 7.8)
	-- Same authored stance, old sample algorithm: isolates the fix from the newly added data.
	local ok, err = pcall(Before.sample, s, 7.8, Config.Feel.Stance)
	if not ok then
		beforeCrashes += 1
		print("BASELINE STANCE CRASH", hero.id, err)
	end
	local skills = {}
	for _, move in hero.skills do
		table.insert(skills, move.name .. ":" .. move.kind)
	end
	print("ROSTER", hero.id, hero.name, hero.role, skills, hero.surge.name, "gear", #hero.gear)
end
assert(beforeCrashes > 0, "baseline boundary crash must reproduce")
print("NEGATIVE MODULO", 7.8 % 2.6)
for _, hero in Registry.order do
	if Card.ROLE_BLURBS and not Card.ROLE_BLURBS[hero.role] then
		print("MISSING ROLE BLURB", hero.id, hero.role, Card.roleBlurb(hero.role))
	end
end
-- Actual layout module, all 15 tiles independently scrolled fully into view.
for _, size in
	{ { 320, 568 }, { 340, 640 }, { 360, 640 }, { 390, 700 }, { 844, 320 }, { 568, 320 }, { 640, 360 }, { 1280, 720 } }
do
	local w, h = size[1], size[2]
	local plan = Layout.picker(w, h)
	local canvas = Layout.canvasHeight(#Registry.order, plan.columns, plan.cell.y)
	local clip = plan.list
	assert(clip.h >= plan.cell.y, "one full tile must fit")
	for index, hero in Registry.order do
		local row = math.floor((index - 1) / plan.columns)
		local col = (index - 1) % plan.columns
		local contentY = row * (plan.cell.y + 10)
		local scroll = math.clamp(contentY, 0, math.max(0, canvas - clip.h))
		local tile =
			{ x = clip.x + col * (plan.cell.x + 10), y = clip.y + contentY - scroll, w = plan.cell.x, h = plan.cell.y }
		local targets = {
			{ id = hero.id, rect = tile, clips = { clip } },
			{ id = "back", rect = plan.back },
			{
				id = "play",
				rect = {
					x = plan.details.x + plan.play.x,
					y = plan.details.y + plan.play.y,
					w = plan.play.w,
					h = plan.play.h,
				},
			},
		}
		local report = Probe.inspect({ x = 0, y = 0, w = w, h = h }, targets, { hero.id, "back", "play" })
		assert(report.ok, `picker geometry {w}x{h} {hero.id}`)
		counts.pickerTargets += #targets
	end
	print("PICKER", w, h, "columns", plan.columns, "canvas", canvas, "last", Registry.order[15].id)
end
print("R271 PROBE COUNTS", counts)
