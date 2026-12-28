-- LocalScript ב-StarterPlayerScripts: כל Part בתיקייה workspace.Trampolines מקפיץ את השחקן
local POWER = 110
local player = game:GetService("Players").LocalPlayer
local last = 0
for _, pad in workspace:WaitForChild("Trampolines"):GetChildren() do
	pad.Touched:Connect(function(hit)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not hit:IsDescendantOf(character) or os.clock() - last < 0.3 then return end
		last = os.clock()
		root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, POWER, root.AssemblyLinearVelocity.Z)
	end)
end
