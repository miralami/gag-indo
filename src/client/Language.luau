--!strict
-- The one client language. The HUD and phone toggle sets it; every screen reads it when it draws, so
-- the ID/EN switch reaches prompts, the minigame and the raid too (BUG-043). Not saved between visits.

local Language = {}

local current = "id"
local listeners: { () -> () } = {}

function Language.current(): string
	return current
end

function Language.set(code: string)
	current = if code == "en" then "en" else "id"
	for _, listener in listeners do
		listener()
	end
end

-- Runs `apply` now and again after every switch: for text that is written once.
function Language.bind(apply: () -> ())
	table.insert(listeners, apply)
	apply()
end

return Language
