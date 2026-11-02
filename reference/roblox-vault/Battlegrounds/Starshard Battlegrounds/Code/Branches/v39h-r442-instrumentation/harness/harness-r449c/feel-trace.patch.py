# TEMP build-only instrumentation of Feel's two camera writes (never in the disposable tree's commits).
import sys
p=sys.argv[1]; s=open(p).read()
s=s.replace('''local function removeShake()
	local camera = workspace.CurrentCamera''','''local r449Tokens: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local r449Frame = 0
local function r449Note(stage: string, camera: Camera, before: CFrame)
	local tr = (Feel :: any).r449Trace
	if not tr or #tr >= 4000 then
		return
	end
	local tok = r449Tokens[camera]
	if not tok then
		local n = 0
		for _ in r449Tokens do
			n += 1
		end
		tok = "cam-" .. tostring(n + 1)
		r449Tokens[camera] = tok
	end
	local _, ang = before:ToObjectSpace(camera.CFrame):ToAxisAngle()
	table.insert(tr, {
		stage = stage,
		cam = tok,
		deg = math.floor(math.deg(math.abs(ang)) * 10000 + 0.5) / 10000,
		frame = r449Frame,
		age = math.floor((os.clock() - shakeStart) * 1000 + 0.5) / 1000,
		camType = camera.CameraType.Name,
	})
end
local function removeShake()
	r449Frame += 1
	local camera = workspace.CurrentCamera''',1)
s=s.replace('''		camera.CFrame = camera.CFrame * applied:Inverse()
	end''','''		local before = camera.CFrame
		camera.CFrame = camera.CFrame * applied:Inverse()
		r449Note("remove", camera, before)
	end''',1)
s=s.replace('''	camera.CFrame = camera.CFrame * applied
	written = camera.CFrame''','''	local before = camera.CFrame
	camera.CFrame = camera.CFrame * applied
	r449Note("apply", camera, before)
	written = camera.CFrame''',1)
assert s.count('r449Note(')==3, s.count('r449Note(')
open(p,'w').write(s)
