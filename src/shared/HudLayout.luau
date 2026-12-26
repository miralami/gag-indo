--!strict
-- Pure rules of the HUD (client UI/Topbar, UI/Hud), so they run under Lune. The layout, after the owner's three examples (D44):
--   top strip      beside Roblox's own buttons and as high as they are: money, sus, reputation; at the right the bag and the phone
--   left column    what to do now
--   right column   notices (UI/Kabar)
--   bottom middle  the seeds as a hotbar, the strength as a thin line over it
--   bottom right   run, beside Roblox's jump button

local HudLayout = {}

local STEPS = {
	{ from = 1e12, by = 1e12, id = "T", en = "T" },
	{ from = 1e9, by = 1e9, id = "M", en = "B" }, -- miliar, billion
	{ from = 1e6, by = 1e6, id = "jt", en = "M" }, -- juta, million
}

-- "12,3 jt": three figures and a word, rounded down so nobody reads more than they have. nil while the whole number fits.
function HudLayout.short(amount: number, lang: string): string?
	if amount ~= amount or math.abs(amount) == math.huge then
		return nil
	end
	for _, step in STEPS do
		if amount >= step.from then
			local value = amount / step.by
			local places = if value >= 100 then 0 elseif value >= 10 then 1 else 2
			local scale = 10 ^ places
			local text = string.format("%." .. places .. "f", math.floor(value * scale + 1e-9) / scale)
			if lang == "id" then
				return string.gsub(text, "%.", ",") .. " " .. step.id
			end
			return text .. step.en
		end
	end
	return nil
end

-- Which things have to go when the strip is too narrow. `items` is { width, drop }: drop 1 goes first, nil never goes.
export type Item = { width: number, drop: number? }
function HudLayout.fit(items: { Item }, gap: number, room: number): { boolean }
	local shown, total = {}, 0
	for index, item in items do
		shown[index] = true
		total += item.width + gap
	end
	while total - gap > room do
		local pick: number? = nil
		for index, item in items do
			if shown[index] and item.drop and (not pick or item.drop < (items[pick].drop :: number)) then
				pick = index
			end
		end
		if not pick then
			break
		end
		shown[pick] = false
		total -= items[pick].width + gap
	end
	return shown
end

return HudLayout
