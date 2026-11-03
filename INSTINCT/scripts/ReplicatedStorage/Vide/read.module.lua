-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.Vide.read (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local function read<T>(value: T | () -> T): T
    return if type(value) == "function" then value() else value
end

return read
