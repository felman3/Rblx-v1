--!nocheck
-- Blanks out Luau comments and strings so text rules do not match inside them.

local Source = {}

local function blank(text)
	return (text:gsub("[^\n]", " "))
end

--[[
	Returns two versions of `source`, both with the original line breaks:
	  withoutComments  comments blanked, strings kept
	  codeOnly         comments and string contents blanked
]]
function Source.strip(source)
	local withoutComments, codeOnly = {}, {}
	local position, length = 1, #source

	local function emit(a, b)
		table.insert(withoutComments, a)
		table.insert(codeOnly, b)
	end

	while position <= length do
		local character = source:sub(position, position)

		if source:sub(position, position + 1) == "--" then
			local level = source:match("^%-%-%[(=*)%[", position)
			local finish
			if level then
				local _, closing = source:find(`]{level}]`, position, true)
				finish = closing or length
			else
				finish = (source:find("\n", position, true) or length + 1) - 1
			end
			local text = blank(source:sub(position, finish))
			emit(text, text)
			position = finish + 1
		elseif character == '"' or character == "'" or character == "`" then
			local finish = position + 1
			while finish <= length do
				local current = source:sub(finish, finish)
				if current == "\\" then
					finish += 2
				elseif current == character or (current == "\n" and character ~= "`") then
					break
				else
					finish += 1
				end
			end
			local text = source:sub(position, finish)
			-- Code inside `{...}` of an interpolated string stays visible.
			emit(text, if character == "`" then text else character .. blank(text:sub(2, -2)) .. character)
			position = finish + 1
		else
			local level = source:match("^%[(=*)%[", position)
			if level then
				local _, closing = source:find(`]{level}]`, position, true)
				local finish = closing or length
				local text = source:sub(position, finish)
				emit(text, blank(text))
				position = finish + 1
			else
				emit(character, character)
				position += 1
			end
		end
	end
	return table.concat(withoutComments), table.concat(codeOnly)
end

return Source
