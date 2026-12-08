-- Early server entry for Fretbots. Safe before hero selection (unlike bots/FretBots.lua).
-- Injected by cfg: script_reload_code bots/FretBotsBootstrap (Enable Cheats required).
-- When the game reaches hero selection, loads the full Fretbots enable script once.

print("[SHy-FRETTBOTS] bootstrap loaded")

if _G.__SOHAI_FretbotsBootstrapInstalled then
	print("[SHy-FRETTBOTS] bootstrap already installed this match")
	return
end
_G.__SOHAI_FretbotsBootstrapInstalled = true

local function fretbotsAlreadyEnabled()
	return _G.Flags ~= nil and Flags.isFretBotsInitialized == true
end

local function enableFretbots()
	if _G.__SOHAI_FretbotsBootstrapDone then
		return
	end
	if GameRules == nil then
		return
	end
	local state = GameRules:State_Get()
	if state < DOTA_GAMERULES_STATE_HERO_SELECTION then
		return
	end
	if fretbotsAlreadyEnabled() then
		_G.__SOHAI_FretbotsBootstrapDone = true
		print("[SHy-FRETTBOTS] bootstrap: FretBots already enabled")
		return
	end

	_G.__SOHAI_FretbotsBootstrapDone = true
	print("[SHy-FRETTBOTS] bootstrap enabling FretBots (state=" .. tostring(state) .. ")")

	-- Prefer the same reload path as F7 (bypasses require cache).
	if type(SendToServerConsole) == "function" then
		pcall(SendToServerConsole, "script_reload_code bots/FretBots")
	end

	if fretbotsAlreadyEnabled() then
		return
	end

	-- Same server VM: run the entry file directly if nested reload did nothing.
	local ok, err = pcall(dofile, "bots/FretBots.lua")
	if not ok then
		ok, err = pcall(dofile, "bots/fretbots.lua")
	end
	if not ok then
		print("[SHy-FRETTBOTS] bootstrap failed to load FretBots: " .. tostring(err))
		_G.__SOHAI_FretbotsBootstrapDone = false
		return
	end
	if fretbotsAlreadyEnabled() then
		print("[SHy-FRETTBOTS] bootstrap: FretBots enabled via dofile")
	end
end

local function onGameRulesStateChange()
	enableFretbots()
end

ListenToGameEvent("game_rules_state_change", onGameRulesStateChange, nil)
-- Map may already be at/past hero selection when this file is reloaded.
enableFretbots()
print("[SHy-FRETTBOTS] bootstrap waiting for hero selection (lobby Enable Cheats required)")
