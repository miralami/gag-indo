--!strict
-- DayClock: how long this server's day has been running, the same for every player. SeasonService publishes the server
-- time at which the clock read DayCycle.START_CLOCK; shared/World/DayCycle turns the seconds since then into hours and phases.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DayCycle = require(ReplicatedStorage:WaitForChild("Shared").World.DayCycle)

local DayClock = {}

-- 0 while the cycle is switched off or the server has not said when its day began.
function DayClock.elapsed(): number
	local start = ReplicatedStorage:GetAttribute(DayCycle.START_ATTRIBUTE)
	if not DayCycle.ENABLED or type(start) ~= "number" then
		return 0
	end
	return math.max(0, Workspace:GetServerTimeNow() - start)
end

return DayClock
