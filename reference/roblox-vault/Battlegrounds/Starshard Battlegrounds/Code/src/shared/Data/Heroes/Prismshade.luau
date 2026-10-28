--!strict
-- Starter move data; behavior is implemented by the server move executor.
return {
	Id = "Prismshade",
	DisplayName = "Prismshade",
	SurgeName = "Clear Sky",
	Skills = {
		Skill1 = { Name = "Bubble", Damage = 0, Cooldown = 12, Startup = 0.12, Active = 4, Recovery = 0.2, Stun = 0, ShieldKey = "PrismBubble", Shield = 25, Hitbox = { Size = Vector3.new(1, 1, 1), Offset = CFrame.new() } },
		Skill2 = { Name = "Field Shove", Damage = 0.08, Cooldown = 9, Startup = 0.25, Active = 0.16, Recovery = 0.35, Stun = 0.5, Hitbox = { Size = Vector3.new(8, 5, 8), Offset = CFrame.new(0, 0, -4) } },
		Skill3 = { Name = "Fade", Damage = 0, Cooldown = 14, Startup = 0.12, Active = 2.0, Recovery = 0.2, Stun = 0, MobilityKey = "PrismFade", Hitbox = { Size = Vector3.new(1, 1, 1), Offset = CFrame.new() } },
		Skill4 = { Name = "Glass Cage", Damage = 0, Cooldown = 15, Startup = 0.35, Active = 1.5, Recovery = 0.35, Stun = 0, Unblockable = true, Hitbox = { Size = Vector3.new(6, 6, 6), Offset = CFrame.new(0, 0, -4) } },
	},
}
