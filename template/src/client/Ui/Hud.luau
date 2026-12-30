--!strict
--[[
	The heads-up display: beacon progress, ember count, the spark button and a
	line for notices. It only draws what it is told and reports presses.
]]

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Theme = require("./Theme")

export type Hud = {
	screen: ScreenGui,
	sparkButton: TextButton,
	setBeacon: (self: Hud, level: number, energy: number, goal: number) -> (),
	setEmbers: (self: Hud, embers: number) -> (),
	setKeyHint: (self: Hud, hint: string?) -> (),
	coolDown: (self: Hud, seconds: number) -> (),
	notify: (self: Hud, message: string) -> (),
}

local Hud = {}

local function animate(target: Instance, info: TweenInfo, goal: { [string]: any })
	if GuiService.ReducedMotionEnabled then
		for property, value in goal do
			(target :: any)[property] = value
		end
		return
	end
	TweenService:Create(target, info, goal):Play()
end

local function round(target: GuiObject, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or Theme.size.radius)
	corner.Parent = target
end

local function label(name: string, size: number, font: Font, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.FontFace = font
	text.TextSize = size
	text.TextColor3 = color
	return text
end

function Hud.new(parent: Instance): Hud
	local screen = Instance.new("ScreenGui")
	screen.Name = "Hud"
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Beacon panel, top centre.
	local panel = Instance.new("Frame")
	panel.Name = "BeaconPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, Theme.size.gap)
	panel.Size = UDim2.new(0.42, 0, 0, 62)
	panel.BackgroundColor3 = Theme.color.surface
	panel.BackgroundTransparency = 0.15
	panel.Parent = screen
	round(panel)

	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(240, 62)
	limit.MaxSize = Vector2.new(420, 62)
	limit.Parent = panel

	local title = label("Title", Theme.size.body, Theme.font.title, Theme.color.text)
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(0.6, -14, 0, 22)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local amount = label("Amount", Theme.size.caption, Theme.font.body, Theme.color.textMuted)
	amount.AnchorPoint = Vector2.new(1, 0)
	amount.Position = UDim2.new(1, -14, 0, 8)
	amount.Size = UDim2.new(0.4, -14, 0, 22)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.Parent = panel

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.new(0, 14, 1, -22)
	track.Size = UDim2.new(1, -28, 0, 12)
	track.BackgroundColor3 = Theme.color.surfaceRaised
	track.Parent = panel
	round(track, 6)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.color.accent
	fill.BorderSizePixel = 0
	fill.Parent = track
	round(fill, 6)

	-- Ember count, under the panel so it never meets the leaderboard.
	local embersLabel = label("Embers", Theme.size.body, Theme.font.title, Theme.color.accent)
	embersLabel.AnchorPoint = Vector2.new(0.5, 0)
	embersLabel.Position = UDim2.new(0.5, 0, 0, Theme.size.gap + 68)
	embersLabel.Size = UDim2.fromOffset(240, 24)
	embersLabel.TextStrokeTransparency = 0.6
	embersLabel.Parent = screen

	-- Notices, clear of the crosshair area and of the button.
	local notice = label("Notice", Theme.size.title, Theme.font.title, Theme.color.text)
	notice.AnchorPoint = Vector2.new(0.5, 1)
	notice.Position = UDim2.new(0.5, 0, 1, -(Theme.size.touchTarget + 44))
	notice.Size = UDim2.new(0.9, 0, 0, 32)
	notice.TextTransparency = 1
	notice.TextStrokeTransparency = 1
	notice.Parent = screen

	-- Spark button, bottom centre: between the thumbstick and the jump button.
	local button = Instance.new("TextButton")
	button.Name = "Spark"
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -24)
	button.Size = UDim2.fromOffset(200, Theme.size.touchTarget)
	button.BackgroundColor3 = Theme.color.accent
	button.FontFace = Theme.font.title
	button.TextSize = Theme.size.title
	button.TextColor3 = Theme.color.accentText
	button.AutoButtonColor = true
	button.Parent = screen
	round(button)

	screen.Parent = parent

	local hint: string? = nil
	local noticeCount = 0

	local function refreshButtonText()
		button.Text = if hint ~= nil then `Send a spark [{hint}]` else "Send a spark"
	end
	refreshButtonText()

	local self = {}
	self.screen = screen
	self.sparkButton = button

	function self:setBeacon(level: number, energy: number, goal: number)
		title.Text = `Beacon {level}`
		amount.Text = `{energy} / {goal}`
		local portion = if goal > 0 then math.clamp(energy / goal, 0, 1) else 0
		animate(fill, Theme.time.smooth, { Size = UDim2.fromScale(portion, 1) })
	end

	function self:setEmbers(embers: number)
		embersLabel.Text = `{embers} embers`
	end

	function self:setKeyHint(newHint: string?)
		hint = newHint
		refreshButtonText()
	end

	--- Dims the button until another spark is possible.
	function self:coolDown(seconds: number)
		button.BackgroundTransparency = 0.6
		animate(button, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { BackgroundTransparency = 0 })
	end

	function self:notify(message: string)
		noticeCount += 1
		local thisNotice = noticeCount
		notice.Text = message
		animate(notice, Theme.time.quick, { TextTransparency = 0, TextStrokeTransparency = 0.5 })
		task.delay(Theme.time.noticeSeconds, function()
			-- Leave it alone if a newer notice took its place.
			if noticeCount == thisNotice then
				animate(notice, Theme.time.smooth, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end)
	end

	return self :: any
end

return table.freeze(Hud)
