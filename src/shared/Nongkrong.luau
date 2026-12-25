--!strict
-- POJOK SANTAI, the lobby across the street from the market's front (D32, moved 2026-12-26, D40): the busy middle of the village. The place itself is in the map
-- (Workspace.JuraganMap.Lobby, built by tools/studio/lobby_build.luau from assets/lobby); this is what it does. Plain data
-- and no Roblox API, so it runs in Lune. Server World/NongkrongService reads it.

local Nongkrong = {}

Nongkrong.ENABLED = true
Nongkrong.FOLDER = "Lobby"

-- Who appears here on joining: "tutorial" = everybody whose tutorial is done, "all" = also a new player, "off" = nobody.
-- After that a respawn goes to the player's own land as before.
Nongkrong.ARRIVE = "tutorial"
Nongkrong.ARRIVAL = { x = 0, z = -70, spread = 2 } -- far enough in that the camera clears the gate
Nongkrong.ARRIVED = "LobbyArrived" -- player attribute: they were put there this visit
Nongkrong.LOOK = { x = 9, z = -128 }

Nongkrong.OJEK = "pos_ojek" -- the model whose driver takes players to their land

-- The open-air cinema: a slide every so many seconds. `{juragan}`, `{uang}` and `{kena}` are filled in by the server; a slide
-- that needs a name nobody has is skipped. The words are painted scenery, like every board in the village.
Nongkrong.SCREEN = "LayarGambar"
Nongkrong.SLIDE_SECONDS = 9
export type Slide = { icon: string, title: string, line: string, back: string }
Nongkrong.SLIDES = {
	{ icon = "🎬", title = "LAYAR TANCAP DESA", line = "Nonton gratis. Kacangnya bayar.", back = "2b1d3a" },
	{ icon = "👑", title = "JURAGAN TERKAYA MALAM INI", line = "{juragan}, Rp {uang}", back = "5a3a12" },
	{ icon = "🐐💨", title = "KAMBING KABUR 7", line = "Kali ini kambingnya bawa motor.", back = "1f4a3a" },
	{ icon = "🚨", title = "BERITA KILAT", line = "{kena} kena razia! Tetangga pura-pura kaget.", back = "5a1a1a" },
	{
		icon = "🌶️📈",
		title = "KABAR PASAR",
		line = "Harga cabai naik. Yang nanam ikut naik darah.",
		back = "4a1f12",
	},
	{
		icon = "👨‍🌾❤️🐔",
		title = "CINTA DI KANDANG AYAM",
		line = "Siapkan tisu. Dan pakan.",
		back = "4a1f3a",
	},
	{ icon = "🚓😴", title = "PATROLI MALAM", line = "Situasi aman terkendali, kata yang tidur.", back = "16304a" },
	{ icon = "🛵", title = "IKLAN: OJEK DESA", line = "Antar ke lahan. Helm bergantian.", back = "1f4a2a" },
} :: { Slide }

-- The slide with its words filled in, or nil when it has nothing to tell.
function Nongkrong.fill(slide: Slide, facts: { [string]: string }): string?
	local missing = false
	local text = string.gsub(slide.line, "{(%a+)}", function(key)
		if not facts[key] then
			missing = true
		end
		return facts[key] or ""
	end)
	return if missing then nil else text
end

-- The next slide after `index` that can be shown.
function Nongkrong.after(index: number, facts: { [string]: string }): (number, string)
	for step = 1, #Nongkrong.SLIDES do
		local i = (index + step - 1) % #Nongkrong.SLIDES + 1
		local text = Nongkrong.fill(Nongkrong.SLIDES[i], facts)
		if text then
			return i, text
		end
	end
	return 1, ""
end

-- Does this player appear in the lobby? `tutorialStep` is the attribute TutorialStep: "" once the tutorial is done.
function Nongkrong.arrives(tutorialStep: any, firstTime: boolean): boolean
	if not Nongkrong.ENABLED or not firstTime or Nongkrong.ARRIVE == "off" then
		return false
	end
	return Nongkrong.ARRIVE == "all" or tutorialStep == ""
end

return Nongkrong
