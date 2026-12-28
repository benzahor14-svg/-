-- LocalScript: חלון החנות
local player = game:GetService("Players").LocalPlayer
local buy = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Buy")
local gui = Instance.new("ScreenGui")
gui.Name = "Shop"
gui.ResetOnSpawn = false

local function button(text, y, color, action)
	local item = Instance.new("TextButton")
	item.Position = UDim2.new(0, 12, 0.5, y)
	item.Size = UDim2.fromOffset(170, 44)
	item.BackgroundColor3 = color
	item.TextColor3 = Color3.new(1, 1, 1)
	item.TextScaled = true
	item.Font = Enum.Font.GothamBold
	item.Text = text
	Instance.new("UICorner").Parent = item
	item.Parent = gui
	item.Activated:Connect(action)
	return item
end

local items = {}
button("חנות", -80, Color3.fromRGB(230, 150, 20), function()
	for _, item in items do item.Visible = not item.Visible end
end)
for index, entry in { { "Speed", "מהירות: 50" }, { "Jump", "קפיצה: 50" } } do
	local item = button(entry[2], -80 + index * 52, Color3.fromRGB(40, 110, 210), function() buy:FireServer(entry[1]) end)
	item.Visible = false
	table.insert(items, item)
end
gui.Parent = player:WaitForChild("PlayerGui")
