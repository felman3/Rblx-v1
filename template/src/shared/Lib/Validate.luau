--!strict
--[[
	Checks for untrusted values.

	A check returns nil when the value is fine, or a short description of the
	problem. Use these on every argument a client sends: a client can send any
	type, NaN, infinity, huge strings, or tables with unexpected keys.
]]

export type Check = (value: unknown) -> string?

local Validate = {}

function Validate.boolean(value: unknown): string?
	return if type(value) == "boolean" then nil else "expected boolean"
end

--- A finite number between `min` and `max`, inclusive. Rejects NaN and infinity.
function Validate.number(min: number, max: number): Check
	return function(value)
		if type(value) ~= "number" then
			return "expected number"
		end
		-- NaN fails every comparison, so test for being inside the range.
		local inside = value >= min and value <= max
		return if inside then nil else "number out of range"
	end
end

--- A whole number between `min` and `max`, inclusive.
function Validate.integer(min: number, max: number): Check
	local inRange = Validate.number(min, max)
	return function(value)
		local problem = inRange(value)
		if problem ~= nil then
			return problem
		end
		return if (value :: number) % 1 == 0 then nil else "expected whole number"
	end
end

--- Valid UTF-8 text of at most `maxBytes` bytes.
function Validate.text(maxBytes: number): Check
	return function(value)
		if type(value) ~= "string" then
			return "expected string"
		end
		if #value > maxBytes then
			return "string too long"
		end
		return if utf8.len(value) ~= nil then nil else "string is not valid UTF-8"
	end
end

--- One of a fixed set of strings, such as an item id.
function Validate.oneOf(options: { string }): Check
	local allowed: { [string]: true } = {}
	for _, option in options do
		allowed[option] = true
	end
	return function(value)
		return if type(value) == "string" and allowed[value] then nil else "unknown option"
	end
end

--- A Vector3 whose parts are finite and no longer than `maxMagnitude`.
function Validate.vector3(maxMagnitude: number): Check
	return function(value)
		if typeof(value) ~= "Vector3" then
			return "expected Vector3"
		end
		local inside = (value :: Vector3).Magnitude <= maxMagnitude
		return if inside then nil else "vector out of range"
	end
end

--- An Instance of `className` that is a descendant of `ancestor`.
function Validate.instance(className: string, ancestor: Instance): Check
	return function(value)
		if typeof(value) ~= "Instance" then
			return "expected Instance"
		end
		local instance = value :: Instance
		if not instance:IsA(className) then
			return "wrong class"
		end
		return if instance:IsDescendantOf(ancestor) then nil else "instance is not in the expected place"
	end
end

--- Accepts nil as well as anything `check` accepts.
function Validate.optional(check: Check): Check
	return function(value)
		return if value == nil then nil else check(value)
	end
end

--- An array of at most `maxLength` items that each pass `check`.
function Validate.array(check: Check, maxLength: number): Check
	return function(value)
		if type(value) ~= "table" then
			return "expected array"
		end
		local count = 0
		local highest = 0
		for key, item in value :: { [unknown]: unknown } do
			count += 1
			if count > maxLength then
				return "array too long"
			end
			if type(key) ~= "number" or key % 1 ~= 0 or key < 1 then
				return "array has unexpected keys"
			end
			highest = math.max(highest, key)
			local problem = check(item)
			if problem ~= nil then
				return problem
			end
		end
		-- With whole keys from 1 up, a gap is the only way these can differ.
		return if highest == count then nil else "array has gaps"
	end
end

--- A table with exactly the listed fields.
function Validate.shape(fields: { [string]: Check }): Check
	return function(value)
		if type(value) ~= "table" then
			return "expected table"
		end
		local source = value :: { [unknown]: unknown }
		for key in source do
			if type(key) ~= "string" or fields[key] == nil then
				return "table has unexpected fields"
			end
		end
		for name, check in fields do
			local problem = check(source[name])
			if problem ~= nil then
				return `{name}: {problem}`
			end
		end
		return nil
	end
end

return table.freeze(Validate)
