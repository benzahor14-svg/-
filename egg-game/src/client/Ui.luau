-- Tiny helpers so the screens in Main stay short.
local Ui = {}

Ui.Colors = {
	Dark = Color3.fromRGB(52, 38, 98),
	Panel = Color3.fromRGB(255, 248, 232),
	Yellow = Color3.fromRGB(255, 198, 45),
	Green = Color3.fromRGB(70, 200, 105),
	Red = Color3.fromRGB(240, 85, 85),
	Blue = Color3.fromRGB(75, 150, 250),
	Purple = Color3.fromRGB(150, 95, 240),
	Gray = Color3.fromRGB(150, 145, 165),
	White = Color3.new(1, 1, 1),
}

function Ui.make(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class) :: any
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

function Ui.round(inst: Instance, radius: number, stroke: Color3?)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, radius) }, inst)
	if stroke then
		Ui.make("UIStroke", { Color = stroke, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst)
	end
end

function Ui.text(parent: Instance, props: { [string]: any }): TextLabel
	local label = Ui.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Ui.Colors.White,
		TextScaled = true,
		TextWrapped = true,
	})
	for key, value in props do
		label[key] = value
	end
	label.Parent = parent
	return label
end

function Ui.button(parent: Instance, props: { [string]: any }, onClick: () -> ()): TextButton
	local button = Ui.make("TextButton", {
		Font = Enum.Font.FredokaOne,
		TextColor3 = Ui.Colors.White,
		TextScaled = true,
		AutoButtonColor = true,
		BackgroundColor3 = Ui.Colors.Green,
	})
	for key, value in props do
		button[key] = value
	end
	Ui.round(button, 12, Ui.Colors.Dark)
	Ui.make("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
	}, button)
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
end

-- A centred window with a title and a close button. Returns the window and its content area.
function Ui.window(gui: Instance, title: string, size: Vector2, color: Color3): (Frame, Frame)
	local frame = Ui.make("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
		Active = true,
		ZIndex = 10,
	}, gui)
	Ui.round(frame, 18, Ui.Colors.Dark)
	local bar = Ui.make("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = color }, frame)
	Ui.round(bar, 18)
	Ui.text(bar, { Size = UDim2.new(1, -140, 1, -14), Position = UDim2.fromOffset(70, 7), Text = title })
	Ui.button(bar, {
		Size = UDim2.fromOffset(42, 42), Position = UDim2.new(1, -48, 0, 6),
		Text = "X", BackgroundColor3 = Ui.Colors.Red,
	}, function()
		frame.Visible = false
	end)
	local content = Ui.make("Frame", {
		Position = UDim2.fromOffset(14, 66), Size = UDim2.new(1, -28, 1, -80), BackgroundTransparency = 1,
	}, frame)
	return frame, content
end

return Ui
