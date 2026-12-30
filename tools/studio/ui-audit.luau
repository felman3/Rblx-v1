--[[
	Finds interface problems on the current screen size.

	Set a device in the simulator, start a play test, open the screen to check,
	then run with execute_luau, datamodel_type "Client". Repeat for a small phone,
	a tablet and a desktop. It measures; it cannot judge whether the screen looks
	good, so take a screenshot too.

	Returns JSON.
]]

local MIN_TOUCH = 44 -- pixels, smaller side
local MIN_TEXT = 14
local OVERLAP = 0.15 -- share of the smaller button

local UserInputService = game:GetService("UserInputService")
local camera = game:GetService("Workspace").CurrentCamera
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local screen = camera.ViewportSize
local problems, buttons = {}, {}

local function report(id, instance, detail)
	table.insert(problems, { id = id, element = instance:GetFullName(), detail = detail })
end

local function isShown(element)
	local current = element
	while current and current ~= playerGui do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		elseif current:IsA("LayerCollector") and not current.Enabled then
			return false
		end
		current = current.Parent
	end
	return element.AbsoluteSize.X > 0 and element.AbsoluteSize.Y > 0
end

local function isInScroller(element)
	return element:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil
end

local function inspect(element)
	local position, size = element.AbsolutePosition, element.AbsoluteSize
	local isButton = element:IsA("GuiButton")
	local hasText = (element:IsA("TextLabel") or element:IsA("TextButton") or element:IsA("TextBox"))
		and element.Text ~= ""

	if (isButton or hasText) and not isInScroller(element) then
		-- AbsolutePosition counts from below the top bar, so the screen reaches
		-- from -inset to its height minus the inset.
		local top = -game:GetService("GuiService"):GetGuiInset().Y
		if
			position.X < -1
			or position.Y < top - 1
			or position.X + size.X > screen.X + 1
			or position.Y + size.Y > screen.Y + top + 1
		then
			report("off-screen", element, `at {position}, size {size}, screen {screen}`)
		end
	end
	if isButton then
		table.insert(buttons, element)
		if math.min(size.X, size.Y) < MIN_TOUCH then
			report("small-target", element, `{math.floor(size.X)} by {math.floor(size.Y)} pixels`)
		end
	end
	if hasText then
		if not element.TextFits then
			report("text-cut-off", element, element.Text:sub(1, 40))
		end
		if element.TextBounds.Y > 0 and element.TextSize < MIN_TEXT and not element.TextScaled then
			report("small-text", element, `size {element.TextSize}`)
		end
	end
end

for _, element in playerGui:GetDescendants() do
	if element:IsA("GuiObject") and isShown(element) then
		inspect(element)
	end
end

local function shared(a, b)
	local width = math.min(a.AbsolutePosition.X + a.AbsoluteSize.X, b.AbsolutePosition.X + b.AbsoluteSize.X)
		- math.max(a.AbsolutePosition.X, b.AbsolutePosition.X)
	local height = math.min(a.AbsolutePosition.Y + a.AbsoluteSize.Y, b.AbsolutePosition.Y + b.AbsoluteSize.Y)
		- math.max(a.AbsolutePosition.Y, b.AbsolutePosition.Y)
	return math.max(0, width) * math.max(0, height)
end

for first = 1, #buttons do
	for second = first + 1, #buttons do
		local a, b = buttons[first], buttons[second]
		if not a:IsDescendantOf(b) and not b:IsDescendantOf(a) then
			local smaller = math.min(a.AbsoluteSize.X * a.AbsoluteSize.Y, b.AbsoluteSize.X * b.AbsoluteSize.Y)
			if shared(a, b) > smaller * OVERLAP then
				report("overlap", a, `covers or is covered by {b:GetFullName()}`)
			end
		end
	end
end

return game:GetService("HttpService"):JSONEncode({
	screen = { x = screen.X, y = screen.Y },
	input = UserInputService.PreferredInput.Name,
	buttons = #buttons,
	problems = problems,
})
