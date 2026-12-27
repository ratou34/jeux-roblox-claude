--!strict
-- ⚙️ RÉGLAGES DU JEU
-- Toutes les valeurs sont en studs (1 stud ≈ 28 cm) et en secondes.

local Config = {}

Config.MOUVEMENT = {
	-- Au sol
	VITESSE_MARCHE = 20,
	VITESSE_SPRINT = 31, -- sprint automatique en avançant (réglable dans le menu)
	VITESSE_ACCROUPI = 11,
	VITESSE_MAX = 125, -- l'élan ne dépasse jamais cette vitesse
	ACCEL_SOL = 150, -- studs/s² : on atteint sa vitesse de course en 0,2 s
	FREIN_SOL = 170, -- quand on lâche les touches
	PERTE_ELAN_SOL = 38, -- au-dessus de la vitesse de course, on ralentit doucement…
	TOURNER_SOL = 7, -- … mais on peut tourner sans perdre son élan (radians/s)
	DELAI_BHOP = 0.22, -- après l'atterrissage, on garde tout son élan (bunny hop)
	HAUTEUR_SAUT = 8,
	TAMPON_SAUT = 0.15, -- un saut demandé juste avant d'atterrir part dès l'atterrissage
	TEMPS_COYOTE = 0.14, -- on peut encore sauter juste après avoir quitté un rebord
	TEMPS_COYOTE_MUR = 0.18, -- pareil pour le saut mural, juste après avoir quitté un mur

	-- En l'air
	VITESSE_AIR_CIBLE = 24,
	ACCEL_AIR = 70, -- contrôle quand on va lentement
	CONTROLE_AIR = 2.8, -- radians/s : on tourne son élan en l'air vers la direction voulue
	FREIN_AIR = 32, -- en tirant vers l'arrière
	FROTTEMENT_AIR = 0.06,
	DOUBLE_SAUT_VITESSE = 54,

	-- Glissade (C / Ctrl en courant)
	GLISSADE_VITESSE_MIN = 17,
	GLISSADE_BONUS = 12,
	GLISSADE_RECHARGE_BONUS = 1.1,
	GLISSADE_FROTTEMENT = 13,
	GLISSADE_PENTE = 1.0, -- accélération dans les descentes
	GLISSADE_FIN = 12,
	GLISSADE_PILOTAGE = 1.6, -- radians/s

	-- Frappe au sol (C / Ctrl en l'air) : on plonge, puis on glisse à l'atterrissage
	FRAPPE_VITESSE = 120,
	FRAPPE_HAUTEUR_MIN = 7,
	FRAPPE_GLISSADE = 0.3, -- part de la vitesse de chute rendue en glissade

	-- Course sur les murs (automatique quand on longe un mur en l'air)
	MUR_DISTANCE = 3.4,
	MUR_VITESSE_MIN = 26,
	MUR_VITESSE_CIBLE = 44,
	MUR_DUREE_MAX = 2.0,
	MUR_GRAVITE = 0.18,
	MUR_SAUT_ECART = 32,
	MUR_SAUT_HAUT = 48,
	MUR_SAUT_BONUS = 4, -- chaque saut mural ajoute un peu de vitesse
	MUR_DELAI_MEME_MUR = 0.6,

	-- Escalade automatique des rebords
	ESCALADE_HAUTEUR_MAX = 7.5, -- au-dessus des pieds
	ESCALADE_DUREE = 0.28,

	-- Dash (Q — touche A sur un clavier AZERTY)
	DASH_VITESSE = 100,
	DASH_DUREE = 0.13,
	DASH_SORTIE = 44,
	DASH_CHARGES = 2,
	DASH_RECHARGE = 2.0,

	-- Grappin (E)
	GRAPPIN_PORTEE = 175,
	GRAPPIN_ASSISTANCE = 11, -- degrés : on accroche les points jaunes proches du viseur
	GRAPPIN_VITESSE_CORDE = 650, -- vitesse de la corde lancée
	GRAPPIN_DEPART = 58, -- vitesse donnée dès que la corde accroche
	GRAPPIN_ACCEL = 165,
	GRAPPIN_VITESSE_MAX = 110,
	GRAPPIN_DUREE_MAX = 2.5,
	GRAPPIN_RECHARGE = 1.5, -- compte seulement à partir du moment où l'on touche le sol : en l'air, c'est illimité
	GRAPPIN_BONUS_SAUT = 36,
	GRAPPIN_ARRIVEE_HAUT = 30, -- petit élan vers le haut en arrivant au point (on passe par-dessus)
	GRAPPIN_ANGLE_RELANCE = 9, -- degrés : en visant ailleurs, E relance directement le grappin là-bas

	-- Viser en l'air (clic droit en vol) : on plane un instant et la visée reste posée sur l'adversaire
	PLANE_DUREE = 1.6, -- secondes par saut (remis à zéro en touchant le sol, un mur ou avec le grappin)
	PLANE_GRAVITE = 0.35, -- part de la gravité qui reste
	PLANE_CHUTE_MAX = 34, -- vitesse de chute quand on plane
	VISEE_AIR_ANGLE = 8, -- degrés autour du viseur
	VISEE_AIR_PORTEE = 320,
	VISEE_AIR_SUIVI = 0.75, -- part du glissement de la cible rattrapée en visant…
	VISEE_AIR_SUIVI_HANCHE = 0.4, -- … et sans viser
	VISEE_AIR_VITESSE = 110, -- degrés par seconde au maximum
	VISEE_AIR_FREIN = 0.72, -- la souris est un peu plus douce tout près d'un adversaire
	VISEE_AIR_RECUL = 0.7, -- le recul est plus léger en l'air
	VISEE_AIR_BALLES = 1.5, -- les balles qui frôlent un adversaire le touchent plus facilement

	-- Au sol, à la manette et au doigt seulement (viser y est plus dur qu'à la souris). Pareil : ça suit
	-- l'adversaire déjà visé, et seulement si l'on bouge ; ça n'attire jamais la visée.
	VISEE_DOIGT = 0.6, -- degrés par pixel de doigt, à la sensibilité 1
	VISEE_SOL_ANGLE = 8, -- degrés autour du viseur
	VISEE_SOL_PORTEE = 170,
	VISEE_SOL_SUIVI = 0.5,
	VISEE_SOL_SUIVI_HANCHE = 0.3,
	VISEE_SOL_FREIN = 0.6,
	-- Avec le tir automatique (téléphone) : plus fort, et la vue accompagne l'adversaire déjà visé
	VISEE_AUTO_ANGLE = 10,
	VISEE_AUTO_SUIVI = 0.55,
	VISEE_AUTO_VITESSE = 17, -- degrés par seconde vers lui, au plus

	-- AU DOIGT (téléphone, tablette) : les mêmes mouvements, avec plus de marge. Rien ne va plus vite que sur ordinateur.
	DOIGT_PLEIN = 0.45, -- joystick poussé de cette part (0 à 1) : déjà à fond
	DOIGT_SPRINT = 0.2, -- on court aussi presque de côté (0,5 au clavier ; 1 = tout droit)
	DOIGT_TOLERANCE = 1.5, -- sauts demandés un peu trop tôt ou un peu trop tard
	DOIGT_GRAPPIN = 17, -- degrés, pour les points jaunes (à la place de GRAPPIN_ASSISTANCE)
	DOIGT_GRAPPIN_HAUT = { 16, 12, 8, 5 }, -- studs au-dessus du point visé, sur le même mur (le premier possible)
	REBORD_COTE = 26, -- degrés de chaque côté du regard : le grappin cherche là un toit où se poser
	REBORD_HAUT = 7, -- studs au-dessus des pieds, au moins : plus bas, l'escalade suffit
	GRIMPE_VITESSE = 26, -- studs par seconde, en courant contre un mur (l'escalade d'un rebord va aussi vite)
	GRIMPE_MAX = 64, -- studs : plus haut, il faut le grappin
	GRIMPE_APPUI = 0.12, -- secondes à pousser contre le mur avant de grimper, depuis le sol
	DOIGT_MUR = 1.2, -- studs : la course sur les murs commence d'un peu plus loin
	DOIGT_APPUI = 0.3, -- secondes : un appui plus court sur GLISSE fait une glissade entière
	DOIGT_VIRAGE = { 450, 1300, 1.7 }, -- pixels par seconde : à partir de là, un geste vif tourne plus (jusqu'à 1,7 fois)

	-- Caméra
	FOV_BASE = 80,
	FOV_BONUS_MAX = 20,
	INCLINAISON_MUR = 12,
	INCLINAISON_STRAFE = 1.6,
	BAISSE_CAMERA_GLISSADE = 1.9,
}

Config.PARTIE = {
	-- (la durée et le score à atteindre dépendent du mode : voir shared/Modes.luau)
	ENTRACTE = 14,
	DELAI_REAPPARITION = 3,
	PROTECTION = 2,
	VIE_MAX = 100,
	REGEN_DELAI = 5,
	REGEN_PAR_SECONDE = 12,
	SOIN_MONTANT = 50,
	SANGSUE = 40, -- mode sangsue : vie volée à chaque adversaire éliminé (0 = désactivé)
	SOIN_RECHARGE = 20,
	HAUTEUR_VIDE = -60, -- sous cette hauteur on est ramené en jeu, sans mourir (chaque carte a la sienne)
	COMPTE_A_REBOURS = 4, -- secondes de compte à rebours avant chaque partie
	DEGATS_ASSIST = 30, -- dégâts à infliger à un adversaire qu'un autre termine, pour compter une assistance
	DELAI_CREDIT = 8, -- secondes pendant lesquelles le dernier agresseur est crédité
}

Config.DUEL = {
	-- (le nombre de manches et leur durée sont dans shared/Modes.luau)
	PRESENTATION = 6, -- secondes avant la première manche (on voit qui on affronte)
	COMPTE_A_REBOURS = 3.2, -- secondes, figé sur place, avant chaque manche
	ENTRE_MANCHES = 2.6, -- secondes après la fin d'une manche
	FIN = 6, -- secondes sur place après la dernière manche (le temps de revoir l'action finale)
	REVANCHE = 30, -- secondes pour dire oui à une revanche
	ATTENTE_BOTS = 9, -- secondes à chercher de vrais joueurs avant de prendre des bots
	ATTENTE_SEUL = 2.5, -- la même chose quand il n'y a personne d'autre sur le serveur
	ATTENTE_MONDE = 10, -- la même chose quand le jeu cherche sur tous les serveurs (voir server/Rencontres.luau)
	MORT_SUBITE = { 3, 9 }, -- vie perdue par seconde quand la manche dure trop : au début, puis 10 s après
	FORCE_BOTS = { 0.5, 0.85 }, -- dégâts des bots par rapport à un joueur (débutant, expert)
	-- LES PREMIERS DUELS 1V1 d'un nouveau joueur : courts, contre un bot facile, sans attendre personne. C'est un escalier : une marche de plus
	-- à chaque duel gagné, une de moins à chaque duel perdu. En haut de la dernière marche (ou après DEBUT_DUELS duels), les duels normaux commencent.
	-- (le 25 décembre 2026, 20 nouveaux joueurs sur 26 partaient pendant leur premier duel ; réglé avec de faux débutants, voir SESSION_AUTONOME.md)
	-- manches : à gagner ; presentation : secondes avant de se battre (dont les 3 du compte à rebours) ; degats : par rapport à un joueur ;
	-- reaction : secondes de plus avant qu'il tire ; pause : multiplie ses pauses entre deux rafales ; allure : sa vitesse ; vie : la sienne ;
	-- aide : multiplie l'aide à la visée du joueur (une balle qui passe tout près touche)
	DEBUTS = {
		{ manches = 2, presentation = 5.2, degats = 0.16, reaction = 1.4, pause = 2.4, allure = 0.6, vie = 65, aide = 2 },
		{ manches = 2, presentation = 5.5, degats = 0.19, reaction = 1.15, pause = 2.1, allure = 0.68, vie = 72, aide = 1.8 },
		{ manches = 2, presentation = 5.5, degats = 0.23, reaction = 0.9, pause = 1.8, allure = 0.75, vie = 80, aide = 1.6 },
		{ manches = 3, presentation = 5.5, degats = 0.28, reaction = 0.65, pause = 1.55, allure = 0.82, vie = 88, aide = 1.4 },
		{ manches = 3, presentation = 5.5, degats = 0.34, reaction = 0.4, pause = 1.3, allure = 0.9, vie = 95, aide = 1.2 },
		{ manches = 3, presentation = 5.5, degats = 0.42, reaction = 0.2, pause = 1.1, allure = 1, vie = 100, aide = 1 },
	},
	DEBUT_DUELS = 20,
	DEBUT_RETARD = 0.6, -- multiplie ses dégâts pour chaque manche de retard du nouveau joueur
	ARENES_PREMIER = { "Ruelle", "Terrasse", "Sanctuaire" }, -- le tout premier duel : une arène simple à comprendre
	-- défaites de suite contre des bots : à partir de la 2e, ceux d'en face baissent un peu à chaque fois (4 au plus)
	COUP_DE_POUCE = { maximum = 4, niveau = 0.05, degats = 0.1 },
	MAX = 12, -- duels en même temps sur un serveur
}

Config.MODE_DEPART = "Melee" -- Melee ou Surtension ; ensuite les deux alternent
Config.CARTE_DEPART = "Toits" -- Neon, Toits, Forge, Orbite, Temple ou Glacier ; ensuite les joueurs votent

Config.BOTS = {
	COMBATTANTS_MIN = 10, -- des bots complètent la partie jusqu'à ce nombre (0 = jamais de bots)
	DEGATS = 0.55, -- leurs dégâts, par rapport à ceux d'un joueur
	DEBUTANT_ELIMS = 25, -- grande arène et 2V2 contre des bots : un nouveau joueur est ménagé, de moins en moins, jusqu'à ce nombre d'éliminations
	MENAGE_DEBUTANT = 0.6, -- … au tout début, leurs dégâts baissent d'autant
	REACTION = { 0.35, 0.75 }, -- secondes avant de tirer sur quelqu'un qu'ils découvrent
	PRECISION = { 2.0, 5.2 }, -- degrés d'erreur (le meilleur bot, le moins bon)
	VITESSE = { 25, 30 }, -- leur course, sans élan (le moins bon, le meilleur ; un joueur : 31)
	VITESSE_GLISSE = 43, -- leur élan en glissade ne dépasse pas cette vitesse
	PORTEE_VUE = 220,
	PEUR = 38, -- sous ce nombre de points de vie, ils cherchent un soin ou un abri
	ESQUIVE = 0.55, -- chance (pour le meilleur bot) d'esquiver d'un dash quand on les touche
	MEUTE = 45, -- plus ce nombre est grand, moins ils s'acharnent à plusieurs sur la même cible
	-- Ils s'adaptent au joueur : ils visent moins bien quelqu'un qui perd, un peu mieux quelqu'un qui gagne
	ADAPTATION = { 0.8, 1.7 }, -- multiplie leur erreur de visée (joueur très fort, joueur débutant)
	-- Au sniper, ils sont volontairement mauvais : se faire tuer de loin par un bot n'est pas drôle
	SNIPER_CHANCE = 0.2, -- chance d'en prendre un quand la cible est loin
	SNIPER_MAX = 1, -- combien de bots peuvent en avoir un en même temps
	SNIPER_DEGATS = 0.22, -- à la place de DEGATS
	SNIPER_ERREUR = 1.8, -- multiplie l'erreur de visée
	SNIPER_REACTION = 1, -- secondes de plus avant le premier tir
	SNIPER_PAUSE = { 1.8, 3 }, -- secondes entre deux tirs
}

Config.ECONOMIE = {
	DEPART = 600, -- Éclats offerts à un nouveau joueur (avec un coffre d'arène)
	BONUS_STUDIO = 60000, -- Éclats offerts une fois quand on teste dans Studio
}

-- LES VENTES EN ROBUX. Un numéro remis à 0 retire ce produit de la vente.
-- Les numéros se créent sur create.roblox.com > ton jeu > Monétisation. Mode d'emploi dans le README, « Vendre en Robux ».
Config.ROBUX = {
	-- un skin à l'unité : un « produit développeur » par rareté, il sert pour tous les objets de cette rareté
	OBJETS = {
		Commun = 3750947236,
		Rare = 3750948023,
		["Épique"] = 3750948767,
		["Légendaire"] = 3750949440,
		Mythique = 3750949955,
		Ultime = 3750950327,
	} :: { [string]: number },
	-- un « produit développeur » par coffre (leurs chances : Economie.luau)
	COFFRES = {
		Prisme = 3750945803,
		Astral = 3750946571,
	} :: { [string]: number },
	-- le pass de saison premium : un « produit développeur », le même tous les mois
	PASS_SAISON = 3752159453,
	-- les packs : des « passes » (menu Passes, pas Produits développeur). Ce qu'il y a dedans : VentesRobux.PACKS
	PASSES = {
		DEPART = 2133377549,
		VIP = 2133325537,
		SAKURA = 2133535009,
		PHOENIX = 2133443297,
	} :: { [string]: number },
}

-- Le rappel « ton skin est prêt » le lendemain (server/Rappels.luau). MESSAGE : l'« Asset ID » du texte créé sur le site de
-- Roblox (Engagement > Notifications) ; vide : éteint. SECRET : le nom donné à la clé dans la page « Secrets » du jeu.
Config.RAPPELS = {
	MESSAGE = "",
	SECRET = "API_KEY",
	DANS = 22 * 3600, -- secondes après la commande : à l'heure où il joue d'habitude, jamais en pleine nuit
}

Config.SONS = {
	-- true : les sons de la bibliothèque professionnelle de Roblox (src/shared/SonsPro.luau).
	-- false : l'ancien fichier sons/HookshotAudio.ogg.
	BIBLIOTHEQUE = true,
	-- L'ancien fichier (sons/HookshotAudio.ogg), gardé en secours. Aussi dans l'attribut « IdAudio »
	-- de SoundService.
	ID_AUDIO = 123254778108223,
	-- Pour mettre TON son à la place d'un autre : son nom (voir SonsPro.luau) = son numéro Roblox,
	-- par exemple  pulsar_tir = 1234567890 . Il passe avant tous les autres.
	SEPARES = {} :: { [string]: number },
}

Config.ARMES_3D = {
	-- Les armes détaillées faites dans Blender (fichier blender/export/HookshotArmes.glb).
	-- 1) Dans Studio : onglet Accueil > Importer 3D > choisis HookshotArmes.glb > Importer.
	--    Le jeu trouve tout seul le modèle « HookshotArmes » (dans Workspace ou ReplicatedStorage).
	-- 2) Pour qu'il reste pour toujours : clic droit sur le modèle > Enregistrer sur Roblox,
	--    puis colle son ID ici (ou dans l'attribut « IdArmes » de ReplicatedStorage).
	ID_MODELE = 73733176316301,
	NOM_MODELE = "HookshotArmes",
	-- Les fichiers en plus, à importer de la même façon (ou mets leur ID ici) :
	--   2 = HookshotSkins2.glb, 3 = HookshotSkins3.glb (nouveaux skins)
	--   4 = HookshotSkins4.glb (sculptures des skins Carbone, Néon, Or et Dragon)
	--   5 = HookshotSkins5.glb (Infernal Wrath)
	--   6 = HookshotSkins6.glb (Frostbite, Cyber Core, Abyss Galaxy, Golden Sun, Toxic Mutation)
	--   7 = HookshotSkins7.glb (Steampunk, Stormbreaker, Candy Pop, Jade Serpent, Phantom Reaper)
	--   8 = HookshotSkins8.glb (Shogun, Phoenix, Géode, Pixel Arcade, Fenrir)
	ID_SKINS = { [2] = 76772061929357, [3] = 89293941951365, [4] = 125704890052906, [5] = 78193664100579, [6] = 130301752526858, [7] = 107990179184664, [8] = 131997475455045 } :: { [number]: number },
}

Config.DECORS_3D = {
	-- Les décors 3D des cartes (fichier blender/export/HookshotDecors.glb).
	-- Même méthode que les armes : Importer 3D, puis clic droit > Enregistrer sur Roblox, et l'ID ici.
	ID_MODELE = 101567248128422,
	-- Les fichiers en plus : 2 = HookshotDecors2.glb (la Base boréale).
	ID_PLUS = { [2] = 113820136195327 } :: { [number]: number },
	ATTENTE = 15, -- secondes d'attente au maximum avant de construire la première carte sans eux
}

Config.PHOTOS_CARTES = {
	-- Les photos des maps dans les menus (publication/photos_maps) : envoyer les deux images sur Roblox, et coller leurs ID ici.
	-- 0 = pas encore envoyée : le menu montre alors le plan dessiné.
	DUELS = 70649196361259, -- photos_duels.png
	GRANDES = 94367734609291, -- photos_grandes.png
} :: { [string]: number }

-- Réglages du joueur par défaut (modifiables dans le menu RÉGLAGES du jeu)
Config.REGLAGES = {
	SENSIBILITE = 1,
	FOV = 80,
	VOLUME_EFFETS = 1,
	SPRINT_AUTO = true,
	BALANCEMENT = true, -- léger balancement de la tête en courant
	SECOUSSES = true,
}

return Config
