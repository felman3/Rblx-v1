--!strict
--[[
	One action, every device: keyboard, gamepad and the on-screen button all
	trigger the same InputAction, so game code never asks which was used.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Controls = {}

local KEYBOARD_KEY = Enum.KeyCode.E
local GAMEPAD_KEY = Enum.KeyCode.ButtonX

local function bind(action: InputAction, name: string, keyCode: Enum.KeyCode?, button: GuiButton?)
	local binding = Instance.new("InputBinding")
	binding.Name = name
	if keyCode ~= nil then
		binding.KeyCode = keyCode
	end
	if button ~= nil then
		binding.UIButton = button
	end
	binding.Parent = action
end

--- Returns the action; connect to its Pressed event.
function Controls.createSparkAction(button: GuiButton): InputAction
	local context = Instance.new("InputContext")
	context.Name = "GameplayInput"

	local action = Instance.new("InputAction")
	action.Name = "Spark"
	action.Type = Enum.InputActionType.Bool
	bind(action, "Keyboard", KEYBOARD_KEY)
	bind(action, "Gamepad", GAMEPAD_KEY)
	bind(action, "Touch", nil, button)
	action.Parent = context

	context.Parent = ReplicatedStorage
	return action
end

--- Calls `listener` with the key to show for the device in use, or nil on touch.
function Controls.watchKeyHint(listener: (hint: string?) -> ()): RBXScriptConnection
	local function update()
		local preferred = UserInputService.PreferredInput
		if preferred == Enum.PreferredInput.Touch then
			listener(nil)
		elseif preferred == Enum.PreferredInput.Gamepad then
			listener("X")
		else
			listener(KEYBOARD_KEY.Name)
		end
	end
	update()
	return UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
end

return table.freeze(Controls)
