-- סימולציית משחק 11 על 11. מודול טהור: בלי שירותים של Roblox, כדי שאפשר יהיה לבדוק אותו.
-- שחקנים 1..11 בית, 12..22 חוץ. מגרש: x ב- ±150, z ב- ±97
local MatchSim = {}
MatchSim.__index = MatchSim

local BASE = {
	{ -143, 0 },
	{ -96, -58 }, { -106, -20 }, { -106, 20 }, { -96, 58 },
	{ -50, -38 }, { -60, 0 }, { -50, 38 },
	{ -8, -58 }, { 2, 0 }, { -8, 58 },
}

local function clamp(x, a, b)
	return math.max(a, math.min(b, x))
end

function MatchSim.new(seed: number)
	local self = setmetatable({}, MatchSim)
	self.rng = Random.new(seed)
	self.half = 1
	self.t = 0
	self.players = {}
	for i = 1, 22 do
		self.players[i] = { x = 0, z = 0, tx = 0, tz = 0, speed = 20, team = if i <= 11 then 1 else 2, slot = (i - 1) % 11 + 1 }
	end
	self.ball = { x = 0, y = 0.8, z = 0 }
	self.holder = nil
	self.flight = nil
	self.pause = 0
	self:lineup()
	return self
end

-- כיוון ההתקפה: במחצית הראשונה הבית תוקף ל-x+, ובשנייה אל יציע הקופים
function MatchSim:dir(team: number): number
	local d = if self.half == 1 then 1 else -1
	return if team == 1 then d else -d
end

function MatchSim:home(i: number)
	local p = self.players[i]
	local b = BASE[p.slot]
	local d = self:dir(p.team)
	return b[1] * d, b[2] * d
end

-- השחקנים עומדים בשורה לפני פתיחת המשחק
function MatchSim:lineup()
	for i, p in self.players do
		p.x = (if p.team == 1 then -6 else 6) + (if p.team == 1 then -1 else 1) * (p.slot - 1) * 4
		p.z = -60
	end
	self.ball.x, self.ball.y, self.ball.z = 0, 0.8, 0
end

function MatchSim:kickoff(team: number)
	self.flight = nil
	self.holder = if team == 1 then 10 else 21
	self.hold = 1.2
	self.pause = 2.5
	self.resetting = team
	self.ball.x, self.ball.y, self.ball.z = 0, 0.8, 0
end

function MatchSim:startHalf(half: number)
	self.half = half
	self:kickoff(if half == 1 then 1 else 2)
end

function MatchSim:fly(x, y, z, speed, arc, kind, target)
	local b = self.ball
	local dist = math.sqrt((x - b.x) ^ 2 + (z - b.z) ^ 2)
	self.flight = { x0 = b.x, y0 = b.y, z0 = b.z, x1 = x, y1 = y, z1 = z, t = 0, dur = math.max(0.25, dist / speed), arc = arc, kind = kind, target = target, team = self.players[self.holder].team }
	self.holder = nil
end

function MatchSim:decide(atmos: number, events)
	local rng = self.rng
	local me = self.players[self.holder]
	local d = self:dir(me.team)
	local distGoal = math.abs(150 * d - me.x)
	local keeper = (if me.team == 1 then 11 else 0) + 1
	if me.slot ~= 1 and distGoal < 74 and math.abs(me.z) < 55 and rng:NextNumber() < 0.5 then
		local pg = if me.team == 1 then 0.22 + atmos * 0.0016 else 0.26 - atmos * 0.001
		local r = rng:NextNumber()
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		if r < pg then
			self:fly(152.5 * d, rng:NextNumber(1, 5.8), side * rng:NextNumber(4, 9), 105, 1.5, "goal")
		elseif r < pg + 0.42 then
			self:fly(146 * d, rng:NextNumber(1, 4.5), side * rng:NextNumber(0, 7), 105, 1, "save", keeper)
		else
			self:fly(162 * d, rng:NextNumber(3, 11), side * rng:NextNumber(13, 24), 105, 2, "miss", keeper)
		end
		table.insert(events, { "shot", me.team })
		return
	end
	-- מסירה לחבר פנוי, עם העדפה קדימה
	local best, score = nil, -1e9
	local first = if me.team == 1 then 1 else 12
	for i = first, first + 10 do
		local p = self.players[i]
		if i ~= self.holder and p.slot ~= 1 then
			local dx, dz = p.x - me.x, p.z - me.z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist > 14 and dist < 115 then
				local s = dx * d * 0.6 - math.abs(dist - 45) * 0.35 + rng:NextNumber(0, 45)
				if s > score then
					best, score = i, s
				end
			end
		end
	end
	best = best or first + 6
	local target = self.players[best]
	if rng:NextNumber() < 0.13 then
		-- חטיפה: היריב הקרוב ביותר למקבל
		local near = 1e9
		local of = if me.team == 1 then 12 else 1
		for i = of + 1, of + 10 do
			local p = self.players[i]
			local q = (p.x - target.x) ^ 2 + (p.z - target.z) ^ 2
			if q < near then
				near, best = q, i
			end
		end
	end
	local to = self.players[best]
	local lead = self:dir(to.team) * 7
	local x, z = clamp(to.x + lead, -142, 142), clamp(to.z + rng:NextNumber(-5, 5), -92, 92)
	local dist = math.sqrt((x - me.x) ^ 2 + (z - me.z) ^ 2)
	self:fly(x, 0.8, z, 62, if dist > 60 then 11 else 1.2, "pass", best)
	table.insert(events, { "kick" })
end

-- מקדם את המשחק ומחזיר רשימת אירועים
function MatchSim:step(dt: number, atmos: number)
	local events = {}
	self.t += dt
	local b = self.ball
	if self.pause > 0 then
		self.pause -= dt
		if self.resetting then
			for i, p in self.players do
				p.tx, p.tz = self:home(i)
				if i == self.holder then
					p.tx, p.tz = -self:dir(p.team) * 1.5, 0
				end
				p.speed = 34
			end
			if self.pause <= 0 then
				self.resetting = nil
				table.insert(events, { "whistle" })
			end
		elseif self.pause <= 0 and self.scored then
			self:kickoff(if self.scored == 1 then 2 else 1)
			self.scored = nil
		end
	else
		local f = self.flight
		if f then
			f.t += dt
			local a = math.min(1, f.t / f.dur)
			b.x, b.z = f.x0 + (f.x1 - f.x0) * a, f.z0 + (f.z1 - f.z0) * a
			b.y = f.y0 + (f.y1 - f.y0) * a + math.sin(a * math.pi) * f.arc
			if a >= 1 then
				self.flight = nil
				if f.kind == "goal" then
					b.y = 0.8
					self.pause = 7
					self.scored = f.team
					table.insert(events, { "goal", f.team })
				else
					if f.kind ~= "pass" then
						table.insert(events, { f.kind, f.team })
					end
					self.holder = f.target
					self.hold = if f.kind == "pass" then self.rng:NextNumber(0.5, 1.9) else 1.8
					if f.kind == "miss" then
						local g = self.players[f.target]
						b.x, b.z = g.x, g.z
					end
				end
			end
		elseif self.holder then
			local p = self.players[self.holder]
			local d = self:dir(p.team)
			p.tx = clamp(p.x + d * 20, -138, 138)
			p.tz = clamp(p.z * 0.97 + math.sin(self.t * 1.3 + p.slot) * 9, -90, 90)
			if p.slot == 1 then
				p.tx, p.tz = self:home(self.holder)
			end
			p.speed = 17
			self.hold -= dt
			if self.hold <= 0 then
				self:decide(atmos, events)
			end
		end
		-- תנועה בלי כדור
		local press = { 0, 0 }
		local dist = { 1e9, 1e9 }
		for i, p in self.players do
			if p.slot ~= 1 then
				local q = (p.x - b.x) ^ 2 + (p.z - b.z) ^ 2
				if q < dist[p.team] then
					dist[p.team], press[p.team] = q, i
				end
			end
		end
		local owner = if self.holder then self.players[self.holder].team elseif self.flight then self.flight.team else 0
		for i, p in self.players do
			if i == self.holder then
				continue
			end
			local hx, hz = self:home(i)
			p.speed = 20
			if p.slot == 1 then
				p.tx, p.tz = hx, clamp(b.z * 0.14, -9, 9)
				if self.flight and self.flight.target == i then
					p.tx, p.tz, p.speed = clamp(self.flight.x1, -147, 147), clamp(self.flight.z1, -11, 11), 30
				end
			elseif self.flight and self.flight.target == i then
				p.tx, p.tz, p.speed = self.flight.x1, self.flight.z1, 27
			elseif press[p.team] == i and owner ~= p.team then
				p.tx, p.tz, p.speed = b.x - self:dir(p.team) * 3, b.z, 22
			else
				local push = if owner == p.team then 24 else -4
				p.tx = clamp(hx + b.x * 0.62 + self:dir(p.team) * push, -138, 138)
				p.tz = clamp(hz + b.z * 0.22 + math.sin(self.t * 0.6 + i) * 6, -92, 92)
			end
		end
	end
	for _, p in self.players do
		local dx, dz = p.tx - p.x, p.tz - p.z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist > 0.3 then
			local m = math.min(dist, p.speed * dt)
			p.x += dx / dist * m
			p.z += dz / dist * m
		end
	end
	if self.holder and not self.flight then
		local p = self.players[self.holder]
		b.x, b.y, b.z = p.x + self:dir(p.team) * 1.9, 0.8, p.z
	end
	return events
end

-- אורזים מיקומים ל-buffer קטן לשידור
function MatchSim:pack(): buffer
	local buf = buffer.create(22 * 4 + 6)
	for i, p in self.players do
		buffer.writei16(buf, (i - 1) * 4, math.floor(p.x * 100))
		buffer.writei16(buf, (i - 1) * 4 + 2, math.floor(p.z * 100))
	end
	buffer.writei16(buf, 88, math.floor(self.ball.x * 100))
	buffer.writei16(buf, 90, math.floor(self.ball.y * 100))
	buffer.writei16(buf, 92, math.floor(self.ball.z * 100))
	return buf
end

return MatchSim
