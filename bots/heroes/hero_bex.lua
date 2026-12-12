-- Bex & Bogg (npc_dota_hero_bex, datafeed hero_id 150, released 2026-12-09).
-- No public item or talent-side data yet. Numbers below are from that datafeed.
local X = {}
local bot = GetBot()
local Fu = require(GetScriptDirectory() .. "/lib/func_utils")
local Minion = require(GetScriptDirectory() .. "/lib/hero/minion")
local sTalentList = Fu.Skill.GetTalentList(bot)
local sAbilityList = Fu.Skill.GetAbilityList(bot)
local sRole = Fu.Item.GetRoleItemsBuyList(bot)
-- Talents from VPK npc_dota_hero_bex.txt (Ability10..17 -> sTalentList[1..8]):
-- { 0, 10 } selects odd indices [1, 3, 5, 7] via Skill.GetTalentBuild:
--   t10 [1]: cosmic_horrors_cooldown    t15 [3]: cosmic_horrors_health
--   t20 [5]: madness_magic_resist_debuff_per_stack (amps Horrors' magic damage)
--   t25 [7]: horror_haste (Cosmic Horror movespeed & attack speed)
local tTalentTreeList = { ["t25"] = { 0, 10 }, ["t20"] = { 0, 10 }, ["t15"] = { 0, 10 }, ["t10"] = { 0, 10 } }
-- 1 Cosmic Horrors, 2 Eldritch Grasp, 3 Shriek of Shuggoth, 6 The Howling Mass.
-- Max Q first so it is available to spam, then W, E last. Ultimate at 6, 12 and 18.
local tAllAbilityBuildList = { { 1, 2, 1, 2, 1, 6, 1, 2, 2, 3, 6, 3, 3, 3, 6 } }
local nAbilityBuildList = Fu.Skill.GetRandomBuild(tAllAbilityBuildList)
local nTalentBuildList = Fu.Skill.GetTalentBuild(tTalentTreeList)
local sRoleItemsBuyList = {}
-- Tanky spell-spammer core / utility support. Shard early (splits Cosmic Horrors and spawns them when
-- Howling Mass loses barrier; item_purchase arms the 15:00 buy without stalling earlier items),
-- then Shiva's Guard -> Octarine Core -> BKB -> Aghanim's Scepter (Tendril from Beyond) -> Bloodstone,
-- followed by Blessing, Linken's Sphere, and Moon Shard. Arcane Boots early; Boots of Travel last, and
-- the old pair is sold.
local coreItems = {
	"item_tango",
	"item_double_branches",
	"item_faerie_fire",
	"item_mantle",
	"item_circlet",
	"item_null_talisman",
	"item_magic_wand",
	"item_arcane_boots",
	"item_aghanims_shard",
	"item_shivas_guard",
	"item_octarine_core",
	"item_black_king_bar",
	"item_ultimate_scepter",
	"item_bloodstone",
	"item_ultimate_scepter_2",
	"item_sphere",
	"item_moon_shard",
	"item_travel_boots",
}
local supportItems = {
	"item_tango",
	"item_blood_grenade",
	"item_magic_stick",
	"item_double_branches",
	"item_enchanted_mango",
	"item_magic_wand",
	"item_arcane_boots",
	"item_aghanims_shard",
	"item_glimmer_cape",
	"item_shivas_guard",
	"item_octarine_core",
	"item_black_king_bar",
	"item_ultimate_scepter",
	"item_ultimate_scepter_2",
	"item_bloodstone",
	"item_moon_shard",
	"item_travel_boots",
}
sRoleItemsBuyList["pos_1"] = coreItems
sRoleItemsBuyList["pos_2"] = coreItems
sRoleItemsBuyList["pos_3"] = coreItems
sRoleItemsBuyList["pos_4"] = supportItems
sRoleItemsBuyList["pos_5"] = supportItems
X["sBuyList"] = sRoleItemsBuyList[sRole]
X["sSellList"] = {
	"item_shivas_guard",
	"item_null_talisman",
	"item_black_king_bar",
	"item_magic_wand",
	"item_travel_boots",
	"item_arcane_boots",
}
if Fu.Role.IsPvNMode() or Fu.Role.IsAllShadow() then
	X["sBuyList"], X["sSellList"] = { "PvN_mid" }, {}
end
nAbilityBuildList, nTalentBuildList, X["sBuyList"], X["sSellList"] =
	Fu.SetUserHeroInit(nAbilityBuildList, nTalentBuildList, X["sBuyList"], X["sSellList"])
X["sSkillList"] = Fu.Skill.GetSkillList(sAbilityList, nAbilityBuildList, sTalentList, nTalentBuildList)
X["bDefaultItem"] = false
function X.MinionThink(minionUnit)
	Minion.MinionThink(minionUnit)
end
local horrorsAbility = SafeAbility(bot:GetAbilityByName("bex_cosmic_horrors"), "bex_cosmic_horrors", "bex")
local graspAbility = SafeAbility(bot:GetAbilityByName("bex_eldritch_grasp"), "bex_eldritch_grasp", "bex")
local shriekAbility = SafeAbility(bot:GetAbilityByName("bex_shriek"), "bex_shriek", "bex")
local howlingAbility = SafeAbility(bot:GetAbilityByName("bex_howling_mass"), "bex_howling_mass", "bex")
local engorgeAbility = SafeAbility(bot:GetAbilityByName("bex_engorge"), "bex_engorge", "bex")
local tendrilAbility = SafeAbility(bot:GetAbilityByName("bex_tendril"), "bex_tendril", "bex")
local isGoingOnSomeone = false
local isRetreating = false
local isInTeamFight = false
local function Alive(ability)
	return ability ~= nil and ability ~= NIL_ABILITY and not ability:IsNull()
end
local function Ready(ability)
	return Alive(ability) and ability:IsFullyCastable()
end
-- Engorge is the ult's sub-ability and stays hidden until The Howling Mass is rolling.
local function InHowlingMass()
	return Alive(engorgeAbility) and not engorgeAbility:IsHidden()
end
local function Special(ability, name, fallback)
	if not Alive(ability) then
		return fallback
	end
	local value = ability:GetSpecialValueInt(name)
	if value == nil or value <= 0 then
		return fallback
	end
	return value
end
-- Account for flat AoE bonus (e.g. item_chasm_stone aoe_bonus=40) and percent AoE bonus
-- (e.g. item_dezun_bloodrite aoe_pct=20) across main inventory and neutral/enchantment slots.
local AOE_SLOTS = { 0, 1, 2, 3, 4, 5, 16, 17 }
local function BonusRadius(base)
	local flat, pct = 0, 0
	for i = 1, #AOE_SLOTS do
		local item = bot:GetItemInSlot(AOE_SLOTS[i])
		if item ~= nil and not item:IsNull() then
			local b = item:GetSpecialValueInt("aoe_bonus")
			if b ~= nil and b > 0 then
				flat = flat + b
			end
			local p = item:GetSpecialValueInt("aoe_pct")
			if p ~= nil and p > 0 then
				pct = pct + p
			end
		end
	end
	return math.floor((base + flat) * (1 + pct / 100))
end
local function HeroesNear(unit, radius)
	local count = 0
	for _, enemy in pairs(Fu.GetNearbyHeroes(unit, radius, true, BOT_MODE_NONE) or {}) do
		if Fu.IsValidHero(enemy) and enemy:CanBeSeen() and not Fu.IsSuspiciousIllusion(enemy) then
			count = count + 1
		end
	end
	return count
end
-- Keep the ult's mana when a fight is already on top of her. During the roll the ult is already spent.
local function CanSpend(cost)
	if InHowlingMass() or not Ready(howlingAbility) then
		return true
	end
	if HeroesNear(bot, 1400) < 2 then
		return true
	end
	return bot:GetMana() - cost >= howlingAbility:GetManaCost()
end
local function Say(what, extra)
	pcall(print, string.format("[SHy-BEX] t=%.0f bex %s%s", DotaTime(), what, extra or ""))
end
-- Bloodpact (7.42 Bloodstone: spell lifesteal to 70% for 5s). Item think never lands it on her.
-- ConsiderItems returns before any item once IsUsingAbility is set, and The Howling Mass is that
-- for the whole roll. The chew is her spell damage (100/140/180 per second in 250, official hero
-- page). A spell order on the same think also replaces an item order, so this cast is the only
-- one that frame. s = { hp, blocked, alreadyOn, inBag, castable, foes, rolling, spellReady, objective }.
function X.WantsBloodpact(s)
	if s.blocked or s.alreadyOn or not s.inBag or not s.castable then
		return false
	end
	if s.hp >= 0.6 then
		return false
	end
	if (s.foes or 0) < 1 and not s.objective then
		return false
	end
	-- The roll is already dealing the damage. Outside it, wait for a spell that will actually hit.
	if s.rolling then
		return true
	end
	return s.spellReady == true
end
local function TryBloodpact()
	local slot = bot:FindItemSlot("item_bloodstone")
	local item = (slot >= 0 and slot <= 5) and bot:GetItemInSlot(slot) or nil
	local castable = item ~= nil and not item:IsNull() and item:IsFullyCastable() and not item:IsHidden()
	local rolling = InHowlingMass()
	local wants = X.WantsBloodpact({
		hp = Fu.GetHP(bot),
		blocked = bot:IsSilenced() or bot:IsMuted() or bot:IsHexed() or bot:IsStunned() or bot:IsChanneling(),
		alreadyOn = bot:HasModifier("modifier_item_bloodstone_active"),
		inBag = slot >= 0 and slot <= 5,
		castable = castable,
		foes = HeroesNear(bot, 900),
		rolling = rolling,
		spellReady = Ready(horrorsAbility)
			or Ready(graspAbility)
			or Ready(howlingAbility)
			or Ready(engorgeAbility)
			or Ready(tendrilAbility)
			or Ready(shriekAbility),
		objective = Fu.IsDoingRoshan(bot) or Fu.IsDoingTormentor(bot),
	})
	if not wants then
		return false
	end
	if DotaTime() >= (bot._bexBloodstoneAt or -999) then
		bot._bexBloodstoneAt = DotaTime() + 5
		Say("bloodstone", string.format(" hp=%.2f rolling=%s", Fu.GetHP(bot), rolling and "yes" or "no"))
	end
	bot:Action_UseAbility(item)
	return true
end
local function Dist2D(a, b)
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy)
end
local function ClampHorrorsLoc(loc, minRange, castRange, anchorLoc)
	if loc == nil or (loc.x == 0 and loc.y == 0) then
		return nil
	end
	local from = bot:GetLocation()
	local dx, dy = loc.x - from.x, loc.y - from.y
	local dist = math.sqrt(dx * dx + dy * dy)
	if dist < minRange then
		if anchorLoc ~= nil then
			local adx, ady = anchorLoc.x - from.x, anchorLoc.y - from.y
			local adist = math.sqrt(adx * adx + ady * ady)
			if adist > 1 then
				dx, dy, dist = adx, ady, adist
			end
		end
		if dist <= 1 then
			local rad = math.rad(bot:GetFacing())
			return Vector(from.x + math.cos(rad) * minRange, from.y + math.sin(rad) * minRange, from.z)
		end
		local scale = minRange / dist
		return Vector(from.x + dx * scale, from.y + dy * scale, loc.z)
	end
	if dist > castRange then
		local scale = castRange / dist
		return Vector(from.x + dx * scale, from.y + dy * scale, loc.z)
	end
	return loc
end
-- Predict a unit's position for Cosmic Horrors while scaling down lead on unstable movement
-- and capping shift so dashes/turns/blinks cannot pull the cast point into the wrong direction.
local function PredictHorrorsLoc(unit, maxLead, maxShift)
	local cur = unit:GetLocation()
	if Fu.IsDisabled(unit) or not Fu.IsRunning(unit) then
		return cur
	end
	local pred = Fu.GetCorrectLoc(unit, maxLead)
	local shift = Dist2D(cur, pred)
	if shift > maxShift and shift > 1 then
		local scale = maxShift / shift
		pred = Vector(cur.x + (pred.x - cur.x) * scale, cur.y + (pred.y - cur.y) * scale, cur.z)
	end
	return pred
end
-- Pick the best creep-wave impact point for Cosmic Horrors without FindAoELocation's full
-- 1.05s velocity extrapolation (which predicts incoming waves ~340 units too short when they
-- stop to clash with allied creeps or a tower) and without letting neutral camps behind trees
-- hijack lane push/defend casts.
local function BestCreepClusterLoc(rawCreeps, realCastRange, minRange, radius, isNeutral)
	local creeps = {}
	for _, creep in pairs(rawCreeps or {}) do
		if Fu.IsValid(creep) and Fu.CanBeAttacked(creep) and not creep:IsMagicImmune() then
			creeps[#creeps + 1] = creep
		end
	end
	if #creeps < 3 then
		return nil, 0
	end
	local allyStoppers = {}
	if not isNeutral then
		for _, allyCreep in pairs(bot:GetNearbyLaneCreeps(1600, false) or {}) do
			if Fu.IsValid(allyCreep) then
				allyStoppers[#allyStoppers + 1] = allyCreep:GetLocation()
			end
		end
		for _, allyTower in pairs(bot:GetNearbyTowers(1600, false) or {}) do
			if Fu.IsValidBuilding(allyTower) then
				allyStoppers[#allyStoppers + 1] = allyTower:GetLocation()
			end
		end
	end
	local points = {}
	for i = 1, #creeps do
		local creep = creeps[i]
		local loc = creep:GetLocation()
		local pt = loc
		if not isNeutral and Fu.IsRunning(creep) then
			local clashing = false
			for j = 1, #allyStoppers do
				if Dist2D(loc, allyStoppers[j]) <= 450 then
					clashing = true
					break
				end
			end
			if not clashing then
				pt = PredictHorrorsLoc(creep, 0.35, radius * 0.45)
			end
		end
		points[i] = pt
	end
	local hitRadius = math.max(radius - 20, 100)
	local bestLoc, bestCount = nil, 0
	for i = 1, #points do
		local anchor = points[i]
		local sumX, sumY, sumZ, n = 0, 0, 0, 0
		for j = 1, #points do
			if Dist2D(anchor, points[j]) <= radius * 1.6 then
				sumX = sumX + points[j].x
				sumY = sumY + points[j].y
				sumZ = sumZ + points[j].z
				n = n + 1
			end
		end
		if n >= 3 then
			local centroid = Vector(sumX / n, sumY / n, sumZ / n)
			local center = ClampHorrorsLoc(centroid, minRange, realCastRange, centroid)
			if center ~= nil then
				local hits = 0
				for j = 1, #points do
					if Dist2D(center, points[j]) <= hitRadius then
						hits = hits + 1
					end
				end
				if hits > bestCount then
					bestLoc, bestCount = center, hits
				end
			end
		end
	end
	if bestCount < 3 then
		return nil, 0
	end
	return bestLoc, bestCount
end
local function BestCreepHorrorsLoc(realCastRange, minRange, radius)
	local searchRange = math.min(realCastRange + radius, 1600)
	-- Always prefer enemy lane creeps first so jungle camps behind trees never pull lane
	-- push/defend casts sideways or backwards.
	local laneLoc, laneHits =
		BestCreepClusterLoc(bot:GetNearbyLaneCreeps(searchRange, true), realCastRange, minRange, radius, false)
	if laneLoc ~= nil then
		return laneLoc, laneHits, "farm"
	end
	-- Only target neutral creeps while actively farming them (never while pushing/defending a lane
	-- or walking past a camp behind trees).
	if Fu.IsFarming(bot) then
		local atkTarget = bot:GetAttackTarget()
		local neutLoc, neutHits =
			BestCreepClusterLoc(bot:GetNearbyNeutralCreeps(searchRange), realCastRange, minRange, radius, true)
		if neutLoc ~= nil then
			local nearTarget = Fu.IsValid(atkTarget) and Dist2D(atkTarget:GetLocation(), neutLoc) <= radius * 1.5
			if nearTarget or bot:IsFacingLocation(neutLoc, 60) then
				return neutLoc, neutHits, "neutral"
			end
		end
	end
	return nil, 0, nil
end
-- Cosmic Horrors: point, cast 900, min_range 200, impact_radius 275, cast point 0.3,
-- projectile_travel_time 0.75, impact_damage 50/75/100/125 magical (VPK npc_dota_hero_bex.txt).
function X.ConsiderHorrors()
	if not Ready(horrorsAbility) then
		return BOT_ACTION_DESIRE_NONE, nil, nil
	end
	-- Saving mana for the ult still yields to a Madness finish: impact is 8, then the Horror keeps hitting.
	local reservedUlt = not CanSpend(horrorsAbility:GetManaCost())
	local rawCastRange = horrorsAbility:GetCastRange()
	local realCastRange = (rawCastRange ~= nil and rawCastRange > 0) and rawCastRange or 900
	local minRange = Special(horrorsAbility, "min_range", 200)
	local radius = BonusRadius(Special(horrorsAbility, "impact_radius", 275))
	local damage = Special(horrorsAbility, "impact_damage", 50)
	local travelTime = horrorsAbility:GetSpecialValueFloat("projectile_travel_time")
	if travelTime == nil or travelTime <= 0 then
		travelTime = 0.75
	end
	local delay = horrorsAbility:GetCastPoint() + travelTime
	local lead = math.min(delay, 0.55)
	local maxHeroShift = radius * 0.75
	local manaAfter = Fu.GetManaAfter(horrorsAbility:GetManaCost())
	local enemyHeroes = {}
	for _, enemy in pairs(Fu.GetNearbyHeroes(bot, realCastRange, true, BOT_MODE_NONE) or {}) do
		if
			Fu.IsValidHero(enemy)
			and enemy:CanBeSeen()
			and not Fu.IsSuspiciousIllusion(enemy)
			and Fu.CanCastOnNonMagicImmune(enemy)
		then
			enemyHeroes[#enemyHeroes + 1] = enemy
		end
	end
	local function AimHero(enemy)
		local pred = PredictHorrorsLoc(enemy, lead, maxHeroShift)
		return ClampHorrorsLoc(pred, minRange, realCastRange, enemy:GetLocation())
	end
	-- Over 80 Madness and this glob is up: root them and add stacks before the 2.5s debuff falls off.
	local madTarget, madStacks = Fu.BexMadnessCommit(bot)
	if
		madTarget ~= nil
		and GetUnitToUnitDistance(bot, madTarget) <= realCastRange
		and Fu.CanCastOnNonMagicImmune(madTarget)
	then
		local loc = AimHero(madTarget)
		if loc ~= nil then
			return BOT_ACTION_DESIRE_HIGH, loc, string.format("madness(%d)", madStacks)
		end
	end
	if reservedUlt then
		return BOT_ACTION_DESIRE_NONE, nil, nil
	end
	-- Kill secure on any enemy hero in range.
	for _, enemy in ipairs(enemyHeroes) do
		if Fu.WillMagicKillTarget(bot, enemy, damage, delay) then
			local loc = AimHero(enemy)
			if loc ~= nil then
				return BOT_ACTION_DESIRE_HIGH, loc, "kill"
			end
		end
	end
	-- Teamfight, active engagement, or rolling in Howling Mass: hit the best hero cluster.
	if isInTeamFight or isGoingOnSomeone or InHowlingMass() then
		local best, bestCount = nil, 0
		for _, enemy in ipairs(enemyHeroes) do
			local around = #(Fu.GetEnemiesNearLoc(enemy:GetLocation(), radius) or {})
			if around > bestCount or best == nil then
				best, bestCount = enemy, around
			end
		end
		if best ~= nil then
			local loc = AimHero(best)
			if loc ~= nil then
				return BOT_ACTION_DESIRE_HIGH, loc, InHowlingMass() and "roll" or "fight"
			end
		end
	end
	-- Retreat: root the closest chaser.
	if isRetreating and bot:WasRecentlyDamagedByAnyHero(2) and #enemyHeroes > 0 then
		local closest, closestDist = nil, 99999
		for _, enemy in ipairs(enemyHeroes) do
			local d = GetUnitToUnitDistance(bot, enemy)
			if d < closestDist then
				closest, closestDist = enemy, d
			end
		end
		if closest ~= nil then
			local loc = AimHero(closest)
			if loc ~= nil then
				return BOT_ACTION_DESIRE_HIGH, loc, "retreat"
			end
		end
	end
	-- Laning phase: no waveclear spam. Prioritize securing last hits (especially ranged /
	-- flagbearer / siege or 2+ creeps) and double-dipping or spare-mana hero harass.
	if Fu.IsLaning(bot) or Fu.IsInLaningPhase() then
		local canTakeCreeps = Fu.IsCore(bot) or not Fu.IsThereNonSelfCoreNearby(1000)
		if canTakeCreeps and manaAfter > 0.25 then
			local laneCreeps = bot:GetNearbyLaneCreeps(realCastRange, true) or {}
			local killable = {}
			local highValue = nil
			for _, creep in pairs(laneCreeps) do
				if
					Fu.IsValid(creep)
					and Fu.CanBeAttacked(creep)
					and Fu.WillKillTarget(creep, damage, DAMAGE_TYPE_MAGICAL, delay)
				then
					killable[#killable + 1] = creep
					if
						highValue == nil
						and (
							Fu.IsKeyWordUnit("ranged", creep)
							or Fu.IsKeyWordUnit("flagbearer", creep)
							or Fu.IsKeyWordUnit("siege", creep)
						)
					then
						highValue = creep
					end
				end
			end
			-- Last hit + hero harass in one cast.
			for _, creep in ipairs(killable) do
				local cLoc = creep:GetLocation()
				for _, enemy in ipairs(enemyHeroes) do
					local eLoc = enemy:GetLocation()
					if GetUnitToLocationDistance(enemy, cLoc) <= radius * 1.6 then
						local mid = ClampHorrorsLoc(
							Vector((cLoc.x + eLoc.x) * 0.5, (cLoc.y + eLoc.y) * 0.5, cLoc.z),
							minRange,
							realCastRange
						)
						if mid ~= nil and Dist2D(mid, cLoc) <= radius - 20 then
							return BOT_ACTION_DESIRE_HIGH, mid, "lh+harass"
						end
					end
				end
			end
			-- Secure a high-value creep (ranged / flagbearer / siege) or 2+ killable creeps in one radius.
			if manaAfter > 0.30 then
				if highValue ~= nil then
					local loc = ClampHorrorsLoc(highValue:GetLocation(), minRange, realCastRange)
					if loc ~= nil and Dist2D(loc, highValue:GetLocation()) <= radius - 20 then
						return BOT_ACTION_DESIRE_HIGH, loc, "lasthit"
					end
				end
				for i = 1, #killable do
					local cluster = { killable[i] }
					local anchor = killable[i]:GetLocation()
					for j = i + 1, #killable do
						if GetUnitToLocationDistance(killable[j], anchor) <= radius * 1.5 then
							cluster[#cluster + 1] = killable[j]
						end
					end
					if #cluster >= 2 then
						local loc = ClampHorrorsLoc(Fu.GetCenterOfUnits(cluster), minRange, realCastRange)
						if loc ~= nil then
							local hits = 0
							for j = 1, #cluster do
								if Dist2D(loc, cluster[j]:GetLocation()) <= radius - 20 then
									hits = hits + 1
								end
							end
							if hits >= 2 then
								return BOT_ACTION_DESIRE_HIGH, loc, "lasthit"
							end
						end
					end
				end
			end
		end
		-- Lane harass: only with healthy mana so she keeps mana for last hits and escapes.
		if not isRetreating and manaAfter > 0.50 and #enemyHeroes > 0 then
			local target = nil
			for _, enemy in ipairs(enemyHeroes) do
				if Fu.GetHP(enemy) < 0.70 or manaAfter > 0.75 then
					target = enemy
					break
				end
			end
			if target ~= nil then
				local loc = AimHero(target)
				if loc ~= nil then
					return BOT_ACTION_DESIRE_MODERATE, loc, "harass"
				end
			end
		end
		return BOT_ACTION_DESIRE_NONE, nil, nil
	end
	-- Post-laning skirmish harass on visible enemy heroes.
	if not isRetreating and manaAfter > 0.30 and #enemyHeroes > 0 then
		local loc = AimHero(enemyHeroes[1])
		if loc ~= nil then
			return BOT_ACTION_DESIRE_MODERATE, loc, "skirmish"
		end
	end
	-- Post-laning farm / push / defend waveclear: only on 3+ creeps with mana to spare.
	if (Fu.IsFarming(bot) or Fu.IsPushing(bot) or Fu.IsDefending(bot)) and manaAfter > 0.35 then
		local farmLoc, hits, kind = BestCreepHorrorsLoc(realCastRange, minRange, radius)
		if farmLoc ~= nil then
			return BOT_ACTION_DESIRE_MODERATE, farmLoc, string.format("%s(%d)", kind, hits)
		end
	end
	return BOT_ACTION_DESIRE_NONE, nil, nil
end
local function IsGraspExcludedUnit(name)
	return name == nil
		or string.find(name, "ward") ~= nil
		or string.find(name, "thinker") ~= nil
		or string.find(name, "courier") ~= nil
		or string.find(name, "mine") ~= nil
		or string.find(name, "watcher") ~= nil
		or string.find(name, "lotus") ~= nil
		or string.find(name, "shrine") ~= nil
		or string.find(name, "trap") ~= nil
		or string.find(name, "dummy") ~= nil
		or string.find(name, "remnant") ~= nil
end
local function GraspEnemiesNear(loc, radius)
	local count = 0
	local lowHp = false
	local madness = false
	for _, enemy in pairs(Fu.GetEnemiesNearLoc(loc, radius) or {}) do
		if
			Fu.IsValidHero(enemy)
			and enemy:CanBeSeen()
			and not Fu.IsSuspiciousIllusion(enemy)
			and Fu.CanCastOnNonMagicImmune(enemy)
		then
			count = count + 1
			if Fu.GetHP(enemy) < 0.65 then
				lowHp = true
			end
			if Fu.BexMadnessStacks(enemy) > 80 then
				madness = true
			end
		end
	end
	return count, lowHp, madness
end
-- Eldritch Grasp: allied unit or building (target_type 55: hero | creep | building | basic | other),
-- cast 700, tentacle_range 425/475/525/575, duration 3s (datafeed hero_id 150).
function X.ConsiderGrasp()
	if not Ready(graspAbility) then
		return BOT_ACTION_DESIRE_NONE, nil, nil, 0
	end
	local reservedUlt = not CanSpend(graspAbility:GetManaCost())
	local castRange = Fu.GetProperCastRange(false, bot, graspAbility:GetCastRange())
	if castRange <= 0 then
		castRange = 700
	end
	local radius = BonusRadius(Special(graspAbility, "tentacle_range", 425))
	local manaAfter = Fu.GetManaAfter(graspAbility:GetManaCost())
	local seen = {}
	local best, bestKind, bestCount, bestScore = nil, nil, 0, -999
	local bestLowHp = false
	local bestMadness = false
	local function ConsiderAnchor(unit, kind, bonus)
		if unit == nil or seen[unit] or unit:IsNull() then
			return
		end
		seen[unit] = true
		if GetUnitToUnitDistance(bot, unit) > castRange then
			return
		end
		local count, lowHp, madness = GraspEnemiesNear(unit:GetLocation(), radius)
		if count <= 0 then
			return
		end
		-- Pulling a hero who is already over 80 Madness outranks a bigger grab that misses them.
		local score = count * 100 + bonus + (madness and 500 or 0)
		if score > bestScore then
			best, bestKind, bestCount, bestScore, bestLowHp, bestMadness = unit, kind, count, score, lowHp, madness
		end
	end
	-- Allied towers: pulling a diving enemy onto a tower is top value.
	for _, tower in pairs(bot:GetNearbyTowers(castRange, false) or {}) do
		if Fu.IsValidBuilding(tower) and not tower:IsInvulnerable() then
			ConsiderAnchor(tower, "tower", 35)
		end
	end
	-- Self and allied heroes. During an offensive Howling Mass roll, self-cast gets top priority
	-- so tentacles slow and pull enemies directly into the roll and Engorge (350 radius).
	-- When retreating on low HP outside ult, avoid pulling enemies onto herself.
	local rolling = InHowlingMass()
	if rolling or not (isRetreating and Fu.GetHP(bot) < 0.35) then
		local selfBonus = 20
		if rolling and not isRetreating then
			selfBonus = 40
		elseif isRetreating and Fu.GetHP(bot) < 0.55 then
			selfBonus = -50
		end
		ConsiderAnchor(bot, "self", selfBonus)
	end
	for _, ally in pairs(Fu.GetNearbyHeroes(bot, castRange, false, BOT_MODE_NONE) or {}) do
		if ally ~= bot and Fu.IsValidHero(ally) and not ally:IsIllusion() and not ally:IsInvulnerable() then
			local allyBonus = Fu.GetHP(ally) < 0.30 and -10 or 20
			ConsiderAnchor(ally, "hero", allyBonus)
		end
	end
	-- Allied creeps and summons (lane creeps, Cosmic Horrors, allied summons).
	for _, creep in pairs(bot:GetNearbyCreeps(castRange, false) or {}) do
		if Fu.IsValid(creep) and not creep:IsInvulnerable() and creep:GetMaxHealth() > 0 then
			local name = creep:GetUnitName()
			if not IsGraspExcludedUnit(name) then
				local isBexSummon = string.find(name, "bex") ~= nil
					or string.find(name, "horror") ~= nil
					or string.find(name, "tendril") ~= nil
				if isBexSummon or creep:GetHealth() >= 120 or Fu.GetHP(creep) >= 0.35 then
					ConsiderAnchor(creep, isBexSummon and "summon" or "creep", isBexSummon and 25 or 10)
				end
			end
		end
	end
	-- Uncontrollable allied summons (Cosmic Horrors / Aghanim's Tendril may sit in UNIT_LIST_ALLIED_OTHER).
	for _, unit in pairs(GetUnitList(UNIT_LIST_ALLIED_OTHER) or {}) do
		if Fu.IsValid(unit) and not unit:IsInvulnerable() and unit:GetMaxHealth() > 0 then
			local name = unit:GetUnitName()
			if not IsGraspExcludedUnit(name) then
				local isBexSummon = string.find(name, "bex") ~= nil
					or string.find(name, "horror") ~= nil
					or string.find(name, "tendril") ~= nil
				if isBexSummon or unit:GetHealth() >= 100 or Fu.GetHP(unit) >= 0.35 then
					ConsiderAnchor(unit, isBexSummon and "summon" or "creep", isBexSummon and 25 or 10)
				end
			end
		end
	end
	if best == nil then
		return BOT_ACTION_DESIRE_NONE, nil, nil, 0
	end
	-- Grasp on a hero over 80: 4 Madness a second plus 14 on the pull (datafeed bex_eldritch_grasp).
	if bestMadness then
		return BOT_ACTION_DESIRE_HIGH, best, bestKind, bestCount
	end
	if reservedUlt then
		return BOT_ACTION_DESIRE_NONE, nil, nil, 0
	end
	-- Always cast in fights, rolls, tower pulls, multi-hero grabs, or non-self retreat peels.
	if
		isInTeamFight
		or isGoingOnSomeone
		or InHowlingMass()
		or bestCount >= 2
		or bestKind == "tower"
		or (isRetreating and bestKind ~= "self")
	then
		return BOT_ACTION_DESIRE_HIGH, best, bestKind, bestCount
	end
	-- Laning / skirmish single-hero harass: keep some mana reserve.
	if bestLowHp and manaAfter > 0.25 or manaAfter > 0.35 then
		return BOT_ACTION_DESIRE_MODERATE, best, bestKind, bestCount
	end
	return BOT_ACTION_DESIRE_NONE, nil, nil, 0
end
-- The Howling Mass: no target, cast point 1s, 12/13/14s, max speed 550. Matches Pangolier's
-- Rolling Thunder rules: a real teamfight with 2+ enemies nearby, or an outnumbered escape while
-- actively being chased and damaged.
function X.ConsiderHowling()
	if InHowlingMass() or not Ready(howlingAbility) then
		return BOT_ACTION_DESIRE_NONE, nil
	end
	if bot:HasModifier("modifier_bloodseeker_rupture") then
		return BOT_ACTION_DESIRE_NONE, nil
	end
	-- Chew is 18/20/22 Madness a second in 250 (datafeed bex_howling_mass). Her attack range is 600,
	-- so once she is on them a roll from 750 still reaches the chew before a fresh 2.5s stack falls off
	-- (1s cast point, 550 speed). A 1v1 never used to press this; 100 Madness is the kill.
	local madTarget, madStacks = Fu.BexMadnessCommit(bot)
	if madTarget ~= nil and Fu.GetHP(bot) >= 0.25 and GetUnitToUnitDistance(bot, madTarget) <= 750 then
		return BOT_ACTION_DESIRE_HIGH, string.format("madness(%d)", madStacks)
	end
	if isInTeamFight and HeroesNear(bot, 1200) >= 2 then
		return BOT_ACTION_DESIRE_HIGH, "teamfight"
	end
	if isRetreating and Fu.GetHP(bot) < 0.55 and bot:WasRecentlyDamagedByAnyHero(2) then
		local allyHeroes = Fu.GetNearbyHeroes(bot, 800, false, BOT_MODE_NONE) or {}
		local enemyHeroes = Fu.GetNearbyHeroes(bot, 1000, true, BOT_MODE_NONE) or {}
		local chaser = enemyHeroes[1]
		if
			Fu.IsValidHero(chaser)
			and chaser:CanBeSeen()
			and not Fu.IsSuspiciousIllusion(chaser)
			and Fu.IsRunning(chaser)
			and chaser:IsFacingLocation(bot:GetLocation(), 30)
		then
			local chaserAllies = Fu.GetNearbyHeroes(chaser, 1000, false, BOT_MODE_NONE) or {}
			if #chaserAllies > #allyHeroes then
				return BOT_ACTION_DESIRE_HIGH, "escape"
			end
		end
	end
	return BOT_ACTION_DESIRE_NONE, nil
end
-- Engorge: only during the roll, radius 350. Press it once an enemy is inside that swallow.
function X.ConsiderEngorge()
	if not InHowlingMass() or not Ready(engorgeAbility) then
		return BOT_ACTION_DESIRE_NONE, 0
	end
	local radius = BonusRadius(Special(engorgeAbility, "radius", 350))
	local swallowed = HeroesNear(bot, radius)
	if swallowed >= 1 then
		return BOT_ACTION_DESIRE_HIGH, swallowed
	end
	return BOT_ACTION_DESIRE_NONE, 0
end
-- Shriek of Shuggoth: 4s channel, cone to 1100. Not used during the roll, so Q and Engorge stay available.
function X.ConsiderShriek()
	if InHowlingMass() or not Ready(shriekAbility) then
		return BOT_ACTION_DESIRE_NONE, nil
	end
	local castRange = Fu.GetProperCastRange(false, bot, shriekAbility:GetCastRange())
	if castRange <= 0 then
		castRange = 1100
	end
	-- 20 Madness a second (datafeed bex_shriek). One second of channel crosses from 80 to 100.
	local madTarget = Fu.BexMadnessCommit(bot)
	if
		madTarget ~= nil
		and Fu.GetHP(bot) >= 0.3
		and GetUnitToUnitDistance(bot, madTarget) <= castRange
		and bot:IsFacingLocation(madTarget:GetLocation(), 40)
		and Fu.CanCastOnNonMagicImmune(madTarget)
	then
		return BOT_ACTION_DESIRE_HIGH, madTarget:GetLocation(), "madness"
	end
	if isRetreating or Fu.GetHP(bot) < 0.4 then
		return BOT_ACTION_DESIRE_NONE, nil
	end
	for _, enemy in pairs(Fu.GetNearbyHeroes(bot, castRange, true, BOT_MODE_NONE) or {}) do
		if
			Fu.IsValidHero(enemy)
			and enemy:CanBeSeen()
			and not Fu.IsSuspiciousIllusion(enemy)
			and Fu.CanCastOnNonMagicImmune(enemy)
			and bot:IsFacingLocation(enemy:GetLocation(), 40)
			and (isGoingOnSomeone or isInTeamFight or HeroesNear(bot, castRange) >= 2)
		then
			return BOT_ACTION_DESIRE_MODERATE, enemy:GetLocation()
		end
	end
	return BOT_ACTION_DESIRE_NONE, nil
end
-- Tendril from Beyond: scepter, point, cast 900, duration 22. Hidden until the scepter is owned.
function X.ConsiderTendril()
	if not Alive(tendrilAbility) or tendrilAbility:IsHidden() or not Ready(tendrilAbility) then
		return BOT_ACTION_DESIRE_NONE, nil
	end
	local castRange = Fu.GetProperCastRange(false, bot, tendrilAbility:GetCastRange())
	if castRange <= 0 then
		castRange = 900
	end
	-- 15 Madness on hit (datafeed bex_tendril). One hero over 80 is enough; the AoE check wanted two.
	local madTarget = Fu.BexMadnessCommit(bot)
	if
		madTarget ~= nil
		and GetUnitToUnitDistance(bot, madTarget) <= castRange
		and Fu.CanCastOnNonMagicImmune(madTarget)
	then
		return BOT_ACTION_DESIRE_HIGH, madTarget:GetLocation()
	end
	local aoe = bot:FindAoELocation(true, true, bot:GetLocation(), castRange, BonusRadius(300), 0, 0)
	if aoe ~= nil and aoe.count ~= nil and aoe.count >= 2 then
		return BOT_ACTION_DESIRE_HIGH, aoe.targetloc
	end
	return BOT_ACTION_DESIRE_NONE, nil
end
function X.SkillsComplement()
	isGoingOnSomeone = Fu.IsGoingOnSomeone(bot)
	isRetreating = Fu.IsRetreating(bot)
	isInTeamFight = Fu.IsInTeamFight(bot, 1200)
	-- Before any spell: that spell's order would replace Bloodpact on this same think.
	if TryBloodpact() then
		return
	end
	-- The roll is not a channel. Engorge, Q and W have to be reachable while it is up, even if a
	-- generic "busy casting" check would wait.
	if InHowlingMass() then
		local engorgeDesire, swallowed = X.ConsiderEngorge()
		if engorgeDesire > 0 then
			bot.bexHoldMoveUntil = DotaTime() + 0.45
			Say("engorge", string.format(" enemies=%d", swallowed))
			bot:Action_UseAbility(engorgeAbility)
			return
		end
		-- Eldritch Grasp has 0s cast point: latch onto self during the roll first to pull
		-- enemies into chew / Engorge range, then follow up with Cosmic Horrors.
		local graspDesire, graspTarget, graspKind, graspCount = X.ConsiderGrasp()
		if graspDesire > 0 then
			bot.bexHoldMoveUntil = DotaTime() + 0.15
			Say("grasp", string.format(" during=roll target=%s enemies=%d", graspKind or "?", graspCount or 0))
			bot:Action_UseAbilityOnEntity(graspAbility, graspTarget)
			return
		end
		local horrorDesire, horrorLoc, horrorReason = X.ConsiderHorrors()
		if horrorDesire > 0 then
			-- Cast point 0.3s. A move order in the same moment cancels the glob.
			bot.bexHoldMoveUntil = DotaTime() + 0.4
			local me = bot:GetLocation()
			Say(
				"horrors",
				string.format(
					" during=roll reason=%s dist=%d me=%d,%d to=%d,%d",
					horrorReason or "?",
					Dist2D(me, horrorLoc),
					me.x,
					me.y,
					horrorLoc.x,
					horrorLoc.y
				)
			)
			bot:Action_UseAbilityOnLocation(horrorsAbility, horrorLoc)
			return
		end
	end
	if Fu.CanNotUseAbility(bot) then
		return
	end
	local howlingDesire, howlingReason = X.ConsiderHowling()
	if howlingDesire > 0 then
		-- Cast point 1s (datafeed bex_howling_mass). An attack order in that window cancels the roll.
		bot.bexHoldMoveUntil = DotaTime() + 1.15
		Say("howling", string.format(" reason=%s enemies=%d", howlingReason or "?", HeroesNear(bot, 1200)))
		bot:Action_UseAbility(howlingAbility)
		return
	end
	local horrorDesire, horrorLoc, horrorReason = X.ConsiderHorrors()
	if horrorDesire > 0 then
		bot.bexHoldMoveUntil = DotaTime() + 0.4
		local me = bot:GetLocation()
		Say(
			"horrors",
			string.format(
				" reason=%s dist=%d me=%d,%d to=%d,%d",
				horrorReason or "?",
				Dist2D(me, horrorLoc),
				me.x,
				me.y,
				horrorLoc.x,
				horrorLoc.y
			)
		)
		bot:Action_UseAbilityOnLocation(horrorsAbility, horrorLoc)
		return
	end
	local graspDesire, graspTarget, graspKind, graspCount = X.ConsiderGrasp()
	if graspDesire > 0 then
		Say("grasp", string.format(" target=%s enemies=%d", graspKind or "?", graspCount or 0))
		bot:Action_UseAbilityOnEntity(graspAbility, graspTarget)
		return
	end
	local tendrilDesire, tendrilLoc = X.ConsiderTendril()
	if tendrilDesire > 0 then
		Say("tendril", "")
		bot:Action_UseAbilityOnLocation(tendrilAbility, tendrilLoc)
		return
	end
	local shriekDesire, shriekLoc, shriekReason = X.ConsiderShriek()
	if shriekDesire > 0 then
		-- 20 Madness a second. Hold the channel long enough to cross from 80 to 100, then she can attack.
		if shriekReason == "madness" then
			bot.bexHoldMoveUntil = DotaTime() + 1.2
		end
		Say("shriek", shriekReason ~= nil and (" reason=" .. shriekReason) or "")
		bot:Action_UseAbilityOnLocation(shriekAbility, shriekLoc)
	end
end
return X
