-- Server script entry for Fretbots. The bot AI does not load this. Start it with: script_reload_code bots/FretBots.
-- Always print (not log): log() is silent until Debug sets IsDebug, so a failed load was invisible.
print("[SHy-FRETTBOTS] FretBots.lua loading...")
require("bots/lib/systems/log")
if not GameRules or GameRules:State_Get() < DOTA_GAMERULES_STATE_HERO_SELECTION then
	print("[SHy-FRETTBOTS] too early — wait until Hero Selection, then: script_reload_code bots/FretBots")
	log("Start a lobby game and try to enable Fretbots after entering the Hero Selection phase.")
	return
end
if GetScriptDirectory == nil then
	GetScriptDirectory = function()
		return "bots"
	end
end
local a = require("bots.lib.systems.version")
print("[SHy-FRETTBOTS] Starting Fretbots mode: " .. tostring(a.number))
log("Ultimate Supercharged OpenHyperAI. Starting Fretbots mode: %s", a.number)
require("bots.FretBots.Debug")
require("bots.FretBots.Flags")
require("bots.FretBots.DataTables")
require("bots.FretBots.OnEntityKilled")
require("bots.FretBots.OnEntityHurt")
require("bots.FretBots.BonusTimers")
require("bots.FretBots.Utilities")
require("bots.FretBots.DynamicDifficulty")
require("bots.FretBots.Settings")
require("bots.FretBots.Timers")
require("bots.FretBots.HeroLoneDruid")
require("bots.FretBots.RoleDetermination")
require("bots.FretBots.NeutralItems")
require("bots.FretBots.modifiers.Modifier")
if FretBots == nil then
	FretBots = {}
end
local b = "playersLoadedTimerName"
local c = false
local d = false
local e = false
local f = 0
local g = 15
function FretBots:Initialize()
	if not e then
		Debug:Print("Initializing FretBots")
		FretBots:SetRandomSeed()
		ListenToGameEvent("dota_on_hero_finish_spawn", Dynamic_Wrap(FretBots, "OnPlayerSpawned"), FretBots)
		Timers:CreateTimer(b, { endTime = 1, callback = FretBots["PlayersLoadedTimer"] })
		e = true
	else
		Debug:Print("FretBots is being initialized")
	end
end
function FretBots:PlayersLoadedTimer()
	if Utilities:IsTurboMode() == nil then
		return 1
	end
	Debug:Print("Initializing PlayersLoadedTimer")
	if not c then
		FretBots:CheckBots()
	end
	if c then
		if not d then
			local h, i = pcall(DataTables.Initialize, DataTables)
			if h then
				d = true
			else
				log("[FretBots] DataTables:Initialize FAILED: %s", i)
				log("[FretBots] Retrying next tick...")
				return 1
			end
		end
		if not Flags.isSettingsFinalized then
			Debug:Print("Settings not finalized yet! Waiting.")
			return 1
		end
		EntityKilled:RegisterEvents()
		NeutralItems:InitializeFindTimings()
		BonusTimers:Initialize()
		RoleDetermination:Initialize()
		EntityHurt:RegisterEvents()
		Modifier:Initialize()
		Timers:RemoveTimer(b)
		return nil
	end
	return 1
end
function FretBots:OnPlayerSpawned(j)
	f = f + 1
end
function FretBots:CheckBots()
	local k = 0
	for l = DOTA_TEAM_GOODGUYS, DOTA_TEAM_BADGUYS do
		local m = PlayerResource:GetPlayerCountForTeam(l)
		for n = 0, m - 1 do
			local o = PlayerResource:GetNthPlayerIDOnTeam(l, n)
			if o and o >= 0 then
				local p = PlayerResource:GetPlayer(o)
				if p and p:GetAssignedHero() then
					k = k + 1
				end
			end
		end
	end
	local q = 8
	if k >= q then
		Debug:Print("Found " .. k .. " heroes ready (>= " .. q .. "). Proceeding.")
		c = true
	else
		g = g - 1
		if g <= 0 then
			if k >= 4 then
				Debug:Print("Failsafe: " .. k .. " heroes found. Proceeding.")
				c = true
			else
				Debug:Print("Only " .. k .. " heroes found. Resetting failsafe.")
				g = 5
			end
		else
			Debug:Print("Waiting for heroes: " .. k .. " ready, retries left: " .. g)
		end
	end
end
function FretBots:SetRandomSeed()
	local r = GetSystemTime()
	r = string.gsub(r, ":", "")
	local s = Time()
	s = s - math.floor(s)
	local t = tonumber(r) + s
	t = math.floor(t * 100000)
	math.randomseed(t)
	local u = math.random()
end
if not Flags.isFretBotsInitialized then
	local v = require("bots.lib.data.team_names")
	if v.maxTeamSize ~= 12 then
		print("[SHy-FRETTBOTS] abort: team_names.maxTeamSize=" .. tostring(v.maxTeamSize) .. " (need 12)")
		return
	end
	local build = require("bots.customize.version")
	Utilities:Print(
		"Welcome to Ultimate Supercharged OpenHyperAI "
			.. tostring(build.number)
			.. "! FretBots enabled: "
			.. tostring(a.number),
		MSG_GOOD,
		MATCH_READY
	)
	Utilities:RegsiterGameStateListener(FretBots, "Initialize", DOTA_GAMERULES_STATE_PRE_GAME)
	-- If already past hero select when reloaded, initialize immediately so the vote still opens.
	local state = GameRules:State_Get()
	if state >= DOTA_GAMERULES_STATE_PRE_GAME then
		FretBots:Initialize()
	end
	Flags.isFretBotsInitialized = true
	-- Bot AI runs in another VM; mark an engine convar so farm/push bias only applies with Fretbots.
	pcall(function()
		require("bots.lib.systems.fretbots_active").MarkEnabled()
	end)
	print("[SHy-FRETTBOTS] enabled — difficulty vote opens in chat (type a number 0-10)")
else
	print("[SHy-FRETTBOTS] already enabled for this game")
	pcall(function()
		require("bots.lib.systems.fretbots_active").MarkEnabled()
	end)
	log("Fretbots mode has already been enabled for this game.")
end
