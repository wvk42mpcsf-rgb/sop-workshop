-- Neo (assistant, Nov 3 2026, cutscenes v2; v5 adds custom art sprites + image titles with a typing wipe): the shared 2D cutscene ENGINE + the Anime-Adventures-style REVEAL for the Legendary+ blessing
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
-- v5 (assistant, Nov 3 2026, task cb62ee81): custom painted VFX sprites + baked-font title images, one matched art family per cutscene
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
-- V6BEGIN (assistant, Nov 3 2026, task 742d8905): clean flat/cel vector sprites + font title images, one family per cutscene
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
