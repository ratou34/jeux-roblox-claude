-- Un corps R15 en blocs, avec ses vraies mesures et ses articulations, pour le faux Roblox (qui ne les fait pas bouger tout seul : `suivre`).
local roblox = require("@lune/roblox")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
return function(F)
	local M = {}
	-- { pièce, taille, pièce d'avant, articulation, place sur celle d'avant, place sur elle }
	local PIECES = {
		{ "LowerTorso", V(2, 0.4, 1), "HumanoidRootPart", "Root", V(0, -1, 0), V(0, -0.2, 0) },
		{ "UpperTorso", V(2, 1.6, 1), "LowerTorso", "Waist", V(0, 0.2, 0), V(0, -0.8, 0) },
		{ "Head", V(1.2, 1.2, 1.2), "UpperTorso", "Neck", V(0, 0.8, 0), V(0, -0.6, 0) },
	}
	for _, c in { { "Right", 1 }, { "Left", -1 } } do
		local n, s = c[1], c[2]
		for _, p in {
			{ n .. "UpperArm", V(1, 1.169, 1), "UpperTorso", n .. "Shoulder", V(s, 0.563, 0), V(-0.5 * s, 0.394, 0) },
			{ n .. "LowerArm", V(1, 1.052, 1), n .. "UpperArm", n .. "Elbow", V(0, -0.334, 0), V(0, 0.259, 0) },
			{ n .. "Hand", V(1, 0.3, 1), n .. "LowerArm", n .. "Wrist", V(0, -0.501, 0), V(0, 0.125, 0) },
			{ n .. "UpperLeg", V(1, 1.217, 1), "LowerTorso", n .. "Hip", V(0.5 * s, -0.2, 0), V(0, 0.421, 0) },
			{ n .. "LowerLeg", V(1, 1.193, 1), n .. "UpperLeg", n .. "Knee", V(0, -0.401, 0), V(0, 0.379, 0) },
			{ n .. "Foot", V(1, 0.3, 1), n .. "LowerLeg", n .. "Ankle", V(0, -0.547, 0), V(0, 0.102, 0) },
		} do table.insert(PIECES, p) end
	end
	function M.creer(genre, taille, parent)
		local perso = F.nouveau("Model", parent)
		local parts, joints = {}, {}
		local jaune, bleu, vert = C3.fromRGB(245, 205, 48), C3.fromRGB(13, 105, 172), C3.fromRGB(75, 151, 75)
		local function part(nom, t) local p = F.nouveau("Part", perso) p.Name, p.Size = nom, t * taille p.Color = if string.find(nom, "Torso") then bleu elseif string.find(nom, "Leg") or string.find(nom, "Foot") then vert else jaune parts[nom] = p return p end
		part("HumanoidRootPart", V(2, 2, 1)).Transparency = 1
		for _, d in PIECES do
			local p = part(d[1], d[2])
			local a, b = CF.new(d[5] * taille), CF.new(d[6] * taille)
			local j = F.nouveau(genre, p) j.Name = d[4]
			if genre == "Motor6D" then j.Part0, j.Part1, j.C0, j.C1 = parts[d[3]], p, a, b
			else
				local x, y = F.nouveau("Attachment", parts[d[3]]), F.nouveau("Attachment", p) x.CFrame, y.CFrame = a, b j.Attachment0, j.Attachment1 = x, y
			end
			j.Transform = CF.new()
			table.insert(joints, { j = j, de = parts[d[3]], vers = p, a = a, b = b })
		end
		for _, n in { "Right", "Left" } do local g = F.nouveau("Attachment", parts[n .. "Hand"]) g.Name = n .. "GripAttachment" g.CFrame = CF.new(0, -0.15 * taille, 0) * CF.Angles(math.rad(-90), 0, 0) end
		local h = F.nouveau("Humanoid", perso) h.HipHeight = 2 * taille h.RigType = roblox.Enum.HumanoidRigType.R15
		local corps = { perso = perso, parts = parts }
		function corps.suivre(cf) if cf then parts.HumanoidRootPart.CFrame = cf end for _, x in joints do x.vers.CFrame = x.de.CFrame * x.a * x.j.Transform * x.b:Inverse() end end
		corps.suivre(CF.new())
		return corps
	end
	return M
end
