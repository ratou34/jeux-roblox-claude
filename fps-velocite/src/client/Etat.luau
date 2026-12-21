--!strict
-- 📡 ÉTAT PARTAGÉ ENTRE LES SCRIPTS DU JOUEUR
-- Le script de mouvement, celui des armes et l'interface lisent et écrivent ici.

local Etat = {
	-- Mouvement
	mode = "Sol" :: string, -- Sol, Air, Glissade, Mur, Dash, Grappin
	vitesse = 0, -- vitesse horizontale en studs/s
	coteMur = 0, -- -1 / 1 pendant la course murale (pour pencher la caméra)
	chargesDash = 2,
	chargesDashMax = 2,
	prochaineChargeDash = 0,
	grappinPretA = 0,
	dernierDash = -10,
	dernierTrampoline = -10,

	-- Armes
	arme = "Pulsar",
	munitions = {} :: { [string]: number },
	enRecharge = false,
	debutRecharge = 0,
	finRecharge = 0,
	dernierTir = -10,
	vise = false,
	zoomFov = nil :: number?, -- quand on vise : le champ de vision voulu
	secousse = Vector2.zero, -- petit à-coup de caméra au tir (degrés)
}

return Etat
