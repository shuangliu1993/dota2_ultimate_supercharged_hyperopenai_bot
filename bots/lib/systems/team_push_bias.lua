-- Fretbots-only mid/late team-push bias: prefer grouped lane push over split farm after a
-- time mark, and force a heavy push when the enemy team is wiped (many heroes dead).
-- Does nothing unless Fretbots is active this match (see fretbots_active.lua).
-- Tunables live on Customize.Fretbots (bots/customize/fretbots.lua).
local Customize = require(GetScriptDirectory() .. "/lib/systems/custom_loader")
local KillWindow = require(GetScriptDirectory() .. "/lib/systems/kill_window")
local FretbotsActive = require(GetScriptDirectory() .. "/lib/systems/fretbots_active")

local TeamPushBias = {}

TeamPushBias.DEFAULT_BIAS_START = 20 * 60
TeamPushBias.TURBO_BIAS_START = 12 * 60
TeamPushBias.DEFAULT_WIPE_DEAD = 4
TeamPushBias.FARM_MUL_AFTER_BIAS = 0.5
TeamPushBias.FARM_CAP_WIPE = 0.22
TeamPushBias.PUSH_FLOOR_WIPE = 0.99
TeamPushBias.PUSH_FLOOR_BIAS = 0.72

local function FretbotsCfg()
	if type(Customize.Fretbots) == "table" then
		return Customize.Fretbots
	end
	-- Bot AI does not load fretbots.lua via custom_loader; pull it the same way Settings does.
	for _, modulePath in ipairs({
		"game/customize/fretbots",
		"game/Customize/fretbots",
		"bots.customize.fretbots",
	}) do
		local ok, cfg = pcall(require, modulePath)
		if ok and type(cfg) == "table" then
			Customize.Fretbots = cfg
			return cfg
		end
	end
	local ok, cfg = pcall(function()
		return require(GetScriptDirectory() .. "/customize/fretbots")
	end)
	if ok and type(cfg) == "table" then
		Customize.Fretbots = cfg
		return cfg
	end
	return nil
end

-- True only when Fretbots mode is running and Aggressive_Team_Push is not disabled.
function TeamPushBias.IsEnabled()
	if not FretbotsActive.IsEnabled() then
		return false
	end
	local fb = FretbotsCfg()
	if fb ~= nil and fb.Aggressive_Team_Push == false then
		return false
	end
	return true
end

local function IsTurbo()
	local ok, turbo = pcall(function()
		local Fu = require(GetScriptDirectory() .. "/lib/func_utils")
		return Fu.IsModeTurbo()
	end)
	return ok and turbo == true
end

function TeamPushBias.BiasStartSeconds()
	local fb = FretbotsCfg()
	local configured = fb and fb.Team_Push_Bias_Start
	if type(configured) == "number" and configured >= 0 then
		return configured
	end
	-- Legacy: briefly lived on Customize root before Fretbots-only gating.
	if type(Customize.Team_Push_Bias_Start) == "number" and Customize.Team_Push_Bias_Start >= 0 then
		return Customize.Team_Push_Bias_Start
	end
	if IsTurbo() then
		return TeamPushBias.TURBO_BIAS_START
	end
	return TeamPushBias.DEFAULT_BIAS_START
end

function TeamPushBias.WipeDeadMin()
	local fb = FretbotsCfg()
	local configured = fb and fb.Wipe_Dead_Min
	if type(configured) == "number" and configured >= 1 then
		return configured
	end
	if type(Customize.Wipe_Dead_Min) == "number" and Customize.Wipe_Dead_Min >= 1 then
		return Customize.Wipe_Dead_Min
	end
	return TeamPushBias.DEFAULT_WIPE_DEAD
end

function TeamPushBias.IsBiasTime()
	if not TeamPushBias.IsEnabled() then
		return false
	end
	return DotaTime() >= TeamPushBias.BiasStartSeconds()
end

function TeamPushBias.IsWipe(killSnap, aliveEnemy)
	if not TeamPushBias.IsEnabled() then
		return false
	end
	local deadMin = TeamPushBias.WipeDeadMin()
	if killSnap == nil then
		killSnap = KillWindow.Tick()
	end
	local fresh = tonumber(killSnap.fresh) or 0
	if killSnap.buyback then
		return false
	end
	if fresh >= deadMin then
		return true
	end
	if type(aliveEnemy) == "number" and aliveEnemy <= math.max(0, 5 - deadMin) then
		return true
	end
	return false
end

function TeamPushBias.ShouldPreferGroup(aliveAlly, aliveEnemy)
	if not TeamPushBias.IsEnabled() then
		return false
	end
	if TeamPushBias.IsWipe(KillWindow.Tick(), aliveEnemy) then
		return true
	end
	if not TeamPushBias.IsBiasTime() then
		return false
	end
	aliveAlly = aliveAlly or 0
	aliveEnemy = aliveEnemy or 0
	return aliveAlly >= 3 and aliveAlly >= aliveEnemy
end

function TeamPushBias.ScaleFarmDesire(desire, aliveEnemy)
	if not TeamPushBias.IsEnabled() then
		return desire
	end
	if type(desire) ~= "number" or desire <= 0 then
		return desire
	end
	local snap = KillWindow.Tick()
	if TeamPushBias.IsWipe(snap, aliveEnemy) then
		return math.min(desire, TeamPushBias.FARM_CAP_WIPE)
	end
	if TeamPushBias.IsBiasTime() then
		return desire * TeamPushBias.FARM_MUL_AFTER_BIAS
	end
	return desire
end

function TeamPushBias.RaisePushDesire(pushDesire, bot, lane, killSnap, aliveAlly, aliveEnemy, alliesNear)
	if not TeamPushBias.IsEnabled() then
		return pushDesire, false
	end
	if type(pushDesire) ~= "number" then
		pushDesire = 0
	end
	killSnap = killSnap or KillWindow.Tick()
	if TeamPushBias.IsWipe(killSnap, aliveEnemy) then
		local floor = TeamPushBias.PUSH_FLOOR_WIPE
		if pushDesire < floor then
			KillWindow.LogPush(bot, lane, pushDesire, floor, killSnap, nil, aliveAlly, aliveEnemy)
			pushDesire = floor
		end
		if bot ~= nil then
			bot._groupPushJoin = { at = DotaTime(), desire = pushDesire, why = "wipe" }
			bot._teamPushBiasWipeAt = DotaTime()
		end
		return pushDesire, true
	end
	if
		TeamPushBias.IsBiasTime()
		and type(aliveAlly) == "number"
		and type(aliveEnemy) == "number"
		and aliveAlly >= 3
		and aliveAlly > aliveEnemy
		and (alliesNear or 0) >= 2
		and pushDesire > 0.15
		and pushDesire < TeamPushBias.PUSH_FLOOR_BIAS
	then
		return TeamPushBias.PUSH_FLOOR_BIAS, false
	end
	return pushDesire, false
end

return TeamPushBias
