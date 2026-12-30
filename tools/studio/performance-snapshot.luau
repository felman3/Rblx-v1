--[[
	Measures the running game for a few seconds on this client.

	Start a play test, then run with execute_luau, datamodel_type "Client".
	Stand where the scene is busiest. Run it again after a change and compare.
	A PC in Studio is much faster than a phone, so treat times as relative and
	counts (draw calls, triangles) as absolute.

	Returns JSON. Budgets follow Roblox's guidance for a low-end phone.
]]

local SECONDS = 4
-- 60 frames a second is 16.67 ms. A smooth game held at 60 measures up to 16.8, so allow for that.
local BUDGET = { drawCalls = 1000, triangles = 1000000, frameMs = 17.5 }

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local frames = {}
local drawCalls, triangles, shadowDraws, interfaceDraws = 0, 0, 0, 0
local startedAt = os.clock()
while os.clock() - startedAt < SECONDS do
	table.insert(frames, RunService.RenderStepped:Wait() * 1000)
	drawCalls = math.max(drawCalls, Stats.SceneDrawcallCount)
	triangles = math.max(triangles, Stats.SceneTriangleCount)
	shadowDraws = math.max(shadowDraws, Stats.ShadowsDrawcallCount)
	interfaceDraws = math.max(interfaceDraws, Stats.UI2DDrawcallCount)
end
table.sort(frames)

-- Studio gives these times in seconds.
local function milliseconds(seconds)
	return math.round(seconds * 1000 * 100) / 100
end

local function percentile(portion)
	return math.round(frames[math.max(1, math.ceil(#frames * portion))] * 100) / 100
end

local report = {
	frames = #frames,
	frameMs = { median = percentile(0.5), worst1Percent = percentile(0.99) },
	cpuRenderMs = milliseconds(Stats.RenderCPUFrameTime),
	gpuRenderMs = milliseconds(Stats.RenderGPUFrameTime),
	drawCalls = drawCalls,
	triangles = triangles,
	shadowDrawCalls = shadowDraws,
	interfaceDrawCalls = interfaceDraws,
	memoryMb = math.round(Stats:GetTotalMemoryUsageMb()),
	instances = Stats.InstanceCount,
	movingParts = Stats.MovingPrimitivesCount,
	receiveKbps = math.round(Stats.DataReceiveKbps * 10) / 10,
	sendKbps = math.round(Stats.DataSendKbps * 10) / 10,
	overBudget = {},
}
for name, limit in BUDGET do
	local value = if name == "frameMs" then report.frameMs.median else report[name]
	if value > limit then
		table.insert(report.overBudget, `{name} is {value}, budget {limit}`)
	end
end

return game:GetService("HttpService"):JSONEncode(report)
