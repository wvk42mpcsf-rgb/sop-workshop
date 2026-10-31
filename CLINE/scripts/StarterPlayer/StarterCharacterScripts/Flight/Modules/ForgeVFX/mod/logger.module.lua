-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterCharacterScripts.Flight.Modules.ForgeVFX.mod.logger (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local function msg(...: string)
  return `[Forge Emit API]: {table.concat({ ... }, " ")}`
end

local logger = {}

function logger.error(...)
  error(msg(..., "\n"))
end

function logger.warn(...)
  warn(msg(...))
  warn(msg(debug.traceback("stack trace:")))
end

function logger.info(...)
  print(msg(...))
end

return logger
