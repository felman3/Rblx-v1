--!strict
--[[
	The client's side of the contract. Waits for the server to open its remotes,
	then sends requests and listens for replies.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contract = require(ReplicatedStorage:WaitForChild("Shared").Net.Contract)

local ClientNet = {}

local folder = ReplicatedStorage:WaitForChild("Remotes")

local function find(name: string, direction: "toServer" | "toClient"): RemoteEvent
	local message = Contract[name]
	local valid = message ~= nil and message.direction == direction
	assert(valid, `{name} is not a "{direction}" message in the contract`)
	return folder:WaitForChild(name) :: RemoteEvent
end

function ClientNet.send(name: string, ...: any)
	find(name, "toServer"):FireServer(...)
end

function ClientNet.on(name: string, listener: (...any) -> ()): RBXScriptConnection
	return find(name, "toClient").OnClientEvent:Connect(listener)
end

return table.freeze(ClientNet)
