# v1387 source pack 56

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0521-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/Neo.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d928ba2afccc61f1e8ead25283c381cc7cba43c53df01651f280652dc2314746`.

````lua
-- Neo (Tab, Nov 3 2026, cutscenes v2; v5 adds custom art sprites + image titles with a typing wipe): the shared 2D cutscene ENGINE + the Anime-Adventures-style REVEAL for the Legendary+ blessing
-- cutscenes (Sol's RNG style: flat neon emblem, one hue, rings + rays + motif swarm, typed spaced text, build -> silence -> HIT).
-- A scene module returns { key, T, build(N), frame(N, t) }: build() makes its elements once, frame() sets every element as a pure function
-- of t (seconds). This module draws them as ImageLabels / TextLabels / Frames on the cutscene's own root (a few hundred props per frame,
-- no particles, no 3D), then shows the reveal: the blessing's real rig in its idle pose in a ViewportFrame inside a glowing radial burst,
-- the name (FredokaOne, white), the rarity (gradient), "(Click anywhere to continue)". A click/tap anywhere closes it. No skip.
-- Played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> scene.play2D -> Neo.play).
local Neo = {}

local IMG = { be_axe = 83388867908103, be_helm = 74403007216367, be_main = 103999985012212, bubble = 108801318539439, ch_main = 139494405668655, cracks = 136809349067615, g_burst = 116318324495876, g_dot = 138048647679996, g_glint = 139676754099251, g_glow = 135880945332792, g_rays = 83876228146362, g_ring = 72483326656233, g_smoke = 130989170400797, g_streak = 108429082853932, g_vign = 84117587045533, in_lock = 125390161309488, in_main = 132933546508581, in_visor = 133617901858603, ju_coin = 111181068954983, ju_dagger = 138436931469525, ju_main = 92724118616238, kw_enter = 129672687602169, kw_key = 125840002293551, kw_main = 78478435744830, kw_mouse = 114801443270333, magic = 78782475819902, ne_hand = 133284976593155, ne_main = 86357998692900, ne_rib = 81720339677424, ne_skull = 92870397902595, ph_feather = 89510624462421, ph_main = 131556248232021, rune_ring = 111282535438488, scan = 125423802797877, se_eye = 130109415665622, se_feather = 121433063647755, se_main = 92720595908293, se_wing = 119308620110959, shard1 = 78024945563301, shard2 = 130944856703998, shard3 = 118092950992806,
	bers_axe = 84560170297566, bers_helm = 127588550882929, inf_symbol = 92462577282391, judas_coin = 120032389750378, judas_dagger = 89328365646784, kw_keyboard = 102652499011449, kw_keycap = 126563617691102, necro_hand = 129319083258704, necro_ribcage = 71226675877396, necro_skull = 116898940657984, necro_staff = 78630859930732, phoenix_bird = 138663247631644, phoenix_feather = 118762401010821, seraph_eye = 108141508580894, seraph_wings = 80376179862156, kw_enter1 = 83344444916456, kw_mouse1 = 115623636021211 }
Neo.IMG = IMG
-- v5 (Tab, Nov 3 2026, task cb62ee81): custom painted VFX sprites + baked-font title images, one matched art family per cutscene
local V5 = { be5_arc = 75817815840079, be5_axe = 101753882745007, be5_bolt = 94797828246542, be5_burst = 108844545408845, be5_circle = 97965542602363, be5_crack = 107896202363213, be5_crossaxe = 121324300467636, be5_enso = 122473877973890, be5_helm = 77841822621741, be5_horn = 115481967803868, be5_ink1 = 115791282468841, be5_ink2 = 100988868963137, be5_runestone = 104951451995789, be5_shield = 95874392404843, be5_speed = 79992990428900, be5_t_berserk = 115377799973277, be5_t_pushed = 123461794719119, be5_t_ragemax = 96243072793385, be5_wolf = 89245138227833, be5_x = 128442451539688, in5_circle = 87299323959632, in5_cube = 132653224074121, in5_diamond = 78036313905813, in5_dodeca = 109456676400421, in5_flare = 90904590893725, in5_lens = 96142612856299, in5_mirror = 88572482573633, in5_mobius = 100586387900732, in5_prism = 128517418696286, in5_rings = 92068659412547, in5_sierp = 127804227674042, in5_spiral = 95277437353709, in5_t_noend = 89123078566780, in5_t_real = 115441532917444, in5_visor = 100356934365063, ju5_arch = 120598680123585, ju5_candle = 125380110435175, ju5_circle = 108424653022893, ju5_coinedge = 127914564765270, ju5_coinfall = 80232865743869, ju5_coinfront = 76582160017892, ju5_cointilt = 134570541576521, ju5_corner = 136090976765910, ju5_crackline = 100257994119604, ju5_dagger = 138838774363918, ju5_diamond = 129740344234149, ju5_filigree = 106122614692477, ju5_glints = 134369970782345, ju5_pouch = 86537935484590, ju5_rose = 123008618672780, ju5_shard = 98113295680908, ju5_splitcoin = 130860559878878, ju5_t_betrayed = 118217966951768, ju5_t_kiss = 101453435037196, ju5_t_thirty = 83240784598579, ju5_window = 120175844384956, kw5_brackets = 75778268373784, kw5_chip = 71026544684102, kw5_circle = 129113127821029, kw5_circuit = 97578982827360, kw5_cursor = 86395310236274, kw5_enter = 130825668298508, kw5_glitch = 117905669237835, kw5_hudring = 77998482709247, kw5_keyboard = 95931160169986, kw5_keycap = 74748726756153, kw5_mouse = 114728946281994, kw5_padlock = 138142574952500, kw5_shield = 104733161019977, kw5_t_auth = 123912646287223, kw5_t_denied = 103363704929335, kw5_t_granted = 74943107311517, kw5_wasd = 139290737247336, kw5_window = 110757249840944, ne5_bonechain = 120725992215565, ne5_bones = 122441620349054, ne5_candles = 136406246086842, ne5_circle = 98730590198696, ne5_crow = 92077855153317, ne5_eye = 87022461661660, ne5_hand = 95850372214680, ne5_lantern = 122924969355484, ne5_moon = 111074636487281, ne5_rib = 102724794553069, ne5_scythe = 75284905889048, ne5_skull2 = 115201859089697, ne5_spirit = 109574191580924, ne5_t_dead = 71176870545545, ne5_t_rise = 107633023237440, ne5_tomb = 71589481385244, ne5_wisp = 109051083097153, ph5_ashfeather = 76434197120554, ph5_circle = 83886750074107, ph5_comet = 98525198896289, ph5_egg = 101433753531341, ph5_embers = 93332752218789, ph5_emblem = 108318743086409, ph5_feather = 70550638533828, ph5_firering = 117421076259172, ph5_plume = 92974145921303, ph5_shock = 114451753611935, ph5_swirl = 92381931409747, ph5_t_ashes = 70498307045780, ph5_t_reborn = 125658662298630, ph5_wisp = 74028306431690, ph5_wisp2 = 135426096604843, se5_arc = 97237732831560, se5_circle = 77481935935158, se5_divider = 120093675212028, se5_eye = 122676781733014, se5_feather = 78779257110969, se5_feather2 = 123817998743185, se5_featherring = 103907061538232, se5_gem = 101092135317184, se5_halo = 123553712048512, se5_iris = 113956326070704, se5_lily = 70779656858072, se5_orb = 93202430660156, se5_sparkles = 86202472756544, se5_sunburst = 129233706146460, se5_t_behold = 111304613508053, se5_t_holy = 109925022440679, se5_tunnel = 74635405061903, se5_wings = 101536364618391 }
for k, v in pairs(V5) do IMG[k] = v end
local IMGSZ = { be5_arc = { 478, 336 }, be5_axe = { 349, 512 }, be5_bolt = { 402, 426 }, be5_burst = { 447, 422 }, be5_circle = { 1024, 1009 }, be5_crack = { 504, 512 }, be5_crossaxe = { 512, 422 }, be5_enso = { 390, 395 }, be5_helm = { 512, 466 }, be5_horn = { 435, 433 }, be5_ink1 = { 512, 292 }, be5_ink2 = { 512, 511 }, be5_runestone = { 398, 483 }, be5_shield = { 458, 455 }, be5_speed = { 494, 278 }, be5_t_berserk = { 1024, 379 }, be5_t_pushed = { 1024, 175 }, be5_t_ragemax = { 860, 295 }, be5_wolf = { 427, 465 }, be5_x = { 417, 401 }, in5_circle = { 1013, 1001 }, in5_cube = { 353, 396 }, in5_diamond = { 392, 443 }, in5_dodeca = { 412, 423 }, in5_flare = { 498, 309 }, in5_kaleido = { 947, 924 }, in5_lens = { 512, 233 }, in5_mirror = { 431, 416 }, in5_mobius = { 463, 346 }, in5_prism = { 308, 442 }, in5_rings = { 441, 422 }, in5_sierp = { 416, 432 }, in5_spiral = { 409, 444 }, in5_t_noend = { 1024, 158 }, in5_t_real = { 1024, 131 }, in5_visor = { 427, 339 }, ju5_arch = { 283, 446 }, ju5_candle = { 304, 460 }, ju5_chain = { 398, 367 }, ju5_circle = { 991, 979 }, ju5_coinedge = { 94, 329 }, ju5_coinfall = { 301, 396 }, ju5_coinfront = { 345, 339 }, ju5_cointilt = { 293, 307 }, ju5_corner = { 396, 419 }, ju5_crackline = { 348, 398 }, ju5_dagger = { 172, 512 }, ju5_diamond = { 234, 365 }, ju5_filigree = { 512, 171 }, ju5_glints = { 289, 361 }, ju5_laurel = { 422, 369 }, ju5_pouch = { 435, 348 }, ju5_rose = { 335, 437 }, ju5_scale = { 449, 441 }, ju5_shard = { 219, 410 }, ju5_splitcoin = { 374, 377 }, ju5_stack = { 331, 300 }, ju5_t_betrayed = { 1024, 250 }, ju5_t_kiss = { 979, 202 }, ju5_t_thirty = { 1024, 114 }, ju5_window = { 857, 844 }, kw5_brackets = { 399, 336 }, kw5_chip = { 403, 385 }, kw5_circle = { 978, 966 }, kw5_circuit = { 506, 512 }, kw5_cursor = { 315, 357 }, kw5_enter = { 433, 367 }, kw5_glitch = { 391, 378 }, kw5_hudring = { 390, 379 }, kw5_keyboard = { 446, 335 }, kw5_keycap = { 512, 505 }, kw5_mouse = { 352, 348 }, kw5_padlock = { 355, 393 }, kw5_shield = { 393, 376 }, kw5_t_auth = { 1024, 113 }, kw5_t_denied = { 1024, 134 }, kw5_t_granted = { 1024, 125 }, kw5_wasd = { 419, 345 }, kw5_window = { 419, 375 }, ne5_bonechain = { 405, 425 }, ne5_bones = { 512, 498 }, ne5_candles = { 392, 446 }, ne5_circle = { 1014, 1004 }, ne5_crow = { 512, 414 }, ne5_eye = { 413, 423 }, ne5_hand = { 354, 439 }, ne5_lantern = { 268, 448 }, ne5_moon = { 417, 434 }, ne5_rib = { 379, 408 }, ne5_scythe = { 359, 465 }, ne5_skull2 = { 340, 421 }, ne5_spirit = { 324, 474 }, ne5_t_dead = { 1024, 247 }, ne5_t_rise = { 866, 612 }, ne5_tomb = { 401, 412 }, ne5_wisp = { 192, 512 }, ph5_ashfeather = { 354, 436 }, ph5_circle = { 1024, 1022 }, ph5_comet = { 489, 424 }, ph5_crown = { 459, 398 }, ph5_egg = { 369, 422 }, ph5_embers = { 385, 393 }, ph5_emblem = { 877, 943 }, ph5_feather = { 349, 426 }, ph5_firering = { 442, 465 }, ph5_head = { 400, 468 }, ph5_plume = { 211, 512 }, ph5_shock = { 492, 441 }, ph5_swirl = { 443, 464 }, ph5_t_ashes = { 1024, 186 }, ph5_t_reborn = { 1024, 397 }, ph5_wing = { 427, 487 }, ph5_wisp = { 184, 512 }, ph5_wisp2 = { 268, 462 }, se5_arc = { 456, 479 }, se5_circle = { 1006, 989 }, se5_divider = { 512, 295 }, se5_eye = { 1024, 575 }, se5_eyeframe = { 479, 420 }, se5_feather = { 512, 505 }, se5_feather2 = { 315, 434 }, se5_featherring = { 439, 430 }, se5_gem = { 361, 491 }, se5_halo = { 512, 510 }, se5_iris = { 512, 503 }, se5_lily = { 392, 460 }, se5_orb = { 373, 343 }, se5_sparkles = { 332, 342 }, se5_star8 = { 457, 480 }, se5_sunburst = { 494, 433 }, se5_t_behold = { 1024, 366 }, se5_t_holy = { 1024, 156 }, se5_tunnel = { 1024, 1024 }, se5_wing1 = { 436, 446 }, se5_wings = { 1024, 517 } }
Neo.IMGSZ = IMGSZ
local IDLE = { ["Keyboard Warrior"] = 134743080233436, Phoenix = 140327647078699, Judas = 107606155323787, Berserker = 107582098183895,
	Infinity = 118083339176491, Necromancer = 136699703890190, Seraph = 102604994245503, Chronos = 80462234403697 }
local FONTS = { mono = "RobotoMono", serif = "Garamond", bodoni = "Bodoni", tech = "Michroma", goth = "GrenzeGotisch", fond = "Fondamento", fred = "FredokaOne",
	creep = "Creepster", bang = "Bangers", marker = "PermanentMarker", code = "Code", antique = "Antique", scifi = "SciFi", sarp = "Sarpanch" }

-- ===== maths shared with the scenes =====
local M = {}
Neo.M = M
function M.clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end
function M.lin(t, a, b) return M.clamp01((t - a) / (b - a)) end
function M.smooth(x) x = M.clamp01(x) return x * x * (3 - 2 * x) end
function M.out3(x) x = M.clamp01(x) return 1 - (1 - x) ^ 3 end
function M.in3(x) x = M.clamp01(x) return x ^ 3 end
function M.outBack(x) x = M.clamp01(x) local c = 1.9 return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2 end
function M.lerp(a, b, x) return a + (b - a) * x end
function M.hash(n) local s = math.sin(n * 127.1 + 311.7) * 43758.5453 return s - math.floor(s) end
function M.noise(t, seed) -- smooth 1D value noise in -1..1
	local i = math.floor(t) local f = t - i local u = f * f * (3 - 2 * f)
	return (M.lerp(M.hash(i + seed * 17.13), M.hash(i + 1 + seed * 17.13), u)) * 2 - 1
end
function M.pulse(t, at, len) if t < at or t > at + len then return 0 end return 1 - (t - at) / len end
function M.win(t, a, b, fi, fo) -- 0..1 window with fade-in fi and fade-out fo
	if t < a or t > b then return 0 end
	local v = 1
	if fi and fi > 0 then v = math.min(v, (t - a) / fi) end
	if fo and fo > 0 then v = math.min(v, (b - t) / fo) end
	return M.clamp01(v)
end
function M.rgb(r, g, b) return { r / 255, g / 255, b / 255 } end
function M.mix(c1, c2, x) return { M.lerp(c1[1], c2[1], x), M.lerp(c1[2], c2[2], x), M.lerp(c1[3], c2[3], x) } end
M.WHITE = { 1, 1, 1 }
M.BLACK = { 0, 0, 0 }

-- ===== element store (backend-agnostic) =====
-- an element: { k = "img"|"rect"|"text", img, x, y, s, ar, rot, col, a, z, screen, text, font, ts, scol, sa }
-- V6BEGIN (Tab, Nov 3 2026, task 742d8905): clean flat/cel vector sprites + font title images, one family per cutscene
local V6 = { be6_axe = 123827680301316, be6_crack = 83953482783100, be6_ecg = 102036749990614, be6_helm = 111299213141944, be6_impact = 137977289227587, be6_meter = 125168820488160, be6_shield = 114114777222346, be6_speed = 114543393072444, be6_stroke = 121883554237835, be6_t_berserk = 102191457787907, be6_t_max = 96486269516500, be6_t_pushed = 75776042179312, be6_t_rage = 128888832283017, in6_cube = 140183414975452, in6_figure = 119870601988447, in6_frame = 95310525219574, in6_grid = 90203485443960, in6_lemni = 115517382619854, in6_prism = 74307441246463, in6_t_noend = 99547629522894, in6_t_real = 121094008102458, in6_visor = 77819921573280, ju6_coin = 106215452437890, ju6_crack = 115818217242610, ju6_dagger = 97627339252601, ju6_figures = 122288502382005, ju6_lancet = 106527953546411, ju6_pouch = 108986390292373, ju6_slash = 102935705187494, ju6_t_betrayed = 119439877223249, ju6_t_kiss = 101128154438597, ju6_t_thirty = 73305166956077, ju6_window = 107475371234998, kw6_circuit = 91952858960728, kw6_crt = 109552725891057, kw6_cursor = 106228445565750, kw6_enter = 113206018151777, kw6_hand = 108361257709548, kw6_hud = 70467111346327, kw6_keyboard = 77900067979093, kw6_keycap = 112718638254856, kw6_padlock = 91552512615320, kw6_shard = 77616038193300, kw6_shield = 79826506987616, kw6_t_auth = 84911007941377, kw6_t_breach = 131395364083280, kw6_t_denied = 106126334930403, kw6_t_granted = 126003210673926, kw6_t_pct = 110226717642739, ne6_bone = 107179369077720, ne6_crack = 122890003846679, ne6_eyes = 86394460916035, ne6_hand = 120229078659130, ne6_moon = 113930441140264, ne6_sigil = 91702326412572, ne6_skull = 129563120722560, ne6_staff = 98592785502427, ne6_t_dead = 81387641096624, ne6_t_rise = 89186288782442, ne6_tomb = 128531938753543, ne6_wisp = 80863665286060, ph6_ash = 100801753112026, ph6_bird = 104396540852893, ph6_ember = 88371490695032, ph6_feather = 75270160407349, ph6_flame = 77332737752954, ph6_ring = 88229631665999, ph6_t_ashes = 103182737159726, ph6_t_reborn = 79452941804335, se6_burst = 82935581633192, se6_cloud_a = 115141659535985, se6_cloud_b = 93761673318177, se6_diamond = 136740596948665, se6_eyemask = 94749614249558, se6_feather = 105683048628897, se6_halo = 99834498633422, se6_iris = 121716365324534, se6_orb = 111776029980835, se6_rays = 91378232065961, se6_sigil = 72729745519008, se6_sparkle = 93333366832901, se6_t_behold = 134081943945240, se6_t_holy = 130072594352542, se6_t_holy2 = 124502385528747, se6_wings = 116346354270860 }
for k, v in pairs(V6) do IMG[k] = v end
local V6SZ = { be6_axe = { 509, 507 }, be6_crack = { 1024, 1024 }, be6_ecg = { 1024, 256 }, be6_helm = { 508, 456 }, be6_impact = { 512, 512 }, be6_meter = { 1024, 170 }, be6_shield = { 512, 512 }, be6_speed = { 1024, 1024 }, be6_stroke = { 974, 156 }, be6_t_berserk = { 965, 305 }, be6_t_max = { 775, 224 }, be6_t_pushed = { 999, 148 }, be6_t_rage = { 355, 174 }, in6_cube = { 256, 256 }, in6_figure = { 240, 504 }, in6_frame = { 512, 512 }, in6_grid = { 1024, 512 }, in6_lemni = { 512, 256 }, in6_prism = { 256, 256 }, in6_t_noend = { 1024, 138 }, in6_t_real = { 1024, 112 }, in6_visor = { 1024, 354 }, ju6_coin = { 256, 256 }, ju6_crack = { 1024, 256 }, ju6_dagger = { 256, 640 }, ju6_figures = { 466, 380 }, ju6_lancet = { 256, 640 }, ju6_pouch = { 312, 340 }, ju6_slash = { 1024, 320 }, ju6_t_betrayed = { 1024, 213 }, ju6_t_kiss = { 686, 126 }, ju6_t_thirty = { 1024, 105 }, ju6_window = { 1024, 1024 }, kw6_circuit = { 512, 512 }, kw6_crt = { 1024, 640 }, kw6_cursor = { 199, 260 }, kw6_enter = { 1013, 700 }, kw6_hand = { 302, 341 }, kw6_hud = { 512, 512 }, kw6_keyboard = { 1024, 420 }, kw6_keycap = { 160, 160 }, kw6_padlock = { 295, 386 }, kw6_shard = { 224, 224 }, kw6_shield = { 456, 484 }, kw6_t_auth = { 765, 107 }, kw6_t_breach = { 795, 83 }, kw6_t_denied = { 951, 136 }, kw6_t_granted = { 1024, 145 }, kw6_t_pct = { 948, 140 }, ne6_bone = { 248, 112 }, ne6_crack = { 1024, 256 }, ne6_eyes = { 256, 86 }, ne6_hand = { 290, 371 }, ne6_moon = { 301, 320 }, ne6_sigil = { 1024, 1024 }, ne6_skull = { 278, 305 }, ne6_staff = { 256, 768 }, ne6_t_dead = { 825, 164 }, ne6_t_rise = { 508, 315 }, ne6_tomb = { 250, 316 }, ne6_wisp = { 183, 316 }, ph6_ash = { 112, 112 }, ph6_bird = { 1013, 769 }, ph6_ember = { 128, 128 }, ph6_feather = { 191, 241 }, ph6_flame = { 229, 353 }, ph6_ring = { 512, 512 }, ph6_t_ashes = { 957, 157 }, ph6_t_reborn = { 985, 301 }, se6_burst = { 512, 512 }, se6_cloud_a = { 498, 256 }, se6_cloud_b = { 450, 231 }, se6_diamond = { 128, 160 }, se6_eyemask = { 1024, 512 }, se6_feather = { 201, 256 }, se6_halo = { 512, 512 }, se6_iris = { 512, 512 }, se6_orb = { 128, 128 }, se6_rays = { 512, 512 }, se6_sigil = { 512, 512 }, se6_sparkle = { 128, 128 }, se6_t_behold = { 803, 255 }, se6_t_holy = { 772, 125 }, se6_t_holy2 = { 906, 115 }, se6_wings = { 1024, 396 } }
for k, v in pairs(V6SZ) do IMGSZ[k] = v end
-- V6END
local function newState()
	return { els = {}, cam = { x = 0, y = 0, z = 1, rot = 0 } }
end
local function mk(N, k, o)
	local e = { k = k, x = 0, y = 0, s = 0.1, ar = 1, rot = 0, col = M.WHITE, a = 0, z = 1, screen = false }
	for kk, v in pairs(o or {}) do e[kk] = v end
	table.insert(N.els, e)
	e.i = #N.els
	return e
end
local function api(N)
	N.M = M
	function N.typeLine(...) return Neo.typeLine(...) end
	function N.img(img, o) o = o or {} o.img = img if not o.ar and IMGSZ[img] then o.ar = IMGSZ[img][1] / IMGSZ[img][2] end return mk(N, "img", o) end
	function N.rect(o) return mk(N, "rect", o) end
	function N.text(str, o) o = o or {} o.text = str return mk(N, "text", o) end
	-- v4: a circle outline (Frame + UICorner + UIStroke). s = diameter, ar = width/height, th = stroke thickness (height units)
	function N.ring(o) return mk(N, "ring", o) end
	-- v4: a filled dot (rect with round corners)
	function N.dot(o) o = o or {} o.round = true return mk(N, "rect", o) end
	-- spaced line of letters (one element per letter, centred at x,y; adv = advance per letter in height units)
	function N.letters(str, o)
		local out = {}
		local n = utf8.len(str) or #str
		local i = 0
		-- per-letter advance (narrow I / 1 / l, wide M / W) so spaced titles keep even gaps
		local WID = { I = 0.55, ["1"] = 0.6, l = 0.55, i = 0.55, M = 1.12, W = 1.15, [" "] = 0.8 }
		local xs, tot = {}, 0
		for _, cp in utf8.codes(str) do local ch = utf8.char(cp) local w = (WID[ch] or 1) * o.adv table.insert(xs, tot + w / 2) tot += w end
		for _, cp in utf8.codes(str) do
			i += 1
			local ch = utf8.char(cp)
			local e = mk(N, "text", { text = ch, font = o.font, ts = o.ts, col = o.col, z = o.z or 20, screen = o.screen, scol = o.scol, sa = o.sa })
			e.bx = xs[i] - tot / 2
			e.by = 0
			e.ch = ch
			table.insert(out, e)
		end
		out.n = n
		return out
	end
	return N
end
Neo.newState = newState
Neo.api = api

-- type-on + crumble helper for a letters() line: typed from t0 at cps letters/s, centred at (x,y); crumbles from tc (letters fall + spin)
function Neo.typeLine(L, t, x, y, t0, cps, tc, alpha, jitter)
	local n = L.n
	for i, e in ipairs(L) do
		local ti = t0 + (i - 1) / cps
		local on = (t >= ti) and 1 or 0
		local pop = M.pulse(t, ti, 0.12)
		local a = on * (alpha or 1)
		local dx, dy, r = 0, 0, 0
		if tc and t > tc then
			local u = t - tc - M.hash(i * 3.1) * 0.25
			if u > 0 then
				dx = (M.hash(i * 7.7) - 0.5) * 0.5 * u
				dy = 0.9 * u * u + 0.05 * u
				r = (M.hash(i * 5.3) - 0.5) * 400 * u
				a = a * M.clamp01(1 - u / 0.9)
			end
		end
		local jx = jitter and (M.noise(t * 14, i) * jitter) or 0
		e.x = x + e.bx + dx + jx
		e.y = y + e.by + dy - pop * 0.006
		e.rot = r
		e.a = a
		e.ts = e.ts0 or e.ts
	end
end

-- ===================================================================================================================
-- ROBLOX BACKEND (skipped when this module runs outside Roblox, e.g. the offline preview)
-- ===================================================================================================================
local IS_RBX = (typeof ~= nil) and (game ~= nil) and pcall(function() return game:GetService("RunService") end)
if not IS_RBX then return Neo end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local function A(id) return "rbxassetid://" .. tostring(id) end
local function C3(c) return Color3.new(c[1], c[2], c[3]) end

local function makeInst(N, e, stage, lockFont, faceOf)
	local o
	if e.k == "img" then
		o = Instance.new("ImageLabel")
		o.BackgroundTransparency = 1
		o.Image = A(IMG[e.img] or 0)
		o.ScaleType = Enum.ScaleType.Stretch
	elseif e.k == "rect" then
		o = Instance.new("Frame")
		o.BorderSizePixel = 0
		if e.round then local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = o end
		if e.grad then
			-- v4: transparency gradients for streaks / rays / beams / fog bands. "x": fade both ends along x, "x1": solid at x=0 fading to x=1,
			-- "y": fade both ends along y, "y1": solid at top fading down
			local g = Instance.new("UIGradient")
			local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
			if e.grad == "x" or e.grad == "y" then g.Transparency = NS({ NK(0, 1), NK(0.5, 0), NK(1, 1) })
			else g.Transparency = NS({ NK(0, 0), NK(1, 1) }) end
			if e.grad == "y" or e.grad == "y1" then g.Rotation = 90 end
			g.Parent = o
		end
	elseif e.k == "ring" then
		o = Instance.new("Frame")
		o.BorderSizePixel = 0
		o.BackgroundTransparency = 1
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = o
		local sk = Instance.new("UIStroke") sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Border sk.LineJoinMode = Enum.LineJoinMode.Round sk.Parent = o
		e._stroke = sk
	else
		o = Instance.new("TextLabel")
		o.BackgroundTransparency = 1
		o.TextScaled = false
		o.TextSize = 64
		o.Text = e.text
		o.TextXAlignment = Enum.TextXAlignment.Center
		o.TextYAlignment = Enum.TextYAlignment.Center
		o.TextStrokeTransparency = 1
		local sc = Instance.new("UIScale")
		sc.Parent = o
		e._scale = sc
	end
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.BorderSizePixel = 0
	o.Visible = false
	o.ZIndex = math.floor((e.z or 1) * 10 + 0.5) -- v6: fractional z (x10 keeps the order)
	o.Parent = stage
	if e.k == "text" then
		local face = faceOf(Enum.Font[FONTS[e.font or "serif"] or "Garamond"], Enum.FontWeight.Bold)
		lockFont(o, face)
	end
	e._o = o
	e._last = {}
end

local function apply(N, W, H)
	local cam = N.cam
	local cr, sr = math.cos(math.rad(cam.rot or 0)), math.sin(math.rad(cam.rot or 0))
	for _, e in ipairs(N.els) do
		local o = e._o
		if o then
			local a = e.a or 0
			if a <= 0.004 then
				if o.Visible then o.Visible = false end
			else
				local x, y, s, rot = e.x, e.y, e.s, e.rot or 0
				if not e.screen then
					local dx, dy = (x - cam.x) * cam.z, (y - cam.y) * cam.z
					x, y = dx * cr - dy * sr, dx * sr + dy * cr
					s = s * cam.z
					rot = rot + (cam.rot or 0)
				end
				local L = e._last
				if e.k == "text" then
					local ts = (e.ts or 0.05) * (e.screen and 1 or cam.z) * H
					o.Position = UDim2.new(0.5, x * H, 0.5, y * H)
					o.Size = UDim2.fromOffset(64 * 1.6, 64 * 1.3)
					e._scale.Scale = ts / 64
					if L.t ~= e.text then o.Text = e.text L.t = e.text end
					o.TextColor3 = C3(e.col or M.WHITE)
					o.TextTransparency = 1 - a
					if e.scol then o.TextStrokeColor3 = C3(e.scol) o.TextStrokeTransparency = 1 - a * (e.sa or 0.6) end
					o.Rotation = rot
				else
					local zf = e.screen and 1 or (cam.z or 1) -- v4: explicit w/h scale with the camera too
					local w = (e.w and e.w * zf or (s * (e.ar or 1))) * H
					local h = (e.h and e.h * zf or s) * H
					if e.k == "rect" and e.full then w, h, x, y = W / H * 1.2 * H, H * 1.2, 0, 0 end
					o.Position = UDim2.new(0.5, x * H, 0.5, y * H)
					o.Size = UDim2.fromOffset(w, h)
					o.Rotation = rot
					if e.k == "ring" then
						local sk = e._stroke
						sk.Thickness = math.max(1, (e.th or 0.004) * (e.screen and 1 or cam.z) * H)
						sk.Color = C3(e.col or M.WHITE)
						sk.Transparency = 1 - a
					elseif e.k == "img" then
						o.ImageColor3 = C3(e.col or M.WHITE)
						o.ImageTransparency = 1 - a
						if L.img ~= e.img then o.Image = A(IMG[e.img] or 0) L.img = e.img end
						-- v5: wipe = left-to-right reveal (typed title images): crop the source rect and keep the left edge fixed
						local sz = e.wipe and IMGSZ[e.img]
						if sz then
							local wp = math.clamp(e.wipe, 0.001, 1)
							o.ImageRectOffset = Vector2.new(0, 0)
							o.ImageRectSize = Vector2.new(math.max(1, sz[1] * wp), sz[2])
							local nw = w * wp
							local sh, rr = (w - nw) / 2, math.rad(rot)
							o.Position = UDim2.new(0.5, x * H - sh * math.cos(rr), 0.5, y * H - sh * math.sin(rr))
							o.Size = UDim2.fromOffset(nw, h)
							if e.wipe <= 0.001 then o.ImageTransparency = 1 end
							L.wiped = true
						elseif L.wiped then
							o.ImageRectSize = Vector2.new(0, 0) L.wiped = false
						end
						-- v5: wipe = left-to-right reveal (typed title images): crop the source rect and keep the left edge fixed
						local sz = e.wipe and IMGSZ[e.img]
						if sz then
							local wp = math.clamp(e.wipe, 0.001, 1)
							o.ImageRectOffset = Vector2.new(0, 0)
							o.ImageRectSize = Vector2.new(math.max(1, sz[1] * wp), sz[2])
							local nw = w * wp
							local sh, rr = (w - nw) / 2, math.rad(rot)
							o.Position = UDim2.new(0.5, x * H - sh * math.cos(rr), 0.5, y * H - sh * math.sin(rr))
							o.Size = UDim2.fromOffset(nw, h)
							if e.wipe <= 0.001 then o.ImageTransparency = 1 end
							L.wiped = true
						elseif L.wiped then
							o.ImageRectSize = Vector2.new(0, 0) L.wiped = false
						end
						-- v5: wipe = left-to-right reveal (typed title images): crop the source rect and keep the left edge fixed
						local sz = e.wipe and IMGSZ[e.img]
						if sz then
							local wp = math.clamp(e.wipe, 0.001, 1)
							o.ImageRectOffset = Vector2.new(0, 0)
							o.ImageRectSize = Vector2.new(math.max(1, sz[1] * wp), sz[2])
							local nw = w * wp
							local sh, rr = (w - nw) / 2, math.rad(rot)
							o.Position = UDim2.new(0.5, x * H - sh * math.cos(rr), 0.5, y * H - sh * math.sin(rr))
							o.Size = UDim2.fromOffset(nw, h)
							if e.wipe <= 0.001 then o.ImageTransparency = 1 end
							L.wiped = true
						elseif L.wiped then
							o.ImageRectSize = Vector2.new(0, 0) L.wiped = false
						end
						-- v5: wipe = left-to-right reveal (typed title images); cx0 = crop from the left (split halves). The source rect is cropped
						-- and the visible part keeps its place in the full image.
						local sz = (e.wipe or e.cx0) and IMGSZ[e.img]
						if sz then
							local c0 = math.clamp(e.cx0 or 0, 0, 0.999)
							local c1 = math.clamp(e.wipe or 1, c0 + 0.001, 1)
							o.ImageRectOffset = Vector2.new(sz[1] * c0, 0)
							o.ImageRectSize = Vector2.new(math.max(1, sz[1] * (c1 - c0)), sz[2])
							local nw = w * (c1 - c0)
							local sh, rr = ((c0 + c1) / 2 - 0.5) * w, math.rad(rot)
							o.Position = UDim2.new(0.5, x * H + sh * math.cos(rr), 0.5, y * H + sh * math.sin(rr))
							o.Size = UDim2.fromOffset(nw, h)
							if (e.wipe or 1) <= 0.001 then o.ImageTransparency = 1 end
							L.wiped = true
						elseif L.wiped then
							o.ImageRectSize = Vector2.new(0, 0) o.ImageRectOffset = Vector2.new(0, 0) L.wiped = false
						end
						-- v5: wipe = left-to-right reveal (typed title images); cx0 = crop from the left (split halves). The source rect is cropped
						-- and the visible part keeps its place in the full image.
						local sz = (e.wipe or e.cx0) and IMGSZ[e.img]
						if sz then
							local c0 = math.clamp(e.cx0 or 0, 0, 0.999)
							local c1 = math.clamp(e.wipe or 1, c0 + 0.001, 1)
							o.ImageRectOffset = Vector2.new(sz[1] * c0, 0)
							o.ImageRectSize = Vector2.new(math.max(1, sz[1] * (c1 - c0)), sz[2])
							local nw = w * (c1 - c0)
							local sh, rr = ((c0 + c1) / 2 - 0.5) * w, math.rad(rot)
							o.Position = UDim2.new(0.5, x * H + sh * math.cos(rr), 0.5, y * H + sh * math.sin(rr))
							o.Size = UDim2.fromOffset(nw, h)
							if (e.wipe or 1) <= 0.001 then o.ImageTransparency = 1 end
							L.wiped = true
						elseif L.wiped then
							o.ImageRectSize = Vector2.new(0, 0) o.ImageRectOffset = Vector2.new(0, 0) L.wiped = false
						end
					else
						o.BackgroundColor3 = C3(e.col or M.WHITE)
						o.BackgroundTransparency = 1 - a
					end
				end
				if (e.z or 1) ~= L.z then o.ZIndex = math.floor((e.z or 1) * 10 + 0.5) L.z = e.z end
				if not o.Visible then o.Visible = true end
			end
		end
	end
end

-- rarity gradient colours (the roll screen's own): LEGENDARY gold, MYTHICAL pink, CELESTIAL pale gold
local function rarityColors(r)
	if r == "MYTHICAL" then return { Color3.fromRGB(255, 163, 210), Color3.fromRGB(255, 111, 181), Color3.fromRGB(176, 120, 255) } end
	if r == "CELESTIAL" then return { Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 226, 120), Color3.fromRGB(140, 210, 255) } end
	return { Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 174, 31), Color3.fromRGB(255, 120, 10) }
end
local function title(s) return (string.gsub(string.lower(s), "^%l", string.upper)) end
-- v95x (owner Nov 9 10:57 PM: "match the color of the 3d model click to continue thing to the blessing better"): each blessing's
-- OWN theme colour on the reveal: the backdrop (a deep shade of it), the rays / glow / bubble / sparks, the name's outline, the
-- "continue" line (a light tint of it) and a ring in the RARITY colour around the model. Unknown blessing = the scene's hue.
local THEME = {
	["Keyboard Warrior"] = Color3.fromRGB(40, 235, 190), Phoenix = Color3.fromRGB(255, 120, 35), Judas = Color3.fromRGB(255, 196, 55),
	Berserker = Color3.fromRGB(255, 55, 40), Infinity = Color3.fromRGB(150, 110, 255), Necromancer = Color3.fromRGB(70, 240, 140),
	Seraph = Color3.fromRGB(255, 226, 150), Chronos = Color3.fromRGB(110, 190, 255),
}
Neo.THEME = THEME
local RARC = { LEGENDARY = Color3.fromRGB(255, 179, 0), MYTHICAL = Color3.fromRGB(255, 77, 109), CELESTIAL = Color3.fromRGB(54, 214, 231) }
local function shade(c, k) return Color3.new(c.R * k, c.G * k, c.B * k) end

-- ===== REVEAL (Anime Adventures style) =====
function Neo.reveal(ctx, blessing, rarity, hue, onClose)
	local root = ctx.root
	local st = ctx.st
	local lockFont, faceOf = ctx.lockFont, ctx.faceOf
	local layer = Instance.new("Frame")
	layer.Name = "Reveal"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundColor3 = Color3.new(0, 0, 0)
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.ZIndex = 6000
	pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
	for _, ch in ipairs(root:GetChildren()) do if ch:IsA("GuiObject") then ch.Visible = false end end
	layer.Parent = root
	-- v4 (owner, Nov 3): the lobby must NOT show through. Fully opaque backdrop: a deep hue-tinted black under the burst.
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1) dim.BorderSizePixel = 0 dim.BackgroundColor3 = Color3.new(0.02 + hue[1] * 0.04, 0.025 + hue[2] * 0.04, 0.07 + hue[3] * 0.04) -- deep night-blue (a warm hue*0.1 read brown) dim.BackgroundTransparency = 0
	dim.ZIndex = 200 dim.Parent = layer
	local themeC = THEME[blessing] or Color3.new(hue[1], hue[2], hue[3])
	hue = { themeC.R, themeC.G, themeC.B }
	dim.BackgroundColor3 = shade(themeC, 0.09):Lerp(Color3.fromRGB(4, 5, 14), 0.35) -- a deep shade of the blessing's own colour
	local dg = Instance.new("UIGradient") -- lighter in the middle, behind the model
	dg.Color = ColorSequence.new(shade(themeC, 0.32)) dg.Rotation = 90
	dg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0), NumberSequenceKeypoint.new(1, 1) })
	local dglow = Instance.new("Frame") dglow.Size = UDim2.fromScale(1, 1) dglow.BorderSizePixel = 0 dglow.BackgroundColor3 = Color3.new(1, 1, 1)
	dglow.BackgroundTransparency = 0.25 dglow.ZIndex = 200 dglow.Parent = layer dg.Parent = dglow
	local wflash = Instance.new("Frame") -- carries the cutscene's white-out into the reveal (no hard cut to the world)
	wflash.Size = UDim2.fromScale(1, 1) wflash.BorderSizePixel = 0 wflash.BackgroundColor3 = Color3.new(1, 1, 1) wflash.BackgroundTransparency = 0
	wflash.ZIndex = 240 wflash.Parent = layer
	local hueC = Color3.new(hue[1], hue[2], hue[3])
	local function im(key, z, size, col, tr)
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1 i.Image = A(IMG[key] or 0) i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(0.5, 0.44) i.SizeConstraint = Enum.SizeConstraint.RelativeYY i.Size = UDim2.fromScale(size, size)
		i.ImageColor3 = col i.ImageTransparency = tr i.ZIndex = z i.Parent = layer
		return i
	end
	local rays = im("g_rays", 201, 1.9, hueC, 0.15)
	local rays2 = im("g_rays", 201, 1.6, Color3.new(1, 1, 1), 0.55)
	local glow = im("g_glow", 202, 1.35, hueC, 0.05)
	local fill = im("g_glow", 202, 0.95, hueC:Lerp(Color3.new(1, 1, 1), 0.35), 0.25)
	local bubble = im("bubble", 203, 0.8, hueC:Lerp(Color3.new(1, 1, 1), 0.6), 0.0)
	local core = im("g_glow", 203, 0.75, Color3.new(1, 1, 1), 0.55)
	-- the rarity ring around the model (Legendary gold / Mythical pink-red / Celestial cyan)
	local rring = im("g_ring", 204, 0.66, RARC[rarity or "LEGENDARY"] or RARC.LEGENDARY, 0.2)
	local sparks = {}
	for i = 1, 14 do
		local s = im("g_glint", 207, 0.05, Color3.new(1, 1, 1), 1)
		sparks[i] = s
	end
	-- the real rig, idle, in a ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1 vp.AnchorPoint = Vector2.new(0.5, 0.5) vp.Position = UDim2.fromScale(0.5, 0.45)
	vp.SizeConstraint = Enum.SizeConstraint.RelativeYY vp.Size = UDim2.fromScale(0.56, 0.56) vp.ZIndex = 205
	vp.Ambient = Color3.fromRGB(190, 190, 200) vp.LightColor = Color3.fromRGB(255, 255, 255) vp.LightDirection = Vector3.new(-0.4, -0.6, -1)
	vp.Parent = layer
	local wm = Instance.new("WorldModel") wm.Parent = vp
	local vcam = Instance.new("Camera") vcam.FieldOfView = 30 vcam.Parent = vp vp.CurrentCamera = vcam
	local rig
	pcall(function()
		local folder = RS:FindFirstChild("SOPBlessingCutsceneRigs") or RS:WaitForChild("SOPBlessingCutsceneRigs", 3)
		local src = folder and folder:FindFirstChild(blessing)
		if not src then local f2 = RS:FindFirstChild("SOPCutsceneRigs") src = f2 and f2:FindFirstChild(blessing) end
		if src then
			rig = src:Clone()
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("LuaSourceContainer") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = false d.CanCollide = false end
			end
			local hrp = rig:FindFirstChild("HumanoidRootPart")
			if hrp then hrp.Anchored = true end
			rig:PivotTo(CFrame.new(0, 0, 0))
			rig.Parent = wm
			local cf, size = rig:GetBoundingBox()
			local h = math.max(size.Y, 4)
			local dist = (h * 0.5) / math.tan(math.rad(15)) * 1.32
			-- v643: face the camera along the rig's own front (its root part / head look vector), not the model pivot: one rig's
			-- pivot is turned 180 degrees and the reveal showed its back
			local face = Vector3.new(0, 0, -1)
			local fp = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Torso") or rig:FindFirstChild("Head")
			if fp and fp:IsA("BasePart") then
				local lv = fp.CFrame.LookVector
				local flat = Vector3.new(lv.X, 0, lv.Z)
				if flat.Magnitude > 0.1 then face = flat.Unit end
			end
			local c = cf.Position + Vector3.new(0, h * 0.02, 0)
			vcam.CFrame = CFrame.lookAt(c + face * dist, c)
			local hum = rig:FindFirstChildOfClass("Humanoid")
			if hum and IDLE[blessing] then
				local an = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
				local anim = Instance.new("Animation") anim.AnimationId = A(IDLE[blessing])
				local tr = an:LoadAnimation(anim) tr.Looped = true tr:Play(0)
			end
		end
	end)
	-- texts
	local function tl(txt, y, hgt, z)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1 t.AnchorPoint = Vector2.new(0.5, 0.5) t.Position = UDim2.fromScale(0.5, y)
		t.Size = UDim2.fromScale(0.9, hgt) t.TextScaled = true t.Text = txt t.TextColor3 = Color3.new(1, 1, 1) t.ZIndex = z or 210
		t.Parent = layer
		lockFont(t, faceOf(Enum.Font.FredokaOne, Enum.FontWeight.Bold))
		local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(20, 12, 30) s.Thickness = 3 s.Transparency = 0 s.Parent = t
		return t, s
	end
	local name, nameS = tl(blessing, 0.70, 0.072)
	nameS.Color = shade(themeC, 0.28) nameS.Thickness = 3.5
	local rar, rs = tl(title(rarity or "LEGENDARY"), 0.765, 0.05)
	local cols = rarityColors(rarity)
	local gr = Instance.new("UIGradient") gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, cols[1]), ColorSequenceKeypoint.new(0.5, cols[2]), ColorSequenceKeypoint.new(1, cols[3]) }) gr.Parent = rar
	local hintWord = (UIS.GamepadEnabled and not UIS.TouchEnabled) and "(Press A to continue)" or (UIS.TouchEnabled and "(Tap anywhere to continue)" or "(Click anywhere to continue)")
	local hint, hs = tl(hintWord, 0.808, 0.026)
	hs.Thickness = 2
	hint.TextColor3 = themeC:Lerp(Color3.new(1, 1, 1), 0.45) -- the blessing's own colour, light enough to read
	hs.Color = shade(themeC, 0.22)
	pcall(function() st.revealed = true end)
	-- open: pop in
	local t0 = os.clock()
	local closed = false
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1) btn.BackgroundTransparency = 1 btn.Text = "" btn.ZIndex = 250 btn.AutoButtonColor = false btn.Parent = layer
	local function close()
		if closed then return end
		if os.clock() - t0 < 0.8 then return end
		closed = true
		pcall(function() RunService:UnbindFromRenderStep("SOPNeoReveal") end)
		onClose()
	end
	btn.Activated:Connect(close)
	table.insert(st.conns, UIS.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then close() end
		-- v95x: console A / B and keyboard Enter / Space close it too
		local kc = io.KeyCode
		if kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonB or kc == Enum.KeyCode.Return or kc == Enum.KeyCode.Space or kc == Enum.KeyCode.KeypadEnter then close() end
	end))
	RunService:BindToRenderStep("SOPNeoReveal", Enum.RenderPriority.Last.Value, function()
		if closed or st.done then pcall(function() RunService:UnbindFromRenderStep("SOPNeoReveal") end) return end
		local t = os.clock() - t0
		local pop = M.outBack(M.lin(t, 0, 0.45))
		rays.Rotation = t * 8 rays2.Rotation = -t * 5
		rays.Size = UDim2.fromScale(1.9 * pop, 1.9 * pop) rays2.Size = UDim2.fromScale(1.6 * pop, 1.6 * pop)
		local br = 0.5 + 0.5 * math.sin(t * 2.2)
		glow.ImageTransparency = 0.05 + 0.12 * br
		bubble.Size = UDim2.fromScale(0.8 * pop * (1 + 0.012 * math.sin(t * 2.2)), 0.8 * pop * (1 + 0.012 * math.sin(t * 2.2)))
		fill.Size = UDim2.fromScale(0.95 * pop, 0.95 * pop) fill.ImageTransparency = 0.25 + 0.1 * br
		vp.Size = UDim2.fromScale(0.56 * pop, 0.56 * pop)
		local flash = 1 - M.lin(t, 0, 0.35)
		dim.BackgroundTransparency = 0
		core.ImageTransparency = 0.55 - 0.5 * flash
		rring.Size = UDim2.fromScale(0.66 * pop * (1 + 0.02 * math.sin(t * 2.2)), 0.66 * pop * (1 + 0.02 * math.sin(t * 2.2))) rring.Rotation = -t * 12
		rring.ImageTransparency = 0.25 + 0.15 * br
		for i, s in ipairs(sparks) do
			local ph = (t * 0.6 + M.hash(i) * 3) % 1.6
			local ang = M.hash(i * 2.3) * math.pi * 2
			local r = 0.18 + 0.22 * M.hash(i * 4.1)
			s.Position = UDim2.new(0.5, 0, 0.44, 0) + UDim2.fromScale(0, 0)
			s.Position = UDim2.new(0.5 + math.cos(ang) * r * 0.5625, 0, 0.44 + math.sin(ang) * r, 0)
			local tw = math.sin(ph / 1.6 * math.pi)
			s.ImageTransparency = 1 - tw * 0.9
			s.Size = UDim2.fromScale(0.03 + 0.03 * tw, 0.03 + 0.03 * tw)
			s.ImageColor3 = (i % 3 == 0) and hueC or Color3.new(1, 1, 1)
		end
		wflash.BackgroundTransparency = M.smooth(M.lin(t, 0.05, 0.5))
		wflash.Visible = t < 0.55
		local tp = M.out3(M.lin(t, 0.15, 0.5))
		name.TextTransparency = 1 - tp name.Position = UDim2.fromScale(0.5, 0.70 + 0.02 * (1 - tp))
		rar.TextTransparency = 1 - M.out3(M.lin(t, 0.3, 0.65)) rs.Transparency = rar.TextTransparency
		gr.Offset = Vector2.new(math.sin(t * 1.5) * 0.25, 0)
		hint.TextTransparency = 1 - M.out3(M.lin(t, 0.6, 1.0)) * (0.75 + 0.25 * math.sin(t * 3))
		hs.Transparency = hint.TextTransparency
	end)
end

-- ===== PLAY: the cutscene, then the reveal =====
function Neo.play(ctx, scene)
	local st, root = ctx.st, ctx.root
	local info = st.info or {}
	local blessing = info.blessing or scene.blessing
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0
	local stage = Instance.new("Frame")
	stage.Name = "NeoStage" stage.Size = UDim2.fromScale(1, 1) stage.BackgroundTransparency = 1 stage.ClipsDescendants = true stage.Parent = root
	local N = api(newState())
	scene.build(N)
	for _, e in ipairs(N.els) do makeInst(N, e, stage, ctx.lockFont, ctx.faceOf) end
	-- preload the scene's images (short wait; the cutscene opens on black so a late texture only shows a beat later)
	pcall(function()
		local list = {}
		local seen = {}
		for _, e in ipairs(N.els) do if e._o and e.k == "img" and not seen[e.img] then seen[e.img] = true table.insert(list, e._o) end end
		for _, k in ipairs({ "g_rays", "g_glow", "bubble", "g_glint" }) do local i = Instance.new("ImageLabel") i.Image = A(IMG[k] or 0) table.insert(list, i) end
		local done = false
		task.spawn(function() pcall(function() ContentProvider:PreloadAsync(list) end) done = true end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 0.7 do task.wait(0.05) end
	end)
	if st.done then return end
	local t0 = os.clock()
	local ended = false
	local trk = st.bank and st.bank.s and st.bank.s.track
	if trk then pcall(function() trk.TimePosition = 0 trk:Play() end) end
	local fired = {}
	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Last.Value, function()
		if st.done or ended then return end
		local t = os.clock() - t0
		-- v4: audio cues re-cut the scene's (already approved) track to the new beats: at scene time c.at, jump the track to c.pos
		if trk and scene.cues then
			for ci, c in ipairs(scene.cues) do
				if not fired[ci] and t >= c.at then fired[ci] = true pcall(function() trk.TimePosition = c.pos end) end
			end
		end
		if t >= scene.T then
			ended = true
			pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
			stage:Destroy()
			Neo.reveal(ctx, blessing, info.rarity or scene.rarity, scene.hue or { 1, 1, 1 }, function() ctx.close() end)
			return
		end
		local sz = root.AbsoluteSize
		local ok, err = pcall(scene.frame, N, t)
		if not ok then warn("[Neo] " .. tostring(err)) end
		apply(N, sz.X, sz.Y)
	end)
end

return Neo
````

## s0522-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/Neo3D.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f736a29d110929ea2b7c5553a22f4afb6b5f8115a33b6cba3b1c98db6c8d3171`.

````lua
-- Neo3D (Tab, Nov 3 2026, cutscenes v8): the in-ENGINE cutscene runner (Sol's RNG method). A scene module returns
-- { mode = "2D", key, blessing, rarity, T, hue, CUES, sfx, build(W), frame(W, t), events = optional }. Played by
-- StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> scene.play2D -> Neo3D.play): the screen starts black, the camera is
-- moved to a PRIVATE stage built here at run time (client-side parts far from the map, inside a gradient sky box, so the round, the
-- lobby and other players are never touched), the scene animates Neon parts, ParticleEmitters (Roblox's built-in textures only),
-- Beams, Bloom/ColorCorrection/Blur and screen TextLabels on a timeline, then a white flash hands over to Neo.reveal (the existing
-- reveal: 3D avatar + rarity + click to continue, untouched). Everything it changes (camera, Lighting, post effects) is recorded on the
-- player's state so the shared restore puts it back exactly on close / abort. No uploads: no asset ids except the scene's sounds.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Neo3D = {}
local STAGE = Vector3.new(-9400, 4200, -9400) -- far from the map and from the other cutscene stages; local to this client

local function setL(st, k, v)
	local ok, was = pcall(function() return Lighting[k] end)
	if ok then
		if st.light[k] == nil then st.light[k] = was end
		pcall(function() Lighting[k] = v end)
	end
end
local function off(st, o, prop, v)
	local ok, was = pcall(function() return o[prop] end)
	if ok and was ~= v then
		table.insert(st.effectsOff, { o = o, prop = prop, was = was })
		pcall(function() o[prop] = v end)
	end
end

function Neo3D.play(ctx, S)
	local st, root = ctx.st, ctx.root
	local info = st.info or {}
	local blessing = info.blessing or S.blessing
	local K = require(script.Parent:WaitForChild("V8Kit", 5))
	local Neo = require(script.Parent:WaitForChild("Neo", 5))
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0

	-- ---------- the private stage ----------
	local world = Instance.new("Model")
	world.Name = "SOPCutsceneV8Stage"
	world.Parent = workspace
	st.world = world
	local cam = workspace.CurrentCamera
	st.cam = { ctype = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView, cf = cam.CFrame }
	st.light = st.light or {}
	st.effectsOff = st.effectsOff or {}
	st.trash = st.trash or {}
	setL(st, "Brightness", 0)
	setL(st, "Ambient", Color3.new(0, 0, 0))
	setL(st, "OutdoorAmbient", Color3.new(0, 0, 0))
	setL(st, "ExposureCompensation", 0)
	setL(st, "FogStart", 100000)
	setL(st, "FogEnd", 100000)
	setL(st, "EnvironmentDiffuseScale", 0)
	setL(st, "EnvironmentSpecularScale", 0)
	setL(st, "ColorShift_Top", Color3.new(0, 0, 0))
	setL(st, "ColorShift_Bottom", Color3.new(0, 0, 0))
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("PostEffect") then off(st, e, "Enabled", false)
		elseif e:IsA("Atmosphere") then off(st, e, "Density", 0) off(st, e, "Haze", 0) off(st, e, "Glare", 0)
		elseif e:IsA("Sky") then off(st, e, "CelestialBodiesShown", false) off(st, e, "StarCount", 0) end
	end
	pcall(function() local cl = workspace.Terrain:FindFirstChildOfClass("Clouds") if cl then off(st, cl, "Enabled", false) end end)
	-- the game's own camera post effects (if any) are off too
	for _, e in ipairs(cam:GetChildren()) do if e:IsA("PostEffect") then off(st, e, "Enabled", false) end end

	local W = { K = K, C = CFrame.new(STAGE), world = world, vh = 720, vw = 1280, reduced = Players.LocalPlayer:GetAttribute("ReducedMotion") == true }
	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props or {}) do
			local ok, err = pcall(function() o[k] = v end)
			if not ok then warn("[Neo3D] " .. class .. "." .. tostring(k) .. ": " .. tostring(err)) end
		end
		o.Parent = parent
		return o
	end
	W.new = new
	W.bloom = new("BloomEffect", { Name = "SOPV8Bloom", Intensity = 1, Size = 24, Threshold = 0.9 }, cam)
	W.cc = new("ColorCorrectionEffect", { Name = "SOPV8CC", Brightness = 0, Contrast = 0.1, Saturation = 0.1, TintColor = Color3.new(1, 1, 1) }, cam)
	W.blur = new("BlurEffect", { Name = "SOPV8Blur", Size = 0 }, cam)
	for _, o in ipairs({ W.bloom, W.cc, W.blur }) do table.insert(st.trash, o) end
	-- the screen layer: full-bleed, above the world, under the reveal
	local gui = new("Frame", { Name = "V8Screen", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10,
		ClipsDescendants = true }, root)
	W.gui = gui
	local camCF, fov, shake = W.C * CFrame.new(0, 0, 30), 70, 0
	function W.cam(cf, f) camCF = cf if f then fov = f end end
	function W.shake(k) shake = k end
	local events = {}
	function W.at(t, fn) table.insert(events, { t = t, fn = fn }) end
	local function viewport()
		local c = workspace.CurrentCamera
		local v = c and c.ViewportSize or Vector2.new(1280, 720)
		W.vw, W.vh = v.X, v.Y
	end
	viewport()

	local ok, err = pcall(S.build, W)
	if not ok then warn("[Neo3D] build " .. tostring(err)) end
	table.sort(events, function(a, b) return a.t < b.t end)
	if st.done then return end
	-- the scene's first frame is posed before the black lifts (no pop)
	pcall(S.frame, W, 0)
	root.BackgroundTransparency = 1

	local t0 = os.clock()
	local ended = false
	local trk = st.bank and st.bank.s and st.bank.s.track
	if trk then pcall(function() trk.TimePosition = S.trackFrom or 0 trk:Play() end) end
	local sfxFired, cueFired, evI = {}, {}, 1
	-- v95x SKIP: jump straight to the reveal (the engine calls st.skip on a tap / click / A / B)
	st.skip = function()
		if ended or st.done then return end
		t0 = os.clock() - S.T
		if trk then pcall(function() trk:Stop() end) end
	end
	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Camera.Value + 5, function()
		if st.done or ended then return end
		local t = os.clock() - t0
		viewport()
		while events[evI] and events[evI].t <= t do
			local e = events[evI]
			evI += 1
			local ok2, err2 = pcall(e.fn, t)
			if not ok2 then warn("[Neo3D] event " .. tostring(err2)) end
		end
		-- the score: the scene's approved track, re-cut at scene times (S.cues = { { at, pos } })
		if trk and S.cues then
			for ci, c in ipairs(S.cues) do
				if not cueFired[ci] and t >= c.at then cueFired[ci] = true pcall(function() trk.TimePosition = c.pos end) end
			end
		end
		-- layered one-shots (existing game / Roblox library sound ids from the scene's bank)
		if S.sfx and st.bank and st.bank.s then
			for si, c in ipairs(S.sfx) do
				if not sfxFired[si] and t >= c.at then
					sfxFired[si] = true
					local src = st.bank.s[c.key]
					if src then pcall(function()
						local s = src:Clone() s.Looped = false
						if c.vol then s.Volume = c.vol end
						if c.pitch then s.PlaybackSpeed = c.pitch end
						if c.from then s.TimePosition = c.from end
						s.Parent = src.Parent s:Play()
						task.delay(c.life or 8, function() pcall(function() s:Destroy() end) end)
					end) end
				end
			end
		end
		if t >= S.T then
			ended = true
			st.skip = nil
			pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
			pcall(function() gui:Destroy() end)
			-- the stage goes now (the reveal is fully opaque); camera / Lighting / effects go back on close via the shared restore
			pcall(function() world:Destroy() end)
			st.world = nil
			Neo.reveal(ctx, blessing, info.rarity or S.rarity, S.hue or { 1, 1, 1 }, function() ctx.close() end)
			return
		end
		local ok3, err3 = pcall(S.frame, W, t)
		if not ok3 then warn("[Neo3D] " .. tostring(err3)) end
		local c = workspace.CurrentCamera
		if c then
			c.CameraType = Enum.CameraType.Scriptable
			local sh = CFrame.new()
			if shake > 0.001 then
				local k = shake * (W.reduced and 0.3 or 1)
				sh = CFrame.Angles(math.noise(t * 31, 1.7) * 0.05 * k, math.noise(t * 29, 5.3) * 0.05 * k, math.noise(t * 23, 9.1) * 0.03 * k)
					* CFrame.new(math.noise(t * 37, 2.2) * 0.3 * k, math.noise(t * 41, 7.7) * 0.3 * k, 0)
			end
			c.CFrame = camCF * sh
			c.FieldOfView = fov
		end
	end)
end

return Neo3D
````

## s0523-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/Phoenix.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b8aa7a84511dedccb8796477ea37e6833c3ae5630c0f1327f7f2de694eece289`.

````lua
-- Phoenix v9 (Tab, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: the phoenix flame emblem burns in out of the dark -> flames rise all around, feathers burst out on the beat, "Every ending is a spark." -> whip pan to the real Phoenix avatar in silhouette in front of its fire wings, the camera dollies up -> everything is drawn into the centre, silence -> impact frames, fire-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 131396850907662, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 4.3 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Phoenix_v8.
-- v9.1 (Nov 10, part 2): own story beat "rebirth", T 9.6 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Phoenix", blessing = "Phoenix", rarity = "LEGENDARY", T = 9.6, sheet = 131396850907662,
	theme = Color3.fromRGB(255, 120, 35), deep = Color3.fromRGB(64, 14, 6), hot = Color3.fromRGB(255, 222, 120), emblem = "pulse",
	swarm = { sprite = "A", mode = "rise", n = 14, size = 0.14, speed = 1.2 }, burstSprite = "B", nB = 5, bSize = 0.15, backAlpha = 0.8, shakes = { 3.3 },
	line = "Every ending is a spark.", font = "rbxasset://fonts/families/Fondamento.json", trackAt = 4.3, story = "rebirth", trackFrom = 0.0 }
S.IMG = { "rbxassetid://131396850907662", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Phoenix_E = { 0, 0, 320, 320 }, Phoenix_A = { 320, 0, 192, 192 }, Phoenix_B = { 320, 192, 192, 192 }, Phoenix_C = { 0, 320, 320, 192 }, Phoenix_D = { 320, 384, 192, 128 } }
S.CUES = { { key = "track", id = 118249021137052, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 },
	{ key = "crack", id = 98479830363714, vol = 0.6 }, { key = "flap", id = 9120776015, vol = 0.6 }, { key = "impact", id = 87571953204867, vol = 0.6 },
	{ key = "launch", id = 14950556619, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "whoosh", id = 9126229490, vol = 0.6 },
	{ key = "wind", id = 9114374049, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.3, key = "beat", vol = 0.5 }, { at = 1.3, key = "beat", vol = 0.55 }, { at = 2.2, key = "whoosh", vol = 0.5 }, { at = 2.45, key = "wind", vol = 0.4 }, { at = 3.3, key = "flap", vol = 0.7 }, { at = 3.3, key = "impact", vol = 0.5 }, { at = 3.45, key = "zap", vol = 0.45 }, { at = 4.7, key = "whoosh", vol = 0.6 }, { at = 8.8, key = "boom", vol = 0.55 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
````

## s0524-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/Seraph.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f79f47e4ada45a04f47f411bb3bac646d40389c2791584734db223e26ef43ebf`.

````lua
-- Seraph v9 (Tab, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: a halo lights above two wings of light in a deep blue sky -> feathers fall, halo rings burst out, clouds glow below, "Look up." -> whip pan to the real Seraph avatar in silhouette in the light -> drawn into the centre, silence -> impact frames, white-gold flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 76728818781051, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 1.01 s (from 0.01 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Seraph_v8.
-- v9.1 (Nov 10, part 2): own story beat "eye", T 12.0 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Seraph", blessing = "Seraph", rarity = "CELESTIAL", T = 12.0, sheet = 76728818781051,
	theme = Color3.fromRGB(255, 226, 150), deep = Color3.fromRGB(30, 40, 80), hot = Color3.fromRGB(255, 250, 225), emblem = "float",
	swarm = { sprite = "A", mode = "fall", n = 14, size = 0.11, speed = 0.8 }, burstSprite = "B", nB = 4, bSize = 0.24, backAlpha = 0.9, shakes = { 3.3 },
	line = "Look up.", font = "rbxasset://fonts/families/AccanthisADFStd.json", trackAt = 1.01, story = "eye", trackFrom = 0.01 }
S.IMG = { "rbxassetid://76728818781051", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Seraph_E = { 0, 512, 320, 320 }, Seraph_A = { 320, 512, 192, 192 }, Seraph_B = { 320, 704, 192, 192 }, Seraph_C = { 0, 832, 320, 192 }, Seraph_D = { 320, 896, 192, 128 } }
S.CUES = { { key = "track", id = 80235001403795, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 },
	{ key = "crack", id = 98479830363714, vol = 0.6 }, { key = "flap", id = 9120776015, vol = 0.6 }, { key = "impact", id = 87571953204867, vol = 0.6 },
	{ key = "launch", id = 14950556619, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "whip", id = 9113611449, vol = 0.6 },
	{ key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "wind", id = 9114374049, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.2, key = "wind", vol = 0.45 }, { at = 2.3, key = "flap", vol = 0.6 }, { at = 3.3, key = "launch", vol = 0.55 }, { at = 4.9, key = "whoosh", vol = 0.6 }, { at = 7.2, key = "zap", vol = 0.5 }, { at = 7.5, key = "rumble", vol = 0.55 }, { at = 7.9, key = "launch", vol = 0.55 }, { at = 8.2, key = "whoosh", vol = 0.6 }, { at = 8.8, key = "boom", vol = 0.6 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
````

## s0525-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/V8Kit.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e217d3527ccfa5ab3917a698956a81616225e2987dfb365f581a9f8705fd47c8`.

````lua
-- V8Kit (Tab, Nov 3 2026, cutscenes v8): pure helpers shared by every v8 scene. Uses only datatypes + W.new, so the same code runs in the
-- live client (via Neo3D) and in the offline harness that renders the mock. No services, no assets: only Roblox's BUILT-IN particle textures.
local K = {}
K.TEX = {
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	ring = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	core = "rbxasset://textures/particles/explosion01_core_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	spark = "rbxasset://textures/particles/fire_sparks_main.dds",
	ffglow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	vortex = "rbxasset://textures/particles/forcefield_vortex_main.dds",
	puff = "rbxasset://textures/particles/explosion01_smoke_main.dds",
}
function K.clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end
function K.lin(t, a, b) return K.clamp01((t - a) / (b - a)) end
function K.smooth(x) x = K.clamp01(x) return x * x * (3 - 2 * x) end
function K.out3(x) x = K.clamp01(x) return 1 - (1 - x) ^ 3 end
function K.in3(x) x = K.clamp01(x) return x ^ 3 end
function K.out5(x) x = K.clamp01(x) return 1 - (1 - x) ^ 5 end
function K.in5(x) x = K.clamp01(x) return x ^ 5 end
function K.outBack(x) x = K.clamp01(x) local c = 1.7 return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2 end
function K.inOut(x) x = K.clamp01(x) if x < 0.5 then return 4 * x ^ 3 end return 1 - (-2 * x + 2) ^ 3 / 2 end
function K.lerp(a, b, x) return a + (b - a) * x end
function K.pulse(t, at, len) if t < at or t > at + len then return 0 end return 1 - (t - at) / len end
function K.win(t, a, b, fi, fo) -- 0..1 window [a,b] with fade in/out
	if t < a or t > b then return 0 end
	local x = 1
	if fi and fi > 0 then x = math.min(x, (t - a) / fi) end
	if fo and fo > 0 then x = math.min(x, (b - t) / fo) end
	return K.clamp01(x)
end
function K.hash(n) local s = math.sin(n * 127.1 + 311.7) * 43758.5453 return s - math.floor(s) end
function K.noise(t, seed)
	local i = math.floor(t) local f = t - i
	local a, b = K.hash(i + (seed or 0) * 57.3), K.hash(i + 1 + (seed or 0) * 57.3)
	f = f * f * (3 - 2 * f)
	return (a + (b - a) * f) * 2 - 1
end
function K.rgb(r, g, b) return Color3.fromRGB(r, g, b) end
function K.ns(list) -- { {t, v[, env]}, ... } or a number
	if type(list) == "number" then return NumberSequence.new(list) end
	local k = {}
	for _, v in ipairs(list) do table.insert(k, NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0)) end
	return NumberSequence.new(k)
end
function K.cs(list) -- { {t, Color3}, ... } or a Color3
	if typeof(list) == "Color3" then return ColorSequence.new(list) end
	local k = {}
	for _, v in ipairs(list) do table.insert(k, ColorSequenceKeypoint.new(v[1], v[2])) end
	return ColorSequence.new(k)
end
function K.nr(a, b) return NumberRange.new(a, b or a) end

-- a Neon part (anchored, no collision, no shadow)
function K.part(W, props, parent)
	local base = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Size = Vector3.new(1, 1, 1), Color = Color3.new(1, 1, 1), Transparency = 0 }
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new("Part", base, parent or W.world)
end
-- an invisible anchor part (emitters / attachments hang off it)
function K.anchor(W, cf, size, parent)
	return K.part(W, { Transparency = 1, Size = size or Vector3.new(0.2, 0.2, 0.2), CFrame = cf }, parent)
end
function K.emitter(W, parent, props)
	local base = { Texture = K.TEX.sparkle, LightEmission = 1, LightInfluence = 0, Rate = 0, Enabled = true }
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new("ParticleEmitter", base, parent)
end
function K.attach(W, parent, cf) return W.new("Attachment", { CFrame = cf or CFrame.new() }, parent) end
function K.beam(W, a0, a1, props)
	local base = { Attachment0 = a0, Attachment1 = a1, LightEmission = 1, LightInfluence = 0, FaceCamera = true, Segments = 24,
		Width0 = 1, Width1 = 1, Color = ColorSequence.new(Color3.new(1, 1, 1)), Transparency = NumberSequence.new(0) }
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new("Beam", base, a0.Parent)
end
-- a ring of n neon segments (a torus made of parts): r.set(cf, radius, thickness, transparency, color)
function K.ring(W, n, color, parent, material)
	local r = { parts = {}, n = n }
	for i = 1, n do
		r.parts[i] = K.part(W, { Color = color, Material = material or Enum.Material.Neon, Transparency = 1 }, parent)
	end
	function r.set(cf, radius, thick, transp, col, depth)
		local seg = 2 * math.pi * radius / n * 1.08
		for i, p in ipairs(r.parts) do
			local a = (i - 0.5) / n * 2 * math.pi
			p.CFrame = cf * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0)
			p.Size = Vector3.new(math.max(seg, 0.05), math.max(thick, 0.05), math.max(depth or thick, 0.05))
			p.Transparency = transp
			if col then p.Color = col end
		end
	end
	function r.hide() for _, p in ipairs(r.parts) do p.Transparency = 1 end end
	return r
end
-- a gradient sky box (6 dark Neon walls, gradient top->bottom on the inner faces), radius r around cf
function K.sky(W, cf, r, top, bottom)
	local folder = W.new("Model", { Name = "SkyBox" }, W.world)
	local walls = {}
	local faces = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0) }
	for i, d in ipairs(faces) do
		local c = cf.Position
		local up = (math.abs(d.Y) > 0.5) and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
		local cap = (d.Y > 0.5 and top) or (d.Y < -0.5 and bottom) or nil
		local p = K.part(W, { Name = "SkyWall", Size = Vector3.new(r * 2 + 4, r * 2 + 4, 1), Color = cap or top:Lerp(bottom, 0.5),
			CFrame = CFrame.lookAt(c + d * r, c, up) }, folder)
		local sg = W.new("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(256, 256) }, p)
		local fr = W.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, sg)
		local g = nil
		if cap then fr.BackgroundColor3 = cap else g = W.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, fr) end
		walls[i] = { p = p, fr = fr, g = g, cap = d.Y }
	end
	local sky = { folder = folder, walls = walls }
	function sky.set(t2, b2)
		for _, w in ipairs(walls) do
			if w.cap > 0.5 then w.fr.BackgroundColor3 = t2 w.p.Color = t2
			elseif w.cap < -0.5 then w.fr.BackgroundColor3 = b2 w.p.Color = b2
			else w.g.Color = ColorSequence.new(t2, b2) w.p.Color = t2:Lerp(b2, 0.5) end
		end
	end
	return sky
end
-- screen UI helpers (scale-based so every screen size gets the same layout)
function K.ui(W, class, props, parent)
	local base = { BackgroundTransparency = 1, BorderSizePixel = 0 }
	if class == "TextLabel" then base.TextScaled = false base.RichText = false end
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new(class, base, parent or W.gui)
end
-- a crisp Sol's-style 4-point star on the screen layer: 2 long tapered bars (+2 short diagonal ones) and a soft sparkle glow
function K.star(W, z, parent)
	local s = { bars = {}, z = z or 20 }
	local holder = K.ui(W, "Frame", { Size = UDim2.fromScale(1, 1), ZIndex = s.z }, parent)
	s.holder = holder
	s.glow = K.ui(W, "ImageLabel", { Image = K.TEX.sparkle, AnchorPoint = Vector2.new(0.5, 0.5), ImageTransparency = 1, ZIndex = s.z }, holder)
	for i = 1, 8 do
		local b = K.ui(W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = s.z + 1 }, holder)
		W.new("UIGradient", { Transparency = K.ns({ { 0, 1 }, { 0.42, 0.35 }, { 0.5, 0 }, { 0.58, 0.35 }, { 1, 1 } }) }, b)
		s.bars[i] = b
	end
	function s.set(cx, cy, size, rot, tr, col, glowCol)
		-- size in pixels (length of the long spikes)
		holder.Visible = tr < 0.999 and size > 0.5
		if not holder.Visible then return end
		for i, b in ipairs(s.bars) do
			local long = (i <= 2) and 1 or 0.45
			b.Position = UDim2.fromOffset(cx, cy)
			b.Size = UDim2.fromOffset(size * long, math.max(2, size * 0.035 * (i <= 2 and 1 or 0.8)))
			b.Rotation = rot + (i - 1) * 90 + (i > 2 and 45 or 0)
			b.BackgroundColor3 = col
			b.BackgroundTransparency = tr
		end
		s.glow.Position = UDim2.fromOffset(cx, cy)
		s.glow.Size = UDim2.fromOffset(size * 0.5, size * 0.5)
		s.glow.Rotation = rot
		s.glow.ImageColor3 = glowCol or col
		s.glow.ImageTransparency = math.min(1, tr + 0.15)
	end
	return s
end
-- Roblox caps TextSize at 100: big titles use TextSize <= 100 and a UIScale for the rest (same look on every screen size)
function K.textPx(W, label, px)
	px = math.max(1, math.floor(px + 0.5))
	local sc = label:FindFirstChildOfClass("UIScale")
	if px > 100 then
		if not sc then sc = W.new("UIScale", { Scale = 1 }, label) end
		label.TextSize = 100
		sc.Scale = px / 100
	else
		label.TextSize = px
		if sc then sc.Scale = 1 end
	end
end
-- ===== vector symbols + centred glow text (see the V8Sym notes) =====
K.V = (function()
-- V8Sym (Tab, Nov 3 2026): glowing vector line-art for the blessing symbols (the owner: open on the blessing's OWN symbol like the Chronos clock).
-- Pure GUI: each stroke segment = a thin core Frame + a wider soft glow Frame (UIGradient across its thickness). No images, no uploads.
-- A symbol = a list of strokes in unit coordinates (radius ~1, y up): { pts = {{x,y},...}, closed = bool, w = width scale }.
-- v.draw(sym, cx, cy, R, o) draws it at pixel centre (cx, cy) with radius R. o: prog (0..1 draw-on), col, core, tr, th (px), rot (deg),
-- explode (0..1, strokes fly outward), wob (px jitter), first/last (stroke range).
local V = {}

local function seg(v)
	v.n += 1
	local s = v.pool[v.n]
	if not s then
		s = {}
		s.glow = v.W.K.ui(v.W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = v.z }, v.holder)
		v.W.new("UIGradient", { Rotation = 90, Transparency = v.W.K.ns({ { 0, 1 }, { 0.5, 0.25 }, { 1, 1 } }) }, s.glow)
		s.core = v.W.K.ui(v.W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = v.z + 1 }, v.holder)
		v.pool[v.n] = s
	end
	return s
end

function V.new(W, z)
	local v = { W = W, z = z or 20, pool = {}, n = 0 }
	v.holder = W.K.ui(W, "Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = v.z })
	function v.begin() v.n = 0 end
	function v.line(x0, y0, x1, y1, th, col, core, tr, glowK)
		local dx, dy = x1 - x0, y1 - y0
		local len = math.sqrt(dx * dx + dy * dy)
		if len < 0.5 or tr >= 0.999 then return end
		-- strokes that pass under centred words fade out (readability; the words register their box each frame in v.W._masks)
		local ms = v.W._masks
		if ms then
			local mx0, my0 = (x0 + x1) / 2, (y0 + y1) / 2
			for _, m in pairs(ms) do
				if m.k > 0.01 and math.abs(mx0 - m.cx) < m.hw and math.abs(my0 - m.cy) < m.hh then tr = tr + (1 - tr) * 0.9 * m.k end
			end
			if tr >= 0.999 then return end
		end
		local s = seg(v)
		local ang = math.deg(math.atan2(dy, dx))
		local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
		s.core.Visible = true s.glow.Visible = (glowK or 1) > 0.01
		s.core.Position = UDim2.fromOffset(mx, my)
		s.core.Size = UDim2.fromOffset(len + th * 0.5, math.max(1, th))
		s.core.Rotation = ang
		s.core.BackgroundColor3 = core
		s.core.BackgroundTransparency = tr
		s.glow.Position = UDim2.fromOffset(mx, my)
		s.glow.Size = UDim2.fromOffset(len + th * 3, th * 7)
		s.glow.Rotation = ang
		s.glow.BackgroundColor3 = col
		s.glow.BackgroundTransparency = math.min(1, tr + (1 - (glowK or 1)) * 0.8)
	end
	function v.flush()
		for i = v.n + 1, #v.pool do v.pool[i].core.Visible = false v.pool[i].glow.Visible = false end
	end
	-- draw a symbol
	function v.draw(sym, cx, cy, R, o)
		o = o or {}
		local prog = o.prog or 1
		local col = o.col or Color3.new(1, 0.6, 0.2)
		local core = o.core or Color3.new(1, 0.95, 0.85)
		local tr = o.tr or 0
		local th = o.th or math.max(1.5, R * 0.012)
		local rot = math.rad(o.rot or 0)
		local ex = o.explode or 0
		local wob = o.wob or 0
		local cr, sr = math.cos(rot), math.sin(rot)
		local N = #sym
		local first, last = o.first or 1, o.last or N
		local count = last - first + 1
		for k = first, last do
			local st = sym[k]
			local f = math.clamp(prog * count - (k - first), 0, 1)
			if f > 0 then
				local pts = st.pts
				local np = #pts
				local nseg = st.closed and np or (np - 1)
				local show = f * nseg
				-- explode: each stroke flies out from the centre along its own centroid direction, spinning
				local ox, oy, sa = 0, 0, 0
				if ex > 0 then
					local mx, my = 0, 0
					for _, p in ipairs(pts) do mx += p[1] my += p[2] end
					mx /= np my /= np
					local d = math.sqrt(mx * mx + my * my)
					local h = ((k * 7919) % 97) / 97
					if d < 0.05 then mx, my, d = math.cos(h * 6.28), math.sin(h * 6.28), 1 end
					ox, oy = mx / d * ex * (1.5 + h * 2.5), my / d * ex * (1.5 + h * 2.5)
					sa = ex * (h - 0.5) * 3
				end
				local cs, sn = math.cos(sa), math.sin(sa)
				local function P(i)
					local p = pts[((i - 1) % np) + 1]
					local x, y = p[1] * cs - p[2] * sn + ox, p[1] * sn + p[2] * cs + oy
					local X = (x * cr - y * sr) * R + cx
					local Y = -(x * sr + y * cr) * R + cy
					if wob > 0 then X += math.sin(k * 3.1 + i) * wob Y += math.cos(k * 2.3 + i) * wob end
					return X, Y
				end
				local w = (st.w or 1) * th
				for i = 1, math.ceil(show) do
					local x0, y0 = P(i)
					local x1, y1 = P(i + 1)
					local part = math.min(1, show - (i - 1))
					x1 = x0 + (x1 - x0) * part y1 = y0 + (y1 - y0) * part
					v.line(x0, y0, x1, y1, w, st.col or col, st.core or core, math.min(1, tr + (st.tr or 0)), o.glow)
				end
			end
		end
	end
	return v
end

-- geometry helpers (unit coordinates)
function V.circle(cx, cy, r, n, a0, a1)
	local pts = {}
	n = n or 40 a0 = a0 or 0 a1 = a1 or math.pi * 2
	local full = math.abs(a1 - a0) >= math.pi * 2 - 1e-6
	local m = full and n or n
	for i = 0, (full and n - 1 or n) do
		local a = a0 + (a1 - a0) * i / n
		pts[#pts + 1] = { cx + math.cos(a) * r, cy + math.sin(a) * r }
	end
	return { pts = pts, closed = full }
end
function V.poly(list, closed, w) return { pts = list, closed = closed or false, w = w } end
function V.mirror(st) local p = {} for i, q in ipairs(st.pts) do p[i] = { -q[1], q[2] } end return { pts = p, closed = st.closed, w = st.w, col = st.col, core = st.core } end
function V.ticks(r0, r1, n, w)
	local out = {}
	for i = 0, n - 1 do local a = i / n * math.pi * 2 out[#out + 1] = { pts = { { math.cos(a) * r0, math.sin(a) * r0 }, { math.cos(a) * r1, math.sin(a) * r1 } }, w = w } end
	return out
end
function V.add(dst, src) for _, s in ipairs(src) do dst[#dst + 1] = s end return dst end

-- centered text with a glow (Chronos style): returns t with set(text, px, tr, glowTr, graphemes)
function V.text(W, font, col, glowCol, z)
	local K = W.K
	local t = {}
	-- readability backing (the owner/ROOT-NOTE-7): a soft dark glow behind the words, so emblem strokes never cut through the text.
	-- 8 stacked pill-shaped frames (UICorner), each faint, sizes stepping out -> a soft elliptical falloff.
	t.back = {}
	for i = 1, 8 do
		local b = K.ui(W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = (z or 30) - 1 })
		W.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
		t.back[i] = b
	end
	t.glow = K.ui(W, "TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.3), Text = "",
		TextColor3 = glowCol, TextTransparency = 1, FontFace = Font.new(font), TextWrapped = true, ZIndex = z or 30 })
	t.glowStroke = W.new("UIStroke", { Color = glowCol, Thickness = 8, Transparency = 1 }, t.glow)
	t.main = K.ui(W, "TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.3), Text = "",
		TextColor3 = col, TextTransparency = 1, FontFace = Font.new(font), TextWrapped = true, ZIndex = (z or 30) + 1 })
	t.stroke = W.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 1 }, t.main)
	function t.set(text, px, tr, graphemes, yScale)
		for _, L in ipairs({ t.glow, t.main }) do
			L.Text = text
			L.MaxVisibleGraphemes = graphemes or -1
			L.Position = UDim2.fromScale(0.5, yScale or 0.5)
			K.textPx(W, L, px)
		end
		local shown = text
		if graphemes and graphemes >= 0 then shown = string.sub(text, 1, utf8.offset(text, graphemes + 1) and (utf8.offset(text, graphemes + 1) - 1) or #text) end
		local n = math.max(utf8.len(text) or #text, 1)
		local tw = math.min(n * px * 0.56, W.vw and W.vw * 0.9 or n * px * 0.56)
		local vis = (utf8.len(shown) or 0) > 0 and (1 - tr) or 0
		for i, b in ipairs(t.back) do
			b.Position = UDim2.fromScale(0.5, yScale or 0.5)
			b.Size = UDim2.fromOffset(tw * (0.8 + 0.1 * i) + px * (0.6 + 0.2 * i), px * (1.1 + 0.22 * i))
			b.BackgroundTransparency = 1 - 0.15 * vis
		end
		W._masks = W._masks or {}
		W._masks[t] = { cx = (W.vw or 1280) * 0.5, cy = (W.vh or 720) * (yScale or 0.5), hw = tw * 0.5 + px * 0.5, hh = px * 0.8, k = vis }
		t.main.TextTransparency = tr
		t.stroke.Transparency = math.min(1, tr + 0.4)
		t.glow.TextTransparency = math.min(1, tr + 0.45)
		t.glowStroke.Transparency = math.min(1, tr + 0.55)
	end
	-- backing only (for a scene's own big title TextLabels): text sizes the glow, nothing is written
	function t.setBack(text, px, tr, yScale)
		local n = math.max(utf8.len(text) or #text, 1)
		local tw = math.min(n * px * 0.56, W.vw and W.vw * 0.9 or n * px * 0.56)
		local vis = 1 - math.clamp(tr, 0, 1)
		for i, b in ipairs(t.back) do
			b.Position = UDim2.fromScale(0.5, yScale or 0.5)
			b.Size = UDim2.fromOffset(tw * (0.8 + 0.1 * i) + px * (0.6 + 0.2 * i), px * (1.1 + 0.22 * i))
			b.BackgroundTransparency = 1 - 0.15 * vis
		end
		W._masks = W._masks or {}
		W._masks[t] = { cx = (W.vw or 1280) * 0.5, cy = (W.vh or 720) * (yScale or 0.5), hw = tw * 0.5 + px * 0.5, hh = px * 0.8, k = vis }
		t.main.TextTransparency = 1 t.stroke.Transparency = 1 t.glow.TextTransparency = 1 t.glowStroke.Transparency = 1
	end
	return t
end

return V

end)()
return K
````

## s0526-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingFXPlus.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `9450c404be7ca95318586add4e2fb3005d023d67d562504424dffcbb84c0511c`.

````lua
-- SOPBlessingFXPlus (StarterPlayerScripts, LocalScript) - Tab, SOP Test, Nov 10 2026 (overnight blessing-FX helper #9).
-- Owner, Nov 9 10:57 PM: "Improve and add VFX, SFX, animations, improvements etc to all the Blessings abilities so they all
-- actually look good and nice".  LOOKS + SOUNDS ONLY, drawn on every client for every caster, so everyone sees the same thing.
-- It only LISTENS to what the blessing servers already send to everyone (character / player attributes and their FX remotes,
-- plus RS.SOPBlessingFXCast from ServerScriptService.SOPBlessingFXRelay for the Seraph glide). It never fires a remote, never
-- touches damage, knockback, speed, cooldowns, durations or hitboxes. Every part is anchored, CanCollide/CanTouch/CanQuery off,
-- no shadow, in Workspace.SOPBlessingFXPlus_Local, and removed by Debris; at most CAP effect parts alive at once.
-- Each blessing gets a wind-up (gather ring / charge glow, the caster's camera pulls in a touch), a main effect in its own
-- colour (shock rings, flash discs, light, particles) and an impact (ring + dust/sparks + light), with cast/impact sounds
-- from the game's own library (SOPAudio.LIB / SOPKitSoundDefs ids, all already in this game).
-- Settings: Particles Off (DisableVisualEffects) = no visuals at all; Low Detail Mode = rings/discs only (no particles, no
-- lights); Particles Low = half the particles; Hide Others' Effects = nothing stuck to other players' bodies; Reduced Motion /
-- Camera Shake off = no FOV or shake. Phones get fewer particles.
-- PHANTOM: nothing is ever drawn at an invisible Phantom for other players (only HIS own screen gets a violet edge).
-- CHRONOS: untouched (its ability show is locked and already the best one).
-- ROLLBACK: StarterPlayerScripts.SOPBlessingFXPlus.Disabled = true (and SSS.SOPBlessingFXRelay.Disabled = true).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
if not lp then return end

local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end
local okK, KA = pcall(function() return require(RS:WaitForChild("KitAbilities", 20)) end)
if not okK or type(KA) ~= "table" then KA = {} end

-- ===== settings =====
local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true end
local function lowDetail() return st("LowDetailMode") == true end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function devMul() return (F and F.devMul and F.devMul()) or 1 end
local function pMul()
	if visOff() or lowDetail() then return 0 end
	local m = st("ParticleQuality") == "Low" and 0.5 or 1
	return m * math.clamp(devMul() + 0.15, 0.5, 1)
end

-- ===== pool / cap =====
local CAP = 40
local live = 0
local folder = Instance.new("Folder")
folder.Name = "SOPBlessingFXPlus_Local"
folder.Parent = Workspace

local function room(n) return not visOff() and live + (n or 1) <= CAP end
local function track(inst, life)
	live += 1
	inst.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(inst, life)
	return inst
end
local function tw(o, t, props, style, dir, rep, rev)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false), props)
	x:Play()
	return x
end
local function part(props, life)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	return track(p, life)
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a Cylinder part lies on its side: this stands its axis up (a flat disc)

-- a shock ring on the ground: ForceField draws the bright rim, so it reads as a ring, not a plate
local function ring(pos, color, r0, r1, t, transp, mat)
	if not pos or not room(1) then return end
	local p = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, r0 * 2, r0 * 2), Color = color,
		Transparency = transp or 0, Material = mat or Enum.Material.ForceField, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.12, r1 * 2, r1 * 2), Transparency = 1 })
	return p
end
-- a gather ring that closes in (the wind-up)
local function gather(pos, color, r0, r1, t)
	if not pos or not room(1) then return end
	local p = part({ Name = "Gather", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r0 * 2, r0 * 2), Color = color,
		Transparency = 0.7, Material = Enum.Material.ForceField, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.3, r1 * 2, r1 * 2), Transparency = 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return p
end
-- a flat glowing disc flash on the ground
local function disc(pos, color, r0, r1, t, transp)
	if not pos or not room(1) then return end
	local p = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r0 * 2, r0 * 2), Color = color,
		Transparency = transp or 0.35, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
	return p
end
-- a ball that grows (burst) or shrinks (charge / implode)
local function ball(pos, color, d0, d1, t, transp0, transp1, mat, style)
	if not pos or not room(1) then return end
	local p = part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.new(d0, d0, d0), Color = color,
		Transparency = transp0 or 0.4, Material = mat or Enum.Material.Neon, CFrame = CFrame.new(pos) }, t + 0.1)
	tw(p, t, { Size = Vector3.new(d1, d1, d1), Transparency = transp1 or 1 }, style or Enum.EasingStyle.Quad)
	return p
end
-- a vertical beam of light (column) that fades
local function column(pos, color, w, h, t, fromAbove)
	if not pos or not room(1) then return end
	local c = CFrame.new(pos + Vector3.new(0, h / 2, 0))
	local p = part({ Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(fromAbove and h or 0.5, w, w), Color = color,
		Transparency = 0.25, CFrame = c * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(h, w * 0.15, w * 0.15), Transparency = 1 })
	return p
end
-- a short point-light flash (skipped on Low Detail)
local function light(pos, color, range, bright, t)
	if not pos or lowDetail() or not room(1) then return end
	local p = part({ Name = "Light", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, t + 0.1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = bright or 3
	l.Shadows = false
	l.Parent = p
	tw(l, t, { Brightness = 0 })
end
local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}
-- one-shot particle burst (Emit, no running emitter); opt = { tex, speed, size, life, up, drag, spread, colors }
local function burst(pos, color, n, opt)
	opt = opt or {}
	n = math.floor((n or 10) * pMul() + 0.5)
	if not pos or n <= 0 or not room(1) then return end
	local life = opt.life or 0.6
	local p = part({ Name = "Burst", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, life + 0.4)
	local a = Instance.new("Attachment")
	a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[opt.tex or "spark"]
	e.Color = opt.colors or ColorSequence.new(color)
	e.LightEmission = opt.emission or 0.7
	e.LightInfluence = 0
	local sz = opt.size or 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, sz), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	local sp = opt.speed or 12
	e.Speed = NumberRange.new(sp * 0.5, sp)
	e.SpreadAngle = opt.spread or Vector2.new(180, 180)
	e.Acceleration = opt.accel or Vector3.new(0, -(opt.gravity or 6), 0)
	e.Drag = opt.drag or 3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	if opt.up then e.EmissionDirection = Enum.NormalId.Top e.SpreadAngle = Vector2.new(35, 35) end
	e.Rate = 0
	e.Enabled = false
	e.Parent = a
	e:Emit(n)
end
-- small solid pieces that fly out and drop (key-cap shards, bone bits); skipped on Low Detail
local function shards(pos, colors, n, out, t)
	if not pos or lowDetail() then return end
	n = math.floor(n * math.clamp(devMul() + 0.2, 0.5, 1) + 0.5)
	for i = 1, n do
		if not room(1) then return end
		local s = 0.35 + math.random() * 0.35
		local ang = (i / n) * math.pi * 2 + math.random() * 0.5
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local p = part({ Name = "Shard", Size = Vector3.new(s, s * 0.55, s), Color = colors[(i - 1) % #colors + 1], Material = Enum.Material.SmoothPlastic,
			Transparency = 0, CFrame = CFrame.new(pos + dir * 0.8) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, t + 0.1)
		local to = pos + dir * (out * (0.6 + math.random() * 0.4)) + Vector3.new(0, -2 - math.random() * 3, 0)
		tw(p, t, { CFrame = CFrame.new(to) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end

-- ===== sound (SOPAudio = the game's mix: Settings Effects volume applies) =====
local sndAt = {}
local sndN, sndT = 0, 0
local function sfx(key, pos, vol, speed, cut)
	if not A or not A.play then return end
	local now = os.clock()
	if sndAt[key] and now - sndAt[key] < 0.06 then return end -- the same sound twice in one frame = one sound
	if now - sndT > 0.5 then sndN, sndT = 0, now end
	if sndN >= 8 then return end -- never more than 8 of these sounds in half a second
	sndN += 1
	sndAt[key] = now
	local o = { kind = "SFX", vol = vol or 0.4, speed = speed or 1, at = pos, var = 0.04 }
	if cut then o.fade = { cut, 0.25 } end
	pcall(A.play, key, o)
end
local function id(n) return "rbxassetid://" .. tostring(n) end
local SND = {
	BubblePop = id(9113263647), Bubbles = id(9112872239), Warp = id(9125648137), Fire = id(9114446852), Boom = id(9117982785),
	Flap = id(9120776015), Punch = id(9117969687), Thunder = id(9126082854),
}

-- ===== caster camera (small; SOPFeelAbility already punches the FOV the moment a blessing fires) =====
local function mine(char) return char ~= nil and char == lp.Character end
local function camPull(char, d) if F and mine(char) and not motionOff() then pcall(F.fov, -(d or 2), 0.08, 0.35) end end
local function camPunch(char, d) if F and mine(char) and not motionOff() then pcall(F.fov, d or 2.5, 0.05, 0.3) end end
local function camShake(char, m, t) if F and mine(char) and not motionOff() then pcall(F.shake, m or 0.3, t or 0.25) end end

-- ===== characters =====
local function rootOf(char) return char and char.Parent and char:FindFirstChild("HumanoidRootPart") end
local function hidden(char) return char ~= nil and char:GetAttribute("PhantomInvisible") == true end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = false
local function ground(char, from, depth)
	local root = rootOf(char)
	from = from or (root and root.Position)
	if not from then return nil end
	rp.FilterDescendantsInstances = { folder, char }
	local ok, hit = pcall(function() return Workspace:Raycast(from, Vector3.new(0, -(depth or 14), 0), rp) end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.12, 0) end
	return nil
end
local function feet(char)
	local root = rootOf(char)
	if not root then return nil end
	return ground(char, root.Position, 6) or (root.Position - Vector3.new(0, 2.9, 0))
end
local function airborne(char)
	local root = rootOf(char)
	return root ~= nil and ground(char, root.Position, 6) == nil
end
-- poll (10 Hz, bounded) until the character is on the ground again after having left it; then fn(feetPos)
local function onLanding(char, maxT, fn, needAir)
	task.spawn(function()
		local t0 = os.clock()
		local wasAir = not needAir
		while os.clock() - t0 < maxT do
			task.wait(0.1)
			if not rootOf(char) then return end
			if airborne(char) then wasAir = true
			elseif wasAir and os.clock() - t0 > 0.25 then
				local g = feet(char)
				if g then pcall(fn, g) end
				return
			end
		end
	end)
end
local function othersHidden(char) return st("HideOthersFX") == true and not mine(char) end
local function asChar(who)
	if typeof(who) ~= "Instance" then return nil end
	if who:IsA("Player") then return who.Character end
	if who:IsA("Model") then return who end
	return nil
end
local function v3(x, fallback)
	if typeof(x) == "Vector3" then return x end
	if typeof(x) == "CFrame" then return x.Position end
	return fallback
end
local gap = {}
local function throttle(key, s)
	local now = os.clock()
	if gap[key] and now - gap[key] < s then return false end
	gap[key] = now
	return true
end

local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local COL = {
	Kangaroo = C(255, 236, 200), Flash = C(255, 225, 60), Tank = C(200, 150, 90), Swimmer = C(70, 180, 255),
	HotPotato = C(255, 130, 40), Sloth = C(130, 200, 255), Phantom = C(168, 110, 255), Web = C(240, 242, 250),
	Builder = C(80, 170, 255), Keys = C(235, 240, 255), Phoenix = C(255, 140, 40), Judas = C(255, 205, 80),
	Berserker = C(235, 45, 45), Infinity = C(160, 80, 255), Necro = C(90, 255, 140), Seraph = C(255, 230, 150),
	Dust = C(205, 190, 165), DarkDust = C(120, 95, 70), White = C(255, 255, 255),
}
local KEYCAPS = { C(245, 246, 250), C(210, 214, 225), C(120, 220, 255), C(255, 140, 220), C(255, 225, 90) }

-- =====================================================================================================================
-- KEYBOARD WARRIOR: the key caps arriving under her (player attribute AirWalking) and DROP KEYS / caps running out mid-air
-- =====================================================================================================================
local function keysOn(char)
	if hidden(char) or not throttle("kw_on" .. tostring(char), 1.2) then return end
	local f = feet(char)
	if not f then return end
	ring(f, COL.Keys, 1, 5, 0.35, 0.1)
	burst(f, C(150, 225, 255), 5, { size = 0.5, speed = 6, life = 0.45, gravity = -2 })
	sfx("MetalClick", f, 0.22, 1.35)
end
local function keysDrop(char)
	if hidden(char) or not throttle("kw_drop" .. tostring(char), 0.6) then return end
	local f = feet(char) or (rootOf(char) and rootOf(char).Position)
	if not f then return end
	-- cast: the caps burst apart under her
	disc(f, C(200, 235, 255), 0.5, 4.5, 0.25, 0.3)
	ring(f, COL.Keys, 1, 8, 0.4, 0)
	shards(f, KEYCAPS, 10, 7, 0.6)
	burst(f, C(160, 230, 255), 12, { size = 0.6, speed = 14, life = 0.5 })
	sfx("MetalClick", f, 0.4, 0.95)
	task.delay(0.05, function() sfx("MetalClick", f, 0.32, 1.3) end)
	sfx("ClothWhoosh", f, 0.3, 1.1)
	camPunch(char, 2)
	-- impact: when she lands
	onLanding(char, 4, function(g)
		ring(g, COL.Dust, 1, 7, 0.4, 0.2)
		burst(g, COL.Dust, 8, { tex = "smoke", size = 1.6, speed = 6, life = 0.6, gravity = 1, emission = 0 })
		sfx("FallThud1", g, 0.35, 1.05)
	end, false)
end

-- =====================================================================================================================
-- SERAPH: Glide (relay kind "glide"): halo + light from above at take-off, drifting gold sparkles while she glides, soft landing
-- =====================================================================================================================
local seraphTrail = {}
local function seraphGlide(char, dur)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	dur = math.clamp(tonumber(dur) or (KA.Seraph and KA.Seraph.duration) or 5, 1, 8)
	local p = root.Position
	-- wind-up / cast
	ball(p, COL.Seraph, 7, 1.2, 0.18, 0.75, 0.2, Enum.Material.ForceField, Enum.EasingStyle.Quad)
	camPull(char, 1.5)
	task.delay(0.16, function()
		if not rootOf(char) then return end
		local q = rootOf(char).Position
		column(q - Vector3.new(0, 3, 0), C(255, 245, 210), 3, 18, 0.4, true)
		ring(q + Vector3.new(0, 2.6, 0), COL.Seraph, 1, 7, 0.45, 0)
		ring(q - Vector3.new(0, 2.8, 0), C(255, 250, 230), 1.5, 9, 0.5, 0.2)
		burst(q, C(255, 240, 190), 16, { size = 0.7, speed = 10, life = 0.8, gravity = -1 })
		light(q, COL.Seraph, 16, 3, 0.4)
		sfx("Chime", q, 0.35, 1.1, 1.0)
		sfx("MagicSwoosh", q, 0.35, 1.15)
	end)
	-- main: gold sparkles drifting off her while she glides (a local emitter on HER root; gone when the glide ends)
	if pMul() > 0 and not othersHidden(char) then
		if seraphTrail[char] then pcall(function() seraphTrail[char]:Destroy() end) end
		local a = Instance.new("Attachment")
		a.Name = "SOPBlessingFXPlus_Glide"
		a.Position = Vector3.new(0, 0.5, 0.6)
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX.spark
		e.Color = ColorSequence.new(C(255, 245, 205), COL.Seraph)
		e.LightEmission = 0.8
		e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.6, 1.0)
		e.Speed = NumberRange.new(0.5, 2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, -2, 0)
		e.Rate = math.max(3, math.floor(10 * pMul()))
		e.Parent = a
		a.Parent = root
		seraphTrail[char] = a
		Debris:AddItem(a, dur + 1.2)
		task.delay(dur, function() if e.Parent then e.Enabled = false end end)
		a.Destroying:Connect(function() if seraphTrail[char] == a then seraphTrail[char] = nil end end)
	end
	-- impact: the landing
	onLanding(char, dur + 2.5, function(g)
		ring(g, COL.Seraph, 1, 6, 0.4, 0.1)
		disc(g, C(255, 250, 235), 0.5, 3.5, 0.3, 0.5)
		burst(g, C(255, 240, 190), 8, { size = 0.5, speed = 6, life = 0.6, gravity = -1 })
		sfx("BellDing", g, 0.22, 1.2, 0.8)
	end, true)
end

-- =====================================================================================================================
-- SLOTH: Hibernate (player attribute SlothImmune): a soft blue bubble shell while he sleeps untouchable; it POPS when he wakes
-- =====================================================================================================================
local slothShell = {}
local function slothSleep(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local p = root.Position
	local f = feet(char)
	gather(f, COL.Sloth, 6, 1.2, 0.25)
	disc(f, C(190, 225, 255), 0.5, 5, 0.4, 0.4)
	sfx("Chime", p, 0.28, 0.7, 0.9)
	camPull(char, 1.5)
	if othersHidden(char) or not room(1) then return end
	if slothShell[char] then pcall(function() slothShell[char]:Destroy() end) end
	local max = ((KA.Sloth and KA.Sloth.duration) or 5) + 2
	local b = part({ Name = "SlothShell", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = COL.Sloth,
		Transparency = 0.15, Material = Enum.Material.ForceField, CFrame = CFrame.new(p) }, max)
	slothShell[char] = b
	tw(b, 0.35, { Size = Vector3.new(8.5, 8.5, 8.5) }, Enum.EasingStyle.Back)
	task.delay(0.36, function()
		if b.Parent and slothShell[char] == b and not (F and F.reduced and F.reduced()) then
			tw(b, 1.1, { Size = Vector3.new(9.3, 9.3, 9.3) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		end
	end)
	-- follow him (he is held still while asleep; this only matters if something moves him)
	-- Nov 10 (task 97204762): + a slow "breathing" pulse while he sleeps: a soft ring at his feet and two drifting sparkles about
	-- once a second (at most 6 a nap), so the nap reads as a nap now that there is no yawn after it
	task.spawn(function()
		local nextPulse, pulses = os.clock() + 0.7, 0
		while b.Parent and slothShell[char] == b do
			local r = rootOf(char)
			if not r then break end
			if (r.Position - b.Position).Magnitude > 0.4 then b.CFrame = CFrame.new(r.Position) end
			if os.clock() >= nextPulse and pulses < 6 then
				nextPulse, pulses = os.clock() + 1.05, pulses + 1
				local f2 = feet(char)
				ring(f2, C(190, 225, 255), 2, 6.5, 0.9, 0.35)
				burst(r.Position + Vector3.new(0, 3.2, 0), C(200, 230, 255), 2, { size = 0.5, speed = 2, life = 1.1, gravity = -2.5, up = true })
			end
			task.wait(0.1)
		end
	end)
end
local function slothWake(char)
	local b = slothShell[char]
	slothShell[char] = nil
	local root = rootOf(char)
	local p = (b and b.Parent and b.Position) or (root and root.Position)
	if b and b.Parent then
		TweenService:Create(b, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(13, 13, 13), Transparency = 1 }):Play()
		Debris:AddItem(b, 0.3)
	end
	if not p or hidden(char) then return end
	local f = feet(char) or (p - Vector3.new(0, 2.9, 0))
	ring(f, COL.Sloth, 2, 14, 0.45, 0)
	ball(p, C(210, 235, 255), 6, 12, 0.25, 0.55, 1)
	burst(p, C(170, 220, 255), 14, { size = 0.8, speed = 16, life = 0.5 })
	light(p, COL.Sloth, 16, 2.5, 0.35)
	sfx(SND.BubblePop, p, 0.5, 0.9)
	-- Nov 10: he just wakes up now (no yawn): a soft upward sparkle stretch and a bright chime
	task.delay(0.12, function() burst(p + Vector3.new(0, 1, 0), C(225, 240, 255), 8, { size = 0.6, speed = 7, life = 0.7, gravity = -3, up = true }) end)
	sfx("Chime", p, 0.2, 1.25, 0.6)
	camShake(char, 0.2, 0.2)
end

-- =====================================================================================================================
-- PHANTOM: Vanish (character attribute PhantomInvisible; Nov 10: 1.5x speed/jump/push while hidden). Invisible must stay invisible: OTHER players get nothing new
-- while he is hidden. His own screen gets a violet edge for the whole 6 s; everyone sees a small "materialise" when he is back.
-- =====================================================================================================================
-- Nov 10 (task 97204762): while hidden she is 1.5x fast / high / strong; HER screen only (this LocalScript's parts never replicate)
-- gets a faint violet trail and drifting wisps on her body so she can feel the boost. Other players still get nothing.
local phantomLocal = {}
local function phantomLocalOff(char)
	local t = phantomLocal[char]
	phantomLocal[char] = nil
	if t then for _, x in ipairs(t) do pcall(function() x:Destroy() end) end end
end
local function phantomOn(char)
	if not mine(char) then return end
	local dur = (KA.Phantom and KA.Phantom.duration) or 6
	if F then pcall(F.edge, COL.Phantom, 0.32, 0.5, math.max(0.5, dur - 0.5)) end
	camPull(char, 3)
	sfx("MagicSwoosh", nil, 0.3, 0.8)
	if char:GetAttribute("PhantomBoost") ~= nil then sfx(SND.Warp, nil, 0.22, 1.35) end
	local root = rootOf(char)
	if not root or visOff() then return end
	phantomLocalOff(char)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "SOPPhantomLocalA" a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "SOPPhantomLocalB" a1.Position = Vector3.new(0, -1.8, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "SOPPhantomLocalTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.35
	tr.LightEmission = 0.6 tr.LightInfluence = 0 tr.Color = ColorSequence.new(COL.Phantom, C(220, 200, 255))
	tr.Transparency = NumberSequence.new(0.55, 1) tr.WidthScale = NumberSequence.new(1, 0.1) tr.Parent = root
	table.insert(made, a0) table.insert(made, a1) table.insert(made, tr)
	local n = pMul()
	if n > 0 then
		local e = Instance.new("ParticleEmitter") e.Name = "SOPPhantomLocalWisps" e.Texture = TEX.spark
		e.Color = ColorSequence.new(C(205, 175, 255)) e.LightEmission = 0.8 e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0.3, 1) e.Lifetime = NumberRange.new(0.35, 0.6) e.Rate = math.floor(10 * n + 0.5)
		e.Speed = NumberRange.new(1, 3) e.SpreadAngle = Vector2.new(180, 180) e.Parent = a1
		table.insert(made, e)
	end
	phantomLocal[char] = made
	for _, x in ipairs(made) do Debris:AddItem(x, dur + 1.5) end
end
local function phantomOff(char)
	phantomLocalOff(char)
	local root = rootOf(char)
	if not root then return end
	local p = root.Position
	ball(p, COL.Phantom, 7, 1.5, 0.25, 0.7, 0.3, Enum.Material.ForceField, Enum.EasingStyle.Quad)
	task.delay(0.24, function()
		local f = feet(char) or (p - Vector3.new(0, 2.9, 0))
		ring(f, COL.Phantom, 1, 6, 0.35, 0.1)
		ring(f, C(220, 200, 255), 1, 10, 0.5, 0.4) -- Nov 10: a second, wider soft ring
		burst(p, C(205, 175, 255), 10, { size = 0.6, speed = 8, life = 0.5 })
		light(p, COL.Phantom, 14, 2, 0.35)
	end)
	sfx("Chime", p, 0.22, 1.35, 0.6)
	sfx(SND.Warp, p, 0.18, 1.5, 0.5)
	if mine(char) and F then pcall(F.edge, COL.Phantom, 0.25, 0.3) end
end

-- =====================================================================================================================
-- TANK: Belly Flop (character attributes BellyFlop / BellyFlopAir, remote BellyFlopImpact)
-- =====================================================================================================================
local function tankWindup(char)
	if hidden(char) then return end
	local f = feet(char)
	gather(f, COL.Tank, 7, 1.5, 0.32)
	burst(f, COL.Dust, 6, { tex = "smoke", size = 1.4, speed = 4, life = 0.5, gravity = 1, emission = 0 })
	sfx("ClothWhoosh", f, 0.35, 0.8)
	camPull(char, 2.5)
end
local function tankTakeoff(char)
	if hidden(char) then return end
	local f = feet(char)
	ring(f, COL.Tank, 1, 8, 0.4, 0.1)
	burst(f, COL.Dust, 10, { tex = "smoke", size = 2, speed = 8, life = 0.6, gravity = 1, emission = 0 })
	sfx("Whoosh", f, 0.3, 0.8)
end
local function tankImpact(pos, radius, who)
	pos = v3(pos)
	if not pos then return end
	local r = math.clamp(tonumber(radius) or 10, 4, 20)
	local g = ground(nil, pos + Vector3.new(0, 3, 0), 10) or pos
	disc(g, COL.DarkDust, 1.5, r * 1.1, 0.5, 0.25)
	ring(g, C(255, 190, 120), 2, r * 2.2, 0.5, 0)
	light(g + Vector3.new(0, 2, 0), C(255, 170, 90), 24, 3, 0.4)
	burst(g, COL.Dust, 14, { tex = "smoke", size = 2.4, speed = 14, life = 0.7, gravity = 2, emission = 0 })
	sfx("BodyImpact2", g, 0.45, 0.75)
	local char = asChar(who)
	camShake(char, 0.45, 0.35)
end

-- =====================================================================================================================
-- NECROMANCER: Raise Dead (player attribute SkeletonCharges going down) + every skeleton CLIMBING out of the ground
-- =====================================================================================================================
local function necroCast(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local f = feet(char)
	local front = f and (f + root.CFrame.LookVector * 4)
	gather(f, COL.Necro, 7, 1.5, 0.25)
	camPull(char, 1.5)
	task.delay(0.22, function()
		disc(front, COL.Necro, 1, 7, 0.45, 0.3)
		column(front, COL.Necro, 2.2, 14, 0.5, false)
		light(front and (front + Vector3.new(0, 2, 0)), COL.Necro, 18, 3, 0.45)
		burst(front, C(140, 255, 170), 12, { tex = "smoke", size = 1.6, speed = 7, life = 0.8, gravity = -3, emission = 0.6, up = true })
		sfx("MagicStinger", front, 0.32, 0.8, 1.1)
	end)
end
local function skeletonRise(sk)
	if sk:GetAttribute("NecroV2") then return end -- Nov 10: NecroV2 skeletons are drawn by SOPNecroV2FX
	task.spawn(function()
		local hrp = sk:WaitForChild("HumanoidRootPart", 2)
		if not hrp or not sk.Parent then return end
		if not throttle("skel", 0.25) then return end
		local g = ground(sk, hrp.Position + Vector3.new(0, 2, 0), 12) or (hrp.Position - Vector3.new(0, 2.9, 0))
		disc(g, C(40, 30, 25), 1, 4.5, 0.6, 0.2)
		ring(g, COL.Necro, 1, 6, 0.45, 0)
		shards(g, { C(235, 230, 215), C(210, 205, 190) }, 6, 4, 0.55)
		burst(g, C(140, 255, 170), 10, { tex = "smoke", size = 1.2, speed = 6, life = 0.7, gravity = -2, emission = 0.5, up = true })
		sfx("FallThud1", g, 0.35, 0.7)
	end)
end

-- =====================================================================================================================
-- KANGAROO: Super Jump (Nov 10; KangarooEvent crouch = launch / zip / land)
-- =====================================================================================================================
-- Nov 10 (task 97204762): "crouch" = the Super Jump launch. A spring flash under his feet, a short upward light streak that
-- shoots up with him, dust and a whoosh; on landing ("land") the stomp below plus a few dust chunks and a thud.
local function rooCrouch(char, at)
	if hidden(char) then return end
	local f = feet(char) or v3(at)
	gather(f, COL.Kangaroo, 6, 1.2, 0.25)
	burst(f, COL.Dust, 5, { tex = "smoke", size = 1.2, speed = 4, life = 0.45, gravity = 1, emission = 0 })
	if f and not airborne(char) then
		disc(f, C(255, 245, 225), 0.6, 5, 0.25, 0.25)
		column(f, COL.Kangaroo, 2.4, 20, 0.4, false)
		burst(f + Vector3.new(0, 0.6, 0), C(255, 240, 200), 8, { size = 0.6, speed = 14, life = 0.45, up = true, gravity = 4 })
	else
		ring(rootOf(char) and (rootOf(char).Position - Vector3.new(0, 2.6, 0)) or f, COL.Kangaroo, 1, 8, 0.3, 0.15) -- mid-air: a kick-off ring under him
	end
	sfx("Whoosh", f, 0.4, 1.15)
	camPull(char, 2)
end
local function rooZip(char, at)
	if hidden(char) then return end
	local f = v3(at) and (ground(char, v3(at) + Vector3.new(0, 1, 0), 8) or v3(at)) or feet(char)
	ring(f, COL.Kangaroo, 1, 7, 0.35, 0.1)
	burst(f, COL.Dust, 8, { tex = "smoke", size = 1.6, speed = 8, life = 0.5, gravity = 1, emission = 0 })
end
local function rooLand(char, at)
	local p = v3(at) or (rootOf(char) and rootOf(char).Position)
	if not p or hidden(char) then return end
	local g = ground(char, p + Vector3.new(0, 3, 0), 10) or p
	disc(g, COL.Kangaroo, 1, 6, 0.3, 0.3)
	ring(g, COL.Kangaroo, 2, 20, 0.45, 0)
	task.delay(0.08, function() ring(g, COL.Dust, 2, 13, 0.45, 0.1) end)
	light(g + Vector3.new(0, 2, 0), C(255, 240, 210), 18, 2.5, 0.35)
	burst(g, COL.Dust, 14, { tex = "smoke", size = 2, speed = 12, life = 0.6, gravity = 2, emission = 0 })
	shards(g + Vector3.new(0, 0.4, 0), { COL.Dust, COL.DarkDust }, 5, 6, 0.5) -- Nov 10: a few dust chunks
	sfx("BodyImpact2", g, 0.35, 0.9)
	sfx("FallThud1", g, 0.3, 0.8)
end

-- =====================================================================================================================
-- BUILDERMAN: Bridge Builder (BuildermanEvent "build", from s to f): blue cast ring, then a blueprint light sweeps the bridge
-- =====================================================================================================================
local function buildCast(char, s, f)
	if hidden(char) then return end
	local ft = feet(char)
	ring(ft, COL.Builder, 1, 7, 0.4, 0.1)
	burst(ft and ft + Vector3.new(0, 2, 0), C(150, 210, 255), 8, { size = 0.6, speed = 9, life = 0.45 })
	sfx("MetalClick", ft, 0.35, 0.9)
	camPunch(char, 1.5)
	s, f = v3(s), v3(f)
	if not (s and f) or (f - s).Magnitude < 2 then return end
	task.delay(1.25, function()
		if not room(1) then return end
		local len = (f - s).Magnitude
		local bar = part({ Name = "Sweep", Size = Vector3.new(5, 0.3, 0.6), Color = C(140, 210, 255), Transparency = 0.2,
			CFrame = CFrame.lookAt(s + Vector3.new(0, 0.6, 0), f + Vector3.new(0, 0.6, 0)) }, 0.75)
		tw(bar, math.clamp(len / 160, 0.25, 0.6), { CFrame = CFrame.lookAt(f + Vector3.new(0, 0.6, 0), f + (f - s).Unit + Vector3.new(0, 0.6, 0)) }, Enum.EasingStyle.Sine)
		task.delay(0.6, function() if bar.Parent then tw(bar, 0.12, { Transparency = 1 }) end end)
		task.delay(math.clamp(len / 160, 0.25, 0.6), function()
			ring(f, COL.Builder, 1, 6, 0.35, 0.1)
			sfx("BellDing", f, 0.2, 1.3, 0.7)
		end)
	end)
end

-- =====================================================================================================================
-- WEB SHOOTER: Web Swing (character attribute WebSwing): a white thwip flash on the cast, a ring + dust when he lands
-- =====================================================================================================================
local function webStart(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local hand = char:FindFirstChild("Right Arm")
	local hp = hand and (hand.CFrame * CFrame.new(0, -1.1, 0)).Position or root.Position
	ball(hp, COL.Web, 0.6, 3, 0.18, 0.2, 1)
	burst(hp, COL.Web, 6, { size = 0.45, speed = 10, life = 0.35 })
end
local function webEnd(char)
	onLanding(char, 3, function(g)
		if hidden(char) then return end
		ring(g, COL.Web, 1, 7, 0.35, 0.1)
		burst(g, COL.Dust, 6, { tex = "smoke", size = 1.2, speed = 5, life = 0.5, gravity = 1, emission = 0 })
		sfx("FallThud1", g, 0.25, 1.1)
	end, false)
end

-- =====================================================================================================================
-- SWIMMER: Water Dash (character attribute SwimmerDash): a blue breach ring on the launch, a splash ring on the landing
-- =====================================================================================================================
local function swimLaunch(char)
	local root = rootOf(char)
	if not root or hidden(char) or not throttle("sw_l" .. tostring(char), 0.8) then return end
	local p = root.Position
	ring(p - Vector3.new(0, 1.5, 0), COL.Swimmer, 2, 12, 0.45, 0)
	burst(p, C(160, 220, 255), 14, { size = 0.7, speed = 16, life = 0.6, gravity = 18, up = true })
	light(p, COL.Swimmer, 16, 2, 0.35)
	sfx("SplashOut", p, 0.3, 1.1)
	camPunch(char, 2)
end
local function swimLand(char)
	onLanding(char, 3, function(g)
		if hidden(char) then return end
		ring(g, COL.Swimmer, 1, 8, 0.4, 0.1)
		burst(g, C(160, 220, 255), 8, { size = 0.6, speed = 9, life = 0.5, gravity = 14 })
		sfx(SND.Bubbles, g, 0.22, 1.2, 0.6)
	end, false)
end

-- =====================================================================================================================
-- BERSERKER: Rage (character attribute BerserkerRage set): a red light flash + crack disc + rage ring at the roar
-- =====================================================================================================================
local function rageStart(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local f = feet(char)
	gather(f, COL.Berserker, 6, 1.4, 0.2)
	task.delay(0.2, function()
		disc(f, C(90, 10, 10), 1, 9, 0.6, 0.25)
		ring(f, COL.Berserker, 2, 18, 0.45, 0)
		light(f and f + Vector3.new(0, 3, 0), COL.Berserker, 20, 3, 0.45)
		burst(f, C(255, 90, 60), 12, { tex = "fire", size = 1.4, speed = 10, life = 0.5, gravity = -4, up = true })
		camShake(char, 0.3, 0.3)
	end)
end

-- =====================================================================================================================
-- SMALL FINISHING TOUCHES on the blessings that already have a full show (Hot Potato, Infinity, Judas, Phoenix, Flash)
-- =====================================================================================================================
local function boomRing(pos, color, r, lightRange)
	pos = v3(pos)
	if not pos then return end
	local g = ground(nil, pos + Vector3.new(0, 3, 0), 10) or pos
	ring(g, color, 2, r, 0.45, 0)
	light(pos + Vector3.new(0, 2, 0), color, lightRange or 20, 3, 0.4)
end


-- v963 (batch B): Hot Potato - the bomb landing on someone (HPBombUntil appears on the new holder): an orange flash + sparks + fuse hiss
local function bombCaught(char)
	local root = rootOf(char)
	if not root or hidden(char) or not throttle("hp" .. tostring(char), 0.5) then return end
	local p = root.Position + Vector3.new(0, 1.5, 0)
	ball(p, COL.HotPotato, 1, 5, 0.22, 0.3, 1)
	ring(feet(char), COL.HotPotato, 1, 6, 0.35, 0.1)
	burst(p, C(255, 190, 90), 10, { tex = "fire", size = 0.9, speed = 10, life = 0.45, gravity = -2 })
	sfx(SND.Fire, p, 0.3, 1.3, 0.6)
	-- Nov 10 (task 97204762): the last 2.5 s of the fuse, a red warning pulse at the holder's feet every half second
	task.spawn(function()
		local pulses = 0
		while pulses < 6 do
			task.wait(0.25)
			local untilT = char.Parent and char:GetAttribute("HPBombUntil")
			if type(untilT) ~= "number" or not rootOf(char) then return end
			if char:GetAttribute("HPBombLeft") == nil then
				local left = untilT - Workspace:GetServerTimeNow()
				if left <= 2.5 and left > 0 and throttle("hpw" .. tostring(char), 0.45) then
					pulses += 1
					if not hidden(char) then
						ring(feet(char), C(255, 70, 50), 1.5, 7, 0.4, 0.05)
						light(rootOf(char).Position, C(255, 90, 40), 12, 1.6, 0.3)
					end
				end
			end
		end
	end)
end
-- Nov 10: the bomb leaving someone's hands (thrown or passed on): a small orange toss puff
local function bombTossed(char)
	local root = rootOf(char)
	if not root or hidden(char) or not throttle("hpt" .. tostring(char), 0.4) then return end
	local p = root.Position + Vector3.new(0, 1.5, 0)
	ring(p - Vector3.new(0, 1, 0), COL.HotPotato, 0.8, 4.5, 0.3, 0.2)
	burst(p, C(255, 170, 80), 6, { tex = "fire", size = 0.6, speed = 8, life = 0.35, gravity = -1 })
end
-- =====================================================================================================================
-- wiring: character attributes (players + bots), player attributes, the blessing servers' FX remotes
-- =====================================================================================================================
local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then warn("[SOPBlessingFXPlus] " .. tostring(err)) end
end

local CHAR_ATTRS = {
	BellyFlop = function(char, v, old) if v == true and old ~= true then tankWindup(char) end end,
	BellyFlopAir = function(char, v, old) if v == true and old ~= true then tankTakeoff(char) end end,
	PhantomInvisible = function(char, v, old)
		if v == true and old ~= true then phantomOn(char)
		elseif v ~= true and old == true then phantomOff(char) end
	end,
	WebSwing = function(char, v, old)
		if v ~= nil and old == nil then webStart(char)
		elseif v == nil and old ~= nil then webEnd(char) end
	end,
	SwimmerDash = function(char, v, old)
		if v == "launch" and old ~= "launch" then swimLaunch(char)
		elseif v == nil and old == "launch" then swimLand(char) end
	end,
	BerserkerRage = function(char, v, old) if type(v) == "number" and type(old) ~= "number" then rageStart(char) end end,
	HPBombUntil = function(char, v, old)
		if type(v) == "number" and type(old) ~= "number" then bombCaught(char)
		elseif v == nil and type(old) == "number" then bombTossed(char) end
	end,
}

local watched = setmetatable({}, { __mode = "k" })
local function watchChar(char)
	if not char or watched[char] then return end
	watched[char] = true
	local conns = {}
	local last = {}
	for name, fn in pairs(CHAR_ATTRS) do
		last[name] = char:GetAttribute(name)
		table.insert(conns, char:GetAttributeChangedSignal(name):Connect(function()
			local v = char:GetAttribute(name)
			local old = last[name]
			last[name] = v
			safe(fn, char, v, old)
		end))
	end
	local function drop()
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)
		watched[char] = nil
		phantomLocalOff(char)
		if slothShell[char] then pcall(function() slothShell[char]:Destroy() end) slothShell[char] = nil end
		seraphTrail[char] = nil
	end
	table.insert(conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then drop() end end))
end

local function watchPlayer(plr)
	if plr.Character then watchChar(plr.Character) end
	plr.CharacterAdded:Connect(watchChar)
	local lastAir = plr:GetAttribute("AirWalking")
	plr:GetAttributeChangedSignal("AirWalking"):Connect(function()
		local v = plr:GetAttribute("AirWalking")
		local old = lastAir
		lastAir = v
		local char = plr.Character
		if not char then return end
		if v == true and old ~= true then safe(keysOn, char)
		elseif v ~= true and old == true and airborne(char) then safe(keysDrop, char) end
	end)
	local lastSloth = plr:GetAttribute("SlothImmune")
	plr:GetAttributeChangedSignal("SlothImmune"):Connect(function()
		local v = plr:GetAttribute("SlothImmune")
		local old = lastSloth
		lastSloth = v
		local char = plr.Character
		if not char then return end
		if v == true and old ~= true then safe(slothSleep, char)
		elseif v ~= true and old == true then safe(slothWake, char) end
	end)
	local lastCh = plr:GetAttribute("SkeletonCharges")
	plr:GetAttributeChangedSignal("SkeletonCharges"):Connect(function()
		local v = plr:GetAttribute("SkeletonCharges")
		local old = lastCh
		lastCh = v
		if type(v) == "number" and type(old) == "number" and v == old - 1 and plr.Character then safe(necroCast, plr.Character) end
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do safe(watchPlayer, plr) end
Players.PlayerAdded:Connect(function(plr) safe(watchPlayer, plr) end)

-- bots wear blessings too (their models live in Workspace.Bots)
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 60)
	if not bots then return end
	for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") then watchChar(m) end end
	bots.ChildAdded:Connect(function(m) if m:IsA("Model") then watchChar(m) end end)
end)

-- skeletons (Necromancer) are parented straight to Workspace with the name "Skeleton"
Workspace.ChildAdded:Connect(function(c)
	if c.Name == "Skeleton" and c:IsA("Model") then skeletonRise(c) end
end)

local function listen(name, fn)
	task.spawn(function()
		local r = RS:WaitForChild(name, 60)
		if not (r and r:IsA("RemoteEvent")) then return end
		r.OnClientEvent:Connect(function(...) safe(fn, ...) end)
	end)
end

listen("SOPBlessingFXCast", function(who, kitName, kind, pos, dur)
	local char = asChar(who)
	if kind == "glide" and char then seraphGlide(char, dur) end
end)
listen("BellyFlopImpact", function(pos, radius, who) tankImpact(pos, radius, who) end)
listen("KangarooEvent", function(what, who, a)
	local char = asChar(who)
	if not char then return end
	if what == "crouch" then rooCrouch(char, a)
	elseif what == "zip" then rooZip(char, a)
	elseif what == "land" then rooLand(char, a) end
end)
listen("BuildermanEvent", function(what, who, s, f)
	local char = asChar(who)
	if what == "build" and char then buildCast(char, s, f) end
end)
listen("HotPotatoFX", function(what, pos)
	if what == "boom" then boomRing(pos, COL.HotPotato, 22, 26) end
end)
listen("InfinitySingularityFX", function(what, who, a, b, c2)
	if what == "fire" then
		-- (what, player, id, origin, dir, ...): a purple muzzle flash where the orb leaves his hands
		local o = v3(b)
		if o then ball(o, COL.Infinity, 1.5, 6, 0.2, 0.25, 1) light(o, COL.Infinity, 14, 2.5, 0.25) end
		return
	end
	if what ~= "impact" then return end
	local pos, charge = a, c2
	local c = math.clamp(tonumber(charge) or 0.5, 0, 1)
	boomRing(pos, COL.Infinity, 10 + 10 * c, 22)
end)
listen("JudasEvent", function(what, who, pos)
	local char = asChar(who)
	if what == "arrive" then
		local p = v3(pos)
		if not p or (char and hidden(char)) then return end
		local g = ground(char, p + Vector3.new(0, 2, 0), 10) or p
		ring(g, COL.Judas, 1, 9, 0.35, 0)
		burst(p, C(255, 220, 120), 10, { size = 0.6, speed = 10, life = 0.45 })
		light(p, COL.Judas, 14, 2.5, 0.3)
	elseif what == "stab" then
		local p = v3(pos)
		if not p then return end
		ball(p, C(255, 225, 140), 1, 4.5, 0.18, 0.3, 1)
		burst(p, COL.Judas, 8, { size = 0.5, speed = 12, life = 0.35 })
	end
end)
listen("PhoenixEvent", function(what, a, b)
	if what == "blast" then
		boomRing(a, COL.Phoenix, math.clamp((tonumber(b) or 10) * 2, 10, 30), 26)
	elseif what == "rebirth" then
		local p = v3(b)
		if p then
			column(p, C(255, 200, 90), 3, 16, 0.5, false)
			ring(p, C(255, 210, 120), 1.5, 12, 0.45, 0)
			light(p + Vector3.new(0, 3, 0), COL.Phoenix, 22, 3, 0.5)
		end
	elseif what == "cast" then
		local char = asChar(a)
		local r = rootOf(char)
		if r and not hidden(char) then
			ball(r.Position, COL.Phoenix, 7, 1.2, 0.25, 0.75, 0.2, Enum.Material.ForceField)
			camPull(char, 2)
		end
	end
end)
listen("FlashEvent", function(what, who, from, endPos)
	if what == "stormland" then
		local p = v3(endPos)
		if p then
			local g = ground(asChar(who), p + Vector3.new(0, 2, 0), 10) or p
			ring(g, COL.Flash, 1, 10, 0.3, 0)
		end
	end
end)

print("[SOPBlessingFXPlus] ready")
````

## s0527-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlurProbe.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `538542ecad57b9b39ad8027d46be31493d5762f9283d9883fa26d755812f9c28`.

````lua
-- SOPBlurProbe (Tab, Nov 11 2026, POLISH_NOV11 blur investigation): TEST-ONLY. Runs ONLY for the game's creator and the test
-- alt, and only while ReplicatedStorage.BlurProbe is true. F8 toggles a "blur lab" screen that shows the SAME blessing rig drawn
-- four ways side by side (A = old preview settings, N = new SOPRigView settings, AP / NP = the same at the phone size and scale).
-- F9 = next rig, F10 = freeze the turn. Logs "BLURPROBE" lines to the client log.
-- Changes nothing for anyone else. ROLLBACK: BlurProbe = false, or delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local ALLOW = { SOP_Tester8 = true }
local function allowed()
	if ALLOW[player.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end)
	return ok and yes
end
if not allowed() then return end
local sw = RS:WaitForChild("BlurProbe", 20)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local NAMES = { "Berserker", "Chronos", "Kangaroo", "Phantom", "Seraph", "Necromancer", "Flash", "Tank", "Judas", "Hot Potato",
	"Infinity", "Keyboard Warrior", "Phoenix", "Sloth", "Swimmer", "Web Shooter", "Builderman" }
local req = RS:WaitForChild("BlessingPreviewRequest", 20)
local pg = player:WaitForChild("PlayerGui")
local function rigSrc(name)
	local f = pg:FindFirstChild("SOPBlessingPreview")
	local s = f and f:FindFirstChild(name)
	if s then return s end
	if req then pcall(function() req:FireServer(name) end) end
	for _ = 1, 50 do task.wait(0.1) f = pg:FindFirstChild("SOPBlessingPreview") s = f and f:FindFirstChild(name) if s then return s end end
	return nil
end
local function prep(src)
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false end
	end
	local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
	local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
	m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
	local bcf, bsize = m:GetBoundingBox()
	local base = m:GetPivot() - bcf.Position
	local hgt = math.max(bsize.Y, bsize.X * 0.85, bsize.Z * 0.85, 4)
	return m, base, hgt
end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPBlurLab" gui.ResetOnSpawn = false gui.DisplayOrder = 900 gui.Enabled = false gui.IgnoreGuiInset = false
gui.Parent = pg
local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundTransparency = 1 bg.Parent = gui
local label = Instance.new("TextLabel") label.BackgroundTransparency = 1 label.Size = UDim2.new(1, 0, 0, 24) label.Position = UDim2.fromOffset(0, 2)
label.Font = Enum.Font.FredokaOne label.TextSize = 20 label.TextColor3 = Color3.fromRGB(30, 42, 74) label.Parent = bg
local RV = require(RS:WaitForChild("SOPRigView", 20))
-- boxes: A = old settings (PC size, whole pixels), N = new settings (PC size), AP = old at the phone size/scale (UIScale 0.6426 at a
-- fractional position like the iPhone 15 emulator: 432.4,142.4 / 128.5x196.6), NP = new in the same phone container (snapped)
local frames = {}
local function box(name, x, w, h, scale, fx, fy)
	local holder = Instance.new("Frame") holder.Name = name .. "_holder" holder.BackgroundTransparency = 1 holder.Position = UDim2.fromOffset(x + (fx or 0), 40 + (fy or 0))
	holder.Size = UDim2.fromOffset(w, h) holder.Parent = bg
	if scale then local u = Instance.new("UIScale") u.Scale = scale u.Parent = holder end
	local f = Instance.new("Frame") f.Name = name f.Position = UDim2.fromOffset(0, 0) f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = Color3.new(1, 1, 1) f.BorderSizePixel = 0 f.Parent = holder
	local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Text = name t.Size = UDim2.fromOffset(40, 22) t.Position = UDim2.fromOffset(0, -24)
	t.Font = Enum.Font.FredokaOne t.TextSize = 20 t.TextColor3 = Color3.fromRGB(30, 42, 74) t.Parent = f
	frames[name] = f
	return f
end
box("A", 12, 260, 262) box("N", 286, 260, 262)
box("AP", 560, 200, 306, 0.6425532, 0.43, 0.39) box("NP", 720, 200, 306, 0.6425532, 0.43, 0.39)
local function mkVF(parent, new)
	local vf = Instance.new("ViewportFrame") vf.Size = UDim2.fromScale(1, 1) vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(200, 212, 232) vf.LightColor = Color3.new(1, 1, 1) vf.LightDirection = Vector3.new(-1, -1.2, -0.6)
	vf.Parent = parent
	local wm = Instance.new("WorldModel") wm.Parent = vf
	local cam = Instance.new("Camera") cam.FieldOfView = 30 cam.Parent = vf vf.CurrentCamera = cam
	if new then RV.light(vf) RV.snap(vf) end
	return { vf, wm, cam, new = new }
end
local VS = { mkVF(frames.A, false), mkVF(frames.N, true), mkVF(frames.AP, false), mkVF(frames.NP, true) }
local cur = { idx = 1, models = {}, ang = math.rad(-200), frozen = false }
local function clear()
	for _, m in ipairs(cur.models) do pcall(function() m:Destroy() end) end
	cur.models = {}
end
local function nearO()
	local c = workspace.CurrentCamera
	return c and CFrame.new(c.CFrame.Position + c.CFrame.LookVector * 10) or CFrame.new()
end
local function setRig(name)
	clear()
	local src = rigSrc(name)
	label.Text = "BLUR LAB  " .. name .. "  (F8 close, F9 next, F10 freeze)"
	if not src then label.Text ..= "  [no rig]" return end
	for _, V in ipairs(VS) do
		local m, base, hgt = prep(src)
		m.Parent = V[2]
		V.m, V.base = m, base
		if V.new then
			local bcf = m:GetBoundingBox()
			local ext = RV.extents(m, bcf)
			V.rel = RV.camRel(ext, RV.aspect(V[1]), 30)
		else
			local dist = (hgt / 2 * 1.16) / math.tan(math.rad(15))
			V.rel = CFrame.lookAt(Vector3.new(0, hgt * 0.02, -dist), Vector3.new(0, -hgt * 0.04, 0))
		end
		table.insert(cur.models, m)
	end
end
RunService:BindToRenderStep("SOPBlurLab", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not gui.Enabled then return end
	if not cur.frozen then cur.ang = (cur.ang + dt * math.rad(26)) % (math.pi * 2) end
	for _, V in ipairs(VS) do
		if V.m then local o = nearO() V[3].CFrame = o * V.rel V.m:PivotTo(o * CFrame.Angles(0, cur.ang, 0) * V.base) end
	end
end)
local function log()
	local c = workspace.CurrentCamera
	local q = -1 pcall(function() q = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	local ins = GuiService:GetGuiInset()
	print(string.format("BLURPROBE vp=%dx%d inset=%d,%d q=%s touch=%s rig=%s ang=%.1f", c.ViewportSize.X, c.ViewportSize.Y, ins.X, ins.Y, tostring(q), tostring(UIS.TouchEnabled), NAMES[cur.idx], math.deg(cur.ang)))
	for _, V in ipairs(VS) do local a, s = V[1].AbsolutePosition, V[1].AbsoluteSize print(string.format("BLURPROBE box %s vf at %.2f,%.2f size %.2fx%.2f", V[1].Parent.Name, a.X, a.Y, s.X, s.Y)) end
	local bv = pg:FindFirstChild("BlessingsGUI", true)
	if bv then for _, d in ipairs(bv:GetDescendants()) do if d:IsA("ViewportFrame") then
		print(string.format("BLURPROBE panelVF %s abs=%dx%d at %d,%d vis=%s amb=%s light=%s", d:GetFullName(), d.AbsoluteSize.X, d.AbsoluteSize.Y,
			d.AbsolutePosition.X, d.AbsolutePosition.Y, tostring(d.Visible), tostring(d.Ambient), tostring(d.LightColor)))
	end end end
end
local function toggle()
	gui.Enabled = not gui.Enabled
	if gui.Enabled then setRig(NAMES[cur.idx]) log() else clear() end
end
UIS.InputBegan:Connect(function(io)
	if io.KeyCode == Enum.KeyCode.F8 then toggle()
	elseif io.KeyCode == Enum.KeyCode.F9 and gui.Enabled then cur.idx = cur.idx % #NAMES + 1 setRig(NAMES[cur.idx]) log()
	elseif io.KeyCode == Enum.KeyCode.F10 then cur.frozen = not cur.frozen log()
	elseif io.KeyCode == Enum.KeyCode.F7 then log() end
end)
task.delay(8, log)
````

## s0528-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPButtonFeel.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b6ddd90e44ae6edb5b6d346a60f23c0a30777121107442a9ec8f0cdc020a895b`.

````lua
-- SOPButtonFeel (StarterPlayerScripts, LocalScript) - Tab, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- Every GuiButton in PlayerGui (now and any made later) gets a press squish (0.92, springs back to 1.0 with a little
-- overshoot) and, on a mouse, a subtle hover grow (1.04). It only ever adds ONE UIScale child named "SOPPressScale": no
-- Size / Position / AnchorPoint / layout is touched, so no layout can move.
-- Skipped: buttons that already have their own scale animation (any other UIScale on them: the HUD icon tiles' animator,
-- the ability button's AbilityFeel, SOPWhiteKit / Daily Spin presses, the HudSkin hop is Position-only and untouched),
-- screen-sized invisible backdrops, buttons inside a BillboardGui / SurfaceGui, and buttons whose owner later adds its own
-- UIScale (ours is removed again). The click SOUND is already global (SoundSystem plays one click per press, the v287
-- AudioDirector plays the hover tick), so no second click is added here.
-- Console: the gold focus ring (PlayerGui.SelectionImageObject) is untouched; a gamepad A press squishes the same way.
-- v944 NOTE: StarterGui.SOPClientScripts.UIPolishVide already springs every Text/ImageButton (was a faint 0.97 press);
-- v944 deepened THAT one to 0.92 (+ mouse-only hover, backdrop skip). It gives every button a UIScale, so this script
-- stands back on all of those (it never adds a second scale) and only acts on a button nothing else scales: it is the
-- safety net if UIPolishVide is ever disabled.
-- Reduced Motion = no squish/hover. ROLLBACK: delete this LocalScript (place v943).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")

local NAME = "SOPPressScale"
local DOWN = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local UP = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HOV = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function mouseFirst() return UIS.MouseEnabled and not UIS.TouchEnabled end

local done = setmetatable({}, { __mode = "k" })

local function otherScale(b)
	for _, c in ipairs(b:GetChildren()) do if c:IsA("UIScale") and c.Name ~= NAME then return true end end
	return false
end
local function skip(b)
	if b:FindFirstAncestorWhichIsA("BillboardGui") or b:FindFirstAncestorWhichIsA("SurfaceGui") then return true end
	if b:GetAttribute("SOPNoPress") then return true end
	if otherScale(b) then return true end
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = b.AbsoluteSize
	if s.X >= vs.X * 0.6 and s.Y >= vs.Y * 0.6 then return true end -- full-screen backdrop / click-catcher
	if s.X > vs.X * 0.5 and b.BackgroundTransparency >= 1 and #b:GetChildren() == 0 then return true end
	return false
end

local function hook(b)
	if done[b] then return end
	done[b] = true
	local sc = nil
	local pressed, hovered = false, false
	local cur = nil
	local function to(v, info)
		if not sc or not sc.Parent then return end
		if cur then cur:Cancel() end
		cur = TweenService:Create(sc, info, { Scale = v })
		cur:Play()
	end
	local function ensure()
		if sc and sc.Parent == b then return true end
		sc = nil
		if skip(b) then return false end
		sc = Instance.new("UIScale")
		sc.Name = NAME
		sc.Scale = 1
		sc.Parent = b
		return true
	end
	local function rest() return hovered and 1.04 or 1 end
	-- our UIScale only exists around a press / while hovered, then it is removed again, so another script's lazy
	-- "FindFirstChildOfClass('UIScale') or create" never adopts ours
	local gen = 0
	local function dropLater(t)
		gen += 1
		local my = gen
		task.delay(t, function()
			if my == gen and not pressed and not hovered and sc and sc.Parent then
				if cur then cur:Cancel() cur = nil end
				sc:Destroy()
				sc = nil
			end
		end)
	end
	local endConn = nil
	local function release()
		if endConn then endConn:Disconnect() endConn = nil end
		if not pressed then return end
		pressed = false
		to(rest(), UP)
		dropLater(0.34)
	end
	b.MouseButton1Down:Connect(function()
		if reduced() then return end
		if not ensure() then return end
		pressed = true
		gen += 1
		to(0.92, DOWN)
		-- v952 (phones): a finger that drags off the button (scrolling a list) never sends MouseButton1Up to it, and the button
		-- stayed squished at 92 % until the next tap. Any end of the touch / click / A press now springs it back.
		if endConn then endConn:Disconnect() end
		endConn = UIS.InputEnded:Connect(function(io)
			local t = io.UserInputType
			if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or io.KeyCode == Enum.KeyCode.ButtonA then
				task.defer(release)
			end
		end)
	end)
	b.MouseButton1Up:Connect(release)
	b.Activated:Connect(function() if pressed then release() end end)
	b.MouseEnter:Connect(function()
		if not mouseFirst() or reduced() then return end
		hovered = true
		if not pressed and ensure() then gen += 1 to(1.04, HOV) end
	end)
	b.MouseLeave:Connect(function()
		hovered = false
		if pressed then pressed = false end
		if sc and sc.Parent then to(1, HOV) dropLater(0.3) end
	end)
	-- the owner added its own UIScale after us: give the button back to it
	b.ChildAdded:Connect(function(c)
		if c:IsA("UIScale") and c.Name ~= NAME and sc then
			if cur then cur:Cancel() end
			sc:Destroy()
			sc = nil
			done[b] = "owner"
		end
	end)
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		if not b.Visible and sc and sc.Parent then if cur then cur:Cancel() end sc.Scale = 1 pressed = false hovered = false end
	end)
end

local function consider(d)
	if not d:IsA("GuiButton") or done[d] then return end
	-- wait a moment: the owner script usually adds its own UIScale right after creating the button
	task.delay(0.6, function()
		if d.Parent and not done[d] then hook(d) end
	end)
end
for _, d in ipairs(pg:GetDescendants()) do consider(d) end
pg.DescendantAdded:Connect(consider)
````

## s0529-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPConfirmBuy.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5a5784c5e4d1171be6ac2260a5d2b886478156cf0856fa2914f0394316566f16`.

````lua
-- SOPConfirmBuy (Tab, Nov 10 2026, v947): Settings "Confirm Before Buying" (ConfirmBuy, default ON, saved in SOPSettings_v1).
-- the owner asked for it Nov 9 8:39 PM. When on, a Robux buy button in the Shop first shows a small white popup in the game's style
-- (item art + name, Robux price, gold "Buy", grey "Cancel"). "Buy" then makes the SAME call the button makes now; when off,
-- nothing changes at all. Roblox's own purchase prompt still comes after "Buy" (this is only one extra step).
-- HOW (no locked script edited): ShopView buys through ReplicatedStorage.ShopService's Shop.buy(item), looked up on the shared
-- module table at click time. This script wraps that one table entry on this client: for a Robux pass / product it asks first and
-- then calls the ORIGINAL Shop.buy(item) unchanged (which runs PromptGamePassPurchase / PromptProductPurchase exactly as before).
-- Cash buys (roll packs for cash, custom rolls) and the owned / restricted / unavailable cases go straight through untouched, so
-- their toasts stay the Shop's own. Ids, prices and the purchase code are only READ here.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local CAS = game:GetService("ContextActionService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Shop = require(RS:WaitForChild("ShopService"))
local Config = Shop.Config
local okDP, DP = pcall(require, RS:WaitForChild("DeviceProfile", 10))
if not okDP then DP = nil end
local okSM, SoundManager = pcall(require, RS:WaitForChild("SoundManager", 5))
local function sfx(n, v) if okSM and SoundManager then pcall(function() if SoundManager.playUI then SoundManager:playUI(n, v) else SoundManager:playSFX(n, v) end end) end end

local origBuy = Shop.buy
if type(origBuy) ~= "function" or Shop.__SOPConfirmWrapped then return end
Shop.__SOPConfirmWrapped = true

local function wantConfirm() return player:GetAttribute("ConfirmBuy") ~= false end -- default ON
local function reduced() return player:GetAttribute("ReducedMotion") == true end

-- the same early "no" answers Shop.buyPass / buyProduct give (they never open a prompt); those go straight to the Shop
local function robuxItem(item)
	if type(item) ~= "table" then return nil end
	local kind, key = item.kind, item.key
	if kind == "cashrolls" and Config.GamePasses[key] then kind = "pass" end -- buyWithCash sends a pass key to the Robux prompt
	if kind == "pass" then
		local g = Config.GamePasses[key]
		if not g or (g.gamepassId or 0) <= 0 then return nil end
		if key == "Luck2x" and player:GetAttribute("PaidRandomRestricted") == true then return nil end
		if Shop.owns(key) and not Config.PreviewIgnoreOwnership then return nil end
		return "pass", g.price or 0
	elseif kind == "product" then
		local p = Config.Products[key]
		if not p or (p.productId or 0) <= 0 then return nil end
		if player:GetAttribute("PaidRandomRestricted") == true and (p.type == "rolls" or p.type == "coins" or p.type == "globalluck") then return nil end
		return "product", p.price or 0
	end
	return nil
end

local function itemName(item, kind)
	if type(item.title) == "string" and item.title ~= "" then return item.title end
	if kind == "product" then
		local p = Config.Products[item.key]
		if p and p.amount and p.type == "coins" then return Shop.format(p.amount) .. " Cash" end
		if p and p.amount and p.type == "rolls" then return Shop.format(p.amount) .. " Rolls" end
		if p and p.amount and p.type == "bonusspins" then return Shop.format(p.amount) .. (p.amount == 1 and " Spin" or " Spins") end
	end
	return tostring(item.key or "this item")
end

-- ===== the popup (white panel, FredokaOne, navy text, gold Buy, grey Cancel) =====
local hex = Color3.fromHex
local WHITE, NAVY, SLATE, LINE, AREA = Color3.new(1, 1, 1), hex("1E2A4A"), hex("5A6785"), hex("E3E8F0"), hex("F3F6FB")
local GOLD, GOLDL, GOLDD, INK, GREY, GREYD = hex("F5B73B"), hex("FFD67A"), hex("D9921A"), hex("040D29"), hex("DCE2EC"), hex("C9D2E0")
local FONT = Enum.Font.FredokaOne
local ART = Shop.Art or {}
local function new(c, props, parent)
	local o = Instance.new(c)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, t, col) return new("UIStroke", { Thickness = t, Color = col, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, o) end
local function tween(o, t, props, style) local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props) tw:Play() return tw end

local PW, PH = 440, 286
local gui, dim, holder, fit, pop, art, nameL, priceL, buyB, cancelB, busy
local onBuy
local function focusRing(r)
	local f = new("Frame", { Name = "SOPFocus", BackgroundTransparency = 1, Size = UDim2.new(1, 8, 1, 8), Position = UDim2.fromOffset(-4, -4) })
	corner(f, r + 4)
	stroke(f, 4, GOLD)
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, f)
	corner(inner, r)
	stroke(inner, 1.5, NAVY)
	return f
end
local function button(parent, name, label, x, gold)
	local face = new("Frame", { Name = name, Position = UDim2.fromOffset(x, PH - 84), Size = UDim2.fromOffset(176, 60), BackgroundColor3 = gold and GOLD or GREY, ZIndex = 6 }, parent)
	corner(face, 30)
	stroke(face, 2, gold and GOLDD or GREYD)
	if gold then new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLDL, GOLD) }, face) end
	local sc = new("UIScale", { Scale = 1 }, face) -- the press squish lives on the frame, never on the button
	new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, Text = label, TextSize = 28,
		TextColor3 = gold and NAVY or SLATE, ZIndex = 7 }, face)
	local b = new("TextButton", { Name = "Hit", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false, ZIndex = 8 }, face)
	b.SelectionImageObject = focusRing(30)
	b.MouseButton1Down:Connect(function() if not reduced() then tween(sc, 0.08, { Scale = 0.93 }) end end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	return b
end
local function build()
	if gui and gui.Parent then return end
	local pg = player:WaitForChild("PlayerGui")
	gui = new("ScreenGui", { Name = "SOPConfirmBuyGui", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 320, Enabled = false }, pg) -- above the Shop (191) and its reward FX (300), below the pad hints (400)
	dim = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Selectable = false, ZIndex = 1 }, gui) -- catches every tap behind the popup
	holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PW, PH),
		BackgroundTransparency = 1, ZIndex = 2 }, gui)
	fit = new("UIScale", { Name = "Fit", Scale = 1 }, holder)
	pop = new("Frame", { Name = "Pop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, holder)
	local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, pop)
	local sh = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BackgroundTransparency = 0.85, ZIndex = 2 }, pop)
	corner(sh, 28)
	local face = new("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 3 }, pop)
	corner(face, 28)
	stroke(face, 2, LINE)
	local tile = new("Frame", { Name = "ArtTile", Position = UDim2.fromOffset(24, 24), Size = UDim2.fromOffset(112, 112), BackgroundColor3 = AREA, ZIndex = 4 }, face)
	corner(tile, 22)
	stroke(tile, 1.5, LINE)
	art = new("ImageLabel", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.88, 0.88), ScaleType = Enum.ScaleType.Fit, ZIndex = 5 }, tile)
	new("TextLabel", { Name = "Ask", BackgroundTransparency = 1, Position = UDim2.fromOffset(152, 26), Size = UDim2.fromOffset(PW - 152 - 24, 26), Font = FONT,
		Text = "Buy this?", TextSize = 22, TextColor3 = SLATE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, face)
	nameL = new("TextLabel", { Name = "ItemName", BackgroundTransparency = 1, Position = UDim2.fromOffset(152, 52), Size = UDim2.fromOffset(PW - 152 - 24, 40), Font = FONT,
		Text = "", TextSize = 32, TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, face)
	new("UITextSizeConstraint", { MaxTextSize = 32, MinTextSize = 18 }, nameL)
	nameL.TextScaled = true
	local pill = new("Frame", { Name = "Price", Position = UDim2.fromOffset(152, 98), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = AREA, ZIndex = 5 }, face)
	corner(pill, 20)
	stroke(pill, 1.5, LINE)
	new("ImageLabel", { Name = "Robux", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(28, 28), ScaleType = Enum.ScaleType.Fit,
		Image = ART.robux_dark or "", ZIndex = 6 }, pill)
	priceL = new("TextLabel", { Name = "Amount", BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -54, 1, 0), Font = FONT, Text = "",
		TextSize = 26, TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, pill)
	cancelB = button(face, "Cancel", "Cancel", 24, false)
	buyB = button(face, "Buy", "Buy", PW - 24 - 176, true)
	buyB.NextSelectionLeft = cancelB
	cancelB.NextSelectionRight = buyB
	buyB.NextSelectionRight = buyB
	cancelB.NextSelectionLeft = cancelB
	buyB.NextSelectionUp = buyB buyB.NextSelectionDown = buyB cancelB.NextSelectionUp = cancelB cancelB.NextSelectionDown = cancelB
	gui:SetAttribute("Built", true)
end

local prevSel
local gen = 0
local function refit()
	if not holder then return end
	local f = 1
	if DP and DP.panelFactor then
		f = DP.panelFactor(PW + 24, PH + 24) -- includes the UI Size setting, clamped to the screen
	else
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		f = math.min(1, (vp.X - 24) / (PW + 24), (vp.Y - 24) / (PH + 24))
	end
	fit.Scale = math.max(0.3, f)
end
local function close(bought)
	if not gui or not gui.Enabled or onBuy == nil then return end
	pcall(function() CAS:UnbindAction("SOPConfirmBuyBack") end)
	gui:SetAttribute("SOPClosedAt", os.clock()) -- v952: DeviceLayout reads this so the same B press doesn't also close the menu under the popup
	local ps = pop:FindFirstChild("PopScale")
	gen += 1
	local my = gen
	onBuy = nil
	local function done()
		if my ~= gen then return end -- a newer popup opened meanwhile
		gui.Enabled = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			pcall(function() GuiService.SelectedObject = (prevSel and prevSel.Parent) and prevSel or nil end)
		end
	end
	if reduced() or bought then done() return end
	tween(dim, 0.15, { BackgroundTransparency = 1 })
	tween(ps, 0.15, { Scale = 0.85 }, Enum.EasingStyle.Quad)
	task.delay(0.16, done)
end
local function open(item, kind, price, go)
	build()
	gen += 1
	onBuy = go
	busy = false
	local a = item.art and ART[item.art]
	art.Image = a or ""
	nameL.Text = itemName(item, kind)
	priceL.Text = Shop.format(price)
	refit()
	prevSel = GuiService.SelectedObject
	gui.Enabled = true
	local ps = pop:FindFirstChild("PopScale")
	if reduced() then
		dim.BackgroundTransparency = 0.55
		ps.Scale = 1
	else
		dim.BackgroundTransparency = 1
		tween(dim, 0.18, { BackgroundTransparency = 0.55 })
		ps.Scale = 0.6
		tween(ps, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	sfx("Click", 0.5)
	if (DP and DP.IsConsole) or UIS.GamepadEnabled then pcall(function() GuiService.SelectedObject = buyB end) end
	CAS:BindActionAtPriority("SOPConfirmBuyBack", function(_, st)
		if st == Enum.UserInputState.Begin then close(false) end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.ButtonB)
end

build()
buyB.Activated:Connect(function()
	if busy or not onBuy then return end
	busy = true
	local go = onBuy
	close(true)
	go()
end)
cancelB.Activated:Connect(function() sfx("Click", 0.4) close(false) end)
dim.Activated:Connect(function() close(false) end)
if DP and DP.Changed then DP.Changed:Connect(function() if gui and gui.Enabled then refit() end end) end

-- ===== the wrap: one table entry on this client, original call kept intact =====
Shop.buy = function(item, ...)
	if not wantConfirm() then return origBuy(item, ...) end
	local kind, price = robuxItem(item)
	if not kind then return origBuy(item, ...) end -- cash buys and the Shop's own "no" answers: unchanged
	local args = table.pack(item, ...)
	open(item, kind, price, function()
		local ok, why = origBuy(table.unpack(args, 1, args.n))
		if not ok and why == "prompt_failed" then
			-- the Shop shows its own toast for this when called directly; here it was a deferred call, so say it once
			warn("[SOPConfirmBuy] purchase prompt failed: " .. tostring(why))
		end
	end)
	return true -- asked first; nothing bought yet (the Shop shows no error toast for a true)
end
print("[SOPConfirmBuy] ready")
````

## s0530-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPControlsSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b5bbb9a0d1c72c3beb385a280511546a6ffa541b52e223f84ce6200d98545e12`.

````lua
--!nocheck
-- SOPControlsSkin (StarterPlayerScripts LocalScript) - Tab, overnight job D, Nov 8 2026.
-- Owner (Nov 8 12:32 AM): "improve the gui for the controls in the game on mobile + console".
-- LOOK ONLY. Nothing here changes what a control does: no inputs are bound or sunk, no remotes, no sizes or hit areas.
-- It restyles, at runtime, the buttons other scripts already build (their sources stay byte-identical):
--   TOUCH  SOPActionHUD's ITEM / BLESSING / SPRINT / SHIFT LOCK discs and Roblox's own jump button get ONE look:
--          see-through navy glass (the owner asked Oct 14 for the jump button's see-through style), a soft drop shadow,
--          a light top gloss, a crisp white ring, gold while pressed, sky blue while sprint is on.
--   PAD    the controller hint box (was a dark box that said "X Use Item"; items are R2 on a controller) becomes a white
--          pill with the platform's own R2 / Y glyphs; the blessing button shows the Y glyph instead of the letter.
--          B also closes SopUI panels that DeviceLayout's list does not know (How to Play and any newer panel).
-- Everything is event driven: each element is skinned once, and a 1 s sweep only re-finds GUIs that Roblox or a script
-- rebuilt. No Instance is created per frame.
-- ROLLBACK: delete this script.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local NAVY = Color3.fromRGB(30, 42, 74)
local SLATE = Color3.fromRGB(90, 103, 133)
local GOLD = Color3.fromRGB(245, 183, 59)
local SKY = Color3.fromRGB(61, 139, 255)
local WHITE = Color3.fromRGB(255, 255, 255)
local INNER = Color3.fromRGB(243, 246, 251)

-- the colours SOPActionHUD paints its discs with -> ours (and how see-through)
local function same(a, b) return math.abs(a.R - b.R) < 0.01 and math.abs(a.G - b.G) < 0.01 and math.abs(a.B - b.B) < 0.01 end
local REMAP = {
	{ from = Color3.fromRGB(0, 0, 0), to = NAVY, t = 0.32 },          -- idle (was black 0.5)
	{ from = Color3.fromRGB(60, 62, 74), to = SLATE, t = 0.5 },        -- dimmed / not ready
	{ from = Color3.fromRGB(255, 243, 176), to = GOLD, t = 0.08 },     -- pressed (was pale yellow)
	{ from = Color3.fromRGB(22, 212, 138), to = SKY, t = 0.15 },       -- sprint on (was mint)
}
local OURS = { [NAVY] = 0.32, [SLATE] = 0.5, [GOLD] = 0.08, [SKY] = 0.15 }
local function remapOf(c)
	for _, r in ipairs(REMAP) do if same(c, r.from) then return r end end
	return nil
end
local function oursT(c)
	for col, t in pairs(OURS) do if same(c, col) then return t end end
	return nil
end

local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = r or UDim.new(0.5, 0) c.Parent = p return c end

-- ===================== TOUCH: one disc =====================
local skinned = setmetatable({}, { __mode = "k" })
local function skinDisc(btn, disc)
	if skinned[disc] then return end
	skinned[disc] = true
	-- soft drop shadow under the disc (one frame per button, made once)
	if not btn:FindFirstChild("SOPSkinShadow") then
		local sh = Instance.new("Frame")
		sh.Name = "SOPSkinShadow"
		sh.BackgroundColor3 = Color3.fromRGB(12, 18, 36)
		sh.BackgroundTransparency = 0.72
		sh.BorderSizePixel = 0
		sh.AnchorPoint = Vector2.new(0.5, 0.5)
		sh.Position = UDim2.new(0.5, 0, 0.5, 3)
		sh.Size = UDim2.new(1, 2, 1, 2)
		sh.ZIndex = 1
		corner(sh)
		sh.Parent = btn
	end
	-- light gloss: the top of the disc a little brighter than the bottom
	if not disc:FindFirstChild("SOPSkinGloss") then
		local g = Instance.new("UIGradient")
		g.Name = "SOPSkinGloss"
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 204, 222)),
		})
		g.Parent = disc
	end
	local st = disc:FindFirstChildOfClass("UIStroke")
	if st and not st:GetAttribute("SOPSkin") then
		st:SetAttribute("SOPSkin", true)
		if math.abs(st.Transparency - 0.3) < 0.01 then st.Transparency = 0.12 end
		st.Thickness = math.max(st.Thickness, 2.5)
		-- SHIFT LOCK paints its ring on/off; keep the on/off difference but crisper
		-- their idle ring is 0.3; keep any other value they set (SHIFT LOCK brightens its ring when on)
		st:GetPropertyChangedSignal("Transparency"):Connect(function()
			if math.abs(st.Transparency - 0.3) < 0.01 then st.Transparency = 0.12 end
		end)
	end
	local function apply()
		local c = disc.BackgroundColor3
		local r = remapOf(c)
		if r then
			disc.BackgroundColor3 = r.to
			disc.BackgroundTransparency = r.t
			return
		end
		local t = oursT(c)
		if t and math.abs(disc.BackgroundTransparency - t) > 0.01 then disc.BackgroundTransparency = t end
	end
	disc:GetPropertyChangedSignal("BackgroundColor3"):Connect(apply)
	disc:GetPropertyChangedSignal("BackgroundTransparency"):Connect(apply)
	apply()
end

-- mint stamina arc / any mint part inside a button -> sky blue (once per frame object, plus on change)
local function skinArcs(btn)
	for _, d in ipairs(btn:GetDescendants()) do
		if d:IsA("Frame") and d.Name == "Disc" and d.Parent and d.Parent.Name:match("^Half") and not skinned[d] then
			skinned[d] = true
			local function fix() if same(d.BackgroundColor3, Color3.fromRGB(22, 212, 138)) then d.BackgroundColor3 = SKY end end
			d:GetPropertyChangedSignal("BackgroundColor3"):Connect(fix)
			fix()
		end
	end
end

local HUD_BUTTONS = { "ItemButton", "BlessingButton", "SprintButton", "ShiftLockButton" }
local function skinActionHud()
	local hud = pg:FindFirstChild("SOPActionHUD")
	if not hud then return end
	for _, n in ipairs(HUD_BUTTONS) do
		local b = hud:FindFirstChild(n)
		local disc = b and b:FindFirstChild("Disc")
		if disc then
			skinDisc(b, disc)
			skinArcs(b)
		end
	end
	-- the uses badge: white chip, navy number (was white + ink, keeps its red "last use" colour)
	local ib = hud:FindFirstChild("ItemButton")
	local badge = ib and ib:FindFirstChild("Badge")
	if badge and not skinned[badge] then
		skinned[badge] = true
		badge.BackgroundColor3 = WHITE
		local function navyInk()
			if badge.TextColor3 ~= Color3.fromRGB(242, 66, 60) and badge.TextColor3 ~= NAVY then badge.TextColor3 = NAVY end
			local s = badge:FindFirstChildOfClass("UIStroke")
			if s and s.Color ~= Color3.fromRGB(242, 66, 60) and s.Color ~= NAVY then s.Color = NAVY end
		end
		badge:GetPropertyChangedSignal("TextColor3"):Connect(navyInk)
		navyInk()
	end
end

-- ===================== TOUCH: Roblox's jump button, same glass =====================
local jumpSkinned = setmetatable({}, { __mode = "k" })
local function skinJump()
	local tg = pg:FindFirstChild("TouchGui")
	local fr = tg and tg:FindFirstChild("TouchControlFrame")
	local jb = fr and fr:FindFirstChild("JumpButton")
	if not (jb and jb:IsA("ImageButton")) or jumpSkinned[jb] then return end
	jumpSkinned[jb] = true
	local holder = Instance.new("Frame")
	holder.Name = "SOPSkin"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.9, 0.9) -- Roblox's sprite leaves a margin round its circle
	holder.Active = false
	local sc = Instance.new("UIScale") sc.Parent = holder
	local sh = Instance.new("Frame")
	sh.Name = "Shadow" sh.BackgroundColor3 = Color3.fromRGB(12, 18, 36) sh.BackgroundTransparency = 0.72 sh.BorderSizePixel = 0
	sh.AnchorPoint = Vector2.new(0.5, 0.5) sh.Position = UDim2.new(0.5, 0, 0.5, 3) sh.Size = UDim2.new(1, 2, 1, 2) sh.Active = false
	corner(sh) sh.Parent = holder
	local disc = Instance.new("Frame")
	disc.Name = "Disc" disc.BackgroundColor3 = NAVY disc.BackgroundTransparency = 0.32 disc.BorderSizePixel = 0
	disc.Size = UDim2.fromScale(1, 1) disc.Active = false
	corner(disc)
	local st = Instance.new("UIStroke") st.Color = WHITE st.Thickness = 2.5 st.Transparency = 0.12 st.Parent = disc
	local g = Instance.new("UIGradient") g.Rotation = 90
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 204, 222)) })
	g.Parent = disc
	disc.Parent = holder
	-- an up chevron from two rounded bars (no image)
	local chev = Instance.new("Frame")
	chev.Name = "Chevron" chev.BackgroundTransparency = 1 chev.AnchorPoint = Vector2.new(0.5, 0.5)
	chev.Position = UDim2.fromScale(0.5, 0.56) chev.Size = UDim2.fromScale(0.46, 0.46) chev.Active = false
	local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 1 ar.Parent = chev
	for i, rot in ipairs({ -45, 45 }) do
		local bar = Instance.new("Frame")
		bar.Name = "Bar" .. i
		bar.BackgroundColor3 = WHITE bar.BorderSizePixel = 0 bar.Active = false
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromScale(0.62, 0.17)
		bar.Position = UDim2.fromScale(i == 1 and 0.31 or 0.69, 0.42)
		bar.Rotation = rot
		corner(bar)
		bar.Parent = chev
	end
	chev.Parent = disc
	holder.Parent = jb
	jb.ImageTransparency = 1
	jb:GetPropertyChangedSignal("ImageTransparency"):Connect(function() if jb.ImageTransparency < 1 then jb.ImageTransparency = 1 end end)
	local function press(down)
		disc.BackgroundColor3 = down and GOLD or NAVY
		disc.BackgroundTransparency = down and 0.08 or 0.32
		TweenService:Create(sc, TweenInfo.new(down and 0.06 or 0.1, down and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = down and 0.9 or 1 }):Play()
	end
	local held = nil
	jb.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then held = input press(true) end
	end)
	jb.InputEnded:Connect(function(input)
		if input == held then held = nil press(false) end
	end)
	UIS.InputEnded:Connect(function(input) if input == held then held = nil press(false) end end)
end

-- ===================== CONTROLLER =====================
local function glyph(kc)
	local img = ""
	pcall(function() img = UIS:GetImageForKeyCode(kc) end)
	return img or ""
end
local function padLast()
	local last = UIS:GetLastInputType()
	return last ~= nil and tostring(last):find("Gamepad") ~= nil
end

-- the hint pill (ControlSystem.GamepadHints): white, navy words, platform glyphs, R2 for items (the old text said X)
local hintParts = nil
local function skinPadHints()
	local cs = pg:FindFirstChild("ControlSystem")
	local gh = cs and cs:FindFirstChild("GamepadHints")
	if not gh or gh:GetAttribute("SOPSkin") then return end
	gh:SetAttribute("SOPSkin", true)
	gh.BackgroundColor3 = WHITE
	gh.BackgroundTransparency = 0.04
	local c = gh:FindFirstChildOfClass("UICorner") if c then c.CornerRadius = UDim.new(0.5, 0) end
	local s = gh:FindFirstChildOfClass("UIStroke") if s then s.Color = SLATE s.Transparency = 0.55 s.Thickness = 1.5 end
	for _, ch in ipairs(gh:GetChildren()) do
		if ch:IsA("TextLabel") then ch.TextTransparency = 1 ch.TextStrokeTransparency = 1 end
	end
	local sh = Instance.new("Frame")
	sh.Name = "SOPSkinShadow" sh.BackgroundColor3 = Color3.fromRGB(12, 18, 36) sh.BackgroundTransparency = 0.8 sh.BorderSizePixel = 0
	sh.Position = UDim2.fromOffset(0, 3) sh.Size = UDim2.fromScale(1, 1) sh.ZIndex = 0
	corner(sh) sh.Parent = gh
	local row = Instance.new("Frame")
	row.Name = "SOPPadRow" row.BackgroundTransparency = 1 row.Size = UDim2.fromScale(1, 1) row.ZIndex = 3
	local ll = Instance.new("UIListLayout") ll.FillDirection = Enum.FillDirection.Horizontal
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center ll.VerticalAlignment = Enum.VerticalAlignment.Center
	ll.Padding = UDim.new(0, 8) ll.SortOrder = Enum.SortOrder.LayoutOrder ll.Parent = row
	local function part(order, kc, letter, words)
		local holder = Instance.new("Frame")
		holder.Name = "Hint" .. order holder.BackgroundTransparency = 1 holder.LayoutOrder = order
		holder.Size = UDim2.fromOffset(0, 30) holder.AutomaticSize = Enum.AutomaticSize.X holder.ZIndex = 3
		local hl = Instance.new("UIListLayout") hl.FillDirection = Enum.FillDirection.Horizontal hl.VerticalAlignment = Enum.VerticalAlignment.Center
		hl.Padding = UDim.new(0, 5) hl.SortOrder = Enum.SortOrder.LayoutOrder hl.Parent = holder
		local img = glyph(kc)
		local cap
		if img ~= "" then
			cap = Instance.new("ImageLabel") cap.Image = img cap.BackgroundTransparency = 1 cap.Size = UDim2.fromOffset(26, 26)
		else
			cap = Instance.new("TextLabel") cap.Text = letter cap.Font = Enum.Font.FredokaOne cap.TextSize = 14 cap.TextColor3 = WHITE
			cap.BackgroundColor3 = NAVY cap.Size = UDim2.fromOffset(28, 24) corner(cap, UDim.new(0, 8))
		end
		cap.Name = "Glyph" cap.LayoutOrder = 1 cap.ZIndex = 4 cap.Parent = holder
		local t = Instance.new("TextLabel")
		t.Name = "Words" t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne t.TextSize = 15 t.TextColor3 = NAVY
		t.Text = words t.Size = UDim2.fromOffset(0, 26) t.AutomaticSize = Enum.AutomaticSize.X t.LayoutOrder = 2 t.ZIndex = 4
		t.Parent = holder
		holder.Parent = row
		return holder
	end
	local item = part(1, Enum.KeyCode.ButtonR2, "R2", "Use item")
	local dot = Instance.new("Frame") dot.Name = "Dot" dot.LayoutOrder = 2 dot.BackgroundColor3 = GOLD dot.Size = UDim2.fromOffset(6, 6)
	dot.BorderSizePixel = 0 dot.ZIndex = 4 corner(dot) dot.Parent = row
	local bl = part(3, Enum.KeyCode.ButtonY, "Y", "Blessing")
	row.Parent = gh
	hintParts = { item = item, bless = bl, dot = dot }
end

local function hasTool()
	local char = player.Character
	if char and char:FindFirstChildOfClass("Tool") then return true end
	local bp = player:FindFirstChild("Backpack")
	return bp ~= nil and bp:FindFirstChildOfClass("Tool") ~= nil
end
local function abilityShown()
	local ka = pg:FindFirstChild("KitAbilityUI")
	local b = ka and ka:FindFirstChild("AbilityBtn")
	return b ~= nil and b.Visible
end
local function refreshPadHints()
	if not hintParts then return end
	local function dim(h, on)
		for _, d in ipairs(h:GetChildren()) do
			if d:IsA("TextLabel") then d.TextTransparency = on and 0 or 0.55 end
			if d:IsA("ImageLabel") then d.ImageTransparency = on and 0 or 0.55 end
		end
	end
	dim(hintParts.item, hasTool())
	dim(hintParts.bless, abilityShown())
end

-- the blessing button's key cap shows the platform's Y glyph on a controller (KitAbilityUI writes "Y" / "Q" as text)
local keyGlyph = nil
local function skinAbilityKey()
	local ka = pg:FindFirstChild("KitAbilityUI")
	local b = ka and ka:FindFirstChild("AbilityBtn")
	local k = b and b:FindFirstChild("KeyHint")
	if not k then return end
	local img = glyph(Enum.KeyCode.ButtonY)
	if img == "" then return end -- no platform glyph: the letter stays
	if not (keyGlyph and keyGlyph.Parent == k) then
		keyGlyph = Instance.new("ImageLabel")
		keyGlyph.Name = "SOPPadGlyph" keyGlyph.BackgroundTransparency = 1 keyGlyph.Image = img
		keyGlyph.AnchorPoint = Vector2.new(0.5, 0.5) keyGlyph.Position = UDim2.fromScale(0.5, 0.5)
		keyGlyph.Size = UDim2.fromOffset(22, 22) keyGlyph.ZIndex = (k.ZIndex or 12) + 1 keyGlyph.Visible = false
		keyGlyph.Parent = k
	end
	local pad = padLast() and k.Text == "Y"
	keyGlyph.Visible = pad
	k.TextTransparency = pad and 1 or 0
end

-- B closes SopUI panels DeviceLayout's list does not cover (How to Play, any newer K.panel). Only when none of the
-- listed menus is open, so one press never closes two things.
local LISTED = { DailyRewardsGUI = true, RollUI = true, ShopGui = true, BlessingsGUI = true, BattlePassUI = true, IndexGUI = true,
	InventoryGUI = true, SettingsGUI = true, BrainrotUI = true }
UIS.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.ButtonB then return end
	local best = nil
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			if LISTED[g.Name] then return end -- DeviceLayout closes that one
			if g:GetAttribute("DP_CloseHook") and (not best or g.DisplayOrder > best.DisplayOrder) then best = g end
		end
	end
	if best then best:SetAttribute("DP_Close", (best:GetAttribute("DP_Close") or 0) + 1) end
end)

-- ===================== wiring =====================
local function sweep()
	pcall(skinActionHud)
	-- pcall(skinJump) -- off: on the first real touch session (v813) no jump button was visible; Roblox's own jump stays untouched
	pcall(skinPadHints)
	pcall(refreshPadHints)
	pcall(skinAbilityKey)
end
pg.ChildAdded:Connect(function() task.delay(0.2, sweep) end)
UIS.LastInputTypeChanged:Connect(function() pcall(skinAbilityKey) pcall(refreshPadHints) end)
task.spawn(function()
	while pg.Parent do
		sweep()
		task.wait(1)
	end
end)
````

## s0531-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDamagePercentClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `c512b4148512bc11d60cac470d3f87f25f9c249d24d22692d95f09e3bfb82f5c`.

````lua
-- SOPDamagePercentClient (StarterPlayerScripts, LocalScript) - Tab, Nov 10 2026. the owner 12:42 + 12:47 PM: Smash Bros style damage %.
-- LOOKS ONLY. The server owns the number (attribute SOPDamagePct on each fighter model, raised by CombatUtil.dmgHit, reset by
-- SOPDamagePercentServer); this script never fires a remote and never touches knockback.
--   * a big bold "37%" above every OTHER fighter in the round (players + bots): white 0-49, yellow 50-99, orange 100-149,
--     red 150+, with a small pop + shake when it goes up. Hidden on an invisible Phantom.
--   * YOUR % big on your screen: white panel, navy border, gold underline, bottom-centre right above the hotbar and the
--     meters (moves left of the hotbar if that stack is tall), so it never sits on the phone buttons.
--   * the first round you play in a server: a small one-time "DAMAGE %" card above your % ("Every hit raises your %.
--     Higher % = you fly farther!"), gone after 4.5 s.
--   * hit feedback that grows with the %: a hit spark (bigger + hotter colour), a punch sound (lower + louder), and on YOUR
--     hits a small camera shake from 100% and a soft red edge flash from 150%.
-- Settings: Particles Off = no sparks; Low Detail = small spark only; Reduced Motion / Camera Shake off = no shake and no
-- number wobble; Screen Flash off = no red flash. Max 14 spark parts alive.
-- SWITCH: ReplicatedStorage.DamagePercent = false hides all of it (and the server stops adding %).
-- LookFixNov10d (Tab, Nov 10 2026 11:30 PM; the owner 11:29 PM: "what I want is for the % to be on the player's heads not sum
-- unnecessary gui"): with ReplicatedStorage.LookFixNov10d = true the % is ONLY above heads. The white own-% panel and the
-- one-time "DAMAGE %" card are gone; YOUR % shows above YOUR head too (same tag as everyone's). The tags are a bit bigger up
-- close and smaller far away (clamped, never huge), and now reach across the whole arena (450 studs, was 150). The hit spark,
-- punch sound, shake and the red edge flash at 150%+ stay. LookFixNov10d = false -> v1014 exactly.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")

local lp = Players.LocalPlayer
if not lp then return end
local pg = lp:WaitForChild("PlayerGui")

local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end

local ATTR = "SOPDamagePct"
local FONT = Enum.Font.FredokaOne
local NAVY = Color3.fromHex("1E2A4A")
local GOLD = Color3.fromHex("F5B73B")
local WHITE = Color3.new(1, 1, 1)
local HIT_SND = "rbxassetid://9117969687" -- the game's own punch (SOPBlessingFXPlus SND.Punch)

-- ===== settings =====
local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true end
local function lowDetail() return st("LowDetailMode") == true end
local function flashOff() return st("ScreenFlash") == false end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function on()
	local v = RS:FindFirstChild("DamagePercent")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end

-- ===== device =====
local function vpSize() local c = Workspace.CurrentCamera return c and c.ViewportSize or Vector2.new(1280, 720) end
local function device()
	local ten = false pcall(function() ten = GuiService:IsTenFootInterface() end)
	if ten then return "console" end
	if UIS.TouchEnabled and not UIS.MouseEnabled then
		local v = vpSize()
		return math.min(v.X, v.Y) < 500 and "phone" or "tablet"
	end
	return "pc"
end
local SIZES = { -- tag w,h,stroke | hud w,h
	phone = { 58, 28, 1.8, 92, 44 }, tablet = { 66, 32, 2, 108, 52 }, pc = { 76, 36, 2.2, 140, 64 }, console = { 86, 40, 2.4, 156, 72 },
}
local function sz() return SIZES[device()] or SIZES.pc end
local function lookD() local v = RS:FindFirstChild("LookFixNov10d") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
-- LookFixNov10d: tag size by distance from the camera: full size within NEAR studs, shrinking to MINK of it at FAR studs
local D_NEAR, D_FAR, D_MINK, D_MAXK, D_MAXDIST = 28, 260, 0.62, 1.08, 450

-- ===== colours =====
local TIER = { Color3.new(1, 1, 1), Color3.fromHex("FFD83B"), Color3.fromHex("FF9A2E"), Color3.fromHex("FF3B3B") }
local function tier(p) if p >= 150 then return 4 elseif p >= 100 then return 3 elseif p >= 50 then return 2 end return 1 end
local function pctOf(m)
	local v = m and m:GetAttribute(ATTR)
	if type(v) ~= "number" or v ~= v then return 0 end
	return math.clamp(math.floor(v + 0.5), 0, 999)
end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

-- ===== number pop (shared by the tags and the HUD) =====
local function pop(lbl, scale, add)
	if not lbl or not lbl.Parent then return end
	local k = math.clamp(add / 22, 0.3, 1)
	scale.Scale = 1 + 0.45 * k
	tw(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	if not motionOff() then
		local amp = 6 + 8 * k
		task.spawn(function()
			for i = 1, 4 do
				if not lbl.Parent then return end
				lbl.Rotation = (i % 2 == 0 and -1 or 1) * amp * (1 - (i - 1) / 4)
				task.wait(0.035)
			end
			if lbl.Parent then lbl.Rotation = 0 end
		end)
	end
end

-- ===== the HUD (your own %) =====
local hud = Instance.new("ScreenGui")
hud.Name = "SOPDamagePercentHUD"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true
hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hud.DisplayOrder = 5
hud.Enabled = false
hud.Parent = pg
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.BackgroundColor3 = WHITE
panel.BorderSizePixel = 0
panel.Active = false
panel.Parent = hud
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local pStroke = Instance.new("UIStroke")
pStroke.Color = NAVY
pStroke.Thickness = 3
pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
pStroke.Parent = panel
local accent = Instance.new("Frame")
accent.Name = "Gold"
accent.AnchorPoint = Vector2.new(0.5, 1)
accent.Position = UDim2.new(0.5, 0, 1, -5)
accent.Size = UDim2.new(1, -22, 0, 4)
accent.BackgroundColor3 = GOLD
accent.BorderSizePixel = 0
accent.Parent = panel
Instance.new("UICorner", accent).CornerRadius = UDim.new(1, 0)
local num = Instance.new("TextLabel")
num.Name = "Pct"
num.AnchorPoint = Vector2.new(0.5, 0.5)
num.Position = UDim2.new(0.5, 0, 0.5, -2)
num.Size = UDim2.new(1, -14, 1, -14)
num.BackgroundTransparency = 1
num.Font = FONT
num.TextScaled = true
num.Text = "0%"
num.TextColor3 = NAVY
num.Parent = panel
local numStroke = Instance.new("UIStroke")
numStroke.Color = NAVY
numStroke.Thickness = 0
numStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
numStroke.Parent = num
local numScale = Instance.new("UIScale")
numScale.Parent = num
local flash = Instance.new("Frame")
flash.Name = "HitFlash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundTransparency = 1
flash.BackgroundColor3 = Color3.fromHex("FF2A2A")
flash.BorderSizePixel = 0
flash.Active = false
flash.ZIndex = 0
flash.Parent = hud
local flashGrad = Instance.new("UIGradient")
flashGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 0) })
flashGrad.Parent = flash

local function hudColour(p)
	local t = tier(p)
	num.TextColor3 = t == 1 and NAVY or TIER[t]
	numStroke.Thickness = t == 1 and 0 or (device() == "phone" and 1.6 or 2)
end
local function setHud(p)
	num.Text = tostring(p) .. "%"
	hudColour(p)
end
setHud(0)

-- where the panel goes: right above whatever sits bottom-centre (hotbar, its toggle, the blessing meters, a meter item's pill)
local AVOID = { { "BackpackHUD", "Hotbar" }, { "BackpackHUD", "Toggle" }, { "BackpackHUD", "Overflow" }, { "KitAbilityUI", "WaterMeter" },
	{ "KitAbilityUI", "AirMeter" }, { "SeraphFlightV2UI", "SeraphMeter" }, { "SOPMeterBar", "*" },
	{ "BackpackHUD", "NextItemTimer", tune = true } } -- Nov 10 2026 TuneNov10b: the % panel sat ON the NEXT ITEM pill on phones; it now sits above it
local function tunedB() local b = RS:FindFirstChild("TuneNov10b") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local function shown(o)
	local x = o
	while x and x ~= pg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("ScreenGui") then return x.Enabled end
		x = x.Parent
	end
	return false
end
local function avoidRects()
	local out = {}
	local tb = tunedB()
	for _, a in ipairs(AVOID) do
		local g = (tb or not a.tune) and pg:FindFirstChild(a[1])
		if g then
			local list = {}
			if a[2] == "*" then for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") then table.insert(list, c) end end
			else local c = g:FindFirstChild(a[2]) if c and c:IsA("GuiObject") then table.insert(list, c) end end
			for _, c in ipairs(list) do
				if shown(c) and c.AbsoluteSize.X > 2 and c.AbsoluteSize.Y > 2 then
					local p, s = c.AbsolutePosition, c.AbsoluteSize
					table.insert(out, { l = p.X, t = p.Y, r = p.X + s.X, b = p.Y + s.Y, n = a[2] })
				end
			end
		end
	end
	return out
end
local lastPos
local function place()
	local s = sz()
	local W, H = s[4], s[5]
	panel.Size = UDim2.fromOffset(W, H)
	local vp = vpSize()
	local cx = vp.X / 2
	local top = vp.Y - 18
	local hot
	for _, r in ipairs(avoidRects()) do
		if r.n == "Hotbar" then hot = r end
		if r.r > cx - W / 2 - 8 and r.l < cx + W / 2 + 8 and r.t > vp.Y * 0.4 then
			top = math.min(top, r.t - (r.n == "Hotbar" and 10 or 16))
		end
	end
	local x, y = cx, top
	if y - H < vp.Y * 0.58 and hot and hot.l - W - 14 > 8 then
		-- a tall stack (e.g. a meter item's pill): sit left of the hotbar instead, so the middle of the screen stays clear
		x, y = hot.l - 12 - W / 2, hot.b
	end
	local pos = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
	if pos ~= lastPos then
		lastPos = pos
		panel.Position = pos
	end
end
_G.SOPDamagePctHUD = { place = place, panel = panel }

-- ===== one-time intro (the first round you play in this server): a small card right above your % =====
local introDone, introQueued = false, false
local function intro()
	if introDone then return end
	introDone = true
	local ph = device() == "phone"
	local card = Instance.new("Frame")
	card.Name = "Intro"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Size = UDim2.fromOffset(ph and 236 or 320, ph and 58 or 76)
	card.BackgroundColor3 = WHITE
	card.BorderSizePixel = 0
	card.Active = false
	local pp = panel.Position
	card.Position = UDim2.new(pp.X.Scale, pp.X.Offset, pp.Y.Scale, pp.Y.Offset - panel.AbsoluteSize.Y - 10)
	card.Parent = hud
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
	local cs = Instance.new("UIStroke") cs.Color = NAVY cs.Thickness = 3 cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border cs.Parent = card
	local t = Instance.new("TextLabel")
	t.Name = "Title" t.BackgroundTransparency = 1 t.Font = FONT t.TextScaled = true t.Text = "DAMAGE %"
	t.TextColor3 = GOLD t.Position = UDim2.new(0, 10, 0, 5) t.Size = UDim2.new(1, -20, 0.44, 0) t.Parent = card
	local ts = Instance.new("UIStroke") ts.Color = NAVY ts.Thickness = ph and 1.6 or 2 ts.Parent = t
	local b = Instance.new("TextLabel")
	b.Name = "Line" b.BackgroundTransparency = 1 b.Font = FONT b.TextScaled = true
	b.Text = "Every hit raises your %. Higher % = you fly farther!"
	b.TextColor3 = Color3.fromHex("5A6785") b.AnchorPoint = Vector2.new(0, 1) b.Position = UDim2.new(0, 10, 1, -6) b.Size = UDim2.new(1, -20, 0.4, 0) b.Parent = card
	local sc = Instance.new("UIScale") sc.Parent = card
	if not motionOff() then sc.Scale = 0.6 tw(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end
	task.delay(4.5, function()
		if not card.Parent then return end
		tw(card, 0.4, { BackgroundTransparency = 1 }) tw(t, 0.4, { TextTransparency = 1 }) tw(b, 0.4, { TextTransparency = 1 })
		tw(cs, 0.4, { Transparency = 1 }) tw(ts, 0.4, { Transparency = 1 })
		task.delay(0.45, function() card:Destroy() end)
	end)
end

-- ===== hit sparks =====
local fxFolder
local live, CAP = 0, 14
local function fxPart(shape, size, cf, color, tr)
	if not (fxFolder and fxFolder.Parent) then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "SOPDamagePct_Local"
		pcall(function() fxFolder.Parent = Workspace end)
	end
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = tr
	p.Parent = fxFolder
	live += 1
	p.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(p, 0.5)
	return p
end
local SPARK = { Color3.fromHex("FFF4C8"), TIER[2], TIER[3], TIER[4] }
local function spark(pos, p, add)
	if visOff() or live >= CAP then return end
	local k = math.clamp(p / 150, 0, 2) -- 0 at 0%, 1 at 150%, 2 at 300%+
	local t = tier(p)
	local d = (1.4 + 1.3 * k) * (device() == "phone" and 0.85 or 1)
	local core = fxPart(Enum.PartType.Ball, Vector3.one * d, CFrame.new(pos), SPARK[t], 0.1)
	tw(core, 0.22, { Size = Vector3.one * d * 2.4, Transparency = 1 })
	if lowDetail() or live >= CAP then return end
	if p >= 50 then
		local ring = fxPart(Enum.PartType.Cylinder, Vector3.new(0.2, d * 1.6, d * 1.6), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), SPARK[t], 0.35)
		tw(ring, 0.3, { Size = Vector3.new(0.2, d * 4.2, d * 4.2), Transparency = 1 })
	end
end
local sndAt, sndN, sndT = setmetatable({}, { __mode = "k" }), 0, 0 -- bug sweep Nov 10: weak keys, old bodies are not kept in memory
local function hitSound(m, pos, p)
	if not A or not A.play then return end
	local now = os.clock()
	if sndAt[m] and now - sndAt[m] < 0.08 then return end
	if now - sndT > 0.5 then sndN, sndT = 0, now end
	if sndN >= 6 then return end
	sndN += 1
	sndAt[m] = now
	local k = math.clamp(p / 200, 0, 1.5)
	pcall(A.play, HIT_SND, { kind = "SFX", vol = 0.22 + 0.2 * k, speed = 1.12 - 0.3 * math.min(k, 1), at = pos, var = 0.03 })
end
local function myHit(p, add)
	if F and F.shake and p >= 100 and not motionOff() then
		pcall(F.shake, 0.15 + math.clamp((p - 100) / 400, 0, 0.45), 0.22)
	end
	if p >= 150 and not flashOff() then
		flash.BackgroundTransparency = 0.72
		tw(flash, 0.3, { BackgroundTransparency = 1 })
	end
end

-- ===== tags above heads =====
local tags = {} -- [model] = { bb, lbl, scale, stroke, last, conns }
local function untag(m)
	local t = tags[m]
	if not t then return end
	tags[m] = nil
	for _, c in ipairs(t.conns) do c:Disconnect() end
	if t.bb then t.bb:Destroy() end
end
local function paint(t, p)
	t.lbl.Text = tostring(p) .. "%"
	t.lbl.TextColor3 = TIER[tier(p)]
end
local function onChange(m)
	local t = tags[m]
	if not t then return end
	local p = pctOf(m)
	local before = t.last
	t.last = p
	paint(t, p)
	if m == lp.Character then setHud(p) end
	if not on() or p <= before then return end
	local add = p - before
	if t.bb.Enabled then pop(t.lbl, t.scale, add) end
	local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
	local cam = Workspace.CurrentCamera
	if root and cam and (root.Position - cam.CFrame.Position).Magnitude < 160 and m:GetAttribute("PhantomInvisible") ~= true then
		spark(root.Position + Vector3.new(0, 0.5, 0), p, add)
		hitSound(m, root.Position, p)
	end
	if m == lp.Character then
		pop(num, numScale, add)
		myHit(p, add)
	end
end
local function tag(m)
	if tags[m] then return tags[m] end
	local s = sz()
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPDmgTag"
	bb.ResetOnSpawn = false
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 150
	bb.Size = UDim2.fromOffset(s[1], s[2])
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
	bb.Enabled = false
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Pct"
	lbl.BackgroundTransparency = 1
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = FONT
	lbl.TextScaled = true
	lbl.TextColor3 = WHITE
	lbl.Text = "0%"
	lbl.Parent = bb
	local stroke = Instance.new("UIStroke")
	stroke.Color = NAVY
	stroke.Thickness = s[3]
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = lbl
	local scale = Instance.new("UIScale")
	scale.Parent = lbl
	bb.Parent = pg
	local t = { bb = bb, lbl = lbl, scale = scale, stroke = stroke, last = pctOf(m), conns = {} }
	tags[m] = t
	paint(t, t.last)
	table.insert(t.conns, m:GetAttributeChangedSignal(ATTR):Connect(function() onChange(m) end))
	table.insert(t.conns, m.AncestryChanged:Connect(function() if not m:IsDescendantOf(Workspace) then untag(m) end end))
	return t
end

-- v(Nov 11 bugfix, the owner 8:16 AM "% meter only when close ... other than that it shouldn't appear, too buggy and too much"):
-- with ReplicatedStorage BoolValue BugfixNov11 on, a fighter's % tag shows only while they are within about one pillar of YOUR
-- character (pillars are 88 studs apart): it fades in under 90 studs and out past 100 (hysteresis, so it never flickers at the
-- edge), over 0.2 s. YOUR own tag shows only while someone else is that close. No character = no tags. The % itself, the hits,
-- sparks, sounds and knockback are unchanged. Off: as before.
local NEAR_IN, NEAR_OUT, FADE_T = 90, 100, 0.2
local function proxOn() local v = RS:FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local function rootOf(m) local r = m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) return (r and r:IsA("BasePart")) and r or nil end
local function setShown(t, want)
	if not proxOn() then
		t.fadeOn = nil
		if t.lbl.TextTransparency ~= 0 then t.lbl.TextTransparency = 0 end
		if t.stroke.Transparency ~= 0 then t.stroke.Transparency = 0 end
		t.bb.Enabled = want
		return
	end
	if want then
		if t.fadeOn ~= true then
			t.fadeOn = true
			if not t.bb.Enabled then t.lbl.TextTransparency = 1 t.stroke.Transparency = 1 t.bb.Enabled = true end
			tw(t.lbl, FADE_T, { TextTransparency = 0 })
			tw(t.stroke, FADE_T, { Transparency = 0 })
		end
	elseif t.fadeOn ~= false then
		t.fadeOn = false
		if t.bb.Enabled then
			tw(t.lbl, FADE_T, { TextTransparency = 1 })
			tw(t.stroke, FADE_T, { Transparency = 1 })
			task.delay(FADE_T + 0.03, function() if t.fadeOn == false and t.bb then t.bb.Enabled = false end end)
		end
	end
end
local function alive(m)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and p:GetAttribute("InRound") == true and alive(c) then out[c] = true end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") and alive(b) then out[b] = true end end end
	-- v1383 (batch 82, practice pad 43a): practice dummies standing in the
	-- world get % tags too, so a dummy on the lobby pad shows its damage %.
	-- Today none stand in Workspace (Dummy_Outer1-4 are templates in
	-- ServerStorage.DummyTemplates); 43b clones one onto the pad and this
	-- tag lights up with no further client change. Same alive() rule as bots.
	for _, m in ipairs(Workspace:GetChildren()) do
		if m:IsA("Model") and m.Name:match("^Dummy_") and alive(m) then out[m] = true end
	end
	return out
end

local function tick()
	local enabled = on()
	local f = fighters()
	for m in pairs(tags) do if not f[m] then untag(m) end end
	local s = sz()
	-- v(Nov 11 bugfix): who is within about one pillar of me (hysteresis per fighter)
	local pOn = proxOn()
	local myRoot = rootOf(lp.Character)
	local anyNear = false
	if pOn then
		for m in pairs(f) do
			if m ~= lp.Character then
				local t = tag(m)
				local r = rootOf(m)
				local d = (myRoot and r) and (r.Position - myRoot.Position).Magnitude or math.huge
				if d < NEAR_IN then t.near = true elseif d > NEAR_OUT then t.near = false end
				if t.near and m:GetAttribute("PhantomInvisible") ~= true then anyNear = true end
			end
		end
	end
	for m in pairs(f) do
		local t = tag(m)
		local adorn = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
		if adorn and adorn:IsA("BasePart") then
			if t.bb.Adornee ~= adorn then t.bb.Adornee = adorn end
			t.bb.StudsOffsetWorldSpace = Vector3.new(0, adorn.Name == "Head" and 2.6 or 4.2, 0)
		end
		local dOn = lookD()
		local k = 1
		if dOn then
			local cam = Workspace.CurrentCamera
			local dist = (cam and adorn and adorn:IsA("BasePart")) and (adorn.Position - cam.CFrame.Position).Magnitude or D_NEAR
			local f = math.clamp((dist - D_NEAR) / (D_FAR - D_NEAR), 0, 1)
			k = D_MAXK + (D_MINK - D_MAXK) * f
			t.bb.MaxDistance = D_MAXDIST
		else
			t.bb.MaxDistance = 150
		end
		t.bb.Size = UDim2.fromOffset(math.floor(s[1] * k + 0.5), math.floor(s[2] * k + 0.5))
		t.stroke.Thickness = math.max(1.2, s[3] * math.min(1, k))
		local p = pctOf(m)
		if p ~= t.last then onChange(m) end
		local mine = m == lp.Character
		local want = enabled and adorn ~= nil and ((mine and dOn) or (not mine and m:GetAttribute("PhantomInvisible") ~= true))
		if pOn then want = want and myRoot ~= nil and ((mine and anyNear) or (not mine and t.near == true)) end
		setShown(t, want) -- (flag off: t.bb.Enabled = want, exactly as before)
	end
	local me = lp.Character
	local inRound = enabled and me ~= nil and f[me] == true
	local dOn = lookD()
	panel.Visible = not dOn
	if inRound and not dOn then setHud(pctOf(me)) place() end
	hud.Enabled = inRound
	if inRound and not dOn and not introDone and not introQueued then
		introQueued = true
		task.delay(1, function() introQueued = false if hud.Enabled then intro() end end)
	end
end

task.spawn(function()
	while true do
		local ok, e = pcall(tick)
		if not ok then warn("SOPDamagePercentClient", e) end
		task.wait(0.2)
	end
end)
````

## s0532-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDarkPlates.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e4109feb631a3f35e952a64ec14b5a2e76cb4c5da80096bd2240f1aeda852e68`.

````lua
-- SOPDarkPlates (Tab, SOP Test v452, Oct 23 2026, task 4bf8c332): LOOK ONLY. the owner 1:59 PM "visually improve UIs".
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1 10:56 PM: every GUI gets "the same design color scheme and methods from
-- Shop GUI"): the dark-plate look is retired. This script now puts the round's kill-feed toasts and the lobby "ROUND LIVE" strip in
-- the SHOP look instead: the Shop's white face (a soft tint of the toast's own badge colour: red knock-off, blue water, gold gift),
-- the Shop's thick ink outline, navy FredokaOne text and a top gloss; the strip becomes a gold candy pill with white ink-outlined
-- text like the Shop's cards. (The script keeps its old name so nothing that refers to it breaks.)
-- RoundUILocalScript is not edited and still decides every text, colour state and timing; this only re-skins each one once, by name.
-- ROLLBACK: StarterPlayer.StarterPlayerScripts.SOPDarkPlates.Disabled = true (next join) - the RoundUI's own white look stays.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(21, 19, 31)     -- the Shop's outline ink (#15131F)
local NAVY = Color3.fromRGB(27, 31, 59)    -- the Shop's number navy on white (#1B1F3B)
local BOX_B = Color3.fromRGB(243, 245, 250)
local function hex(s) return Color3.fromHex(s) end
local GOLD3 = { hex("FFD43B"), hex("FFAE1F"), hex("FF8A0A") } -- ShopView PASS_LOOK gold

local function firstOf(o, cls) for _, c in ipairs(o:GetChildren()) do if c:IsA(cls) then return c end end return nil end
local function seq3(t) return ColorSequence.new({ ColorSequenceKeypoint.new(0, t[1]), ColorSequenceKeypoint.new(0.55, t[2]), ColorSequenceKeypoint.new(1, t[3]) }) end
local function borders(f, thick)
	for _, c in ipairs(f:GetChildren()) do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then c.Color = INK c.Transparency = 0 c.Thickness = math.max(c.Thickness, thick) end
	end
end
local function gloss(f, z)
	if f:FindFirstChild("SopGloss") then return end
	local g = Instance.new("Frame") g.Name = "SopGloss" g.BorderSizePixel = 0 g.BackgroundColor3 = WHITE g.BackgroundTransparency = 0
	g.Size = UDim2.new(1, 0, 0.5, 0) g.ZIndex = z g.Active = false
	local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0, 12) cr.Parent = g
	local gr = Instance.new("UIGradient") gr.Rotation = 90
	gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }) gr.Parent = g
	g.Parent = f
end
local function shopFace(f, tint)
	f.BackgroundColor3 = WHITE
	local g = firstOf(f, "UIGradient")
	if not g then g = Instance.new("UIGradient") g.Parent = f end
	g.Rotation = 90
	g.Color = ColorSequence.new(WHITE, tint and WHITE:Lerp(tint, 0.2) or BOX_B)
end
local function navyText(l)
	l.Font = Enum.Font.FredokaOne
	if l.TextColor3.R + l.TextColor3.G + l.TextColor3.B > 2.4 or l.TextColor3.R + l.TextColor3.G + l.TextColor3.B < 0.6 then l.TextColor3 = NAVY end
	for _, c in ipairs(l:GetChildren()) do if c:IsA("UIStroke") then c.Color = WHITE c.Transparency = 0 end end
end
local function skinToast(t)
	if t:GetAttribute("SopShop") then return end
	t:SetAttribute("SopShop", true)
	local badge
	for _, c in ipairs(t:GetChildren()) do if c:IsA("Frame") and c.Name ~= "Slash" and c.Size.X.Offset == 34 then badge = c end end
	local col = badge and badge.BackgroundColor3 or Color3.fromRGB(255, 55, 80)
	shopFace(t, col)
	borders(t, 3.5)
	gloss(t, 31)
	for _, c in ipairs(t:GetChildren()) do if c:IsA("TextLabel") then navyText(c) end end
	if badge then borders(badge, 2.5) end
	local old = t:FindFirstChild("SopAccent") if old then old:Destroy() end -- the dark look's accent bar
end
local function skinStrip(s)
	if s:GetAttribute("SopShop") then return end
	s:SetAttribute("SopShop", true)
	s.BackgroundColor3 = WHITE
	local g = firstOf(s, "UIGradient")
	if not g then g = Instance.new("UIGradient") g.Parent = s end
	g.Rotation = 90
	g.Color = seq3(GOLD3)
	borders(s, 3)
	gloss(s, s.ZIndex)
	for _, c in ipairs(s:GetChildren()) do
		if c:IsA("TextLabel") then
			c.Font = Enum.Font.FredokaOne
			c.TextColor3 = WHITE
			c.ZIndex = math.max(c.ZIndex, s.ZIndex + 1)
			local st = firstOf(c, "UIStroke")
			if not st then st = Instance.new("UIStroke") st.Parent = c end
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual st.Color = INK st.Thickness = 2.2 st.Transparency = 0
		end
	end
end
local function consider(d)
	if not d:IsA("Frame") then return end
	if d.Name == "KillToast" then task.defer(function() task.defer(function() if d.Parent then pcall(skinToast, d) end end) end)
	elseif d.Name == "V300RoundStrip" then task.defer(function() if d.Parent then pcall(skinStrip, d) end end) end
end
local function hookGui(g)
	if g.Name ~= "RoundUI" then return end
	for _, d in ipairs(g:GetDescendants()) do consider(d) end
	g.DescendantAdded:Connect(consider)
end
for _, g in ipairs(pg:GetChildren()) do hookGui(g) end
pg.ChildAdded:Connect(hookGui)
````

## s0533-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDenyFeedback.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `17635d8416688289b32b9f610de7c10ffecb4a447c495e8139dfae8e304c6a4a`.

````lua
-- SOPDenyFeedback (StarterPlayer.StarterPlayerScripts LocalScript) - Tab, Nov 8 2026. Owner (the owner, 3:54 PM Nov 8): "do all of them".
-- DENIED-PRESS FEEDBACK for BLESSINGS. A blessing press (Q, controller Y, the phone BLESSING button, the PC ability square) that
-- the game refuses without a word now shows the white toast (ReplicatedStorage.SOPDenyToast) with the reason:
--   * not in a round           -> "blessings work in a round"   (the server ignores it; shown at most once per 3 s)
--   * before GO!               -> "round hasn't started"         (the server ignores it)
--   * frozen by Temporal Stasis -> "frozen in time"              (the server ignores it)
--   * still cooling down       -> "cooling down 3s"             (the button refuses it on its own)
--   * the cast is still running -> "already active"
-- It only LISTENS: the same UseKitAbility cooldown event the blessing buttons use, the player's own attributes, and the press
-- itself. It sends nothing to the server and changes no cooldown, rule or button. The blessing buttons' own scripts are locked
-- and untouched; reasons they already show ("No target in range!", "Too far!" ...) are left to them.
-- Not here: Seraph's Q / Y (her flight toggle) and Web Shooter's Q (click to swing) are not blessing presses.
-- ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local okK, KitAbilities = pcall(function() return require(RS:WaitForChild("KitAbilities", 20)) end)
if not okK or type(KitAbilities) ~= "table" then return end
local okD, Deny = pcall(function() return require(RS:WaitForChild("SOPDenyToast", 20)) end)
if not okD or type(Deny) ~= "table" or not Deny.show then return end
local remote = RS:WaitForChild("UseKitAbility", 30)

-- the same cooldown clock the blessing buttons keep (they set it from this event exactly like this)
local cooldownByKit = {}
if remote then
	remote.OnClientEvent:Connect(function(kitName, duration, failMsg, label)
		local key = type(kitName) == "string" and kitName or player:GetAttribute("CurrentKit")
		if key then
			cooldownByKit[key] = {
				untilTime = os.clock() + (duration or 1),
				label = (type(label) == "string" and label ~= "") and label or nil,
			}
		end
	end)
end

local F = { count = 0 }
_G.SOPDenyFeedback = F -- test handle

local function reason()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	local def = KitAbilities[kit]
	if type(def) ~= "table" then return nil end
	local name = def.name or kit
	if player:GetAttribute("InRound") ~= true then return "blessings work in a round", "lobby", name, 3 end
	if player:GetAttribute("RoundFrozen") then return "round hasn't started", "round", name end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	if type(ch:GetAttribute("ChronosStasis")) == "number" then return "frozen in time", "stasis", name end
	local state = cooldownByKit[kit]
	local left = (state and state.untilTime or 0) - os.clock()
	local cdLabel = state and state.label or nil
	if left > 0.2 then
		if cdLabel == "LOCKED" and kit == "Keyboard Warrior" then return "only mid-air on key caps", "kw-locked", name end -- v(Nov 9): DROP KEYS
		if cdLabel then return "already active", "active", name end
		return Deny.cooldownText(left), "bless-cd", name
	end
	return nil
end
local function pressed(src)
	local ok, text, key, name, gap = pcall(reason)
	if ok and text then
		F.count += 1
		F.last = { text = text, src = src, t = os.clock() }
		pcall(Deny.show, text, key, name, gap)
	end
end
local function skipKey()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	local def = KitAbilities[kit]
	if type(def) ~= "table" then return true end
	if kit == "Seraph" then return true end -- Q / Y = her flight toggle
	if def.kind == "grapple" then return true end -- Web Shooter swings on click, Q does nothing
	return false
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonY then
		if input.KeyCode == Enum.KeyCode.ButtonY then
			if GuiService.SelectedObject ~= nil then return end
			local pg = player:FindFirstChildOfClass("PlayerGui")
			local spectate = pg and pg:FindFirstChild("SpectateGUI")
			if spectate and spectate:IsA("ScreenGui") and spectate.Enabled then return end
		end
		if skipKey() then return end
		pressed("key")
	end
end)

-- the on-screen blessing buttons (phone BLESSING button, PC ability square): listen to their presses, never change them
local hooked = setmetatable({}, { __mode = "k" })
local function hook(b)
	if hooked[b] or not b:IsA("GuiButton") then return end
	if b.Name ~= "BlessingButton" and b.Name ~= "AbilityBtn" then return end
	local sg = b:FindFirstAncestorOfClass("ScreenGui")
	if not sg or (sg.Name ~= "SOPActionHUD" and sg.Name ~= "KitAbilityUI") then return end
	hooked[b] = true
	b.Activated:Connect(function()
		pressed("button")
	end)
end
local pg = player:WaitForChild("PlayerGui", 30)
if pg then
	pg.DescendantAdded:Connect(function(d) if d:IsA("GuiButton") then task.defer(hook, d) end end)
	for _, d in ipairs(pg:GetDescendants()) do if d:IsA("GuiButton") then hook(d) end end
end
````

## s0534-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDiscordLobbyAccents.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7cb16837a3b7fe5cc29cbf7a6ebdaa7de8b6a617e0635d071d5de199c81e4688`.

````lua
-- Selected RoVFX rock source, client-only decoration. Existing lobby is not edited.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local ContentProvider = game:GetService("ContentProvider")
local player = Players.LocalPlayer
local assets = RS:WaitForChild("SOPDiscordNatureAssets", 20)
if not player or not assets then return end
local hub = Workspace:WaitForChild("LobbyHub", 30)
local platform = hub and hub:WaitForChild("MainPlatform", 20)
if not platform or not platform:IsA("BasePart") then return end
local previous = Workspace:FindFirstChild("SOPDiscordLobbyAccents")
if previous then previous:Destroy() end
local model = Instance.new("Model")
model.Name = "SOPDiscordLobbyAccents"
local loaded = false
local function visible()
 return loaded and not player:GetAttribute("InRound") and player:GetAttribute("LowDetailMode") ~= true and player:GetAttribute("DisableVisualEffects") ~= true
end
local function refresh()
 model.Parent = visible() and Workspace or nil
end
-- West-side quiet corners. North-east obby entry, south-east spin, paths and screens stay clear.
for i, offset in ipairs({Vector3.new(-43,0,-36),Vector3.new(-43,0,36)}) do
 local src = assets:FindFirstChild("LobbyRock"..i)
 if src and src:IsA("MeshPart") then
  local p = src:Clone()
  p.CFrame = platform.CFrame * CFrame.new(offset.X,platform.Size.Y/2+p.Size.Y/2-0.06,offset.Z) * CFrame.Angles(0,math.rad(i==1 and 25 or -40),0)
  p.Anchored = true
  p.CanCollide = false
  p.CanTouch = false
  p.CanQuery = false
  p.CastShadow = false
  p.Parent = model
 end
end
-- No engine fallback cuboids when a mesh/texture cannot load.
task.spawn(function()
 local failed = false
 local ok = pcall(function()
  ContentProvider:PreloadAsync(model:GetDescendants(),function(_,status)
   if status ~= Enum.AssetFetchStatus.Success then failed = true end
  end)
 end)
 loaded = ok and not failed
 refresh()
end)
for _,attr in ipairs({"InRound","LowDetailMode","DisableVisualEffects"}) do player:GetAttributeChangedSignal(attr):Connect(refresh) end
script.Destroying:Connect(function() model:Destroy() end)
````

## s0535-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDistanceFogNov15.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d0f17b96626c165b0c09f7fac942d59bf6f454501ef1dfcce5b8f0acb58e2316`.

````lua
-- Clear playable arena, native distance fog beyond its far boundary.
-- Camera-depth fog approximates the square's far edge; this is not a spatial fog volume.
local Lighting=game:GetService("Lighting")
local RunService=game:GetService("RunService")
local Players=game:GetService("Players")
local Range=require(script:WaitForChild("FogRange"))
local player=Players.LocalPlayer
local parked=Instance.new("Folder");parked.Name="SOPDistanceFogParkedAtmosphere";parked.Parent=script
local function park(o)if o:IsA("Atmosphere")then o.Parent=parked end end
for _,o in ipairs(Lighting:GetChildren())do park(o)end
Lighting.ChildAdded:Connect(park)
local function inCutscene()
 local gui=player:FindFirstChildOfClass("PlayerGui")
 if not gui then return false end
 for _,n in ipairs({"SOPBlessingCutscene","SOPRollCutscene"})do
  local g=gui:FindFirstChild(n)
  if g and g:IsA("ScreenGui") and g.Enabled then return true end
 end
 return false
end
local elapsed=0
RunService.RenderStepped:Connect(function(dt)
 elapsed+=dt;if elapsed<.1 then return end;elapsed=0
 local cam=workspace.CurrentCamera
 if not cam or not Range.inWorld(cam.CFrame) or inCutscene() then return end
 local first,last=Range.range(cam.CFrame)
 if math.abs(Lighting.FogStart-first)>1 then Lighting.FogStart=first end
 if math.abs(Lighting.FogEnd-last)>1 then Lighting.FogEnd=last end
 local color=Color3.fromRGB(198,222,244)
 if Lighting.FogColor~=color then Lighting.FogColor=color end
end)
````

## s0536-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDistanceFogNov15/FogRange.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d5cc98110e166ed1a28c636bc7de95d2b3543efa26a8ee8521db6bdd0a247f3a`.

````lua
local M = {}
-- Geometry read from the existing red barrier: x -155..555, z -355..355, top 450.
-- These ranges are for the visual clear area only. They never change collisions or hazards.
local boxes = {
 {Vector3.new(-155,-4,-355),Vector3.new(555,450,355)},
 {Vector3.new(134,475,-66),Vector3.new(266,736,66)}, -- lobby walls and occupants
}
function M.range(camera)
 local start=80
 for _,box in ipairs(boxes) do
  for _,x in ipairs({box[1].X,box[2].X})do
   for _,y in ipairs({box[1].Y,box[2].Y})do
    for _,z in ipairs({box[1].Z,box[2].Z})do
     local depth=(Vector3.new(x,y,z)-camera.Position):Dot(camera.LookVector)
     start=math.max(start,depth+12)
    end
   end
  end
 end
 return start,start+220
end
function M.inWorld(camera)
 return (camera.Position-Vector3.new(200,220,0)).Magnitude<2200
end
return M
````

## s0537-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPDistantWaterNov15.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `648200e7df0881ed4404e820df4b92db2308ae3811171a6ad07bee33ca5912b9`.

````lua
-- Native water remains visible inside the arena. Only the far, non-playable horizon is a flat fill.
-- No Glass layers, collision, touch, queries, shadow, remotes, terrain writes or per-frame movement.
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local enabled = RS:WaitForChild("ArenaLookNov10", 15)
local v2 = RS:WaitForChild("ArenaLookNov10b", 15)
if not (enabled and enabled.Value and v2 and v2.Value) then return end
local CX, CZ, INNER, NATIVE_FAR, FAR = 200, 0, 360, 2048, 6784
local folder = Instance.new("Folder")
folder.Name = "SOPDistantWaterNov15"
local parts = {}
local function ring(inner, outer, floodOnly)
 local tiles = {}
 for _,s in ipairs({{-outer,outer,inner,outer},{-outer,outer,-outer,-inner},{inner,outer,-inner,inner},{-outer,-inner,-inner,inner}}) do
  local nx=math.ceil((s[2]-s[1])/2048)
  local nz=math.ceil((s[4]-s[3])/2048)
  for i=0,nx-1 do for j=0,nz-1 do
   local x0=s[1]+(s[2]-s[1])*i/nx
   local x1=s[1]+(s[2]-s[1])*(i+1)/nx
   local z0=s[3]+(s[4]-s[3])*j/nz
   local z1=s[3]+(s[4]-s[3])*(j+1)/nz
   tiles[#tiles+1]={(x0+x1)/2,(z0+z1)/2,x1-x0,z1-z0}
  end end
 end
 for _,s in ipairs(tiles) do
  local p=Instance.new("Part")
  p.Name=floodOnly and "FloodHorizon" or "FarHorizon"
  p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
  p.Material=Enum.Material.SmoothPlastic; p.Reflectance=0
  p.Size=Vector3.new(s[3],.2,s[4]); p.CFrame=CFrame.new(CX+s[1],-.12,CZ+s[2])
  p.Transparency=floodOnly and 1 or 0
  p.Color=Workspace.Terrain.WaterColor
  p.Parent=folder
  table.insert(parts,{part=p,floodOnly=floodOnly,x=CX+s[1],z=CZ+s[2]})
 end
end
ring(INNER,NATIVE_FAR,true)
ring(NATIVE_FAR,FAR,false)
folder.Parent=Workspace
local function recolor()
 for _,e in ipairs(parts) do e.part.Color=Workspace.Terrain.WaterColor end
end
Workspace.Terrain:GetPropertyChangedSignal("WaterColor"):Connect(recolor)
local rings={}; local pending=false; local lastY=nil
local function refresh()
 pending=false
 local top=0
 for p in pairs(rings) do
  if p.Parent then top=math.max(top,p.Position.Y+p.Size.Y/2) else rings[p]=nil end
 end
 -- Match WaterTerrain's grid, never the continuously moving kill plane.
 local y=math.max(0,math.floor(top/4+.5)*4)
 if y==lastY then return end
 lastY=y
 for _,e in ipairs(parts) do
  e.part.CFrame=CFrame.new(e.x,y-.12,e.z)
  e.part.Transparency=e.floodOnly and (y>0 and 0 or 1) or 0
 end
end
local function queue() if not pending then pending=true;task.defer(refresh) end end
local function hook(p)
 if rings[p] or not p:IsA("BasePart") or p.Name~="RisingWaterRing" then return end
 rings[p]=true
 p:GetPropertyChangedSignal("CFrame"):Connect(queue)
 p:GetPropertyChangedSignal("Size"):Connect(queue)
 p.AncestryChanged:Connect(queue)
 queue()
end
local function watch(holder)
 for _,p in ipairs(holder:GetChildren()) do hook(p) end
 holder.ChildAdded:Connect(hook)
end
watch(Workspace)
local arena=Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena",30)
if arena then watch(arena) end
queue()
````
