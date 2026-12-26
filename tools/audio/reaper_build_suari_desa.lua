-- Build v4 (ULTRA-SMOOTH VELVET EDITION — 96.579 BPM, 24 bars = 59.640s) REAPER project (`suari_desa.rpp`):
--   * kHs Transient Shaper rounding every plucked & percussive attack while blooming warm sustain
--   * Subtle silky kHs Chorus on Suling trio & Slow Strings swell
--   * Warmer creamy low-pass filtering across Suling, Ukulele, Kecapi, Nylon, and Bass
--   * Lush 1.85s heavily-damped Golden Pendopo Room Reverb gluing every decay seamlessly
--   * Exact 59.640s Pass-2 loop + 20ms continuation tail for sample-accurate 0-click wrap @ -16.0 LUFS!

local here = debug.getinfo(1, "S").source:match("^@(.*[\\/])") or ""
local root = here:gsub("[\\/]tools[\\/]audio[\\/]$", "")
local stemDir = root .. "\\assets\\audio\\render\\suari_desa_stems\\"
local projPath = root .. "\\assets\\audio\\reaper\\suari_desa.rpp"
local renderDir = root .. "\\assets\\audio\\render\\"

local SR = 44100
local LOOP_SECONDS = 59.640
local LOOP_SAMPLES = math.floor(LOOP_SECONDS * SR + 0.5) -- 2630124 exact
local LOOP_LEN = LOOP_SAMPLES / SR
local BPM = (96.0 * 60.0) / LOOP_SECONDS -- 96.57947686...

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
	local ts = addFX(track, "VST3: kHs Transient Shaper")
	setParamIdx(track, ts, 0, atkNorm)
	setParamIdx(track, ts, 2, susNorm)
	setParamIdx(track, ts, 3, 0.38)
end

local function addVelvetChorus(track, mixNorm)
	local ch = addFX(track, "VST3: kHs Chorus")
	setParamIdx(track, ch, 2, 0.35)
	setParamIdx(track, ch, 3, 0.22)
	setParamIdx(track, ch, 5, mixNorm)
end

clearProject()
reaper.SetCurrentBPM(0, BPM, false)

-- Track specs (v4 Ultra-Smooth Velvet): creamy dreamy village cushion, zero sharp edges!
local TRACKS = {
	{ file = "01_Suling_Flute_Lead.wav",    label = "01 Suling Flute Lead",    vol =  0.6, pan =  0.00, rev =  -5.0, color = rgbColor(95, 195, 240),  fx = "suling_fl" },
	{ file = "02_Suling_Ocarina_Warm.wav",  label = "02 Suling Ocarina Body",  vol = -1.6, pan = -0.04, rev =  -5.5, color = rgbColor(115, 210, 235), fx = "suling_oc" },
	{ file = "03_Suling_Bamboo_Breath.wav", label = "03 Suling Bamboo Breath", vol = -3.2, pan =  0.06, rev =  -5.0, color = rgbColor(145, 220, 240), fx = "suling_sh" },
	{ file = "04_Ukulele_CakCuk.wav",       label = "04 Ukulele Cak-Cuk",      vol = -0.2, pan =  0.24, rev =  -8.0, color = rgbColor(245, 195, 75),  fx = "ukulele" },
	{ file = "05_Kecapi_Harp_Pluck.wav",    label = "05 Kecapi Harp Pluck",    vol =  0.0, pan = -0.24, rev =  -6.5, color = rgbColor(235, 165, 90),  fx = "kecapi" },
	{ file = "06_Nylon_Guitar_Warm.wav",    label = "06 Nylon Guitar Warm",    vol = -1.5, pan = -0.14, rev =  -8.0, color = rgbColor(220, 145, 65),  fx = "nylon" },
	{ file = "07_Strings_Warm_Swell.wav",   label = "07 Strings Warm Swell",   vol = -0.8, pan =  0.00, rev =  -4.8, color = rgbColor(190, 130, 225), fx = "strings" },
	{ file = "08_Bass_Warm_Acoustic.wav",   label = "08 Bass Warm Acoustic",   vol =  1.2, pan =  0.00, rev =   nil, color = rgbColor(85, 130, 220),  fx = "bass" },
	{ file = "09_Kendang_Low_Dung.wav",     label = "09 Kendang Low (Dung)",   vol = -1.4, pan = -0.04, rev = -11.0, color = rgbColor(220, 95, 85),   fx = "kendang_lo" },
	{ file = "10_Perc_Tak_Shaker.wav",      label = "10 Perc Tak & Shaker",    vol = -1.4, pan =  0.12, rev = -10.5, color = rgbColor(230, 140, 130), fx = "perc_hi" },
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
	if t.fx == "suling_fl" then
		addVelvetChorus(tr, 0.16)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.72) -- creamy silky bamboo highs, zero piercing notes!
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -2.0, -2.8, -2.8, 0.55, 0.68)
	elseif t.fx == "suling_oc" then
		addVelvetChorus(tr, 0.14)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.66)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -2.0, -2.8, -3.8, 0.52, 0.64)
	elseif t.fx == "suling_sh" then
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.80)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -5.0, -4.0, 0.8, 0.50, 0.72)
	elseif t.fx == "ukulele" then
		addVelvetTransient(tr, 0.26, 0.64) -- melts pick attack into smooth warm strum!
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.71)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -2.0, -2.5, -1.5, 0.56, 0.68)
	elseif t.fx == "kecapi" then
		addVelvetTransient(tr, 0.30, 0.66) -- velvety harp bloom!
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.72)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -2.0, -2.2, -1.5, 0.56, 0.68)
	elseif t.fx == "nylon" then
		addVelvetTransient(tr, 0.34, 0.62)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.68)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -3.0, -2.2, -2.2, 0.58, 0.66)
	elseif t.fx == "strings" then
		addVelvetChorus(tr, 0.18)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.68)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -2.2, -2.0, -2.8, 0.55, 0.66)
	elseif t.fx == "bass" then
		addVelvetTransient(tr, 0.38, 0.58)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.48)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, 2.8, -5.0, -4.0, 0.46, 0.62)
		local cmp = addFX(tr, "VST3: kHs Compressor")
		setParamLike(tr, cmp, "threshold", 0.62)
		setParamLike(tr, cmp, "ratio", 0.25)
	elseif t.fx == "kendang_lo" then
		addVelvetTransient(tr, 0.34, 0.58)
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.55)
		setParamLike(tr, flt, "q", 0.06)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -1.0, 1.0, -3.5, 0.40, 0.58)
	elseif t.fx == "perc_hi" then
		addVelvetTransient(tr, 0.30, 0.54) -- silky gentle TAK & airy shaker, zero harsh edge!
		local flt = addFX(tr, "VST3: kHs Filter")
		setParamLike(tr, flt, "cutoff", 0.88)
		setParamLike(tr, flt, "q", 0.04)
		local eq = addFX(tr, "VST3: kHs 3-Band EQ")
		set3BandEQ(tr, eq, -4.0, -3.8, 1.5, 0.48, 0.74)
	end

	created[i] = tr
end

-- Track 11: Lush Heavily-Damped Golden Pendopo Velvet Reverb Bus
local busIdx = #TRACKS
reaper.InsertTrackAtIndex(busIdx, true)
local revBus = reaper.GetTrack(0, busIdx)
reaper.GetSetMediaTrackInfo_String(revBus, "P_NAME", "11 BUS Velvet Pendopo Reverb", true)
reaper.SetMediaTrackInfo_Value(revBus, "D_VOL", dbToLin(0.0))
reaper.SetMediaTrackInfo_Value(revBus, "I_CUSTOMCOLOR", rgbColor(85, 200, 145))
emit("Track 11: Velvet Pendopo Room Reverb Bus")
local revFx = addFX(revBus, "VST3: kHs Reverb")
setParamLike(revBus, revFx, "mix", 1.0)
setParamLike(revBus, revFx, "decay", 0.32) -- ~1.85s golden seamless bloom!
setParamLike(revBus, revFx, "damp", 0.80)  -- super warm silky tail!
setParamLike(revBus, revFx, "early", 0.52)
setParamLike(revBus, revFx, "width", 0.88)

for i, t in ipairs(TRACKS) do
	if t.rev ~= nil then
		local sendIdx = reaper.CreateTrackSend(created[i], revBus)
		reaper.SetTrackSendInfo_Value(created[i], 0, sendIdx, "D_VOL", dbToLin(t.rev))
	end
end

-- Master Bus: Gentle Velvet Rounding + Silky EQ + Glue Comp + ReaLimit (-16.0 LUFS / <= -1.1 dBTP)
local master = reaper.GetMasterTrack(0)
reaper.SetMediaTrackInfo_Value(master, "D_VOL", dbToLin(0.0))
emit("Master Bus:")
addVelvetTransient(master, 0.43, 0.55)

local mEq = addFX(master, "VST3: kHs 3-Band EQ")
set3BandEQ(master, mEq, 1.0, -2.8, -0.5, 0.50, 0.76)

local mComp = addFX(master, "VST3: kHs Compressor")
setParamLike(master, mComp, "threshold", 0.74)
setParamLike(master, mComp, "ratio", 0.15)

local lim = addFX(master, "ReaLimit")
setParamIdx(master, lim, 1, 0.950) -- -1.2 dB ceiling
setParamIdx(master, lim, 0, 0.675)

-- Render Pass 2 + 20ms continuation tail for exact 0-click wrap!
reaper.GetSetProjectInfo_String(0, "RENDER_FILE", renderDir, true)
reaper.GetSetProjectInfo_String(0, "RENDER_PATTERN", "suari_desa", true)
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

local f = io.open(renderDir .. "_done_suari_desa.txt", "w")
if f then
	f:write(table.concat(log, "\n") .. "\n")
	f:close()
end
reaper.Main_OnCommand(40004, 0)
