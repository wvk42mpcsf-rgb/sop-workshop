-- BotChat (assistant, v64, Oct 10 2026): bots type like real kids — short, lowercase, sometimes typos — and their
-- messages look like players' (chat window line with a coloured name + a bubble over the head, via TextChatService on
-- each client, StarterPlayerScripts.BotChatClient). Only lines from the fixed lists below (nothing generated live).
-- v961 (assistant, Nov 10 2026, the owner: "make the bots chat more ... like a real human"): MORE chat, still rate-limited:
--   * bigger fixed lists + new moments: chatter while alive, while knocked out (spectating), in the lobby after a round,
--     blessing talk ("i got flash lets gooo", "i need chronos so bad"), "who has chronos" when a real player brings a
--     Mythical/Celestial blessing into the round, and short keyword replies to real players' chat ("ya", "lol", "hi").
--   * limits: at most ONE bot line every 6-10 s server-wide (random gap), each bot at most once every 25-45 s, keyword
--     replies at most once per 12 s and only sometimes (never to every message).
--   * safety: fixed family-friendly lists only, a player's message is only keyword-matched (never repeated or echoed);
--     nothing asks for personal info, nothing about Robux / trades / links; "are you a bot" gets silence or "lol" (never
--     "im not a bot"). Bots have no blessing, so blessing lines only ever talk about rolling / wanting one.
-- Tune: LINES / CHANCE / REPLY below; GAP_MIN/GAP_MAX (server-wide), BOT_MIN/BOT_MAX (per bot), CHATTER_MIN/MAX (how
-- often the chatter loop tries a line), REPLY_GAP. BotChat.ENABLED = false silences all bot chat.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local BotChat = {}
local rng = Random.new()
local function rand(a, b) return a + rng:NextNumber() * (b - a) end
local function chance(p) return rng:NextNumber() < p end
local function pickOne(list) return list[rng:NextInteger(1, #list)] end

local remote = RS:FindFirstChild("BotChatMessage")
if not remote then remote = Instance.new("RemoteEvent") remote.Name = "BotChatMessage" remote.Parent = RS end

BotChat.ENABLED = true
-- v(Nov 11 polish): stale item lines -> items that are in the game now (false = drop the line). Used only while RS.PolishNov11 is true.
BotChat.STALE = { ["i keep getting the freeze ray"] = "i keep getting the pillow lol", ["black hole bomb is so op"] = "squeaky hammer is so op",
	["why do i keep getting banana peel"] = "why do i keep getting soap", ["frying pan is so funny"] = "the boxing glove is so funny",
	["jetpack pls"] = "rocket sneakers pls", ["i got a jetpack"] = "i got snowballs" }

-- blessing names the way kids type them ({B} in a line). "got" lines use the commoner ones, "want" lines the rare ones.
BotChat.B_GOT = { "flash", "tank", "kangaroo", "swimmer", "hot potato", "sloth", "phantom", "web shooter", "builderman",
	"flash", "tank", "kangaroo", "swimmer", "sloth", "phoenix", "keyboard warrior" }
BotChat.B_WANT = { "chronos", "seraph", "infinity", "necromancer", "berserker", "phoenix", "keyboard warrior", "phantom",
	"chronos", "seraph" }
BotChat.RARE_KITS = { Berserker = true, Infinity = true, Necromancer = true, Seraph = true, Chronos = true }

BotChat.LINES = {
	start = { "gl", "gl everyone", "lets go", "lets gooo", "ok", "here we go", "gl hf", "hi", "yo", "this map again lol",
		"pls dont target me", "im winning this one", "ready", "ok lets go", "glgl", "ight", "hii", "who wants to team",
		"team?", "dont push me pls", "gl guys", "im so winning", "ok focus", "lets gooo", "gl all", "hiii",
		"this round is mine", "wait im not ready", "ok ok", "gl ppl" },
	hit = { "bruh", "WHY", "hey", "stop", "bro", "ow", "rude", "who did that", "again??", "noo", "pls", "bro stop",
		"bruhh", "wow ok", "hey!!", "why me", "ok who", "dude", "stoppp", "BRO", "nooo stop", "wow", "hey thats mean",
		"i almost fell", "that was close", "omg", "why is everyone on me" },
	knock = { "lol", "ez", "oops", "sorry lol", "byee", "lol bye", "gotcha", "hehe", "lol sorry", "oop", "got em",
		"bye bye", "yesss", "oops my bad", "hehe sorry", "lets go", "bye", "LOL" },
	fall = { "noooo", "lag", "LAG", "bruh", "nooo why", "i lagged", "rip", "rip me", "not fair", "how", "noo",
		"bruh moment", "i was lagging", "ugh", "nooooo", "whyy", "bruhhh", "my wifi", "that was lag", "NOOO",
		"i slipped", "lag lag lag", "how did i fall", "i didnt even move", "i hate water", "oof", "wow ok", "ugh lag" },
	win = { "gg", "ggs", "gg wp", "lets goo", "yesss", "gg everyone", "gg ez", "ez", "LETS GO", "yay", "ggg", "gg!!",
		"gg ez", "i won lol", "lets gooo", "ez win", "gg guys", "YESSS" },
	otherwin = { "gg", "ggs", "gg wp", "gg", "nice", "ggs that was close", "gg lol", "gg next round", "gg", "wp",
		"gg", "ggs", "gg i almost won", "next round im winning", "gg wp", "nice one", "ggg" },
	idle = { "this game is fun", "anyone else lagging", "my wifi is so bad", "lol", "what items do u guys have",
		"i keep getting the freeze ray", "black hole bomb is so op", "how do u use the hover board", "brb",
		"im bored", "who is winning", "water rising soon", "i need a shield", "this is fun", "lol this game", "hmm",
		"i almost fell lol", "ok im scared of the edge", "this game fire", "anyone wanna 1v1", "who wants to team",
		"i got nothing good", "why do i keep getting banana peel", "frying pan is so funny", "jetpack pls",
		"im on the middle pillar", "dont come here", "lol", "ya", "wait what", "lets team", "pls no", "im staying here",
		"bro", "the water is coming", "omg the water", "how do u get items", "any good items", "i got a jetpack",
		"i love this game", "this map is cool", "hello", "lol im so bad" },
	out = { "im out lol", "spectating", "gl to whoever is left", "who is still alive", "i got out so fast", "next round",
		"bruh i was doing so good", "this is so boring to watch", "who do u think wins", "go go go", "lol",
		"i need a better blessing", "rolling after this", "brb rolling", "ugh", "watching now", "omg so close" },
	lobby = { "gg", "that was fun", "again", "one more round", "anyone wanna 1v1", "this game fire", "rolling rn",
		"who wants to team next round", "my luck is so bad", "brb", "lol", "how many rolls do u have", "ok next round",
		"im getting better", "lets go again", "that round was crazy", "i need more coins", "afk 1 sec", "back" },
	roll = { "i got {B} lets gooo", "lets gooo i got {B}", "finally got {B}", "rolled {B} again bruh", "i got {B} lol",
		"just got {B}", "{B} is so good", "ok {B} isnt bad" },
	want = { "i need {B} so bad", "anyone got {B}", "how do i get {B}", "{B} is so rare", "i want {B}",
		"one day ill get {B}", "has anyone rolled {B}" },
	rare = { "who has {B}", "{B} no way", "omg someone has {B}", "bro has {B}", "{B}??", "wait who got {B}" },
}
BotChat.CHANCE = { start = 0.35, hit = 0.22, knock = 0.4, fall = 0.55, win = 0.9, otherwin = 0.45, idle = 1, out = 1,
	lobby = 1, roll = 1, want = 1, rare = 0.4 }

-- keyword replies to real players (checked in order; first match wins). p = chance a bot answers at all.
-- lines = nil means "say nothing".
BotChat.REPLY = {
	{ keys = { "are you a bot", "are u a bot", "r u a bot", "ur a bot", "you a bot", "u a bot", "bots", "bot", "npc", "robot" },
		p = 0.3, lines = { "lol", "lol", "lol?" }, exact = true },
	{ keys = { "robux", "trade", "free", "http", "www", ".com", "discord", "age", "how old", "where do you live", "where u live",
		"snap", "insta", "tiktok", "number", "address", "school", "real name", "passcode" }, p = 0, lines = nil }, -- never touched
	{ keys = { "hi", "hii", "hello", "hey", "yo", "sup", "hiii" }, p = 0.35, lines = { "hi", "hii", "yo", "hey", "hello", "hiii" }, start = true },
	{ keys = { "gg", "ggs" }, p = 0.4, lines = { "gg", "ggs", "gg wp" } },
	{ keys = { "lag", "laggy", "lagging" }, p = 0.35, lines = { "ya lag", "same", "fr", "ya", "so laggy" } },
	{ keys = { "1v1" }, p = 0.25, lines = { "no lol", "maybe", "later", "ok", "nah" } },
	{ keys = { "team", "teams", "teaming" }, p = 0.25, lines = { "ok", "sure", "no lol", "ya", "ok team" } },
	{ keys = { "ez" }, p = 0.25, lines = { "not ez", "lol", "ok", "bruh" } },
	{ keys = { "noob" }, p = 0.2, lines = { "no u", "lol", "ur the noob", "bruh" } },
	{ keys = { "lol", "lmao", "xd", "haha" }, p = 0.15, lines = { "lol", "lol", "lmao", "xd" } },
	{ keys = { "what blessing", "wat blessing", "which blessing", "best blessing" }, p = 0.3, lines = { "{G}", "i got {G}", "{W} is the best" } },
	{ keys = { "ya", "yes", "yea", "yeah", "true", "fr" }, p = 0.1, lines = { "ya", "fr", "true" } },
}
BotChat.REPLY_GAP = 12

local roster = {}      -- [model] = { user, display, nextOk }
BotChat.GAP_MIN, BotChat.GAP_MAX = 6, 10     -- server-wide: at most one bot line per 6-10 s
BotChat.BOT_MIN, BotChat.BOT_MAX = 25, 45    -- each bot: at most one line per 25-45 s
BotChat.CHATTER_MIN, BotChat.CHATTER_MAX = 8, 16 -- the chatter loop tries an unprompted line this often
BotChat.MIN_GAP, BotChat.MAX_GAP = BotChat.BOT_MIN, BotChat.BOT_MAX -- (old names, kept)
local globalNext = 0
local lastReply = -math.huge
local roundOverAt = nil      -- os.clock() of the last RoundOver (nil while a round is running)
local lastRegister = -math.huge
BotChat._sent = {}           -- recent sends (time, user, text) for tests / the live check; trimmed to 40

local function now() return os.clock() end

-- a new round's bots are registering
function BotChat.register(model)
	local t = now()
	local newRound = (roundOverAt ~= nil) or (t - lastRegister > 30)
	lastRegister = t
	-- v277: forget bots from an earlier round (destroyed by clearBots) so they can't "say gg" at the next win
	for m in pairs(roster) do
		if m ~= model and not m.Parent then roster[m] = nil end
	end
	roundOverAt = nil
	local old = roster[model]
	roster[model] = {
		user = model:GetAttribute("BotName") or model.Name,
		display = model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name,
		nextOk = math.max(old and old.nextOk or 0, t + rand(2, 8)), -- a brain restart never resets the per-bot gap
	}
	if newRound then
		-- v961: a real player brought a Mythical/Celestial blessing into this round? one bot may notice
		task.delay(rand(5, 10), function() pcall(BotChat.noticeRareKits) end)
	end
end

-- small human mistakes now and then: a doubled or missing letter
function BotChat.typo(s)
	if #s < 4 or s:find("{") or rng:NextNumber() > 0.12 then return s end -- never inside a {B} name
	local i = rng:NextInteger(2, #s - 1)
	if s:sub(i, i) == " " or s:sub(i, i) == "{" or s:sub(i, i) == "}" then return s end
	if chance(0.5) then return s:sub(1, i) .. s:sub(i, i) .. s:sub(i + 1) end
	return s:sub(1, i - 1) .. s:sub(i + 1)
end

function BotChat.fill(s, b)
	s = s:gsub("{B}", b or pickOne(BotChat.B_GOT))
	s = s:gsub("{G}", pickOne(BotChat.B_GOT))
	s = s:gsub("{W}", pickOne(BotChat.B_WANT))
	return s
end

local function globalOk(t) return t >= globalNext end
BotChat._globalOk = function() return globalOk(now()) end

local function send(model, r, text)
	local t = now()
	r.nextOk = t + rand(BotChat.BOT_MIN, BotChat.BOT_MAX)
	globalNext = t + rand(BotChat.GAP_MIN, BotChat.GAP_MAX)
	do local pv = RS:FindFirstChild("PolishNov11") if pv and pv.Value == true then -- v(Nov 11 polish): calmer chat (real client: the chat box was never empty, ~7 bot lines a minute) -> about 3 a minute, each bot once per 45-80 s
		r.nextOk = t + rand(45, 80) globalNext = t + rand(13, 24) end end
	table.insert(BotChat._sent, { t = t, user = r.user, text = text, tmpl = BotChat._lastTmpl })
	BotChat._lastTmpl = nil
	if #BotChat._sent > 40 then table.remove(BotChat._sent, 1) end
	local delay = rand(0.6, 1.8) + #text * rand(0.05, 0.12) -- reading + typing time
	task.delay(delay, function()
		pcall(function() -- v68
			local head = model.Parent and model:FindFirstChild("Head") or nil
			remote:FireAllClients(head, r.user, r.display, text)
		end)
	end)
	return text
end

-- returns the line it will send (after a typing delay) or nil. `fillWith` = blessing name for {B}.
function BotChat.event(model, kind, force, fillWith)
	if not BotChat.ENABLED then return nil end
	local r = roster[model]
	if not r then return nil end
	local t = now()
	if t < r.nextOk then return nil end
	if not force and not chance(BotChat.CHANCE[kind] or 0) then return nil end
	if not globalOk(t) then return nil end
	local list = BotChat.LINES[kind]
	do -- v(Nov 11 polish): idle lines named items that are no longer in the game (freeze ray, black hole bomb, banana peel, frying pan, jetpack)
		local pv = RS:FindFirstChild("PolishNov11")
		if list and pv and pv.Value == true and BotChat.STALE then
			local ok = {} for _, l in ipairs(list) do local rep = BotChat.STALE[l] if rep ~= false then table.insert(ok, rep or l) end end list = ok
		end
	end
	if not list or #list == 0 then return nil end
	local pickT = pickOne(list)
	do -- v(Nov 11 polish, repeats): real client showed two bots typing the same line back to back ("who is winning" twice). Skip a
		-- line any bot used in the last 8 lines server-wide (tries 6 times, then stays quiet rather than repeat). PolishNov11 = false: as before.
		local pv = RS:FindFirstChild("PolishNov11")
		if pv and pv.Value == true then
			local recent = {}
			for i = math.max(1, #BotChat._sent - 7), #BotChat._sent do local e = BotChat._sent[i] if e and e.tmpl then recent[e.tmpl] = true end end
			local tries = 0
			while recent[pickT] and tries < 6 do pickT = pickOne(list) tries += 1 end
			if recent[pickT] then return nil end
			BotChat._lastTmpl = pickT
		end
	end
	local line = BotChat.typo(pickT) -- typo on the template, so a blessing name is never misspelt
	if kind == "want" then line = BotChat.fill(line, fillWith or pickOne(BotChat.B_WANT)) else line = BotChat.fill(line, fillWith) end
	return send(model, r, line)
end

local function readyBots(filter)
	local t, out = now(), {}
	for m, r in pairs(roster) do
		if t >= r.nextOk and (not filter or filter(m)) then table.insert(out, m) end
	end
	return out
end
local function alive(m)
	if not m.Parent then return false end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end
BotChat._alive = alive

-- v961: one unprompted line now and then: alive bots chatter, knocked-out ones talk like spectators, and after the round
-- (until the next one starts, max 45 s) they hang out in "the lobby"; sometimes about blessings.
function BotChat.chatter()
	if not BotChat.ENABLED or not globalOk(now()) then return nil end
	if #Players:GetPlayers() == 0 then return nil end -- nobody to read it
	local t = now()
	local inLobby = roundOverAt ~= nil
	if inLobby and t - roundOverAt > 45 then return nil end
	local ready = readyBots()
	if #ready == 0 then return nil end
	local m = pickOne(ready)
	local kind
	if inLobby then kind = chance(0.35) and (chance(0.6) and "roll" or "want") or "lobby"
	elseif alive(m) then kind = chance(0.12) and (chance(0.5) and "roll" or "want") or "idle"
	else kind = chance(0.25) and (chance(0.5) and "roll" or "want") or "out" end
	return BotChat.event(m, kind, true)
end

function BotChat.noticeRareKits()
	for _, p in ipairs(Players:GetPlayers()) do
		local k = p:GetAttribute("CurrentKit") or p:GetAttribute("ActiveKit")
		if type(k) == "string" and BotChat.RARE_KITS[k] then
			local ready = readyBots(alive)
			if #ready > 0 and chance(BotChat.CHANCE.rare) then
				return BotChat.event(pickOne(ready), "rare", true, string.lower(k))
			end
			return nil
		end
	end
	return nil
end

-- v961: keyword replies to a real player's message (only keyword-matched; their words are never repeated)
local function hasWord(msg, key)
	if key:find(" ") or key:find("%.") or key:find("%d") then return msg:find(key, 1, true) ~= nil end
	for w in msg:gmatch("[%w]+") do if w == key then return true end end
	return false
end
BotChat._hasWord = hasWord
function BotChat.replyTo(message)
	if not BotChat.ENABLED or type(message) ~= "string" then return nil end
	local msg = string.lower(message)
	if msg:sub(1, 1) == "/" or #msg > 200 then return nil end
	local t = now()
	for _, rule in ipairs(BotChat.REPLY) do
		for _, k in ipairs(rule.keys) do
			if hasWord(msg, k) then
				if not rule.lines or rule.p <= 0 then return nil end
				if t - lastReply < BotChat.REPLY_GAP or not globalOk(t) or not chance(rule.p) then return nil end
				local ready = readyBots(function(m) return roundOverAt ~= nil or alive(m) or chance(0.5) end)
				if #ready == 0 then return nil end
				local m = pickOne(ready)
				local r = roster[m]
				lastReply = t
				local line = pickOne(rule.lines)
				if not rule.exact then line = BotChat.typo(line) end
				return send(m, r, BotChat.fill(line))
			end
		end
	end
	return nil
end

local function hookPlayer(p)
	p.Chatted:Connect(function(message)
		task.delay(rand(0.8, 2.2), function() pcall(BotChat.replyTo, message) end) -- reading it first
	end)
end
for _, p in ipairs(Players:GetPlayers()) do pcall(hookPlayer, p) end
Players.PlayerAdded:Connect(function(p) pcall(hookPlayer, p) end)

task.spawn(function()
	while true do
		task.wait(rand(BotChat.CHATTER_MIN, BotChat.CHATTER_MAX))
		pcall(BotChat.chatter)
	end
end)

-- test hooks (Lune harness): reset state / fake clock offsets
function BotChat._reset()
	table.clear(roster) globalNext = 0 lastReply = -math.huge roundOverAt = nil lastRegister = -math.huge
	table.clear(BotChat._sent)
end
function BotChat._roster() return roster end
function BotChat._setRoundOver(t) roundOverAt = t end

-- round over: the winning bot may say gg; a couple of others may too (even ones already out, like real players)
local hook = SSS:FindFirstChild("BotChatEvent")
if not hook then hook = Instance.new("BindableEvent") hook.Name = "BotChatEvent" hook.Parent = SSS end
hook.Event:Connect(function(what, winnerModel)
	if what ~= "RoundOver" then return end
	roundOverAt = now()
	if winnerModel and roster[winnerModel] then BotChat.event(winnerModel, "win") end
	local others = {}
	for m in pairs(roster) do if m ~= winnerModel then table.insert(others, m) end end
	-- v961: up to 3 others, spaced past the server-wide 6-10 s gap so their "gg"s can actually land one after another
	local first = (winnerModel and roster[winnerModel]) and 10.5 or 1
	for i = 1, 3 do
		if #others == 0 then break end
		local m = table.remove(others, rng:NextInteger(1, #others))
		task.delay(first + (i - 1) * 10.5 + rand(0, 2), function() BotChat.event(m, "otherwin") end)
	end
end)

return BotChat
