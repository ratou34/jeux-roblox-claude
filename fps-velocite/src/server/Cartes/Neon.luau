--!strict
-- 🏙️ ARÈNE NÉON : la première carte, dessinée dans Blender (voir blender/generer_modeles.py).
-- Ici on pose sa disposition, puis on ajoute la vie autour : circulation, hologrammes, pluie fine.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local CYAN = S(0, 225, 255, M.Neon)
local MAGENTA = S(255, 50, 190, M.Neon)
local JAUNE = S(255, 205, 60, M.Neon)
local SOMBRE = S(26, 29, 42, M.Metal, 0, 0.1)
local VERRE = S(70, 130, 190, M.Glass, 0.3, 0.2)

local Neon = {
	id = "Neon",
	nom = "Arène Néon",
	description = "L'arène d'origine : murs à courir, trampolines et points de grappin.",
	accent = Color3.fromRGB(0, 225, 255),
	vide = -60,
	gravite = 196.2,
	lumiere = {
		ClockTime = 0,
		Brightness = 1.6,
		ExposureCompensation = 0.3,
		Ambient = Color3.fromRGB(38, 40, 62),
		OutdoorAmbient = Color3.fromRGB(72, 78, 112),
		ColorShift_Top = Color3.fromRGB(120, 140, 200),
		ColorShift_Bottom = Color3.fromRGB(40, 20, 60),
		etoiles = 4500,
		brume = { Density = 0.3, Offset = 0.15, Color = Color3.fromRGB(58, 66, 118), Decay = Color3.fromRGB(34, 22, 66), Glare = 0.35, Haze = 1.6 },
		teinte = Color3.fromRGB(235, 240, 255),
	},
}

function Neon.construire(k: Kit.Kit)
	for _, element in Assembleur.carte() do
		local nom: string, cf: CFrame, attributs: { [string]: any } = element[1], element[2], element[3]
		if nom == "Apparition" then
			k:apparition(cf.Position)
			continue
		end
		local modele = k:module(nom, cf)
		for cle, valeur in attributs do
			modele:SetAttribute(cle, valeur)
		end
		if nom == "Trampoline" or nom == "PointGrappin" or nom == "Soin" then
			k:marquer(modele, nom)
		end
	end

	k:decor(function()
		-- hologramme au-dessus du centre
		local holo = k:groupe("Hologramme", CFrame.new(0, 74, 0), function()
			k:boule(6, CFrame.new(0, 74, 0), S(90, 200, 255, M.ForceField))
			k:anneau(11, 0.5, 0.5, CFrame.new(0, 74, 0) * CFrame.Angles(0.4, 0, 0), CYAN, 26)
			k:anneau(14, 0.4, 0.4, CFrame.new(0, 74, 0) * CFrame.Angles(-0.3, 0, 0.4), MAGENTA, 28)
		end)
		k:animer(holo, "Tourne", { Vitesse = 0.4 })
		-- circulation autour de l'arène
		for i = 0, 9 do
			local a = i / 10 * 2 * math.pi
			local r = 175 + i % 3 * 24
			local depart = V(math.cos(a) * r, 30 + i % 4 * 16, math.sin(a) * r)
			local fin = V(math.cos(a + 1.9) * r, depart.Y, math.sin(a + 1.9) * r)
			local cf = CFrame.lookAt(depart, fin)
			local voiture = k:groupe("Voiture", cf, function()
				k:dans(cf, function()
					k:bloc(V(3.4, 1.2, 8), CFrame.new(), SOMBRE)
					k:bloc(V(2.8, 1.1, 3.6), CFrame.new(0, 1.1, 0.4), VERRE)
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, -4), S(235, 240, 255, M.Neon))
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, 4), S(255, 40, 40, M.Neon))
					k:bloc(V(2.6, 0.15, 6), CFrame.new(0, -0.7, 0), if i % 3 == 0 then JAUNE elseif i % 3 == 1 then CYAN else MAGENTA)
				end)
			end)
			k:animer(voiture, "Defile", { Vers = fin, Duree = 12 + i * 1.3 })
		end
	end)
	k:particules(V(240, 1, 240), CFrame.new(0, 95, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 36,
		Lifetime = NumberRange.new(8, 12),
		Speed = NumberRange.new(7, 10),
		EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new(0.15),
		Transparency = NumberSequence.new(0.5),
		LightEmission = 0.8,
		Color = ColorSequence.new(Color3.fromRGB(150, 200, 255)),
	})
end

return Neon
