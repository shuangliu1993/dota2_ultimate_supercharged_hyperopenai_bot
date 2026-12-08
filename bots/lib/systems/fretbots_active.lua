-- Shared "is Fretbots mode running?" signal between the server plugin and bot AI VMs.
-- FretBots.lua sets an engine convar when it enables; bot scripts read it (same process).
local FretbotsActive = {}

FretbotsActive.CONVAR = "sohai_fretbots"

local function ConvarsObj()
	return rawget(_G, "Convars")
end

-- Called from the Fretbots server entry when the plugin is enabled for this match.
function FretbotsActive.MarkEnabled()
	local c = ConvarsObj()
	if c == nil then
		print("[SHy-FRETTBOTS] active-signal: Convars missing — bot AI cannot see Fretbots mode")
		return false
	end
	pcall(function()
		if type(c.RegisterConvar) == "function" then
			c:RegisterConvar(FretbotsActive.CONVAR, "0", "Ultimate Supercharged OpenHyperAI Fretbots active", 0)
		end
	end)
	local ok = pcall(function()
		if type(c.SetInt) == "function" then
			c:SetInt(FretbotsActive.CONVAR, 1)
		elseif type(c.SetFloat) == "function" then
			c:SetFloat(FretbotsActive.CONVAR, 1)
		elseif type(c.SetStr) == "function" then
			c:SetStr(FretbotsActive.CONVAR, "1")
		else
			error("no SetInt/SetFloat/SetStr")
		end
	end)
	if ok then
		print("[SHy-FRETTBOTS] active-signal " .. FretbotsActive.CONVAR .. "=1")
	else
		print("[SHy-FRETTBOTS] active-signal failed to set " .. FretbotsActive.CONVAR)
	end
	return ok
end

-- Bot AI / shared helpers: true only while Fretbots has marked this match.
function FretbotsActive.IsEnabled()
	local c = ConvarsObj()
	if c == nil then
		return false
	end
	local ok, value = pcall(function()
		if type(c.GetInt) == "function" then
			return c:GetInt(FretbotsActive.CONVAR)
		end
		if type(c.GetFloat) == "function" then
			return c:GetFloat(FretbotsActive.CONVAR)
		end
		if type(c.GetStr) == "function" then
			return c:GetStr(FretbotsActive.CONVAR)
		end
		return nil
	end)
	if not ok or value == nil then
		return false
	end
	if type(value) == "number" then
		return value >= 1
	end
	if type(value) == "string" then
		return value == "1" or string.lower(value) == "true"
	end
	return false
end

return FretbotsActive
