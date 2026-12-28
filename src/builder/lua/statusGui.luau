-- LocalScript: מציג את מצב הסבב למעלה
local player = game:GetService("Players").LocalPlayer
local status = game:GetService("ReplicatedStorage"):WaitForChild("Status")
local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn = false
local text = Instance.new("TextLabel")
text.AnchorPoint = Vector2.new(0.5, 0)
text.Position = UDim2.new(0.5, 0, 0, 10)
text.Size = UDim2.fromOffset(420, 50)
text.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
text.TextColor3 = Color3.new(1, 1, 1)
text.TextScaled = true
text.Font = Enum.Font.GothamBold
Instance.new("UICorner").Parent = text
text.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")
local function refresh() text.Text = status.Value end
status.Changed:Connect(refresh)
refresh()
