--!strict
-- Starter move data; behavior is implemented by the server move executor.
return {
	Id = "Shieldwright",
	DisplayName = "Shieldwright",
	SurgeName = "Golden Hour",
	Skills = {
		Skill1 = { Name = "Ricochet Buckler", Damage = 0.08, Cooldown = 9, Startup = 0.28, Active = 0.12, Recovery = 0.28, Stun = 0.48, ProjectileKey = "RicochetBuckler", MaxTargets = 3, ProjectileSpec = { Speed = 105, Radius = 1.4, Lifetime = 3, MaxTargets = 3, Pierce = true }, Hitbox = { Size = Vector3.new(4, 4, 4), Offset = CFrame.new(0, 0, -5) } },
		Skill2 = { Name = "Shield Charge", Damage = 0.10, Cooldown = 11, Startup = 0.32, Active = 0.24, Recovery = 0.4, Stun = 0.62, GuardBreak = true, Hitbox = { Size = Vector3.new(5, 5, 9), Offset = CFrame.new(0, 0, -5) } },
		Skill3 = { Name = "Rally Stance", Damage = 0, Cooldown = 12, Startup = 0.12, Active = 1.5, Recovery = 0.3, Stun = 0, CounterKey = "RallyStance", CounterDuration = 1.5, Hitbox = { Size = Vector3.new(1, 1, 1), Offset = CFrame.new() } },
		Skill4 = { Name = "Dawn Slam", Damage = 0.14, Cooldown = 16, Startup = 0.55, Active = 0.18, Recovery = 0.5, Stun = 0.8, Hitbox = { Size = Vector3.new(9, 4, 9), Offset = CFrame.new(0, -1, -1) } },
	},
}
