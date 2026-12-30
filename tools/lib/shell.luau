--!nocheck
-- Small helpers shared by the tools. Everything runs on Windows, macOS and Linux.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Shell = {}

--- Runs a program and returns { ok, output }. Never throws.
function Shell.run(program, arguments, cwd)
	local started, result = pcall(process.exec, program, arguments, { cwd = cwd })
	if not started then
		return { ok = false, missing = true, output = `could not start {program}: {result}` }
	end
	local output = (result.stdout .. "\n" .. result.stderr):gsub("\27%[[%d;]*m", "")
	return { ok = result.ok, missing = false, output = output:gsub("^%s+", ""):gsub("%s+$", "") }
end

--- Every file under `directory` whose path matches one of `extensions`.
function Shell.walk(directory, extensions, found)
	found = found or {}
	if not fs.isDir(directory) then
		return found
	end
	for _, entry in fs.readDir(directory) do
		local path = `{directory}/{entry}`
		if fs.isDir(path) then
			if
				entry ~= ".git"
				and entry ~= "node_modules"
				and entry ~= "Packages"
				and entry ~= "ServerPackages"
			then
				Shell.walk(path, extensions, found)
			end
		else
			for _, extension in extensions do
				if entry:sub(-#extension) == extension then
					table.insert(found, path)
					break
				end
			end
		end
	end
	return found
end

--- Downloads with curl, which ships with Windows 10 and later, macOS and Linux.
function Shell.download(url, path)
	return Shell.run("curl", { "-fsSL", "--retry", "3", "--max-time", "120", "-o", path, url })
end

return Shell
