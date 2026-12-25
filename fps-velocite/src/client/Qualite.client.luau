--!strict
-- 📉 QUALITÉ AUTOMATIQUE : si le jeu rame pendant qu'on joue, la qualité baisse toute seule d'un cran
-- (haute → moyenne → basse, voir Reglages.luau). On mesure des périodes de 5 secondes ; il en faut deux
-- mauvaises de suite, ou une seule vraiment mauvaise (un chargement ne compte pas), et on laisse souffler le jeu après chaque changement.

local RunService = game:GetService("RunService")

local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local PERIODE = 5
-- images par seconde (certains téléphones sont bloqués à 30 : ce n'est pas ramer)
local IMAGES_MIN = if Reglages.mobile then 27 else 40

local TRES_LENT = 0.7 -- sous cette part du minimum, on n'attend pas la deuxième période
local images, temps, mauvaises = 0, 0, 0
local reprendreA = 0
RunService.RenderStepped:Connect(function(dt: number)
	if Etat.menuOuvert or os.clock() < reprendreA then
		images, temps, mauvaises = 0, 0, 0
		return
	end
	if dt > 0.4 then
		return -- un gel isolé (carte qui charge, fenêtre cachée) n'est pas la vitesse normale
	end
	images += 1
	temps += dt
	if temps >= PERIODE then
		local vitesse = images / temps / IMAGES_MIN
		mauvaises = if vitesse < TRES_LENT then 2 elseif vitesse < 1 then mauvaises + 1 else 0
		images, temps = 0, 0
		if mauvaises >= 2 then
			mauvaises = 0
			reprendreA = os.clock() + 5
			if Reglages.reduireAuto() and Etat.annoncer then
				Etat.annoncer("", "Image allégée pour que le jeu reste fluide (Réglages, Qualité)", nil, 5)
			end
		end
	end
end)
