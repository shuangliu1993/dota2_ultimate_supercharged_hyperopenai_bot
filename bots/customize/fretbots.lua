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
}

return Fretbots
