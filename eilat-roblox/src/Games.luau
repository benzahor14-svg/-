-- משחקים ועבודות: משלוחים, מרוץ, קפיצות, מטווח, דיג, חווה, שוק וכדורגל. השרת בודק הכול, הלקוח רק מציג
return function(kit)
	local Config, Points, profiles = kit.Config, kit.Points, kit.profiles
	local City = kit.Map:WaitForChild("City")
	local games = {}
	local sessions = {} -- [player] = { kind, at, step, close }
	local rested = {} -- [player] = { [kind] = מתי אפשר שוב לקבל פרס }

	local function now()
		return workspace:GetServerTimeNow()
	end
	local function show(player, info)
		kit.Push:FireClient(player, "game", info)
	end
	local function pay(player, amount, label)
		local data = profiles[player]
		data.money = math.min(data.money + amount, Config.AdminMoney.MaxBalance)
		kit.addTo(data.log, { text = label, amount = amount, at = os.time() }, 20)
		kit.dirty[player] = true
		kit.publish(player)
	end
	local function stop(player, text, bad)
		local session = sessions[player]
		if not session then
			return
		end
		sessions[player] = nil
		if session.close then
			session.close()
		end
		show(player, { done = true, text = text, bad = bad })
	end
	local function win(player, kind, amount, text)
		rested[player] = rested[player] or {}
		rested[player][kind] = now() + Config.Games[kind].Rest
		pay(player, amount, Config.Games[kind].Name)
		stop(player, text .. " · +₪" .. amount)
	end
	local function flat(a, b)
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function ordered(folder)
		local list = folder:GetChildren()
		table.sort(list, function(a, b)
			return tonumber(a.Name) < tonumber(b.Name)
		end)
		return list
	end

	local begin = {}

	---- משלוח: לוקחים חבילה ומביאים לכתובת לפני שנגמר הזמן
	function begin.delivery(player, root)
		local far = {}
		for _, place in Points.Deliveries:GetChildren() do
			if flat(place.Position, root.Position) > 140 then
				table.insert(far, place)
			end
		end
		local goal = far[math.random(#far)]
		local distance = flat(goal.Position, root.Position)
		local reward = math.floor(Config.Games.delivery.Base + distance * Config.Games.delivery.PerStud)
		local ends = now() + 30 + distance / 8
		show(player, { kind = "delivery", title = "📦 משלוח אל " .. goal.Name, text = "₪" .. reward .. " אם מגיעים בזמן", at = goal.Position, ends = ends })
		return { step = function(body)
			if flat(body.Position, goal.Position) < 14 and math.abs(body.Position.Y - goal.Position.Y) < 14 then
				win(player, "delivery", reward, "המשלוח נמסר")
			elseif now() > ends then
				stop(player, "המשלוח התקרר, נגמר הזמן", true)
			end
		end }
	end

	---- מרוץ: עוברים בשערים לפי הסדר ברכב. השעון מתחיל בקו הזינוק
	local gates = ordered(Points.Race)
	function begin.race(player)
		local info, nextGate, started, last = Config.Games.race, 1, nil, nil
		local function tell()
			show(player, {
				kind = "race", title = "🏁 " .. info.Name, text = started and "שער " .. nextGate - 1 .. " מתוך " .. #gates - 1 or "עולים על רכב ועוברים בקו הזינוק",
				at = gates[nextGate].Position, since = started, ends = not started and now() + 120 or nil,
			})
		end
		tell()
		local opened = now()
		return { step = function(body)
			local humanoid = kit.humanoidOf(player)
			local seat = humanoid and humanoid.SeatPart
			local driving = seat ~= nil and seat.Name == "DriverSeat"
			if started and now() - started > info.Limit or not started and now() - opened > 120 then
				stop(player, "נגמר הזמן במרוץ", true)
			elseif driving and flat(body.Position, gates[nextGate].Position) < 20 then
				if last and flat(gates[nextGate].Position, gates[nextGate - 1].Position) / math.max(now() - last, 0.01) > 260 then
					stop(player, "המרוץ בוטל", true) -- מהר יותר מכל רכב במשחק
					return
				end
				last = now()
				started = started or last
				nextGate += 1
				if gates[nextGate] then
					tell()
					return
				end
				local time = last - started
				for _, medal in info.Medals do
					if time <= medal.Time then
						win(player, "race", medal.Pay, string.format("מדליית %s! %.1f שניות", medal.Name, time))
						return
					end
				end
				stop(player, "סיימת את המרוץ")
			end
		end }
	end

	---- מסלול קפיצות: נופלים, חוזרים לנקודה האחרונה
	local flags = ordered(Points.Obby)
	function begin.obby(player, root)
		local info, nextFlag, ends = Config.Games.obby, 1, now() + Config.Games.obby.Limit
		local back = root.CFrame
		local function tell()
			show(player, { kind = "obby", title = "🤸 " .. info.Name, text = "נקודה " .. nextFlag .. " מתוך " .. #flags, at = flags[nextFlag].Position, ends = ends })
		end
		tell()
		return { step = function(body)
			local goal = flags[nextFlag].Position
			if now() > ends then
				stop(player, "נגמר הזמן", true)
			elseif flat(body.Position, back.Position) > 260 then
				stop(player, "יצאת מהמסלול", true)
			elseif (body.Position - goal).Magnitude < 7 then
				back = flags[nextFlag].CFrame
				nextFlag += 1
				if flags[nextFlag] then
					tell()
				else
					win(player, "obby", info.Pay, "הגעת לפסגה!")
				end
			elseif nextFlag > 1 and body.Position.Y < 5 then
				player.Character:PivotTo(back)
			end
		end }
	end

	---- מטווח: מקבלים אקדח, ופוגעים במטרה שנדלקת
	local shooter
	local targets = City.Range.Targets:GetChildren()
	local OFF, ON = Color3.fromRGB(90, 95, 100), Color3.fromRGB(255, 70, 40)
	local lit
	local function light(target)
		if lit then
			lit.Color, lit.Material = OFF, Enum.Material.SmoothPlastic
		end
		lit = target
		if lit then
			lit.Color, lit.Material = ON, Enum.Material.Neon
		end
	end
	local function another()
		local pick
		repeat
			pick = targets[math.random(#targets)]
		until pick ~= lit
		light(pick)
	end
	function begin.range(player)
		if shooter then
			return nil, "מישהו מתאמן עכשיו, חכה רגע"
		end
		local info, hits, ends = Config.Games.range, 0, now() + Config.Games.range.Seconds
		shooter = player
		local tool = kit.tools.pistol:Clone()
		tool.Name = "אקדח מטווח"
		tool:SetAttribute("Loan", true)
		tool:SetAttribute("Ammo", Config.Weapons.pistol.Mag)
		tool.Parent = player.Backpack
		local humanoid = kit.humanoidOf(player)
		humanoid:EquipTool(tool)
		local function tell()
			show(player, { kind = "range", title = "🎯 " .. info.Name, text = "פגיעות: " .. hits .. " · יורים במטרה הכתומה", ends = ends })
		end
		another()
		tell()
		return {
			hit = function(part, gun)
				if part == lit and gun == tool then
					hits += 1
					another()
					tell()
				end
			end,
			step = function(body)
				if flat(body.Position, Points.Range.Position) > 60 then
					stop(player, "יצאת מהמטווח", true)
				elseif now() > ends then
					if hits > 0 then
						win(player, "range", math.min(hits * info.PayPerHit, info.MaxPay), hits .. " פגיעות")
					else
						stop(player, "לא פגעת הפעם, נסה שוב", true)
					end
				end
			end,
			close = function()
				shooter = nil
				light(nil)
				tool:Destroy()
			end,
		}
	end
	function games.hit(player, tool, part)
		local session = sessions[player]
		if session and session.hit then
			session.hit(part, tool)
		end
	end
	function games.atRange(player)
		local root = kit.rootOf(player)
		return root ~= nil and math.abs(root.Position.X - 246) < 48 and root.Position.Z > -366 and root.Position.Z < -240
	end

	---- דיג: כשהדג נושך לוחצים מהר
	function begin.fish(player, root)
		local info, spot = Config.Games.fish, root.Position
		local session, bite = {}, nil
		local function cast(text)
			bite = now() + 3 + math.random() * 5
			session.told = false
			show(player, { kind = "fish", title = "🎣 דיג", text = text or "החכה במים, מחכים לדג..." })
		end
		cast()
		function session.step(body)
			if flat(body.Position, spot) > 12 then
				stop(player, "הפסקת לדוג")
			elseif not session.told and now() >= bite then
				session.told, bite = true, now()
				show(player, { kind = "fish", title = "🎣 דיג", text = "יש דג! למשוך!", bite = true })
			elseif session.told and now() - bite > info.Window + 0.5 then
				cast("הדג ברח. זורקים שוב...")
			end
		end
		function session.pull()
			if not session.told then
				cast("משכת מוקדם מדי. זורקים שוב...")
				return
			end
			local roll, sum = math.random() * 100, 0
			for _, fish in info.Fish do
				sum += fish.Chance
				if roll <= sum or fish == info.Fish[#info.Fish] then
					pay(player, fish.Pay, "דיג: " .. fish.Name)
					cast("תפסת " .. fish.Name .. "! +₪" .. fish.Pay)
					return
				end
			end
		end
		return session
	end
	function kit.actions.pull(player)
		local session = sessions[player]
		if not session or not session.pull or not kit.isFree(player) then
			return { ok = false }
		end
		session.pull()
		return { ok = true }
	end
	function kit.actions.stopGame(player)
		stop(player, "הפסקת")
		return { ok = true }
	end

	local function start(player, kind)
		local root, info = kit.rootOf(player), Config.Games[kind]
		if not root or not info or not begin[kind] then
			return
		end
		local current = sessions[player]
		if current then
			kit.notify(player, current.kind == kind and "כבר התחלת" or "קודם מסיימים את מה שהתחלת, או לוחצים X", true)
			return
		end
		local left = (rested[player] and rested[player][kind] or 0) - now()
		if left > 0 then
			kit.notify(player, "אפשר שוב בעוד " .. math.ceil(left) .. " שניות", true)
			return
		end
		local session, problem = begin[kind](player, root)
		if not session then
			kit.notify(player, problem, true)
			return
		end
		session.kind = kind
		sessions[player] = session
	end

	------------------------------------------------------------ חווה, שוק ואוכל
	local function pick(player, prompt, id)
		local data, crop = profiles[player], Config.Farm.Crops[id]
		local carried = 0
		for _, amount in data.bag do
			carried += amount
		end
		if carried >= Config.Farm.Bag then
			kit.notify(player, "השק מלא! מוכרים בשוק אילת", true)
			return
		end
		data.bag[id] = (data.bag[id] or 0) + 1
		kit.dirty[player] = true
		kit.publish(player)
		kit.notify(player, "קטפת " .. crop.Name .. " · " .. carried + 1 .. "/" .. Config.Farm.Bag)
		local plant = prompt.Parent.Parent
		local function grow(ripe)
			prompt.Enabled = ripe
			for _, part in plant:GetChildren() do
				if part.Name == "Fruit" then
					part.Transparency = ripe and 0 or 1
				end
			end
		end
		grow(false)
		task.delay(Config.Farm.Regrow, grow, true)
	end
	local function sell(player)
		local data, sum, count = profiles[player], 0, 0
		for id, amount in data.bag do
			sum += Config.Farm.Crops[id] and Config.Farm.Crops[id].Price * amount or 0
			count += amount
		end
		if count == 0 then
			kit.notify(player, "השק ריק. קוטפים ירקות בחווה", true)
			return
		end
		data.bag = {}
		pay(player, sum, "מכירת ירקות")
		kit.notify(player, "מכרת " .. count .. " ירקות ב-₪" .. sum)
	end
	local function charge(player, price, label)
		local data = profiles[player]
		if data.money < price then
			kit.notify(player, "חסרים לך ₪" .. price - data.money, true)
			return false
		end
		data.money -= price
		kit.addTo(data.log, { text = label, amount = -price, at = os.time() }, 20)
		kit.dirty[player] = true
		kit.publish(player)
		return true
	end
	local function eat(player, id)
		local food, humanoid = Config.Foods[id], kit.humanoidOf(player)
		if not food or not humanoid or not charge(player, food.Price, food.Name) then
			return
		end
		if food.Heal then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + food.Heal)
		end
		if food.Energy then
			player:SetAttribute("Energy", now() + food.Energy)
		end
		kit.notify(player, food.Energy and "אנרגיה! " .. food.Energy .. " שניות רצים מהר יותר (Shift)" or "בתיאבון! הבריאות עלתה")
	end
	function games.buyRockets(player)
		local info = Config.Items.fireworks
		if kit.isFree(player) and charge(player, info.Price, info.Name) then
			profiles[player].rockets += info.Pack
			kit.publish(player)
			kit.notify(player, "קנית " .. info.Name .. ". מדליקים ב'הדברים שלי' (B)")
		end
	end
	local lastRocket = {}
	function kit.actions.rocket(player)
		local data, root = profiles[player], kit.rootOf(player)
		if not root or not kit.isFree(player) or data.rockets < 1 then
			return { ok = false, message = "אין לך זיקוקים" }
		elseif now() - (lastRocket[player] or -10) < 1.5 then
			return { ok = false, message = "לאט לאט" }
		end
		lastRocket[player] = now()
		data.rockets -= 1
		kit.dirty[player] = true
		kit.publish(player)
		kit.Push:FireAllClients("firework", { at = root.Position + root.CFrame.LookVector * 5, seed = math.random(1, 1e6) })
		return { ok = true }
	end

	function games.prompt(player, prompt, kind, id)
		if not kit.isFree(player) then
			return
		end
		if kind == "crop" then
			pick(player, prompt, id)
		elseif kind == "sell" then
			sell(player)
		elseif kind == "food" then
			eat(player, id)
		else
			start(player, id)
		end
	end
	function games.leave(player)
		stop(player)
		rested[player], lastRocket[player] = nil, nil
	end

	------------------------------------------------------------ כדורגל
	local ball = City.Stadium.Ball
	local spot, wait = ball.CFrame, 0
	ball.Anchored = false
	local function kickoff()
		ball.AssemblyLinearVelocity, ball.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		ball.CFrame = spot
	end
	local function football()
		if wait > 0 then
			wait -= 1
			if wait == 0 then
				kickoff()
			end
			return
		end
		local at = ball.Position
		for name, side in { GoalWest = "המערבי", GoalEast = "המזרחי" } do
			local goal = Points[name]
			local off = at - goal.Position
			if math.abs(off.X) < goal.Size.X / 2 and math.abs(off.Z) < goal.Size.Z / 2 and off.Y < goal.Size.Y / 2 then
				wait = 12
				for player in profiles do
					local root = kit.rootOf(player)
					if root and flat(root.Position, spot.Position) < 120 then
						kit.notify(player, "⚽ גוֹל! בשער " .. side)
					end
				end
				return
			end
		end
		if at.Y < -5 or math.abs(at.X - spot.Position.X) > 75 or math.abs(at.Z - spot.Position.Z) > 62 then
			kickoff()
		end
	end

	local function tick()
		for player, session in table.clone(sessions) do
			local root = kit.rootOf(player)
			if not profiles[player] or not root or not kit.isFree(player) then
				stop(player, "המשחק נעצר", true)
			else
				session.step(root)
			end
		end
		football()
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			local ok, problem = pcall(tick)
			if not ok then
				warn("[אילת] שגיאה במשחקים:", problem)
			end
		end
	end)
	return games
end
