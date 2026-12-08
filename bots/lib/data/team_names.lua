-- Bot name lists. Pro team pool: DreamLeague Season 30 participants (Dec 2026, 24 teams).
-- defaultPostfix is optional (empty = no script tag on names).
if GetScriptDirectory == nil then
	GetScriptDirectory = function()
		return "bots"
	end
end
local Utils = require(GetScriptDirectory() .. "/lib/systems/utils")
local CustomLoader = require(GetScriptDirectory() .. "/lib/systems/custom_loader")
local TeamNames = {}
TeamNames.defaultPostfix = ""
TeamNames.maxTeamSize = 12
-- Even indices → Radiant, odd → Dire (see buildTeamNames). Keep count even before the ADD filler.
local teamList = {
	{ name = "1w", players = { "Pure", "bzm", "33", "Ari", "Whitemon" } },
	{ name = "Aurora", players = { "skiter", "Mikoto", "Ws", "Mira", "kaori" } },
	{ name = "DOK", players = { "Kiritych~", "kiyotaka", "MieRo", "Save-", "Kataomi" } },
	{ name = "GL", players = { "Yuma", "RCY", "Fayde", "Bignum", "Speeed" } },
	{ name = "LEGION", players = { "Darklord^", "Copy", "Malik", "Zayac", "Xakoda" } },
	{ name = "LGD", players = { "Wits", "SumaiL", "Davai", "Thiolicor", "Sneyking" } },
	{ name = "NAVI", players = { "gotthejuice", "Niku", "pma", "daze", "Riddys" } },
	{ name = "PARI", players = { "Satanic", "No[o]ne-", "Noticed", "9Class", "Dukalis" } },
	{ name = "Liquid", players = { "m1CKe", "Malr1ne", "Wisper", "Boxi", "tOfu" } },
	{ name = "Nemesis", players = { "JaCkky", "Ken", "Jabz", "Jhocam", "NARMAN" } },
	{ name = "Spirit", players = { "Yatoro", "Larl", "Batyuk", "not me", "rue" } },
	{ name = "Tide", players = { "shiro", "NothingToSay", "Yang", "Pyw", "y`" } },
	{ name = "Yandex", players = { "watson", "CHIRA_JUNIOR", "ATF", "Saksa", "Malady" } },
	{ name = "XG", players = { "Ame", "Xm", "zeal", "XinQ", "BoBoKa" } },
	{ name = "OG", players = { "Natsumi", "Topson", "SSS", "OneJey", "skem" } },
	{ name = "Lynx", players = { "v1olent`", "mellojul", "htiviy_vladik", "QBFY", "kreker" } },
	{ name = "YeS", players = { "rincy", "Rain", "mangekyou", "mrls", "aik" } },
	{ name = "RES", players = { "YSR-04E", "Echozz", "niu", "TK", "zzq" } },
	{ name = "RISE", players = { "Ghost", "MidOne", "womy", "TIMS", "xNova" } },
	{ name = "PT", players = { "Parker", "SLATEM$", "Frank", "Asao", "MoOz" } },
	{ name = "CH", players = { "WoE", "Ainkrad", "bb3px", "sematary", "Htrd" } },
	{ name = "IC", players = { "yowaai", "Ethereal", "Norma", "Fernans", "Hyuga" } },
	{ name = "Frog", players = { "Jikroy", "Stojkov", "SaberLight", "xsvampire", "GH" } },
	{ name = "HULI", players = { "TA2000", "Mirage`", "elmo", "queezy", "Rein" } },
	-- Filler names when more than 5 bot slots need labels (maxTeamSize).
	{
		name = "ADD",
		players = {
			"Azazel",
			"Lucifer",
			"Belial",
			"Lilith",
			"Diablo",
			"Mephisto",
			"Samael",
			"Abaddon",
			"Mammon",
			"Astaroth",
			"Moloch",
			"Apollyon",
			"Zagan",
			"Nyx",
			"Malphas",
			"Inferno",
			"Darkfire",
			"Shadow",
			"Nightmare",
			"Doom",
			"Soul",
			"Death",
			"Light",
			"Seraph",
			"Radiant",
			"Divine",
			"Angel",
		},
	},
}
local function buildTeamNames(customNames, customTeamName)
	local names = {}
	local customPlayerNames = {}
	local teamIndex = 0
	repeat
		teamIndex = RandomInt(1, #teamList)
	until teamIndex % 2 == GetTeam() - 2
		and (teamList[teamIndex].name ~= "ADD" and teamList[teamIndex].name ~= "上古")
	names = Utils.MergeLists(teamList[teamIndex].players, teamList[#teamList].players)
	if customNames and #customNames > 0 then
		for slot = 1, #customNames do
			if customNames[slot] and customNames[slot] ~= "Random" then
				names[slot] = customNames[slot]
				table.insert(customPlayerNames, customNames[slot])
			end
		end
	end
	local showTeamNames = CustomLoader.Enable and CustomLoader.Show_Team_Names
	local teamName = customTeamName and customTeamName ~= "" and customTeamName or teamList[teamIndex].name
	local postfix = TeamNames.defaultPostfix
	local botNames = {}
	for _ = 1, TeamNames.maxTeamSize do
		local playerName = table.remove(names, 1)
		if Utils.HasValue(customPlayerNames, playerName) then
			table.insert(botNames, playerName)
		elseif showTeamNames then
			if postfix ~= nil and postfix ~= "" then
				table.insert(botNames, teamName .. "." .. playerName .. "." .. postfix)
			else
				table.insert(botNames, teamName .. "." .. playerName)
			end
		elseif postfix ~= nil and postfix ~= "" then
			table.insert(botNames, playerName .. "." .. postfix)
		else
			table.insert(botNames, playerName)
		end
	end
	return botNames
end
function TeamNames.generateTeams(customNames)
	local radiantNames = customNames and customNames.Radiant or {}
	local direNames = customNames and customNames.Dire or {}
	local radiantTeamName = CustomLoader.Enable and CustomLoader.Radiant_Team_Name or nil
	local direTeamName = CustomLoader.Enable and CustomLoader.Dire_Team_Name or nil
	local radiantBotNames = buildTeamNames(radiantNames, radiantTeamName)
	local direBotNames = buildTeamNames(direNames, direTeamName)
	return { Radiant = radiantBotNames, Dire = direBotNames }
end
return TeamNames
