--!strict
-- StreamingHints: server-side hints that keep the game correct if the designer turns on
-- Workspace.StreamingEnabled (docs/testing/STREAMING_AUDIT.md). With streaming off every call is
-- harmless: the properties are stored and the stream requests return at once.
--
--   * persistent(model)            - the model always replicates to every client (working NPCs)
--   * keepForOwner(model, player)  - the model always replicates to that one player (their plot)
--   * releaseOwner(model, player)  - undo keepForOwner when the plot is released
--   * streamAround(player, points) - ask the engine to stream regions in before the camera goes
--                                    there (raid cutscene anchors); never yields the caller
--
-- Every engine call is wrapped in pcall: a missing API or a destroyed instance must never break
-- gameplay code that only wanted a hint.

local StreamingHints = {}

StreamingHints.STREAM_TIMEOUT = 3 -- seconds; the cutscene's first anchor shot starts soon after

local function try(fn: () -> ())
	pcall(fn)
end

function StreamingHints.persistent(model: any)
	if model == nil then
		return
	end
	try(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
end

function StreamingHints.keepForOwner(model: any, player: any)
	if model == nil or player == nil then
		return
	end
	try(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	end)
	try(function()
		model:AddPersistentPlayer(player)
	end)
end

function StreamingHints.releaseOwner(model: any, player: any)
	if model == nil or player == nil then
		return
	end
	try(function()
		model:RemovePersistentPlayer(player)
	end)
end

-- points: list of { x, y, z } tables or Vector3s. Each request runs in its own thread.
function StreamingHints.streamAround(player: any, points: { any })
	if player == nil then
		return
	end
	for _, point in points do
		local position = if type(point) == "table" and point.x ~= nil
			then Vector3.new(point.x, point.y, point.z)
			else point
		task.spawn(function()
			try(function()
				player:RequestStreamAroundAsync(position, StreamingHints.STREAM_TIMEOUT)
			end)
		end)
	end
end

return StreamingHints
