--!strict
-- 📉 QUALITÉ AUTOMATIQUE : si le jeu rame pendant qu'on joue, les effets sont réduits tout seuls.
-- On mesure des périodes de 6 secondes ; il en faut deux mauvaises de suite (un chargement ne compte pas).

local RunService = game:GetService("RunService")

local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local PERIODE = 6
local IMAGES_MIN = 28 -- images par seconde (certains téléphones sont bloqués à 30 : ce n'est pas ramer)

local images, temps, mauvaises = 0, 0, 0
RunService.RenderStepped:Connect(function(dt: number)
	if Etat.menuOuvert or Reglages.reduits() or not Reglages.valeurs.qualiteAuto then
		images, temps, mauvaises = 0, 0, 0
		return
	end
	if dt > 0.4 then
		return -- un gel isolé (carte qui charge, fenêtre cachée) n'est pas la vitesse normale
	end
	images += 1
	temps += dt
	if temps >= PERIODE then
		mauvaises = if images / temps < IMAGES_MIN then mauvaises + 1 else 0
		images, temps = 0, 0
		if mauvaises >= 2 then
			Reglages.reduireAuto()
			if Etat.annoncer then
				Etat.annoncer("", "Effets réduits pour que le jeu reste fluide (Réglages pour changer)", nil, 5)
			end
		end
	end
end)
