--!strict
--[[
	Visual tokens. Screens read colours, sizes and timing from here and never
	hard-code them, so the whole interface can change direction in one place.
]]

return table.freeze({
	color = table.freeze({
		surface = Color3.fromRGB(28, 26, 36),
		surfaceRaised = Color3.fromRGB(46, 42, 58),
		text = Color3.fromRGB(250, 244, 232),
		textMuted = Color3.fromRGB(196, 188, 204),
		accent = Color3.fromRGB(255, 178, 92),
		accentText = Color3.fromRGB(43, 26, 12),
		beaconCold = Color3.fromRGB(89, 77, 71),
	}),
	font = table.freeze({
		title = Font.fromEnum(Enum.Font.FredokaOne),
		body = Font.fromEnum(Enum.Font.GothamMedium),
	}),
	size = table.freeze({
		title = 24,
		body = 18,
		-- Smallest text anywhere in the interface.
		caption = 14,
		-- Smallest side of anything a finger has to hit.
		touchTarget = 56,
		radius = 14,
		gap = 10,
	}),
	time = table.freeze({
		quick = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		smooth = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		noticeSeconds = 2.4,
	}),
})
