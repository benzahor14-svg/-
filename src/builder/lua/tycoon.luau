-- Script: תופסים מגרש, קונים מכונות ומקבלים הכנסה בכל שנייה
local ITEMS = { { 0, 2 }, { 50, 5 }, { 200, 15 }, { 800, 40 }, { 3000, 120 }, { 10000, 400 } } -- { מחיר, הכנסה }
local Players = game:GetService("Players")
local plots = {}

local function label(part, text)
	local board = part:FindFirstChild("Label") or Instance.new("BillboardGui")
	board.Name = "Label"
	board.Size = UDim2.fromOffset(150, 40)
	board.StudsOffset = Vector3.new(0, 4, 0)
	board.MaxDistance = 80
	local textLabel = board:FindFirstChild("Text") or Instance.new("TextLabel")
	textLabel.Name = "Text"
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.TextScaled = true
	textLabel.TextColor3 = Color3.new(1, 1, 1)
	textLabel.TextStrokeTransparency = 0
	textLabel.Text = text
	textLabel.Parent = board
	board.Parent = part
end

local function show(part, visible)
	part.Transparency = visible and 0 or 1
	part.CanCollide = visible
end

local function reset(plot)
	plot.owner, plot.income, plot.bought = nil, 0, {}
	label(plot.model.Claim, "דרכו כאן לתפוס מגרש")
	for index in ITEMS do
		show(plot.model.Machines[tostring(index)], false)
		local pad = plot.model.Buttons[tostring(index)]
		show(pad, true)
		label(pad, ITEMS[index][1] .. " מטבעות")
	end
end

local function ownsPlot(player)
	for _, plot in plots do if plot.owner == player then return true end end
	return false
end

for _, model in workspace:WaitForChild("Plots"):GetChildren() do
	local plot = { model = model }
	table.insert(plots, plot)
	reset(plot)
	model.Claim.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and not plot.owner and not ownsPlot(player) then
			plot.owner = player
			label(model.Claim, player.DisplayName)
		end
	end)
	for index, item in ITEMS do
		local pad = model.Buttons[tostring(index)]
		pad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			local stats = player and player:FindFirstChild("leaderstats")
			if not stats or plot.owner ~= player or plot.bought[index] or stats.Coins.Value < item[1] then return end
			plot.bought[index] = true
			stats.Coins.Value -= item[1]
			plot.income += item[2]
			show(model.Machines[tostring(index)], true)
			show(pad, false)
			label(pad, "")
		end)
	end
end

Players.PlayerRemoving:Connect(function(player)
	for _, plot in plots do if plot.owner == player then reset(plot) end end
end)
while task.wait(1) do
	for _, plot in plots do
		local stats = plot.owner and plot.owner:FindFirstChild("leaderstats")
		if stats then stats.Coins.Value += plot.income end
	end
end
