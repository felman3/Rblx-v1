--!strict
--[[
	Grants developer products exactly once.

	Roblox may call ProcessReceipt again for the same purchase: after a rejoin,
	from a second server, or even after it was granted. So the purchase id is
	stored in the same transaction as the reward, and PurchaseGranted is
	returned only once the data store confirms it holds that id.
]]

local Players = game:GetService("Players")

local PlayerData = require("../Data/PlayerData")
local Products = require("./Products")

export type Receipt = { PurchaseId: string, PlayerId: number, ProductId: number }

local Receipts = {}

-- Old ids can be dropped: Roblox only repeats recent, unresolved purchases.
local REMEMBERED_PURCHASES = 200

function Receipts.new(playerData: PlayerData.PlayerData, products: { [number]: Products.Product }?)
	local catalogue = products or Products

	return function(receipt: Receipt): Enum.ProductPurchaseDecision
		local later = Enum.ProductPurchaseDecision.NotProcessedYet

		local product = catalogue[receipt.ProductId]
		if product == nil then
			warn(
				`[Receipts] No product {receipt.ProductId} in Products; purchase {receipt.PurchaseId} is waiting`
			)
			return later
		end

		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if player == nil or playerData:waitFor(player) == nil then
			return later
		end

		local ok, message = playerData:transact(player, function(data)
			if table.find(data.purchases, receipt.PurchaseId) ~= nil then
				return
			end
			product.grant(data)
			table.insert(data.purchases, receipt.PurchaseId)
			while #data.purchases > REMEMBERED_PURCHASES do
				table.remove(data.purchases, 1)
			end
		end)
		if not ok then
			warn(`[Receipts] Could not grant {product.name} for purchase {receipt.PurchaseId}: {message}`)
			return later
		end

		local saved = playerData:saveUntil(player, function(data)
			return data.purchases ~= nil and table.find(data.purchases, receipt.PurchaseId) ~= nil
		end)
		return if saved then Enum.ProductPurchaseDecision.PurchaseGranted else later
	end
end

return table.freeze(Receipts)
