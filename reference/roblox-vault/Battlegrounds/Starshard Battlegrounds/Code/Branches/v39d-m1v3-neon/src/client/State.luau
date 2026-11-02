--!strict
-- Client-side state shared by controllers and UI: tiny observable values (pattern from Finfathom).
-- Nothing here is trusted by the server; it mirrors what the server sent plus local UI state.

export type Value<T> = {
	get: (self: Value<T>) -> T,
	set: (self: Value<T>, value: T) -> (),
	observe: (self: Value<T>, listener: (T) -> ()) -> () -> (),
}

type ValueImpl<T> = Value<T> & {
	_value: T,
	_listeners: { (T) -> () },
}

local function value<T>(initial: T): Value<T>
	local self = {
		_value = initial,
		_listeners = {},
	} :: ValueImpl<T>

	function self.get(this: Value<T>): T
		return (this :: ValueImpl<T>)._value
	end

	function self.set(this: Value<T>, new: T)
		local impl = this :: ValueImpl<T>
		if impl._value == new and type(new) ~= "table" then
			return
		end
		impl._value = new
		for _, listener in table.clone(impl._listeners) do
			task.spawn(listener, new)
		end
	end

	function self.observe(this: Value<T>, listener: (T) -> ()): () -> ()
		local impl = this :: ValueImpl<T>
		table.insert(impl._listeners, listener)
		task.spawn(listener, impl._value)
		return function()
			local index = table.find(impl._listeners, listener)
			if index then
				table.remove(impl._listeners, index)
			end
		end
	end

	return self
end

export type Signal<T> = {
	fire: (self: Signal<T>, value: T) -> (),
	connect: (self: Signal<T>, listener: (T) -> ()) -> (),
}

local function signal<T>(): Signal<T>
	local listeners: { (T) -> () } = {}
	local self = {} :: Signal<T>
	function self.fire(_: Signal<T>, payload: T)
		for _, listener in listeners do
			task.spawn(listener, payload)
		end
	end
	function self.connect(_: Signal<T>, listener: (T) -> ())
		table.insert(listeners, listener)
	end
	return self
end

export type Fighter = {
	Hero: string,
	Hp: number,
	Guard: number,
	Evasive: number,
	Surge: number,
	SurgeActive: boolean,
	SurgeLeft: number,
	Phase: number, -- 0 Free, 1 Blocking, 2 Attacking, 3 Stunned, 4 Ragdolled, 5 SurgeCinematic, 6 KO
	Combo: number,
	Cooldowns: { [string]: number },
	Statuses: { string },
	ReceivedAt: number,
}

export type Profile = {
	Shards: number,
	Equipped: string,
	Owned: { string },
	Kos: number,
	Bonked: number,
}

export type ShopState = { passes: { string }, skins: { string }, aura: string, koEffect: string }

export type AttackIntent = { slot: number, aim: Vector3, jump: boolean, requestId: number? }

export type Banner = { title: string, subtitle: string, color: Color3 }

local State = {
	value = value,
	signal = signal,
	fighter = value(nil :: Fighter?) :: Value<Fighter?>,
	profile = value(nil :: Profile?) :: Value<Profile?>,
	device = value("Keyboard") :: Value<string>, -- "Keyboard" | "Gamepad" | "Touch"
	selectOpen = value(false) :: Value<boolean>,
	-- R178: the server has confirmed one of this session's picks (UI/CharacterSelect sets it; it survives respawns).
	pickerConfirmed = value(false) :: Value<boolean>,
	shopOpen = value(false) :: Value<boolean>, -- only the SHOP button opens it (UI/Shop)
	settingsOpen = value(false) :: Value<boolean>, -- codex/ui-overhaul-r1: the HUD gear opens UI/Settings
	shop = value({ passes = {}, skins = {}, aura = "Hero", koEffect = "Poof" } :: ShopState) :: Value<ShopState>,
	notice = signal() :: Signal<string>,
	banner = signal() :: Signal<Banner>,
	koFeed = signal() :: Signal<{ attacker: string, victim: string }>,
	-- graphics-r1 item 8: the server confirmed a pick and the picker closed (UI/CharacterSelect fires it with the hero
	-- id; UI/HeroIntro plays the intro card). Local only.
	heroConfirmed = signal() :: Signal<string>,
	-- codex/ui-overhaul-r2: my own server-confirmed combo count (HitFx.Combo where I'm the attacker), for the HUD
	-- hit counter. Fired by Controllers/CombatFx only.
	comboHit = signal() :: Signal<number>,
	-- Local "press" feedback so buttons flash even before the server answers.
	pressed = signal() :: Signal<number>,
	-- Gap 1 (codex/predicted-pose): an attack press about to go to the server, so CombatFx can start our own pose
	-- now (Controllers/CombatFx, Shared/Logic/PredictLogic). Fired just before Net.UseMove; never sent anywhere.
	attackIntent = signal() :: Signal<AttackIntent>,
	-- codex/movement-optin gap 2: a side / back dash this client already started moving (Controllers/Motion), so
	-- CombatFx plays its pose, whoosh, FOV punch and dust on the press. Local only; never sent anywhere.
	dashIntent = signal() :: Signal<number>,
	-- R177: an attack input while the picker is open or before the server gave us a hero (UI/CharacterSelect).
	attackBlocked = signal() :: Signal<boolean>,
}

return State
