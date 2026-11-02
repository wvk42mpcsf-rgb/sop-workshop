--!strict
-- Author: Lead Dev's Codex. TEMP client observer: real CameraType window, including frames with no Feel writes.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() or workspace:GetAttribute("R472Acceptance") ~= true then return end
local HttpService = game:GetService("HttpService")
local rows = {}
local started = os.clock()
local frame = 0
local connection: RBXScriptConnection
connection = RunService.RenderStepped:Connect(function(dt)
	frame += 1
	local camera = workspace.CurrentCamera
	if camera then
		table.insert(rows, { t = os.clock(), frame = frame, dt = dt, cameraType = camera.CameraType.Name })
	end
	if os.clock() - started >= 12 then
		connection:Disconnect()
		-- One bounded row per line; prevents the previous giant-JSON truncation.
		for _, row in rows do print("R472_CAMERA " .. HttpService:JSONEncode(row)) end
		print("R472_CAMERA_END " .. tostring(#rows))
	end
end)
