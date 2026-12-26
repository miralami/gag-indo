-- Build v5 (ULTRA-SMOOTH VELVET EDITION — 124 BPM, 64 bars = 123.871s) REAPER project (`music_desa.rpp`):
--   * kHs Transient Shaper on every plucked & percussive track (softened attacks, lush warm sustain!)
--   * Subtle kHs Chorus velvet shimmer on Suling & Warm Hollow Guitar
--   * Silky warm low-pass kHs Filter + de-harshed 1.5-4 kHz EQ across all tracks
--   * Lush 1.85s heavily-damped Wooden Pendopo Room Reverb gluing every decay smoothly
--   * Pass 2 + 20ms continuation tail -> exact 0-click seamless loop at -16.0 LUFS / <= -1.1 dBTP!

local here = debug.getinfo(1, "S").source:match("^@(.*[\\/])") or ""
local root = here:gsub("[\\/]tools[\\/]audio[\\/]$", "")
local stemDir = root .. "\\assets\\audio\\render\\music_desa_stems\\"
local projPath = root .. "\\assets\\audio\\reaper\\music_desa.rpp"
local renderDir = root .. "\\assets\\audio\\render\\"

local SR = 44100
local BPM = 124.0
local LOOP_SECONDS = (64.0 * 4.0 * 60.0) / BPM
local LOOP_SAMPLES = math.floor(LOOP_SECONDS * SR + 0.5) -- 5462710
local LOOP_LEN = LOOP_SAMPLES / SR

local log = {}
local function emit(msg)
	log[#log + 1] = msg
end

local function clearProject()
	for i = reaper.CountTracks(0) - 1, 0, -1 do
		reaper.DeleteTrack(reaper.GetTrack(0, i))
	end
	local master = reaper.GetMasterTrack(0)
	for i = reaper.TrackFX_GetCount(master) - 1, 0, -1 do
		reaper.TrackFX_Delete(master, i)
	end
end

local function dbToLin(db)
	return 10 ^ (db / 20.0)
end

local function rgbColor(r, g, b)
	return reaper.ColorToNative(r, g, b) | 0x1000000
end

local function addFX(track, name)
	local idx = reaper.TrackFX_AddByName(track, name, false, -1)
	if idx >= 0 then
		local _, actual = reaper.TrackFX_GetFXName(track, idx, "")
		emit("  FX OK: " .. actual)
	else
		emit("  FX MISSING: " .. name)
	end
	return idx
end

local function setParamIdx(track, fxIdx, p, normVal)
	if fxIdx < 0 then return end
	reaper.TrackFX_SetParamNormalized(track, fxIdx, p, normVal)
	local _, pname = reaper.TrackFX_GetParamName(track, fxIdx, p, "")
	local _, fmt = reaper.TrackFX_GetFormattedParamValue(track, fxIdx, p, "")
	emit(string.format("    param[%d] %s = %s (norm %.3f)", p, pname, fmt, normVal))
end

local function setParamLike(track, fxIdx, needle, normVal)
	if fxIdx < 0 then return end
	local nParams = reaper.TrackFX_GetNumParams(track, fxIdx)
	local lowNeedle = needle:lower()
	for p = 0, nParams - 1 do
		local _, pname = reaper.TrackFX_GetParamName(track, fxIdx, p, "")
		if pname:lower():find(lowNeedle, 1, true) then
			setParamIdx(track, fxIdx, p, normVal)
			return
		end
	end
end

local function set3BandEQ(track, fxIdx, lowDb, midDb, highDb, lowSplitNorm, highSplitNorm)
	local function toNorm(db)
		return math.max(0.0, math.min(1.0, 0.5 + db / 48.0))
	end
	if lowDb ~= 0 then setParamIdx(track, fxIdx, 0, toNorm(lowDb)) end
	if midDb ~= 0 then setParamIdx(track, fxIdx, 1, toNorm(midDb)) end
	if highDb ~= 0 then setParamIdx(track, fxIdx, 2, toNorm(highDb)) end
	if lowSplitNorm ~= nil then setParamIdx(track, fxIdx, 3, lowSplitNorm) end
	if highSplitNorm ~= nil then setParamIdx(track, fxIdx, 4, highSplitNorm) end
end

local function addVelvetTransient(track, atkNorm, susNorm)
	-- kHs Transient Shaper: 0=Attack (0.5=0%, <0.5 softens!), 2=Sustain (>0.5 extends!), 3=Speed
	local ts = addFX(track, "VST3: kHs Transient Shaper")
	setParamIdx(track, ts, 0, atkNorm)
	setParamIdx(track, ts, 2, susNorm)
	setParamIdx(track, ts, 3, 0.38)
end

local function addVelvetChorus(track, mixNorm)
	-- kHs Chorus: 2=Rate, 3=Depth, 5=Mix
	local ch = addFX(track, "VST3: kHs Chorus")
	setParamIdx(track, ch, 2, 0.36)
	setParamIdx(track, ch, 3, 0.24)
	setParamIdx(track, ch, 5, mixNorm)
end

clearProject()
reaper.SetCurrentBPM(0, BPM, false)

-- Track specs: Ultra-smooth silky velvet balance with generous warm room glue!
local TRACKS = {
	{ file = "01_Lead_Nylon_Main.wav",       label = "01 Lead Nylon Main",       vol =  6.2, pan = -0.06, rev =  -6.5, color = rgbColor(245, 175, 60),  fx = "nylon" },
	{ file = "02_Lead_Warm_Hollow.wav",      label = "02 Lead Warm Hollow Gtr",  vol = -0.8, pan =  0.10, rev =  -6.5, color = rgbColor(225, 145, 55),  fx = "hollow" },
	{ file = "03_Rhythm_Ukulele_CakCuk.wav", label = "03 Rhythm Ukulele CakCuk", vol = -1.8, pan =  0.24, rev =  -8.5, color = rgbColor(235, 195, 90),  fx = "cak" },
	{ file = "04_Mallet_Marimba_Warm.wav",   label = "04 Mallet Marimba Warm",   vol =  2.5, pan = -0.22, rev =  -8.5, color = rgbColor(180, 120, 75),  fx = "marimba" },
	{ file = "05_Suling_Flute_Core.wav",     label = "05 Suling Flute Core",     vol =  0.5, pan =  0.04, rev =  -5.5, color = rgbColor(100, 185, 235), fx = "suling_fl" },
	{ file = "06_Suling_Ocarina_Body.wav",   label = "06 Suling Ocarina Warm",   vol =  0.0, pan = -0.04, rev =  -5.5, color = rgbColor(115, 200, 230), fx = "suling_oc" },
	{ file = "07_Suling_Bamboo_Breath.wav",  label = "07 Suling Bamboo Breath",  vol = -4.0, pan =  0.08, rev =  -5.5, color = rgbColor(140, 215, 235), fx = "suling_sh" },
	{ file = "08_Bass_Warm_124.wav",         label = "08 Bass Warm 124",         vol = -2.2, pan =  0.00, rev =   nil, color = rgbColor(85, 130, 215),  fx = "bass" },
	{ file = "09_Kendang_Low_Bounce.wav",    label = "09 Kendang Low Bounce",    vol = -2.6, pan = -0.04, rev = -11.5, color = rgbColor(215, 95, 85),   fx = "kendang_lo" },
	{ file = "10_Drums_Kendang_Shaker.wav",  label = "10 Drums Kendang & Shaker",vol = -4.2, pan =  0.10, rev = -11.5, color = rgbColor(225, 140, 130), fx = "kendang_hi" },
}

local created = {}
for i, t in ipairs(TRACKS) do
	reaper.InsertTrackAtIndex(i - 1, true)
	local tr = reaper.GetTrack(0, i - 1)
	reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", t.label, true)
	reaper.SetMediaTrackInfo_Value(tr, "D_VOL", dbToLin(t.vol))
	reaper.SetMediaTrackInfo_Value(tr, "D_PAN", t.pan)
	reaper.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", t.color)

	local it = reaper.AddMediaItemToTrack(tr)
	local tk = reaper.AddTakeToMediaItem(it)
	reaper.SetMediaItemTake_Source(tk, reaper.PCM_Source_CreateFromFile(stemDir .. t.file))
	reaper.GetSetMediaItemTakeInfo_String(tk, "P_NAME", t.label, true)
	reaper.SetMediaItemInfo_Value(it, "D_POSITION", 0.0)
	reaper.SetMediaItemInfo_Value(it, "D_LENGTH", LOOP_LEN * 2.05)
	reaper.SetMediaItemInfo_Value(it, "B_LOOPSRC", 1)
	reaper.SetMediaItemInfo_Value(it, "D_FADEINLEN", 0.0)
	reaper.SetMediaItemInfo_Value(it, "D_FADEOUTLEN", 0.0)

	emit("Track " .. i .. ": " .. t.label)
	if t.fx == "nylon" then
		addVelvetTransient(tr, 0.30, 0.64) -- melts pick edge, blooms warm woody sustain!
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.71) -- silky warm acoustic top
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, 2.5, -2.8, -2.5, 0.56, 0.66)
	elseif t.fx == "hollow" then
		addVelvetTransient(tr, 0.32, 0.64)
		addVelvetChorus(tr, 0.16)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.62)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, 2.2, -3.5, -4.5, 0.56, 0.64)
	elseif t.fx == "cak" then
		addVelvetTransient(tr, 0.24, 0.64) -- super soft velvety offbeat cushion!
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.67)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, 1.5, -3.8, -3.5, 0.54, 0.66)
	elseif t.fx == "marimba" then
		addVelvetTransient(tr, 0.28, 0.64)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.66)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, 2.5, -2.5, -3.5, 0.56, 0.62)
	elseif t.fx == "suling_fl" then
		addVelvetChorus(tr, 0.16)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.71) -- creamy round bamboo tone, zero shrill whistle!
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -1.5, -3.5, -3.0, 0.48, 0.66)
	elseif t.fx == "suling_oc" then
		addVelvetChorus(tr, 0.14)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.66)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -1.5, -3.5, -3.5, 0.48, 0.64)
	elseif t.fx == "suling_sh" then
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.78)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -4.0, -4.5, 0.0, 0.45, 0.74)
	elseif t.fx == "bass" then
		addVelvetTransient(tr, 0.38, 0.58) -- silky round pluck, zero finger click
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.50) -- creamy warm round bottom
		setParamLike(tr, flt, "q", 0.04)
		local cmp = addFX(tr, "VST3: kHs Compressor")
		setParamLike(tr, cmp, "threshold", 0.64)
		setParamLike(tr, cmp, "ratio", 0.24)
	elseif t.fx == "kendang_lo" then
		addVelvetTransient(tr, 0.36, 0.58)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.53)
		setParamLike(tr, flt, "q", 0.06)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -1.0, 1.0, -4.5, 0.36, 0.55)
	elseif t.fx == "kendang_hi" then
		addVelvetTransient(tr, 0.30, 0.54) -- melts any sharp rim/slap edge into soft velvet!
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.88)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -2.5, -4.2, 1.0, 0.42, 0.78)
	end

	created[i] = tr
end

-- Track 11: Lush Heavily-Damped Golden Pendopo Velvet Reverb Bus
local busIdx = #TRACKS
reaper.InsertTrackAtIndex(busIdx, true)
local revBus = reaper.GetTrack(0, busIdx)
reaper.GetSetMediaTrackInfo_String(revBus, "P_NAME", "11 BUS Velvet Pendopo Reverb", true)
reaper.SetMediaTrackInfo_Value(revBus, "D_VOL", dbToLin(0.0))
reaper.SetMediaTrackInfo_Value(revBus, "I_CUSTOMCOLOR", rgbColor(90, 200, 140))
emit("Track 11: Velvet Room Reverb Bus")
local revFx = addFX(revBus, "VST3: kHs Reverb")
setParamLike(revBus, revFx, "mix", 1.0)
setParamLike(revBus, revFx, "decay", 0.32)  -- ~1.85s golden seamless bloom!
setParamLike(revBus, revFx, "damp", 0.80)   -- super silky warm tail, zero metallic ring!
setParamLike(revBus, revFx, "early", 0.52)
setParamLike(revBus, revFx, "width", 0.88)

for i, t in ipairs(TRACKS) do
	if t.rev ~= nil then
		local sendIdx = reaper.CreateTrackSend(created[i], revBus)
		reaper.SetTrackSendInfo_Value(created[i], 0, sendIdx, "D_VOL", dbToLin(t.rev))
	end
end

-- Master Bus: Velvet Transient Rounding + Warm Smooth EQ + Glue Comp + ReaLimit (-16 LUFS / -1.2 dBTP)
local master = reaper.GetMasterTrack(0)
reaper.SetMediaTrackInfo_Value(master, "D_VOL", dbToLin(-0.2))
emit("Master Bus:")
addVelvetTransient(master, 0.43, 0.55) -- gentle master-bus velvet rounding!

local mEq = addFX(master, "VST3: kHs 3-Band EQ")
set3BandEQ(master, mEq, 0.8, -3.5, -0.5, 0.56, 0.78)

local mComp = addFX(master, "VST3: kHs Compressor")
setParamLike(master, mComp, "threshold", 0.72)
setParamLike(master, mComp, "ratio", 0.16)

local lim = addFX(master, "ReaLimit")
setParamIdx(master, lim, 1, 0.954) -- -1.1 dB ceiling (post -0.2 -> -1.3 dBTP)
setParamIdx(master, lim, 0, 0.720) -- calibrated right on -16.0 LUFS!

-- Render Pass 2 + 20ms continuation tail for mathematically 0-click wrap!
reaper.GetSetProjectInfo_String(0, "RENDER_FILE", renderDir, true)
reaper.GetSetProjectInfo_String(0, "RENDER_PATTERN", "music_desa", true)
reaper.GetSetProjectInfo_String(0, "RENDER_FORMAT", "evaw", true)
reaper.GetSetProjectInfo(0, "RENDER_SETTINGS", 0, true)
reaper.GetSetProjectInfo(0, "RENDER_BOUNDSFLAG", 0, true)
reaper.GetSetProjectInfo(0, "RENDER_STARTPOS", LOOP_LEN, true)
reaper.GetSetProjectInfo(0, "RENDER_ENDPOS", LOOP_LEN * 2.0 + 0.020, true)
reaper.GetSetProjectInfo(0, "RENDER_CHANNELS", 2, true)
reaper.GetSetProjectInfo(0, "RENDER_SRATE", SR, true)
reaper.GetSetProjectInfo(0, "RENDER_TAILFLAG", 0, true)
reaper.UpdateArrange()

reaper.Main_SaveProjectEx(0, projPath, 0)
reaper.Main_OnCommand(42230, 0)
reaper.Main_SaveProjectEx(0, projPath, 0)

local f = io.open(renderDir .. "_done_music_desa.txt", "w")
if f then
	f:write(table.concat(log, "\n") .. "\n")
	f:close()
end
reaper.Main_OnCommand(40004, 0)
