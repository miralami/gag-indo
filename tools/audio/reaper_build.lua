-- REAPER build script for the game's sound beds. Run by tools/audio/sound_build.py:
--   reaper.exe -nosplash -new tools/audio/reaper_build.lua
-- It reads recipe.lua (written by sound_build.py next to this script), and for every sound it
-- builds one project (one track per item, ReaLimit on the master), saves it as
-- assets/audio/reaper/<name>.rpp, renders <name>.wav into assets/audio/render/, then quits.
-- Open any .rpp in REAPER to change levels, fades or effects by hand and render again.

local here = debug.getinfo(1, "S").source:match("^@(.*[\\/])") or ""
local recipe = dofile(here .. "recipe.lua")

local function clearProject()
	for i = reaper.CountTracks(0) - 1, 0, -1 do
		reaper.DeleteTrack(reaper.GetTrack(0, i))
	end
	local master = reaper.GetMasterTrack(0)
	for i = reaper.TrackFX_GetCount(master) - 1, 0, -1 do
		reaper.TrackFX_Delete(master, i)
	end
end

local function addItem(index, item)
	reaper.InsertTrackAtIndex(index, true)
	local track = reaper.GetTrack(0, index)
	reaper.GetSetMediaTrackInfo_String(track, "P_NAME", item.label or item.src, true)
	local it = reaper.AddMediaItemToTrack(track)
	local tk = reaper.AddTakeToMediaItem(it)
	reaper.SetMediaItemTake_Source(tk, reaper.PCM_Source_CreateFromFile(recipe.srcDir .. item.src))
	reaper.GetSetMediaItemTakeInfo_String(tk, "P_NAME", item.label or item.src, true)
	reaper.SetMediaItemInfo_Value(it, "D_POSITION", item.pos or 0)
	reaper.SetMediaItemInfo_Value(it, "D_LENGTH", item.len)
	reaper.SetMediaItemTakeInfo_Value(tk, "D_STARTOFFS", item.offs or 0)
	reaper.SetMediaItemTakeInfo_Value(tk, "D_PLAYRATE", item.rate or 1)
	reaper.SetMediaItemTakeInfo_Value(tk, "B_PPITCH", 0)
	reaper.SetMediaItemTakeInfo_Value(tk, "D_VOL", 10 ^ ((item.gain or 0) / 20))
	reaper.SetMediaItemInfo_Value(it, "D_FADEINLEN", item.fadeIn or 0.02)
	reaper.SetMediaItemInfo_Value(it, "D_FADEOUTLEN", item.fadeOut or 0.02)
	-- Equal-power curves so loop crossfades do not dip.
	reaper.SetMediaItemInfo_Value(it, "C_FADEINSHAPE", 1)
	reaper.SetMediaItemInfo_Value(it, "C_FADEOUTSHAPE", 1)
end

local log = {}
for _, s in ipairs(recipe.sounds) do
	clearProject()
	for i, item in ipairs(s.items) do
		addItem(i - 1, item)
	end
	local master = reaper.GetMasterTrack(0)
	reaper.TrackFX_AddByName(master, "ReaLimit", false, -1)

	reaper.GetSetProjectInfo_String(0, "RENDER_FILE", recipe.renderDir, true)
	reaper.GetSetProjectInfo_String(0, "RENDER_PATTERN", s.name, true)
	reaper.GetSetProjectInfo_String(0, "RENDER_FORMAT", "evaw", true)
	reaper.GetSetProjectInfo(0, "RENDER_SETTINGS", 0, true)
	reaper.GetSetProjectInfo(0, "RENDER_BOUNDSFLAG", 0, true)
	reaper.GetSetProjectInfo(0, "RENDER_STARTPOS", 0, true)
	reaper.GetSetProjectInfo(0, "RENDER_ENDPOS", s.len, true)
	reaper.GetSetProjectInfo(0, "RENDER_CHANNELS", s.channels or 2, true)
	reaper.GetSetProjectInfo(0, "RENDER_SRATE", 44100, true)
	reaper.GetSetProjectInfo(0, "RENDER_TAILFLAG", 0, true)
	reaper.UpdateArrange()

	reaper.Main_SaveProjectEx(0, recipe.projectDir .. s.name .. ".rpp", 0)
	reaper.Main_OnCommand(42230, 0) -- render with the settings above, close the dialog
	reaper.Main_SaveProjectEx(0, recipe.projectDir .. s.name .. ".rpp", 0)
	log[#log + 1] = s.name
end

local f = io.open(recipe.renderDir .. "_done.txt", "w")
if f then
	f:write(table.concat(log, "\n"))
	f:close()
end
reaper.Main_OnCommand(40004, 0) -- quit
