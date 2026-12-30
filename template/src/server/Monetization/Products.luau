--!strict
--[[
	Developer products: product id -> what the player receives.

	Empty on purpose. Create products in the Creator Dashboard, then add them
	here. `grant` changes the data and must not yield, wait or touch anything
	else: it may run again if a server dies before the save finishes.

	Example:
		[1234567890] = {
			name = "Pouch of Embers",
			grant = function(data)
				data.embers += 500
			end,
		},
]]

local Schema = require("../Data/Schema")

export type Product = { name: string, grant: (data: Schema.Data) -> () }

local Products: { [number]: Product } = {}

return Products
