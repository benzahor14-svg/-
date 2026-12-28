--!strict
-- מצייר את הסמלים ששמורים בתוך הקובץ (ReplicatedStorage.LogoData), בלי להעלות תמונות.
-- במשחק מפורסם צריך להדליק: Experience Settings > Security > Allow Mesh / Image APIs
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SIZE = 192
local DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local lookup: { [number]: number } = {}
for i = 1, #DIGITS do
	lookup[string.byte(DIGITS, i)] = i - 1
end

local function decode(text: string): buffer
	local bytes = buffer.create(#text // 4 * 3)
	for i = 0, #text // 4 - 1 do
		local a, b, c, d = string.byte(text, i * 4 + 1, i * 4 + 4)
		local v = lookup[a] * 262144 + lookup[b] * 4096 + (lookup[c] or 0) * 64 + (lookup[d] or 0)
		buffer.writeu8(bytes, i * 3, v // 65536)
		buffer.writeu8(bytes, i * 3 + 1, v // 256 % 256)
		buffer.writeu8(bytes, i * 3 + 2, v % 256)
	end
	local pixels = buffer.create(SIZE * SIZE * 4)
	local read = 1 + (buffer.readu8(bytes, 0) + 1) * 4
	local write = 0
	while write < SIZE * SIZE * 4 do
		local v = buffer.readu8(bytes, read)
		read += 1
		local color = buffer.readu32(bytes, 1 + v // 8 * 4)
		for _ = 0, v % 8 do
			buffer.writeu32(pixels, write, color)
			write += 4
		end
	end
	return pixels
end

local cache: { [string]: any } = {}
local warned = false
local function contentFor(clubId: string): any
	if cache[clubId] ~= nil then
		return cache[clubId]
	end
	cache[clubId] = false
	local module = ReplicatedStorage:WaitForChild("LogoData"):FindFirstChild(clubId)
	if module then
		local ok, result = pcall(function()
			local image = AssetService:CreateEditableImage({ Size = Vector2.new(SIZE, SIZE) })
			assert(image, "אין מספיק זיכרון לתמונה")
			image:WritePixelsBuffer(Vector2.zero, Vector2.new(SIZE, SIZE), decode((require :: any)(module)))
			return Content.fromObject(image)
		end)
		if ok then
			cache[clubId] = result
		elseif not warned then
			warned = true
			warn("הסמלים לא נטענו. להדליק: Experience Settings > Security > Allow Mesh / Image APIs.", result)
		end
	end
	return cache[clubId]
end

local function apply(label: Instance)
	if not label:IsA("ImageLabel") then
		return
	end
	local content = contentFor(label:GetAttribute("LogoClub") :: string)
	if not content then
		return -- נשאר השם או התמונה הרגילה
	end
	local slice = label:GetAttribute("Slice") :: number?
	local count = label:GetAttribute("Slices") :: number?
	if slice and count then
		label.ImageRectOffset = Vector2.new(slice * SIZE / count, 0)
		label.ImageRectSize = Vector2.new(SIZE / count, SIZE)
	else
		label.ImageRectOffset = Vector2.zero
		label.ImageRectSize = Vector2.zero
	end
	label.ImageContent = content
	local holder = label.Parent
	if holder and holder.Name == "Emblem" then
		for _, other in holder:GetChildren() do
			if other ~= label and other:IsA("GuiObject") then
				other.Visible = false
			end
		end
	end
end

CollectionService:GetInstanceAddedSignal("ClubLogo"):Connect(apply)
for _, label in CollectionService:GetTagged("ClubLogo") do
	apply(label)
end
