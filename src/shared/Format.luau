-- Affiche les grands nombres de façon lisible : 1500 -> « 1.5K », 2300000 -> « 2.3M ».

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function Format.nombre(n: number): string
	if n < 1000 then
		if n ~= math.floor(n) and n < 100 then
			return string.format("%.1f", n)
		end
		return tostring(math.floor(n))
	end
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local texte = if n < 10 then string.format("%.2f", n) elseif n < 100 then string.format("%.1f", n) else string.format("%.0f", n)
	-- Enlève les zéros inutiles : « 1.50 » -> « 1.5 », « 2.00 » -> « 2 ».
	if texte:find(".", 1, true) then
		texte = texte:gsub("0+$", "")
		texte = texte:gsub("%.$", "")
	end
	return texte .. SUFFIXES[index]
end

function Format.argent(n: number): string
	return Format.nombre(n) .. " $"
end

function Format.duree(secondes: number): string
	secondes = math.max(0, math.floor(secondes))
	-- Au-delà d'une heure (boosts cumulés…) : « 1:05:30 » plutôt que « 65:30 ».
	if secondes >= 3600 then
		return string.format("%d:%02d:%02d", secondes // 3600, secondes % 3600 // 60, secondes % 60)
	end
	return string.format("%d:%02d", secondes // 60, secondes % 60)
end

return Format
