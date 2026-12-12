-- Bex pops Bloodpact herself. Item think never does: the roll counts as using an ability, and a
-- spell order on the same think replaces the item.
local T = ...
local Stub = T.stub

local function bex()
	Stub.reset({ hero = "npc_dota_hero_bex" })
	local ok, result = Stub.load("bots/heroes/hero_bex")
	if not ok then
		error(tostring(result), 0)
	end
	return result
end

local function state(over)
	local s = {
		hp = 0.4,
		blocked = false,
		alreadyOn = false,
		inBag = true,
		castable = true,
		foes = 1,
		rolling = false,
		spellReady = true,
		objective = false,
	}
	for key, value in pairs(over or {}) do
		s[key] = value
	end
	return s
end

T.test("bex: Bloodpact while hurt, including during the roll", function()
	local X = bex()
	T.eq(X.WantsBloodpact(state()), true, "hurt, a spell ready, an enemy near")
	T.eq(X.WantsBloodpact(state({ hp = 0.6 })), false, "at 60% the pact stays unused")
	T.eq(X.WantsBloodpact(state({ rolling = true, spellReady = false })), true, "the chew is the spell damage")
	T.eq(X.WantsBloodpact(state({ spellReady = false })), false, "nothing about to deal damage")
	T.eq(X.WantsBloodpact(state({ foes = 0 })), false, "no enemy in range")
	T.eq(X.WantsBloodpact(state({ foes = 0, objective = true })), true, "Roshan or Tormentor")
	T.eq(X.WantsBloodpact(state({ alreadyOn = true })), false, "Bloodpact is already up")
	T.eq(X.WantsBloodpact(state({ inBag = false })), false, "a backpack copy cannot be cast")
	T.eq(X.WantsBloodpact(state({ blocked = true })), false, "silenced, muted or channeling")
	T.eq(X.WantsBloodpact(state({ castable = false })), false, "on cooldown")
end)

local function ability(ready, hidden)
	return {
		IsNull = function()
			return false
		end,
		IsHidden = function()
			return hidden == true
		end,
		IsFullyCastable = function()
			return ready == true
		end,
	}
end

local function bexBot(spells)
	return {
		IsNull = function()
			return false
		end,
		IsSilenced = function()
			return false
		end,
		IsHexed = function()
			return false
		end,
		IsStunned = function()
			return false
		end,
		IsNightmared = function()
			return false
		end,
		GetAbilityByName = function(_, name)
			return spells[name]
		end,
	}
end

-- Mouth of Madness (datafeed hero_id 150): 100 stacks drives the hero Mad. Above 80, a ready spell
-- finishes it. Mask of Madness is not that counter.
T.test("bex: madness stacks over 80, and a spell has to be ready", function()
	local Fu = require(GetScriptDirectory() .. "/lib/func_utils")
	local function unit(mods)
		return {
			IsNull = function()
				return false
			end,
			NumModifiers = function()
				return #mods
			end,
			GetModifierName = function(_, index)
				local row = mods[index + 1]
				return row and row.name or ""
			end,
			GetModifierStackCount = function(_, index)
				local row = mods[index + 1]
				return row and row.stacks or 0
			end,
		}
	end
	T.eq(Fu.BexMadnessStacks(unit({})), 0, "no debuff")
	T.eq(
		Fu.BexMadnessStacks(unit({
			{ name = "modifier_item_mask_of_madness_berserk", stacks = 1 },
		})),
		0,
		"Mask of Madness is not Mouth of Madness"
	)
	T.eq(
		Fu.BexMadnessStacks(unit({
			{ name = "modifier_item_mask_of_madness_berserk", stacks = 1 },
			{ name = "modifier_bex_madness", stacks = 80 },
		})),
		80,
		"reads 80"
	)
	T.eq(
		Fu.BexMadnessStacks(unit({
			{ name = "modifier_bex_madness", stacks = 81 },
		})),
		81,
		"reads 81"
	)
	local off = {
		bex_cosmic_horrors = ability(false),
		bex_eldritch_grasp = ability(false),
		bex_shriek = ability(false),
		bex_howling_mass = ability(false),
		bex_tendril = ability(false, true),
		bex_engorge = ability(false, true),
	}
	T.eq(Fu.BexMadnessSpellReady(bexBot(off)), false, "every spell is on cooldown")
	off.bex_cosmic_horrors = ability(true)
	T.eq(Fu.BexMadnessSpellReady(bexBot(off)), true, "Cosmic Horrors is ready")
	off.bex_cosmic_horrors = ability(false)
	off.bex_engorge = ability(false, false)
	T.eq(Fu.BexMadnessSpellReady(bexBot(off)), true, "the roll is already applying Madness")
	local silenced = bexBot(off)
	silenced.IsSilenced = function()
		return true
	end
	off.bex_engorge = ability(false, true)
	off.bex_shriek = ability(true)
	T.eq(Fu.BexMadnessSpellReady(silenced), false, "silenced, so the ready spell cannot be cast")
	off.bex_engorge = ability(false, false)
	T.eq(Fu.BexMadnessSpellReady(silenced), true, "the chew does not care that she is silenced")
end)
