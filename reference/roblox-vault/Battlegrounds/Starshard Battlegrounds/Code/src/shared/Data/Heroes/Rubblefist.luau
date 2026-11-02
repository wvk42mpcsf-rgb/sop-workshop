--!strict
-- Starter move data; behavior is implemented by the server move executor.
return {
	Id = "Rubblefist",
	DisplayName = "Rubblefist",
	SurgeName = "Landslide",
	Skills = {
		Skill1 = { Name = "Boulder Lob", Damage = 0.10, Cooldown = 11, Startup = 0.35, Active = 0.12, Recovery = 0.35, Stun = 0.48, ProjectileKey = "BoulderLob", ProjectileSpec = { Speed = 78, Radius = 2.1, Lifetime = 3, MaxTargets = 1 }, Hitbox = { Size = Vector3.new(4, 4, 4), Offset = CFrame.new(0, 0, -7) } },
		Skill2 = { Name = "Ground Pound", Damage = 0.11, Cooldown = 12, Startup = 0.4, Active = 0.16, Recovery = 0.42, Stun = 0.65, GuardBreak = true, Hitbox = { Size = Vector3.new(8, 4, 8), Offset = CFrame.new(0, -1, -1) } },
		Skill3 = { Name = "Rock Roll", Damage = 0.09, Cooldown = 9, Startup = 0.25, Active = 0.3, Recovery = 0.42, Stun = 0.55, Hitbox = { Size = Vector3.new(6, 5, 8), Offset = CFrame.new(0, 0, -4) } },
		Skill4 = { Name = "Big Hug", Damage = 0.13, Cooldown = 15, Startup = 0.4, Active = 0.2, Recovery = 0.5, Stun = 0.72, Grab = true, Hitbox = { Size = Vector3.new(5, 5, 5), Offset = CFrame.new(0, 0, -3) } },
	},
}
