-- Minimal Vector3 for the Lune fixture runner. Roblox provides the real one.
local V = {}
V.__index = V

local function new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V)
end

function V.new(x, y, z)
	return new(x, y, z)
end

function V:Dot(o)
	return self.X * o.X + self.Y * o.Y + self.Z * o.Z
end

function V:Lerp(o, a)
	return new(self.X + (o.X - self.X) * a, self.Y + (o.Y - self.Y) * a, self.Z + (o.Z - self.Z) * a)
end

function V.__add(a, b)
	return new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end

function V.__sub(a, b)
	return new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end

function V.__mul(a, b)
	if type(a) == "number" then return new(b.X * a, b.Y * a, b.Z * a) end
	if type(b) == "number" then return new(a.X * b, a.Y * b, a.Z * b) end
	error("Vector3 mul")
end

function V.__unm(a)
	return new(-a.X, -a.Y, -a.Z)
end

function V.__index(t, k)
	if k == "Magnitude" then
		return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
	end
	if k == "Unit" then
		local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
		if m < 1e-8 then return new(0, 0, 0) end
		return new(t.X / m, t.Y / m, t.Z / m)
	end
	return V[k]
end

return V
