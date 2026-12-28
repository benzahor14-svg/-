-- קוד מתנה אישי: HMAC-SHA256 של מספר השחקן עם מפתח סודי. הבוט בדיסקורד מחשב בדיוק אותו דבר (eilat-discord/src/gift.js)
local Codes = {}

local K = {}
do -- הקבועים של SHA-256: 32 הביטים הראשונים של השבר משורש שלישי של הראשוניים
	local function prime(n)
		for d = 2, math.floor(math.sqrt(n)) do
			if n % d == 0 then
				return false
			end
		end
		return true
	end
	-- חישוב מדויק בשלמים: שורש שלישי של p, עם 32 ביטים אחרי הנקודה, לפי חיפוש בינארי במספרים ארוכים
	local function cubeFits(whole, part, p)
		-- (whole + part/2^32)^3 <= p ?
		local limbs = { part % 65536, part // 65536, whole } -- בסיס 2^16
		local function times(a, b)
			local out = table.create(#a + #b, 0)
			for i, x in a do
				local carry = 0
				for j, y in b do
					local v = out[i + j - 1] + x * y + carry
					out[i + j - 1], carry = v % 65536, v // 65536
				end
				out[i + #b] += carry
			end
			return out
		end
		local cube = times(times(limbs, limbs), limbs) -- 96 ביטים של שבר = 6 ספרות
		local high = 0
		for i = #cube, 7, -1 do
			high = high * 65536 + cube[i]
		end
		return high < p
	end
	local n = 2
	while #K < 64 do
		if prime(n) then
			local whole = 1
			while (whole + 1) ^ 3 <= n do
				whole += 1
			end
			local low, high = 0, 2 ^ 32
			while high - low > 1 do
				local mid = (low + high) // 2
				if cubeFits(whole, mid, n) then
					low = mid
				else
					high = mid
				end
			end
			table.insert(K, low)
		end
		n += 1
	end
end

local function sha256(text: string): string
	local h = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
	local bits = #text * 8
	text ..= "\128" .. string.rep("\0", (55 - #text) % 64) .. string.pack(">I8", bits)
	local rotate, xor, band = bit32.rrotate, bit32.bxor, bit32.band
	for at = 1, #text, 64 do
		local w = { string.unpack(">" .. string.rep("I4", 16), text, at) }
		for i = 17, 64 do
			local x, y = w[i - 15], w[i - 2]
			w[i] = (w[i - 16] + xor(rotate(x, 7), rotate(x, 18), bit32.rshift(x, 3)) + w[i - 7] + xor(rotate(y, 17), rotate(y, 19), bit32.rshift(y, 10))) % 2 ^ 32
		end
		local a, b, c, d, e, f, g, k = table.unpack(h)
		for i = 1, 64 do
			local t1 = k + xor(rotate(e, 6), rotate(e, 11), rotate(e, 25)) + xor(band(e, f), band(bit32.bnot(e), g)) + K[i] + w[i]
			local t2 = xor(rotate(a, 2), rotate(a, 13), rotate(a, 22)) + xor(band(a, b), band(a, c), band(b, c))
			a, b, c, d, e, f, g, k = (t1 + t2) % 2 ^ 32, a, b, c, (d + t1) % 2 ^ 32, e, f, g
		end
		for i, v in { a, b, c, d, e, f, g, k } do
			h[i] = (h[i] + v) % 2 ^ 32
		end
	end
	return string.pack(">I4I4I4I4I4I4I4I4", table.unpack(h))
end

local function hmac(key: string, text: string): string
	if #key > 64 then
		key = sha256(key)
	end
	key ..= string.rep("\0", 64 - #key)
	local inner, outer = {}, {}
	for i = 1, 64 do
		local byte = string.byte(key, i)
		inner[i], outer[i] = string.char(bit32.bxor(byte, 0x36)), string.char(bit32.bxor(byte, 0x5c))
	end
	return sha256(table.concat(outer) .. sha256(table.concat(inner) .. text))
end

local LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" -- 32 תווים, בלי O/0 ו-I/1 שמתבלבלים

function Codes.make(key: string, userId: number): string
	local hash, out = hmac(key, "gift:" .. string.format("%d", userId)), {}
	for i = 1, 10 do
		local n = string.byte(hash, i) % 32 + 1
		out[i] = string.sub(LETTERS, n, n)
	end
	return "EILAT-" .. table.concat(out, "", 1, 5) .. "-" .. table.concat(out, "", 6, 10)
end

function Codes.clean(text: string): string
	return (string.gsub(string.upper(text), "[^%w]", ""))
end

return Codes
