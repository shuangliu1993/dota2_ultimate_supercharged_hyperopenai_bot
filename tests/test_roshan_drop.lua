-- A Roshan drop must not put a real item on the ground. Boots of Speed (500, 7.42 items.txt) and
-- anything dearer stay in the bag. A cheaper item that the bots are already willing to move (a
-- Tango, a Magic Wand) may be dropped so the Aegis can take its main slot.
local T = ...

local COSTS = {
	item_branches = 55,
	item_magic_wand = 460,
	item_boots = 500,
	item_bracer = 505,
	item_blink = 2250,
	item_black_king_bar = 4050,
	item_rapier = 5600,
	item_tango = 90,
}

local function setup()
	local bot = T.stub.reset({ hero = "npc_dota_hero_axe" })
	_G.GetItemCost = function(name)
		return COSTS[name] or 0
	end
	local Item = require(GetScriptDirectory() .. "/lib/systems/item")
	return bot, Item
end

local function put(bot, slot, name)
	bot._items[slot] = T.stub.newAbility(name, bot, false)
end

-- Six main slots. `names` is repeated to fill whatever is left.
local function fillMain(bot, names)
	for slot = 0, 5 do
		put(bot, slot, names[(slot % #names) + 1])
	end
end

local function fillBackpack(bot, name)
	for slot = 6, 8 do
		put(bot, slot, name)
	end
end

local function onlyBotAlive(bot)
	local team = bot:GetTeam()
	for slot = 2, 5 do
		T.stub.teams[team][slot]._alive = false
	end
end

local function track(bot)
	local drops, pickups = {}, {}
	bot.Action_DropItem = function(_, item)
		drops[#drops + 1] = item:GetName()
	end
	bot.Action_PickUpItem = function(_, item)
		pickups[#pickups + 1] = item:GetName()
	end
	bot.Action_MoveToLocation = function() end
	return drops, pickups
end

local function dropAt(bot, name)
	local item = T.stub.newAbility(name, bot, false)
	_G.GetDroppedItemList = function()
		return { { item = item, location = bot:GetLocation() } }
	end
	return item
end

T.test("roshan room: only an item cheaper than boots is dropped", function()
	local bot, Item = setup()
	T.eq(Item.ROSHAN_ROOM_MAX_COST, 500, "boots of speed")
	fillMain(bot, { "item_tango", "item_blink", "item_rapier" })
	T.eq(Item.RoshanRoomDropSlot(bot), 0, "the tango, not the blink or the rapier")
	fillMain(bot, { "item_magic_wand", "item_blink" })
	T.eq(Item.RoshanRoomDropSlot(bot), 0, "a wand is still under 500")
	fillMain(bot, { "item_boots", "item_blink", "item_rapier" })
	T.eq(Item.RoshanRoomDropSlot(bot), -1, "boots stay in the bag")
	fillMain(bot, { "item_bracer", "item_black_king_bar" })
	T.eq(Item.RoshanRoomDropSlot(bot), -1, "a bracer is past boots, and BKB cannot be the item moved")
	fillMain(bot, { "item_blink" })
	put(bot, 0, "item_recipe_unknown")
	T.eq(Item.RoshanRoomDropSlot(bot), -1, "an unpriced item (cost 0) is not dropped")
end)

T.test("roshan room: aegis needs a main slot, cheese can use the backpack", function()
	local bot, Item = setup()
	fillMain(bot, { "item_blink" })
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_aegis"), false, "no cheap item to free a main slot")
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_cheese"), true, "backpack is empty")
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_refresher_shard"), true, "shard uses the backpack")
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_roshans_banner"), true, "banner uses the backpack")
	fillBackpack(bot, "item_blink")
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_cheese"), false, "bag and backpack are full of real items")
	put(bot, 0, "item_tango")
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_aegis"), true, "a tango may be dropped for the aegis")
	for slot = 0, 5 do
		bot._items[slot] = nil
	end
	T.eq(Item.CanReceiveRoshanDrop(bot, "item_aegis"), true, "a free main slot")
end)

T.test("roshan room: the full core does not claim the aegis from an ally with room", function()
	local bot, Item = setup()
	fillMain(bot, { "item_blink", "item_rapier", "item_boots" })
	local ally = T.stub.teams[bot:GetTeam()][2]
	local loc = bot:GetLocation()
	T.eq(Item.ShouldClaimRoshanDrop(bot, loc, "item_aegis"), false, "he would have to drop a real item")
	T.eq(Item.ShouldClaimRoshanDrop(ally, loc, "item_aegis"), true, "the ally has empty slots")
end)

T.test("roshan room: pickup drops a branch and refuses a blink", function()
	local bot, Item = setup()
	onlyBotAlive(bot)
	local drops, pickups = track(bot)
	fillMain(bot, { "item_blink", "item_rapier" })
	dropAt(bot, "item_aegis")
	T.eq(Item.TryPickupRoshanDrop(bot), false, "nothing was dropped, so he is not the claimant")
	T.eq(#drops, 0, "blink and rapier stayed in the bag")
	T.eq(#pickups, 0, "no pickup either")

	fillMain(bot, { "item_tango", "item_blink" })
	T.eq(Item.TryPickupRoshanDrop(bot), true, "he can make room")
	T.eq(#drops, 1, "one drop")
	T.eq(drops[1], "item_tango", "the tango, not the blink")
	T.eq(#pickups, 0, "the aegis waits until the slot is free")
	T.eq(Item.TryPickupRoshanDrop(bot), true, "still waiting on the first drop")
	T.eq(#drops, 1, "the blink was not dropped on the next think")
end)

T.test("roshan room: cheese goes to the backpack without a drop", function()
	local bot, Item = setup()
	onlyBotAlive(bot)
	local drops, pickups = track(bot)
	fillMain(bot, { "item_blink" })
	dropAt(bot, "item_cheese")
	T.eq(Item.TryPickupRoshanDrop(bot), true, "he picks it up")
	T.eq(#drops, 0, "no item left the bag")
	T.eq(#pickups, 1, "one pickup")
	T.eq(pickups[1], "item_cheese", "the cheese")
end)
