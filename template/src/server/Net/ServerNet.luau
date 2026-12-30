--!strict
--[[
	The only place the server listens to clients.

	For every message it checks, in order: rate, argument count, argument
	values. Then it runs the handler inside a protected call, so one bad request
	can never break the server for everyone else.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contract = require(ReplicatedStorage.Shared.Net.Contract)
local RateLimiter = require(ReplicatedStorage.Shared.Lib.RateLimiter)

export type Handler = (player: Player, ...any) -> ()

export type ServerNet = {
	on: (self: ServerNet, name: string, handler: Handler) -> (),
	send: (self: ServerNet, player: Player, name: string, ...any) -> (),
	sendAll: (self: ServerNet, name: string, ...any) -> (),
	forget: (self: ServerNet, player: Player) -> (),
	rejections: (self: ServerNet, player: Player) -> number,
	-- Lets clients see the remotes. Call once every handler is connected.
	open: (self: ServerNet) -> (),
}

export type Options = {
	contract: Contract.Contract?,
	clock: (() -> number)?,
}

local ServerNet = {}

ServerNet.FOLDER_NAME = "Remotes"

--- Why the arguments are unacceptable, or nil when they are fine.
local function findProblem(message: Contract.ToServer, args: { [number]: any, n: number }): string?
	if args.n > #message.args then
		return `too many arguments ({args.n})`
	end
	for index, check in message.args do
		local problem = check(args[index])
		if problem ~= nil then
			return `argument {index}: {problem}`
		end
	end
	return nil
end

function ServerNet.new(options: Options?): ServerNet
	local contract = if options and options.contract then options.contract else Contract
	local clock = if options and options.clock then options.clock else os.clock

	local folder = Instance.new("Folder")
	folder.Name = ServerNet.FOLDER_NAME

	local remotes: { [string]: any } = {}
	local limiters: { [string]: RateLimiter.RateLimiter } = {}
	local rejected: { [number]: number } = {}

	for name, message in contract do
		local unreliable = message.direction == "toClient" and message.unreliable
		local remote: any = if unreliable
			then Instance.new("UnreliableRemoteEvent")
			else Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
		if message.direction == "toServer" then
			limiters[name] = RateLimiter.new(message.limit)
		end
	end

	local function reject(player: Player, name: string, reason: string)
		local count = (rejected[player.UserId] or 0) + 1
		rejected[player.UserId] = count
		-- Log the 1st, 2nd, 4th, 8th... so an attacker cannot flood the log.
		if bit32.band(count, count - 1) == 0 then
			warn(`[ServerNet] Rejected {name} from {player.Name} ({player.UserId}), {count} so far: {reason}`)
		end
	end

	local self = {}

	function self:on(name: string, handler: Handler)
		local message = contract[name]
		assert(message ~= nil, `{name} is not in the contract`)
		assert(message.direction == "toServer", `{name} is not a message to the server`)
		local toServer = message :: Contract.ToServer

		remotes[name].OnServerEvent:Connect(function(player: Player, ...: any)
			if not limiters[name]:take(player.UserId, clock()) then
				reject(player, name, "too many requests")
				return
			end

			local args = table.pack(...)
			local problem = findProblem(toServer, args)
			if problem ~= nil then
				reject(player, name, problem)
				return
			end

			local ok, trace = (xpcall :: any)(handler, debug.traceback, player, table.unpack(args, 1, args.n))
			if not ok then
				warn(`[ServerNet] {name} handler failed for {player.Name}: {trace}`)
			end
		end)
	end

	local function remoteToClients(name: string): any
		local message = contract[name]
		local valid = message ~= nil and message.direction == "toClient"
		assert(valid, `{name} is not a message to clients`)
		return remotes[name]
	end

	function self:send(player: Player, name: string, ...: any)
		remoteToClients(name):FireClient(player, ...)
	end

	function self:sendAll(name: string, ...: any)
		remoteToClients(name):FireAllClients(...)
	end

	function self:forget(player: Player)
		rejected[player.UserId] = nil
		for _, limiter in limiters do
			limiter:forget(player.UserId)
		end
	end

	function self:rejections(player: Player): number
		return rejected[player.UserId] or 0
	end

	function self:open()
		folder.Parent = ReplicatedStorage
	end

	return self :: any
end

return table.freeze(ServerNet)
