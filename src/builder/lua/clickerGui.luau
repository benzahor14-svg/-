-- LocalScript: הכפתורים של הסימולטור
local player = game:GetService("Players").LocalPlayer
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local stats = player:WaitForChild("leaderstats")
local coins, power, rebirths = stats:WaitForChild("Coins"), stats:WaitForChild("Power"), stats:WaitForChild("Rebirths")

local gui = Instance.new("ScreenGui")
gui.Name = "Clicker"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function button(position, size, color, remote)
	local item = Instance.new("TextButton")
	item.AnchorPoint = Vector2.new(0.5, 1)
	item.Position, item.Size, item.BackgroundColor3 = position, size, color
	item.TextColor3 = Color3.new(1, 1, 1)
	item.TextScaled = true
	item.Font = Enum.Font.GothamBold
	Instance.new("UICorner").Parent = item
	item.Parent = gui
	item.Activated:Connect(function() remotes:WaitForChild(remote):FireServer() end)
	return item
end

local click = button(UDim2.new(0.5, 0, 1, -90), UDim2.fromOffset(200, 80), Color3.fromRGB(46, 160, 90), "Click")
local upgrade = button(UDim2.new(0.5, -110, 1, -25), UDim2.fromOffset(210, 50), Color3.fromRGB(40, 110, 210), "Upgrade")
local rebirth = button(UDim2.new(0.5, 110, 1, -25), UDim2.fromOffset(210, 50), Color3.fromRGB(190, 60, 160), "Rebirth")

local function refresh()
	click.Text = "+" .. power.Value * (rebirths.Value + 1)
	upgrade.Text = "שדרוג: " .. 25 * power.Value ^ 2
	rebirth.Text = "Rebirth: " .. 5000 * (rebirths.Value + 1)
end
for _, value in { coins, power, rebirths } do value.Changed:Connect(refresh) end
refresh()
