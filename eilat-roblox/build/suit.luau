-- בגדים שהם גוף שלם: מדי המשטרה והדמויות. האיברים של השחקן מוסתרים, והגוף המעוגל הזה מצויר במקומם.
-- כל חלק מצויר סביב מרכז האיבר שלו (Limb), במידות של דמות רובלוקס רגילה, והחזית לכיוון -Z. השרת מתאים לגודל של כל דמות.
local roblox = require("@lune/roblox")
local B = require("./parts")
local V, C, R, M = roblox.Vector3.new, roblox.CFrame.new, B.R, roblox.Enum.Material
local UP = R(0, 0, 90) -- גליל עומד
local BLACK, SILVER, GOLD = 0x101216, 0xdfe5ea, 0xf2b632

local Suit = {}

-- מצייר: put(name, size, cf, color, material, shape, word). limb נקבע דרך pen.limb. צבע "skin" הוא צבע העור של השחקן
local function pen(model)
	local p = { limb = "UpperTorso" }
	function p.put(name, size, cf, color, material, shape, word)
		local bare = color == "skin"
		local part = B.part(model, name, size, cf, bare and 0xd9a27a or color, material, { shape = shape, collide = false, shadow = size.X * size.Y * size.Z > 0.12 })
		part.Anchored, part.Massless, part.CanQuery, part.CanTouch = false, true, false, false
		part:SetAttribute("Limb", p.limb)
		if bare then
			part:SetAttribute("Skin", true)
		end
		if word then
			B.sign(part, word[1], word[2], word[3], nil, 160)
		end
		return part
	end
	-- תיבה עם ארבע פינות עגולות. הציר העגול הוא Y של cf
	function p.pill(name, w, h, d, r, cf, color, material)
		r = math.min(r, w / 2 - 0.01, d / 2 - 0.01)
		p.put(name, V(w - 2 * r, h, d), cf, color, material)
		p.put(name, V(w, h, d - 2 * r), cf, color, material)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				p.put(name, V(h, 2 * r, 2 * r), cf * C(x * (w / 2 - r), 0, z * (d / 2 - r)) * UP, color, material, "Cylinder")
			end
		end
	end
	-- לוח מעוגל שפונה קדימה: w רוחב, h גובה, t עובי
	function p.plate(name, w, h, t, r, cf, color, material)
		p.pill(name, w, t, h, r, cf * R(90), color, material)
	end
	function p.tube(name, y, h, d, color, material, x, z)
		return p.put(name, V(h, d, d), C(x or 0, y, z or 0) * UP, color, material, "Cylinder")
	end
	function p.ball(name, x, y, z, d, color, material)
		return p.put(name, V(d, d, d), C(x, y, z), color, material, "Ball")
	end
	function p.rod(name, a, b, d, color, material)
		return p.put(name, V((b - a).Magnitude, d, d), B.lookAt((a + b) / 2, b) * R(0, 90), color, material, "Cylinder")
	end
	function p.bar(name, a, b, w, h, color, material)
		return p.put(name, V(w, h, (b - a).Magnitude), B.lookAt((a + b) / 2, b), color, material)
	end
	return p
end

-- הגוף עצמו. o: top, topMat, pants, pantsMat, shoe, sole, glove, long (שרוול ארוך), cuff, slim
local function figure(p, o)
	local cloth, denim = o.topMat or M.Fabric, o.pantsMat or M.Fabric
	p.limb = "UpperTorso"
	p.pill("Shirt", 1.86, 1.28, 0.92, 0.36, C(0, -0.18, 0), o.top, cloth)
	p.put("Shirt", V(1.86, 0.92, 0.92), C(0, 0.33, 0), o.top, cloth, "Cylinder") -- קו כתפיים עגול
	p.tube("Neck", 0.84, 0.36, 0.6, "skin")
	p.limb = "LowerTorso"
	p.pill("Hips", 1.84, 0.62, 0.94, 0.38, C(0, -0.08, 0), o.pants, denim)
	for _, side in { "Left", "Right" } do
		local s = side == "Left" and -1 or 1
		local x = -s * 0.14 -- הזרוע צמודה לגוף
		p.limb = side .. "UpperArm"
		p.ball("Sleeve", x, 0.18, 0, 0.84, o.top, cloth)
		if o.long then
			p.tube("Sleeve", -0.18, 0.76, 0.8, o.top, cloth, x)
			p.ball("Sleeve", x, -0.56, 0, 0.76, o.top, cloth)
		else
			p.tube("Sleeve", -0.07, 0.5, 0.83, o.top, cloth, x)
			p.tube("Cuff", -0.34, 0.12, 0.87, o.cuff or o.top, cloth, x)
			p.tube("Arm", -0.45, 0.3, 0.64, "skin", nil, x)
			p.ball("Arm", x, -0.58, 0, 0.635, "skin")
		end
		p.limb = side .. "LowerArm"
		if o.long then
			p.tube("Sleeve", 0.2, 0.62, 0.75, o.top, cloth, x)
			p.tube("Sleeve", -0.2, 0.32, 0.7, o.top, cloth, x)
			p.tube("Cuff", -0.38, 0.14, 0.73, o.cuff or o.top, cloth, x)
		else
			p.tube("Arm", 0.24, 0.56, 0.63, "skin", nil, x)
			p.tube("Arm", -0.18, 0.4, 0.58, "skin", nil, x)
		end
		p.limb = side .. "Hand"
		local hand, mat = o.glove or "skin", o.glove and M.Leather or nil
		p.tube("Wrist", 0.17, 0.24, 0.52, hand, mat, x)
		p.pill("Palm", 0.4, 0.4, 0.6, 0.18, C(x, -0.06, 0), hand, mat)
		for i = 0, 3 do -- אצבעות מעט כפופות
			p.put("Finger", V(0.3, 0.17, 0.17), C(x - s * 0.04, -0.33 + math.abs(i - 1.4) * 0.025, -0.21 + i * 0.14) * R(0, 0, -s * 14) * UP, hand, mat, "Cylinder")
			p.ball("Finger", x - s * 0.08, -0.47 + math.abs(i - 1.4) * 0.025, -0.21 + i * 0.14, 0.17, hand, mat)
		end
		p.rod("Thumb", V(x, 0.02, -0.26), V(x - s * 0.06, -0.24, -0.4), 0.18, hand, mat)
		p.ball("Thumb", x - s * 0.06, -0.24, -0.4, 0.18, hand, mat)
		p.limb = side .. "UpperLeg"
		p.ball("Pants", -s * 0.02, 0.3, 0, 0.92, o.pants, denim)
		p.pill("Pants", 0.9, 0.92, 0.9, 0.34, C(-s * 0.02, 0.08, 0), o.pants, denim)
		p.tube("Pants", -0.46, 0.34, 0.86, o.pants, denim)
		p.ball("Pants", 0, -0.58, 0, 0.85, o.pants, denim)
		p.limb = side .. "LowerLeg"
		p.tube("Pants", 0.28, 0.6, 0.83, o.pants, denim)
		if o.boot then
			p.tube("Pants", 0, 0.24, 0.87, o.pants, denim) -- המכנס יושב על המגף
			p.tube("Boot", -0.3, 0.6, 0.8, o.shoe, M.Leather)
			p.tube("BootTop", -0.06, 0.1, 0.86, o.sole, M.Leather)
			for i = 0, 3 do
				p.put("Lace", V(0.34, 0.05, 0.05), C(0, -0.48 + i * 0.12, -0.4), 0x59606a, M.Fabric, "Cylinder")
			end
		else
			p.tube("Pants", -0.24, 0.5, 0.79, o.pants, denim)
			p.tube("Hem", -0.49, 0.1, 0.82, o.hem or o.pants, denim)
			p.tube("Sock", -0.56, 0.2, 0.6, o.sock or 0xf2f4f6, M.Fabric)
		end
		p.limb = side .. "Foot"
		local leather = o.boot and M.Leather or o.shoeMat or nil
		p.tube("Shoe", 0.02, 0.24, 0.8, o.shoe, leather, 0, 0.06) -- עקב
		p.put("Shoe", V(0.8, 0.24, 0.52), C(0, 0.02, -0.2), o.shoe, leather)
		p.tube("Toe", 0, 0.2, 0.8, o.toe or o.shoe, leather, 0, -0.46)
		p.ball("Tongue", 0, 0.15, -0.2, 0.6, o.shoe, leather)
		p.tube("Sole", -0.115, 0.08, 0.86, o.sole, M.Rubber, 0, 0.06)
		p.put("Sole", V(0.86, 0.08, 0.52), C(0, -0.115, -0.2), o.sole, M.Rubber)
		p.tube("Sole", -0.115, 0.08, 0.86, o.sole, M.Rubber, 0, -0.46)
		if not o.boot then
			for i = 0, 2 do
				p.put("Lace", V(0.4, 0.045, 0.045), C(0, 0.42 - i * 0.055, -0.36 - i * 0.055), o.lace or 0xffffff, M.Fabric, "Cylinder")
			end
		end
	end
end

-- צווארון פתוח
local function collar(p, color, material)
	p.tube("Collar", 0.79, 0.14, 0.76, color, material or M.Fabric)
	for _, s in { -1, 1 } do
		p.put("CollarWing", V(0.32, 0.16, 0.05), C(s * 0.2, 0.7, -0.4) * R(-28, 0, s * 26), color, material or M.Fabric)
	end
end
-- רצועת כתף שעוברת מעל הכתף, מלפנים לאחור
local function strap(p, name, x, w, r, color, material)
	for i = 0, 6 do
		local a = -90 + i * 30
		p.put(name, V(w, 0.09, 2 * r * math.tan(math.rad(15)) + 0.03), C(x, 0.33, 0) * R(-a) * C(0, r, 0), color, material or M.Fabric)
	end
end

------------------------------------------------------------------ מדי משטרה
function Suit.police(parent)
	local model = B.folder(parent, "PoliceUniform", "Model")
	local p = pen(model)
	local SHIRT, NAVY, VEST, WEB, LIME = 0x8fb6e4, 0x182443, 0x141a28, 0x242e45, 0xc7e23a
	figure(p, { top = SHIRT, cuff = 0x7ea6d8, pants = NAVY, shoe = BLACK, sole = 0x262a31, toe = 0x181b20, glove = BLACK, boot = true })
	local function emblem(at, d)
		B.emblem(function(name, size, cf, color, material, shape)
			return p.put(name, size, cf, color, material, shape)
		end, at, d)
	end

	p.limb = "Head" -- כובע מצחייה
	p.tube("CapBand", 0.5, 0.26, 1.38, BLACK, M.Fabric)
	p.tube("CheckBand", 0.5, 0.16, 1.4, 0xf2f5f8)
	for i = 0, 23 do -- משבצות כחול לבן
		p.put("Check", V(0.184, 0.08, 0.03), C(0, 0.46 + i % 2 * 0.08, 0) * R(0, i * 15) * C(0, 0, -0.7), 0x2456b8)
	end
	p.tube("Cap", 0.66, 0.1, 1.42, NAVY, M.Fabric)
	p.put("Cap", V(0.1, 1.54, 1.54), C(0, 0.73, -0.01) * R(3) * UP, NAVY, M.Fabric, "Cylinder")
	p.put("Cap", V(0.1, 1.66, 1.66), C(0, 0.8, -0.03) * R(5) * UP, NAVY, M.Fabric, "Cylinder")
	p.put("CapPiping", V(0.03, 1.69, 1.69), C(0, 0.84, -0.03) * R(5) * UP, SILVER, nil, "Cylinder")
	p.put("CapTop", V(0.08, 1.62, 1.62), C(0, 0.88, -0.03) * R(5) * UP, NAVY, M.Fabric, "Cylinder")
	p.put("CapTop", V(0.06, 1.4, 1.4), C(0, 0.94, -0.03) * R(5) * UP, NAVY, M.Fabric, "Cylinder")
	for i = -4, 4 do -- מצחייה מעוקלת כלפי מטה
		p.put("Brim", V(0.27, 0.05, 0.42), C(0, 0.4, 0.04) * R(0, i * 14) * C(0, -0.06 - i * i * 0.003, -0.8) * R(-20), 0x0b0c0f).Reflectance = 0.18
	end
	for i = -3, 3 do -- שרוך זהב
		p.put("CapCord", V(0.24, 0.055, 0.055), C(0, 0.4, 0) * R(0, i * 18) * C(0, 0, -0.72), GOLD, M.Metal, "Cylinder")
	end
	for _, s in { -1, 1 } do
		p.put("CapButton", V(0.1, 0.1, 0.1), C(0, 0.4, 0) * R(0, s * 62) * C(0, 0, -0.71), GOLD, M.Metal, "Ball")
	end
	emblem(C(0, 0.68, -0.79) * R(0, 90) * R(0, 0, 12), 0.32)
	p.put("Earpiece", V(0.08, 0.17, 0.14), C(0.62, 0.02, 0.02), BLACK)
	for i = 0, 3 do
		p.put("EarCable", V(0.14, 0.045, 0.045), C(0.62 - i * 0.03, -0.12 - i * 0.12, 0.1 + i * 0.05) * R(20) * UP, 0xd8dce0, M.Rubber, "Cylinder")
	end

	p.limb = "UpperTorso"
	collar(p, 0x7ea6d8)
	p.put("Tie", V(0.18, 0.18, 0.06), C(0, 0.68, -0.4) * R(-20), BLACK, M.Fabric)
	p.put("Tie", V(0.16, 0.3, 0.04), C(0, 0.52, -0.475), BLACK, M.Fabric)
	-- אפוד מגן: לוח קדמי ואחורי, חגורה בצדדים ורצועות כתף
	p.plate("Vest", 1.46, 1.1, 0.17, 0.2, C(0, -0.16, -0.52), VEST, M.Fabric)
	p.plate("Vest", 1.5, 1.24, 0.17, 0.2, C(0, -0.09, 0.52), VEST, M.Fabric)
	p.pill("Cummerbund", 1.98, 0.62, 1.06, 0.42, C(0, -0.4, 0), VEST, M.Fabric)
	p.pill("Stripe", 2, 0.17, 1.09, 0.43, C(0, -0.24, 0), LIME)
	p.pill("ReflectBand", 2.01, 0.1, 1.1, 0.43, C(0, -0.24, 0), 0xeef2f5, M.Metal)
	for _, s in { -1, 1 } do
		strap(p, "Strap", s * 0.52, 0.3, 0.5, VEST)
		strap(p, "StrapPad", s * 0.52, 0.2, 0.53, WEB)
		p.put("Epaulette", V(0.3, 0.05, 0.36), C(s * 0.8, 0.8, 0), NAVY, M.Fabric)
		for i = 0, 2 do
			p.put("Rank", V(0.05, 0.03, 0.26), C(s * (0.72 + i * 0.08), 0.832, 0), GOLD, M.Metal)
		end
		p.put("Buckle", V(0.2, 0.12, 0.06), C(s * 0.52, 0.32, -0.57), 0x343b48, M.Metal)
	end
	-- הלוח הקדמי בולט, והשורה התחתונה מלאה בציוד
	p.put("FrontPlate", V(1.08, 0.27, 0.05), C(0, 0.12, -0.61), BLACK, M.Fabric)
	p.put("FrontText", V(1.04, 0.25, 0.02), C(0, 0.12, -0.632), BLACK, M.Fabric, nil, { "משטרה", 0xffffff, "Front" })
	p.put("FrontStripe", V(1.47, 0.17, 0.03), C(0, -0.24, -0.6), LIME)
	p.put("FrontReflect", V(1.47, 0.1, 0.035), C(0, -0.24, -0.6), 0xeef2f5, M.Metal)
	p.plate("BackPlate", 1.32, 0.42, 0.05, 0.06, C(0, 0.18, 0.61), BLACK, M.Fabric)
	p.put("BackText", V(1.28, 0.4, 0.02), C(0, 0.18, 0.632), BLACK, M.Fabric, nil, { "משטרה", 0xffffff, "Back" })
	p.put("FrontStripe", V(1.51, 0.17, 0.03), C(0, -0.24, 0.6), LIME)
	p.put("FrontReflect", V(1.51, 0.1, 0.035), C(0, -0.24, 0.6), 0xeef2f5, M.Metal)
	p.put("BackUnit", V(1.1, 0.18, 0.03), C(0, -0.48, 0.61), VEST, M.Fabric, nil, { "EILAT CITY", LIME, "Back" })
	for _, x in { -0.26, 0.26 } do -- ידית גרירה
		p.put("DragHandle", V(0.08, 0.16, 0.12), C(x, 0.5, 0.62), BLACK, M.Fabric)
	end
	p.put("DragHandle", V(0.56, 0.1, 0.1), C(0, 0.57, 0.67), BLACK, M.Fabric, "Cylinder")
	for i = 0, 1 do
		p.put("Webbing", V(1.3, 0.05, 0.03), C(0, -0.46 - i * 0.13, -0.612), WEB, M.Fabric)
	end
	for i = -1, 1 do -- פאוצ'ים מעוגלים
		p.pill("Pouch", 0.36, 0.36, 0.2, 0.07, C(i * 0.42, -0.53, -0.7), WEB, M.Fabric)
		p.put("PouchFlap", V(0.38, 0.12, 0.22), C(i * 0.42, -0.38, -0.7), BLACK, M.Fabric)
		p.put("PouchSnap", V(0.03, 0.06, 0.06), C(i * 0.42, -0.38, -0.82) * R(0, 90), SILVER, M.Metal, "Cylinder")
	end
	emblem(C(-0.4, 0.4, -0.56) * R(0, 90), 0.25)
	p.put("NameStrip", V(0.36, 0.1, 0.03), C(0.12, 0.34, -0.6), GOLD, M.Metal)
	for i = 0, 3 do
		p.put("Ribbon", V(0.085, 0.06, 0.03), C(-0.01 + i * 0.088, 0.42, -0.59), ({ 0xc8303a, 0x2f8f4e, 0xf2c21c, 0x2456b8 })[i + 1])
	end
	p.pill("Radio", 0.24, 0.42, 0.18, 0.06, C(0.64, 0.02, -0.69), BLACK)
	p.put("RadioScreen", V(0.15, 0.1, 0.02), C(0.64, 0.13, -0.785), 0x4fd0a0, M.Neon)
	for i = 0, 2 do
		p.put("RadioKey", V(0.15, 0.03, 0.02), C(0.64, 0.03 - i * 0.05, -0.785), 0x3a404a)
	end
	p.rod("Antenna", V(0.72, 0.2, -0.69), V(0.74, 0.66, -0.66), 0.05, BLACK, M.Rubber)
	p.put("Mic", V(0.17, 0.2, 0.12), C(0.5, 0.52, -0.56) * R(-20), BLACK)
	for i = 0, 4 do -- כבל מסולסל
		p.put("RadioCable", V(0.13, 0.045, 0.045), C(0.6 - i * 0.02, 0.24 + i * 0.05, -0.7 + i * 0.025) * R(0, 0, i % 2 == 0 and 50 or -30), 0x1c1e22, M.Rubber, "Cylinder")
	end
	p.pill("BodyCam", 0.2, 0.28, 0.1, 0.045, C(-0.62, 0.08, -0.65), BLACK)
	p.put("CamLens", V(0.05, 0.12, 0.12), C(-0.62, 0.13, -0.7) * R(0, 90), 0x35506e, M.Glass, "Cylinder")
	p.put("CamLight", V(0.035, 0.035, 0.03), C(-0.56, 0.01, -0.7), 0xff3030, M.Neon, "Ball")

	p.limb = "LowerTorso" -- חגורת ציוד
	p.pill("Belt", 1.96, 0.2, 1.06, 0.42, C(0, 0.06, 0), BLACK, M.Leather)
	p.plate("Buckle", 0.32, 0.22, 0.05, 0.05, C(0, 0.06, -0.54), SILVER, M.Metal)
	p.put("BuckleIn", V(0.18, 0.1, 0.02), C(0, 0.06, -0.572), BLACK)
	for _, x in { -0.66, -0.34, 0.34, 0.66 } do
		p.put("BeltLoop", V(0.08, 0.26, 1.09), C(x * 0.8, 0.06, 0), 0x23262c, M.Leather)
	end
	p.pill("CuffPouch", 0.32, 0.26, 0.16, 0.06, C(-0.4, 0.05, 0.6), BLACK, M.Leather)
	for _, s in { -1, 1 } do -- אזיקים
		for i = 0, 7 do
			p.put("CuffRing", V(0.1, 0.035, 0.035), C(-0.4 + s * 0.1, 0.05, 0.69) * R(0, 0, i * 45) * C(0, 0.1, 0), SILVER, M.Metal, "Cylinder")
		end
	end
	p.rod("Baton", V(-1.02, 0.12, 0.2), V(-1.04, -0.92, 0.36), 0.12, 0x111317, M.Rubber)
	p.rod("BatonGrip", V(-1.02, 0.34, 0.17), V(-1.02, 0.02, 0.215), 0.15, 0x2a2d33, M.Rubber)
	p.tube("Spray", 0.1, 0.32, 0.16, 0x2a2d33, M.Metal, 0.5, -0.6)
	p.tube("SprayTop", 0.28, 0.06, 0.12, 0xe5342b, nil, 0.5, -0.6)
	p.tube("Torch", 0, 0.42, 0.12, 0x23262c, M.Metal, -0.96, -0.24)
	p.tube("TorchHead", 0.24, 0.1, 0.17, 0x23262c, M.Metal, -0.96, -0.24)

	for _, side in { "Left", "Right" } do
		local s = side == "Left" and -1 or 1
		local x = -s * 0.14
		p.limb = side .. "UpperArm"
		p.tube("CuffPiping", -0.27, 0.03, 0.875, GOLD, M.Fabric, x)
		emblem(C(x + s * 0.405, 0.06, 0) * R(0, s > 0 and 0 or 180), 0.36)
		for i = 0, 1 do -- דרגה
			for _, k in { -1, 1 } do
				p.put("Chevron", V(0.03, 0.045, 0.17), C(x + s * 0.412, -0.2 - i * 0.06, k * 0.065) * R(k * 28), GOLD, M.Metal)
			end
		end
		p.limb = side .. "LowerArm"
		p.tube("GloveCuff", -0.4, 0.2, 0.62, BLACK, M.Leather, x)
		p.tube("GloveStrap", -0.37, 0.07, 0.64, 0x3a4048, M.Fabric, x)
		if s < 0 then -- שעון
			p.tube("Watch", -0.17, 0.12, 0.62, 0x2a2d33, M.Rubber, x)
			p.put("WatchFace", V(0.05, 0.22, 0.22), C(x - 0.3, -0.17, 0), 0x0d1116, nil, "Cylinder")
			p.put("WatchFace", V(0.06, 0.16, 0.16), C(x - 0.3, -0.17, 0), 0x4fb4e0, M.Neon, "Cylinder")
		end
		p.limb = side .. "Hand"
		for i = 0, 3 do -- מגן פרקים
			p.ball("Knuckle", x + s * 0.17, -0.18, -0.21 + i * 0.14, 0.14, 0x2f343c, M.Rubber)
		end
		p.limb = side .. "UpperLeg"
		p.put("LegStripe", V(0.03, 0.86, 0.1), C(s * 0.428, 0.08, 0), 0x86aede, M.Fabric)
		p.pill("CargoPocket", 0.12, 0.4, 0.48, 0.05, C(s * 0.44, -0.24, 0.05), 0x203056, M.Fabric)
		p.put("CargoFlap", V(0.14, 0.1, 0.5), C(s * 0.44, -0.07, 0.05), NAVY, M.Fabric)
		if s > 0 then
			p.pill("Holster", 0.19, 0.52, 0.34, 0.07, C(0.52, 0.24, -0.1), BLACK, M.Leather)
			p.put("PistolGrip", V(0.12, 0.26, 0.16), C(0.54, 0.56, 0.02) * R(14), 0x2b2f36, M.Rubber)
			p.put("PistolTop", V(0.11, 0.12, 0.3), C(0.54, 0.52, -0.13), 0x3b4049, M.Metal)
			p.pill("ThighStrap", 0.94, 0.09, 0.94, 0.36, C(0, 0.12, 0), BLACK, M.Fabric)
		end
		p.limb = side .. "LowerLeg" -- מגן ברך
		p.plate("KneePad", 0.6, 0.5, 0.14, 0.16, C(0, 0.42, -0.42), 0x15171b, M.Rubber)
		p.plate("KneeCap", 0.42, 0.32, 0.08, 0.13, C(0, 0.43, -0.5), 0x323843)
		p.tube("KneeStrap", 0.3, 0.07, 0.86, BLACK, M.Fabric)
	end
	return model
end

------------------------------------------------------------------ דמויות מוכנות
Suit.outfits = {
	o_street = function(p) -- קפוצ'ון, ג'ינס ונעלי ספורט
		local TOP, DARK, WHITE = 0x7a3cf0, 0x5a24c4, 0xf6f7fa
		figure(p, { top = TOP, cuff = DARK, long = true, pants = 0x2a3f66, hem = 0x3b547f, shoe = WHITE, toe = WHITE, sole = 0x35e0c8, lace = 0x7a3cf0 })
		p.limb = "UpperTorso"
		p.pill("Rib", 1.92, 0.16, 0.98, 0.38, C(0, -0.76, 0), DARK, M.Fabric)
		p.tube("Hood", 0.74, 0.26, 1.02, DARK, M.Fabric)
		for i = 0, 6 do -- קפל עבה מאחורי הצוואר
			local a, b = math.rad(-15 + i * 30), math.rad(-15 + (i + 1) * 30)
			p.rod("Hood", V(math.cos(a) * 0.56, 0.72 - math.sin(a) * 0.08, math.sin(a) * 0.52), V(math.cos(b) * 0.56, 0.72 - math.sin(b) * 0.08, math.sin(b) * 0.52), 0.34, TOP, M.Fabric)
			p.ball("Hood", math.cos(b) * 0.56, 0.72 - math.sin(b) * 0.08, math.sin(b) * 0.52, 0.34, TOP, M.Fabric)
		end
		p.pill("Hood", 0.76, 0.5, 0.26, 0.12, C(0, 0.4, 0.5) * R(8), TOP, M.Fabric)
		p.put("Hood", V(0.76, 0.26, 0.26), C(0, 0.16, 0.465), TOP, M.Fabric, "Cylinder")
		p.plate("Pocket", 1.0, 0.42, 0.08, 0.14, C(0, -0.45, -0.47), DARK, M.Fabric)
		for _, s in { -1, 1 } do
			p.rod("String", V(s * 0.16, 0.66, -0.47), V(s * 0.17, 0.2, -0.5), 0.05, WHITE, M.Fabric)
			p.tube("StringTip", 0.17, 0.08, 0.065, 0x35e0c8, M.Neon, s * 0.17, -0.5)
		end
		p.put("Print", V(0.9, 0.24, 0.02), C(0, 0.02, -0.468), TOP, M.Fabric, nil, { "EILAT", 0x35e0c8, "Front" })
		p.put("Print", V(1.2, 0.32, 0.02), C(0, -0.24, 0.468), TOP, M.Fabric, nil, { "EILAT", 0x35e0c8, "Back" })
	end,
	o_suit = function(p) -- חליפה
		local JACKET, SHIRT = 0x171c2b, 0xf7f8fa
		figure(p, { top = JACKET, cuff = SHIRT, long = true, pants = JACKET, shoe = 0x15100d, sole = 0x0b0908, lace = 0x2a2019, sock = 0x0e1018 })
		p.limb = "UpperTorso"
		collar(p, SHIRT)
		for i = 0, 11 do -- החולצה נראית בצורת V
			p.put("ShirtFront", V(0.52 - i * 0.041, 0.065, 0.03), C(0, 0.58 - i * 0.06, -0.462), SHIRT, M.Fabric)
		end
		p.put("Knot", V(0.17, 0.15, 0.08), C(0, 0.6, -0.48), 0xb01c3a, M.Fabric)
		for i = 0, 4 do
			p.put("Tie", V(0.1 + i * 0.012, 0.14, 0.03), C(0, 0.47 - i * 0.13, -0.485), 0xb01c3a, M.Fabric)
		end
		for _, s in { -1, 1 } do
			p.bar("Lapel", V(s * 0.32, 0.62, -0.47), V(s * 0.05, -0.14, -0.49), 0.18, 0.035, 0x232a40, M.Fabric)
			p.plate("PocketFlap", 0.36, 0.09, 0.03, 0.03, C(s * 0.55, -0.45, -0.465), 0x232a40, M.Fabric)
		end
		for i = 0, 1 do
			p.put("Button", V(0.03, 0.07, 0.07), C(0, -0.24 - i * 0.2, -0.47) * R(0, 90), GOLD, M.Metal, "Cylinder")
		end
		p.put("Square", V(0.2, 0.09, 0.03), C(-0.5, 0.28, -0.465) * R(0, 0, 6), 0xb01c3a, M.Fabric)
		p.limb = "LeftLowerArm"
		p.tube("Watch", -0.3, 0.09, 0.75, GOLD, M.Metal, 0.14)
		p.put("WatchFace", V(0.05, 0.2, 0.2), C(-0.24, -0.3, 0), SILVER, M.Metal, "Cylinder")
	end,
	o_biker = function(p) -- חליפת רוכב
		local SUIT, RED = 0x14161b, 0xe2263c
		figure(p, { top = SUIT, topMat = M.Leather, cuff = RED, long = true, pants = SUIT, pantsMat = M.Leather, shoe = 0x1b1e24, toe = RED, sole = 0x2b2f36, glove = SUIT, boot = true })
		p.limb = "UpperTorso"
		p.tube("Collar", 0.78, 0.16, 0.8, RED, M.Leather)
		p.pill("Stripe", 1.89, 0.13, 0.95, 0.37, C(0, 0.0, 0), RED, M.Leather)
		p.pill("Stripe", 1.89, 0.05, 0.95, 0.37, C(0, -0.12, 0), 0xf4f5f7, M.Leather)
		p.put("Zip", V(0.05, 1.3, 0.03), C(0, 0.02, -0.475), SILVER, M.Metal)
		p.put("Number", V(0.6, 0.42, 0.02), C(0, 0.36, 0.475), SUIT, M.Leather, nil, { "18", 0xf4f5f7, "Back" })
		for i = 0, 4 do -- מגן גב
			p.plate("Spine", 0.5 - i * 0.03, 0.15, 0.1, 0.05, C(0, 0.05 - i * 0.17, 0.5), 0x2b2f36)
		end
		p.limb = "LowerTorso"
		p.pill("Belt", 1.9, 0.12, 1.0, 0.4, C(0, 0.12, 0), 0x2b2f36, M.Leather)
		for _, side in { "Left", "Right" } do
			local s = side == "Left" and -1 or 1
			p.limb = side .. "UpperArm"
			p.ball("Armor", -s * 0.14 + s * 0.09, 0.24, 0, 0.76, 0x2b2f36)
			p.put("ArmStripe", V(0.05, 0.6, 0.16), C(-s * 0.14 + s * 0.39, -0.2, 0), RED, M.Leather)
			p.limb = side .. "LowerArm"
			p.plate("Elbow", 0.42, 0.4, 0.12, 0.14, C(-s * 0.14, 0.32, 0.34), 0x2b2f36)
			p.limb = side .. "UpperLeg"
			p.put("LegStripe", V(0.03, 0.86, 0.18), C(s * 0.43, 0.08, 0), RED, M.Leather)
			p.limb = side .. "LowerLeg"
			p.plate("KneePad", 0.56, 0.5, 0.14, 0.18, C(0, 0.42, -0.4), 0x2b2f36)
			p.plate("KneeCap", 0.36, 0.1, 0.06, 0.04, C(0, 0.42, -0.48), RED)
		end
	end,
	o_astro = function(p) -- אסטרונאוט
		local WHITE, GREY, ORANGE = 0xf3f5f8, 0xaab3bd, 0xff7a2e
		figure(p, { top = WHITE, cuff = ORANGE, long = true, pants = WHITE, shoe = 0xdfe4ea, toe = 0xdfe4ea, sole = ORANGE, glove = 0xd5dbe2, boot = true })
		p.limb = "Head"
		p.ball("Bubble", 0, 0.06, 0, 1.96, 0xbfe6ff, M.Glass).Transparency = 0.72
		p.tube("NeckRing", -0.62, 0.16, 1.34, GREY, M.Metal)
		p.tube("NeckRing", -0.54, 0.06, 1.38, ORANGE, M.Metal)
		p.limb = "UpperTorso"
		p.plate("Panel", 0.9, 0.5, 0.18, 0.08, C(0, -0.02, -0.5), 0xdfe4ea)
		p.put("Screen", V(0.36, 0.24, 0.02), C(-0.2, 0.06, -0.6), 0x31e0ff, M.Neon)
		for i, color in { 0xff3b3b, 0xffc83d, 0x3ddc6a } do
			p.put("Light", V(0.05, 0.1, 0.1), C(-0.02 + i * 0.12, 0.1, -0.59) * R(0, 90), color, M.Neon, "Cylinder")
		end
		p.put("Knob", V(0.08, 0.18, 0.18), C(0.22, -0.12, -0.6) * R(0, 90), GREY, M.Metal, "Cylinder")
		p.pill("Pack", 1.3, 1.4, 0.55, 0.16, C(0, 0.02, 0.72), 0xe4e8ed)
		for _, s in { -1, 1 } do
			p.tube("Oxygen", 0.05, 1.1, 0.36, ORANGE, M.Metal, s * 0.42, 1.0)
			p.ball("Oxygen", s * 0.42, 0.6, 1.0, 0.36, GREY, M.Metal)
			for i = 0, 4 do -- צינור אוויר
				local a, b = i / 5, (i + 1) / 5
				p.rod("Hose", V(s * (0.35 + math.sin(a * 3.14) * 0.3), -0.1 + a * 0.55, -0.56 + a * 0.12), V(s * (0.35 + math.sin(b * 3.14) * 0.3), -0.1 + b * 0.55, -0.56 + b * 0.12), 0.1, GREY, M.Rubber)
			end
		end
		p.limb = "LowerTorso"
		p.pill("Belt", 1.94, 0.16, 1.02, 0.4, C(0, 0.1, 0), ORANGE, M.Fabric)
		for _, side in { "Left", "Right" } do
			local x = side == "Left" and 0.14 or -0.14
			p.limb = side .. "UpperArm"
			p.tube("Band", -0.1, 0.12, 0.86, ORANGE, M.Fabric, x)
			p.limb = side .. "LowerArm"
			p.tube("Ring", -0.46, 0.1, 0.76, GREY, M.Metal, x)
			p.limb = side .. "UpperLeg"
			p.pill("Band", 0.93, 0.12, 0.93, 0.35, C(0, -0.1, 0), ORANGE, M.Fabric)
		end
	end,
}
-- בובת תצוגה לחנות, מעט חלקים
function Suit.doll(put, color, joint)
	put("Head", V(1.1, 1.16, 1.16), C(0, 4.6, 0) * UP, color, nil, "Cylinder")
	put("Neck", V(0.3, 0.56, 0.56), C(0, 4.02, 0) * UP, joint, nil, "Cylinder")
	put("Torso", V(1.86, 0.92, 0.92), C(0, 3.5, 0), color, nil, "Cylinder")
	put("Torso", V(1.86, 1.4, 0.6), C(0, 2.8, 0), color)
	put("Torso", V(1.5, 1.4, 0.92), C(0, 2.8, 0), color)
	for _, s in { -1, 1 } do
		for _, z in { -0.28, 0.28 } do
			put("Torso", V(1.4, 0.36, 0.36), C(s * 0.75, 2.8, z) * UP, color, nil, "Cylinder")
		end
		put("Shoulder", V(0.8, 0.8, 0.8), C(s * 1.36, 3.55, 0), joint, nil, "Ball")
		put("Arm", V(1.5, 0.72, 0.72), C(s * 1.36, 2.8, 0) * UP, color, nil, "Cylinder")
		put("Hand", V(0.62, 0.62, 0.62), C(s * 1.36, 2.02, 0), joint, nil, "Ball")
		put("Leg", V(1.9, 0.84, 0.84), C(s * 0.48, 1.15, 0) * UP, color, nil, "Cylinder")
		put("Knee", V(0.88, 0.88, 0.88), C(s * 0.48, 1.1, 0), joint, nil, "Ball")
		put("Foot", V(0.24, 0.86, 0.86), C(s * 0.48, 0.12, -0.1) * UP, joint, nil, "Cylinder")
	end
end
Suit.pen = pen
function Suit.build(parent)
	local all = B.folder(parent, "Outfits")
	for id, draw in Suit.outfits do
		draw(pen(B.folder(all, id, "Model")))
	end
	return all
end

return Suit
