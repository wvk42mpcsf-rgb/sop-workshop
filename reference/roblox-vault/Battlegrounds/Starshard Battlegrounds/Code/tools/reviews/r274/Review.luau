-- Lead Dev's Codex, 2026-10-23. Review only; copy into disposable tests/review-r274.luau.
local L = require("../src/shared/Logic/HudLayout")
local Camera = require("../src/shared/Logic/CameraFollowLogic")
local Config = require("../src/shared/Config")
local Registry = require("../src/shared/Data/HeroRegistry")
local Card = require("../src/shared/Logic/HeroCard")
local Probe = require("./review-r267-probe")
local captures, targets, cameraCases = 0, 0, 0
assert(#Registry.order == 15)
for _, hero in Registry.order do
	assert(Card.ROLE_BLURBS[hero.role], hero.id .. " missing role blurb")
end
for _, size in
	{
		{ 320, 568 },
		{ 340, 640 },
		{ 360, 640 },
		{ 390, 700 },
		{ 844, 320 },
		{ 568, 320 },
		{ 640, 360 },
		{ 1280, 720 },
		{ 1916, 947 },
		{ 735, 355 },
	}
do
	local w, h = size[1], size[2]
	local plan = L.picker(w, h, #Registry.order)
	local canvas = L.canvasHeight(#Registry.order, plan.columns, plan.cell.y)
	assert(plan.list.h >= plan.cell.y)
	for index, hero in Registry.order do
		local row, col = math.floor((index - 1) / plan.columns), (index - 1) % plan.columns
		local contentY = row * (plan.cell.y + 10)
		local scroll = math.clamp(contentY, 0, math.max(0, canvas - plan.list.h))
		local entries = {
			{
				id = hero.id,
				rect = {
					x = plan.list.x + col * (plan.cell.x + 10),
					y = plan.list.y + contentY - scroll,
					w = plan.cell.x,
					h = plan.cell.y,
				},
				clips = { plan.list },
			},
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
		local report = Probe.inspect({ x = 0, y = 0, w = w, h = h }, entries, { hero.id, "back", "play" })
		assert(report.ok, `picker {w}x{h} {hero.id}`)
		captures += 1
		targets += #entries
	end
	print("PICKER", w, h, plan.columns, canvas)
end
for _, c in
	{
		{ 735, 413, true, true },
		{ 844, 320, true, true },
		{ 568, 320, true, true },
		{ 1920, 1080, false, false },
		{ 735, 413, false, false },
		{ 414, 736, true, false },
		{ 1280, 720, true, false },
		{ 500, 500, true, false },
	}
do
	local f = Camera.framing(c[1], c[2], c[3], 6, Config.Camera.Phone)
	assert(f.phone == c[4])
	assert(f.minZoom == (if c[4] then 11 else 6))
	assert(f.invisicam == c[4])
	assert(f.offset[1] == (if c[4] then 1.5 else 0))
	assert(f.offset[2] == (if c[4] then 1.5 else 0))
	assert((f :: any).fov == nil)
	cameraCases += 1
end
assert(Camera.framing(735, 413, true, 14, Config.Camera.Phone).minZoom == 14)
assert(Config.Camera.BaseFov == 70)
-- Shop still declares a fixed 640x500 centred panel with a Frame list, no scrolling.
-- Control: the R267 probe must reject its close button in a 320px-high safe area.
local shopClose = { x = (844 - 640) / 2 + 640 - 10 - 46, y = (320 - 500) / 2 + 8, w = 46, h = 46 }
assert(
	not Probe.inspect({ x = 0, y = 0, w = 844, h = 320 }, { { id = "shopClose", rect = shopClose } }, { "shopClose" }).ok
)
print(
	"R274",
	"picker captures",
	captures,
	"visible targets",
	targets,
	"camera cases",
	cameraCases,
	"Shop overflow control reproduced"
)
