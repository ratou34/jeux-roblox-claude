--!strict
-- 📡 ÉTAT PARTAGÉ ENTRE LES SCRIPTS DU JOUEUR
-- Le script de mouvement, celui des armes et l'interface lisent et écrivent ici.

local Style = require(game:GetService("ReplicatedStorage").Shared.Style)

local Etat = {
	-- Menu
	menuOuvert = true, -- tant que le menu principal est affiché, on ne joue pas
	menuPrincipal = true, -- pas encore entré dans l'arène
	pageOuverte = true, -- une page du menu est affichée
	bilanOuvert = false, -- l'écran de fin de partie est affiché
	resultatOuvert = false, -- l'écran de fin d'un duel est affiché
	ralenti = false, -- on revoit l'action finale d'un duel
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
	rechargeDash = 2, -- durée d'une recharge (posée par Mouvement)
	dashOffert = -10, -- une élimination stylée vient de rendre une charge
	grappinPretA = 0,
	cibleGrappin = nil :: Vector3?, -- point que le grappin accrocherait maintenant
	cibleGrappinToit = false, -- (au doigt) true si le grappin nous pose debout en haut
	cibleGrappinAssistee = false, -- true si c'est un point jaune (assistance)
	dernierDash = -10,
	dernierTrampoline = -10,
	dernierAtterrissage = -10,
	forceAtterrissage = 0, -- 0 à 1
	accroches = 0, -- combien de fois notre grappin s'est accroché, et où la dernière fois
	pointAccroche = nil :: Vector3?,
	normaleAccroche = nil :: Vector3?,
	frappes = 0, -- combien de fois on a frappé le sol en plongeant
	dernierSautMural = -10,
	enchainement = Style.nouvelle(), -- mouvements variés sans s'arrêter

	-- Armes
	arme = "Pulsar",
	munitions = {} :: { [string]: number },
	enRecharge = false,
	debutRecharge = 0,
	finRecharge = 0,
	dernierTir = -10,
	vise = false,
	zoomFov = nil :: number?, -- quand on vise : le champ de vision voulu
	recul = Vector2.zero, -- recul de l'arme (degrés) : les balles suivent le viseur, il revient tout seul
	dispersion = 0, -- précision actuelle (degrés) : le viseur s'ouvre d'autant
	freinVisee = 1, -- multiplie la sensibilité (plus doux près d'un adversaire, en l'air)
	tourner = Vector2.zero, -- commandes tactiles : de combien tourner la vue (radians), en tirant du même doigt
	annoncer = nil :: ((string, string?, Color3?, number?) -> ())?, -- un message au centre de l'écran (HUD)
	compter = nil :: ((string, Color3) -> ())?, -- un grand chiffre au centre de l'écran (HUD)
	entrainement = nil :: string?, -- le parcours en cours (centre d'entraînement)
	duel = nil :: Configuration?, -- le duel en cours : son état, écrit par le serveur (ReplicatedStorage.Duels)
	fige = false, -- compte à rebours d'une manche : on regarde autour de soi, sans bouger ni tirer
	survol = false, -- présentation d'un duel : la caméra est au-dessus de l'arène (Survol)
	hudCache = false, -- … et l'affichage du jeu attend que la caméra redescende
	replacer = nil :: ((CFrame) -> ())?, -- pose le joueur quelque part, arrêté net (Mouvement)
	surCible = {} :: { (Instance) -> boolean }, -- « cet objet est-il une cible de l'entraînement ? » (pour le tir automatique)
	surImpact = {} :: { (Instance) -> () }, -- appelés quand une de nos balles touche un objet (les cibles de l'entraînement)
	hautArmes = 0, -- au doigt : la place prise en bas au centre par les cases des armes (pixels)
	milieuArmes = 0, -- (doigt) décalage du milieu des cases des armes, en pixels
	surPlaceTactile = nil :: (() -> ())?, -- appelé quand les boutons du téléphone changent de place (HUD)
	boutonSaut = false, -- (doigt) notre bouton SAUT remplace celui de Roblox (Tactile)
	gesteFait = nil :: ((string) -> ())?, -- appelé à chaque dash, glissade, grappin… (conseils des premiers duels)
	boutonConseil = nil :: string?, -- l'action dont parle le conseil affiché : son bouton s'allume (Tactile)
	couleurEnnemis = nil :: Color3?, -- la couleur du contour des adversaires en ce moment (Adversaires) : la flèche des débutants a la même
	coffreOffert = nil :: string?, -- « OUVRIR MON COFFRE » à la fin d'un duel : la page des coffres l'ouvre tout de suite
	accentArene = Color3.fromRGB(150, 190, 255), -- la couleur de l'arène où l'on est (Ambiance) : elle éclaire le bord de l'arme en main
	commandes = {} :: { [string]: (boolean) -> () }, -- les actions du jeu, pour les boutons tactiles
	secousse = Vector2.zero, -- tremblement de l'image (explosions, dégâts) : ne change JAMAIS où on vise
	regard = nil :: CFrame?, -- là où on vise vraiment, sans les tremblements
}

return Etat
