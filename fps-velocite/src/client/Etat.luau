--!strict
-- 📡 ÉTAT PARTAGÉ ENTRE LES SCRIPTS DU JOUEUR
-- Le script de mouvement, celui des armes et l'interface lisent et écrivent ici.

local Etat = {
	-- Menu
	menuOuvert = true, -- tant que le menu principal est affiché, on ne joue pas
	menuPrincipal = true, -- pas encore entré dans l'arène
	pageOuverte = true, -- une page du menu est affichée
	bilanOuvert = false, -- l'écran de fin de partie est affiché
	reglagesOuverts = false,

	-- Mouvement
	mode = "Sol" :: string, -- Sol, Air, Glissade, Mur, Dash, Grappin, Escalade
	vitesse = 0, -- vitesse horizontale en studs/s
	vitesseVerticale = 0,
	enSprint = false,
	coteMur = 0, -- -1 / 1 pendant la course murale (pour pencher la caméra)
	chargesDash = 2,
	chargesDashMax = 2,
	prochaineChargeDash = 0,
	grappinPretA = 0,
	cibleGrappin = nil :: Vector3?, -- point que le grappin accrocherait maintenant
	cibleGrappinAssistee = false, -- true si c'est un point jaune (assistance)
	dernierDash = -10,
	dernierTrampoline = -10,
	dernierAtterrissage = -10,
	forceAtterrissage = 0, -- 0 à 1
	dernierSautMural = -10,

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
