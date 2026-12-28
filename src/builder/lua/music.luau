-- Script ב-ServerScriptService: מוזיקת רקע
-- שימו כאן ID של סאונד מ-https://create.roblox.com/store/audio
local SOUND_ID = 0
local VOLUME = 0.4
if SOUND_ID == 0 then
	warn("מוזיקה: צריך לשים ID ב-SOUND_ID")
else
	local sound = Instance.new("Sound")
	sound.Name = "BackgroundMusic"
	sound.SoundId = "rbxassetid://" .. SOUND_ID
	sound.Volume = VOLUME
	sound.Looped = true
	sound.Parent = game:GetService("SoundService")
	sound:Play()
end
