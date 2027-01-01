-- מפת קוד ל-luau-lsp
local serde, fs = require("@lune/serde"), require("@lune/fs")
local function folder(name, dir, class)
	local kids = {}
	for _, f in fs.readDir(dir) do
		local n = f:gsub("%.luau$", "")
		local c = "ModuleScript"
		if n:match("%.server$") then c = "Script" elseif n:match("%.client$") then c = "LocalScript" end
		table.insert(kids, { name = n:gsub("%.%a+$", ""), className = c, filePaths = { dir .. "/" .. f } })
	end
	return { name = name, className = class or "Folder", children = kids }
end
fs.writeFile("sourcemap.json", serde.encode("json", { name = "Game", className = "DataModel", children = {
	{ name = "ReplicatedStorage", className = "ReplicatedStorage", children = { folder("Shared", "src/shared") } },
	{ name = "ServerScriptService", className = "ServerScriptService", children = { folder("Game", "src/server") } },
	{ name = "StarterPlayer", className = "StarterPlayer", children = { { name = "StarterPlayerScripts", className = "StarterPlayerScripts", children = { folder("Game", "src/client") } } } },
} }))
