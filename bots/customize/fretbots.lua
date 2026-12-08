-- Fretbots plugin settings (moved out of Customize/general.lua when Fretbots became a plugin).
-- Durable copy: <dota>/game/dota/scripts/vscripts/game/customize/fretbots.lua (wins over this file).
-- For more about Fretbots mode: https://github.com/forest0xia/dota2bot-OpenHyperAI/discussions/68
local Fretbots = {
	-- Default difficulty, a number between: [0, 10]. Used when nobody votes / voting is off.
	-- 0 is the lightest: almost no extra gold or XP, and no bonuses when a bot dies.
	-- 1 is a small edge. 2 pushes a carry toward roughly 300 GPM and feels heavy.
	-- 5 is about 1.2x the bonus and 10 is 2x.
	Default_Difficulty = 0,

	-- Default ally bots bonus scale comparing to enemy bots, a number between: [0, 1]
	Default_Ally_Scale = 0.5,

	-- true = chat vote for difficulty; Default_Difficulty is used when nobody votes.
	Allow_To_Vote = true,

	-- Set to false disables all sounds from Fretbots mode
	Play_Sounds = true,

	-- Set to play chatwheel taunt sounds when human player died
	Player_Death_Sound = true,

	-- Fretbots-only bot AI: mid/late team push vs split farm (bots/lib/systems/team_push_bias.lua).
	-- Off for default Local Dev when Fretbots is not loaded. Requires Fretbots active this match.
	Aggressive_Team_Push = true,
	-- From this DotaTime (seconds; turbo uses 12:00 if unset), farm desire is cut ~50%.
	Team_Push_Bias_Start = 20 * 60,
	-- When this many enemy heroes are dead (">3 died" → 4), farm is capped and push floors to ~0.99.
	Wipe_Dead_Min = 4,

	-- Meepo is banned in Customize.Ban (general.lua) for now: late-game hang with bot Meepo / Aegis fights.
}

return Fretbots
