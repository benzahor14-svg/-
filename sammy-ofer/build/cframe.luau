-- CFrame.lookAt של Lune מחזיר סיבוב הפוך, לכן בבנייה ובבדיקות משתמשים במימוש הזה
local rb = require("@lune/roblox")
local function lookAt(from, to, up)
	local back = (from - to).Unit
	local right = (up or rb.Vector3.new(0, 1, 0)):Cross(back)
	if right.Magnitude < 1e-4 then right = rb.Vector3.new(1, 0, 0) end
	right = right.Unit
	return rb.CFrame.fromMatrix(from, right, back:Cross(right), back)
end
return setmetatable({ lookAt = lookAt }, { __index = rb.CFrame })
