-- Mid/late team-push bias: prefer grouped lane push over split farm after a time mark,
-- and force a heavy push when the enemy team is wiped (many heroes dead).
-- Tunables: Customize.Team_Push_Bias_Start (seconds), Customize.Wipe_Dead_Min (dead count).
local Customize = require(GetScriptDirectory() .. "/lib/systems/custom_loader")
local KillWindow = require(GetScriptDirectory() .. "/lib/systems/kill_window")

local TeamPushBias = {}

-- After this DotaTime (seconds), farm is scaled down so push/group wins more often.
-- Turbo: earlier mark (12:00) so the same "mid/late" feel applies.
TeamPushBias.DEFAULT_BIAS_START = 20 * 60
TeamPushBias.TURBO_BIAS_START = 12 * 60
-- ">3 died" → at least 4 enemy heroes currently in the kill window / dead.
TeamPushBias.DEFAULT_WIPE_DEAD = 4
-- Farm multipliers / caps (desire scale: VERYHIGH~0.6, ABSOLUTE~0.7–0.9).
TeamPushBias.FARM_MUL_AFTER_BIAS = 0.5
TeamPushBias.FARM_CAP_WIPE = 0.22
TeamPushBias.PUSH_FLOOR_WIPE = 0.99
TeamPushBias.PUSH_FLOOR_BIAS = 0.72

local function IsTurbo()
	local ok, turbo = pcall(function()
		local Fu = require(GetScriptDirectory() .. "/lib/func_utils")
		return Fu.IsModeTurbo()
	end)
	return ok and turbo == true
end

function TeamPushBias.BiasStartSeconds()
	local configured = Customize.Team_Push_Bias_Start
	if type(configured) == "number" and configured >= 0 then
		return configured
	end
	if IsTurbo() then
		return TeamPushBias.TURBO_BIAS_START
	end
	return TeamPushBias.DEFAULT_BIAS_START
end

function TeamPushBias.WipeDeadMin()
	local configured = Customize.Wipe_Dead_Min
	if type(configured) == "number" and configured >= 1 then
		return configured
	end
	return TeamPushBias.DEFAULT_WIPE_DEAD
end

function TeamPushBias.IsBiasTime()
	return DotaTime() >= TeamPushBias.BiasStartSeconds()
end

-- killSnap from KillWindow.Tick() (nil = tick here); aliveEnemy from Fu.GetNumOfAliveHeroes(true).
function TeamPushBias.IsWipe(killSnap, aliveEnemy)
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
	-- Alive count: 5-man roster with at most (5 - deadMin) still up.
	if type(aliveEnemy) == "number" and aliveEnemy <= math.max(0, 5 - deadMin) then
		return true
	end
	return false
end

function TeamPushBias.ShouldPreferGroup(aliveAlly, aliveEnemy)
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

-- Scale farm desire: mid/late bias, then hard cap on a wipe.
function TeamPushBias.ScaleFarmDesire(desire, aliveEnemy)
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

-- Raise push desire on wipe (and a milder floor after the bias mark when we already have a push).
function TeamPushBias.RaisePushDesire(pushDesire, bot, lane, killSnap, aliveAlly, aliveEnemy, alliesNear)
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
