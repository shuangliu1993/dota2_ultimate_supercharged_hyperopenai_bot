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
