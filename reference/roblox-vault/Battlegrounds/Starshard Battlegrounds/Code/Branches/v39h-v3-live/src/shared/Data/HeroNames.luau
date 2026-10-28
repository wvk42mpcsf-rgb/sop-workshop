--!strict
-- Display names, kept apart from the stable internal hero ids (used in saves, move ids, files and code).
-- Renaming a hero is a one-line change here. Names are working names after the clearance pass
-- (2026-10-22): earlier names clashed with existing comics characters and must not come back.
local HeroNames = table.freeze({
	Shield = "Shieldwright", -- names-r1 (2026-10-23): back from "Star Soldier" (a Marvel codename); id stays Shield
	Ember = "Cinderstreak",
	Stone = "Rubblefist",
	Prism = "Prismshade",
	Tenfold = "Jadewind", -- final (R034); the id stays Tenfold
	Talonix = "Talonix", -- sleek tech, panther-neutral (no owl or assassin styling)
	Ferrovane = "Ferrovane",
	Hexcharge = "Hexcharge",
	Hopscotch = "Skipstep", -- renamed 2026-10-22 ("Hopscotch" clashes with a kids' coding platform); id stays Hopscotch
	-- Roster homage pass (2026-10-23): Lead Dev-approved working names (TSB style). Name checks are in the vault
	-- note Roster/Starshard Roster Homage Plan 2026-10-23.md. Two of Jarvis's names were swapped on evidence.
	Storm = "Stormanvil", -- names-r1 (2026-10-23): was "Storm King" (a Marvel character name)
	Steel = "Steel Genius",
	Rift = "Rift Sage", -- swapped from "Mystic Master" (an existing licensed game badge / costume-pack title)
	Rune = "Rune Emperor", -- swapped from "Iron Tyrant" (an existing nickname and licensed title for the villain)
	Claw = "Wild Claw",
	Swing = "Sky Swinger",
})

return HeroNames
