--!strict
-- Starter move data; behavior is implemented by the server move executor.
return {
	Id = "Cinderstreak",
	DisplayName = "Cinderstreak",
	SurgeName = "Wildfire",
	Skills = {
		Skill1 = { Name = "Ember Shot", Damage = 0.12, Cooldown = 7, Startup = 0.22, Active = 0.12, Recovery = 0.3, Stun = 0.38, ProjectileKey = "EmberShot", ProjectileSpec = { Speed = 125, Radius = 1.1, Lifetime = 3, MaxTargets = 1 }, Hitbox = { Size = Vector3.new(3, 3, 3), Offset = CFrame.new(0, 0, -8) } },
		Skill2 = { Name = "Blaze Dash", Damage = 0.09, Cooldown = 9, Startup = 0.18, Active = 0.25, Recovery = 0.35, Stun = 0.5, MobilityKey = "BlazeDash", Hitbox = { Size = Vector3.new(5, 5, 8), Offset = CFrame.new(0, 0, -5) } },
		Skill3 = { Name = "Flare Hover", Damage = 0, Cooldown = 10, Startup = 0.15, Active = 2.4, Recovery = 0.2, Stun = 0, MobilityKey = "FlareHover", Hitbox = { Size = Vector3.new(1, 1, 1), Offset = CFrame.new() } },
		Skill4 = { Name = "Comet Dive", Damage = 0.13, Cooldown = 13, Startup = 0.42, Active = 0.2, Recovery = 0.42, Stun = 0.72, Hitbox = { Size = Vector3.new(7, 5, 7), Offset = CFrame.new(0, -1, -2) } },
	},
}
