-- Saving and loading. A profile that failed to load is never written back, so nobody loses progress.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

export type Egg = { Slot: number, Stage: number, Variant: string, Left: number }
export type PendingEgg = { Stage: number, Variant: string }
export type Profile = {
	Cash: number,
	Speed: number,
	Tread: number,
	Slots: number,
	Shields: number,
	Eggs: { Egg },
	Pending: { PendingEgg }, -- bought eggs waiting for a free slot
	Receipts: { string },
}

local Data = {}

local store: DataStore? = nil
local top: OrderedDataStore? = nil
local ok, err = pcall(function()
	store = DataStoreService:GetDataStore("EggEmpire_v1")
	top = DataStoreService:GetOrderedDataStore("EggEmpire_TopCash_v1")
end)
if not ok then
	warn("[EggEmpire] No saving here (publish the game and enable Studio API access):", err)
end

local function fresh(): Profile
	return {
		Cash = 0,
		Speed = Config.StartSpeed,
		Tread = 1,
		Slots = Config.StartSlots,
		Shields = 1,
		Eggs = {},
		Pending = {},
		Receipts = {},
	}
end

-- Returns profile, canSave
function Data.load(userId: number): (Profile, boolean)
	local profile: any = fresh()
	if not store then
		return profile, false
	end
	local tries = if RunService:IsStudio() then 1 else 4
	for attempt = 1, tries do
		local success, saved = pcall(function()
			return (store :: DataStore):GetAsync("p" .. userId)
		end)
		if success then
			if type(saved) == "table" then
				for key, default in fresh() :: any do
					if type(saved[key]) == type(default) then
						profile[key] = saved[key]
					end
				end
			end
			return profile, true
		end
		warn("[EggEmpire] load failed", saved)
		if attempt < tries then
			task.wait(attempt * 2)
		end
	end
	return profile, false
end

function Data.save(userId: number, profile: Profile): boolean
	if not store then
		return false
	end
	for attempt = 1, 3 do
		local success, problem = pcall(function()
			(store :: DataStore):SetAsync("p" .. userId, profile, { userId })
		end)
		if success then
			return true
		end
		warn("[EggEmpire] save failed", problem)
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false
end

function Data.saveTop(userId: number, cash: number)
	if top then
		pcall(function()
			(top :: OrderedDataStore):SetAsync("" .. userId, math.floor(cash))
		end)
	end
end

-- { [userId] = cash } of the best 10 ever, or nil when unavailable
function Data.readTop(): { [number]: number }?
	if not top then
		return nil
	end
	local success, result = pcall(function()
		local out: { [number]: number } = {}
		for _, entry in (top :: OrderedDataStore):GetSortedAsync(false, 10):GetCurrentPage() do
			local id = tonumber(entry.key)
			if id then
				out[id] = entry.value
			end
		end
		return out
	end)
	return if success then result else nil
end

return Data
