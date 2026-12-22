--!strict
-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par blender/generer_armes.py — ne pas modifier à la main.
-- Les armes détaillées : tailles des meshes, points d'accroche, skins et formes de secours.

export type Piece = { nom: string, taille: Vector3, centre: Vector3 }
export type Secours = { forme: string, taille: Vector3, cf: CFrame, zone: number }
export type Arme = {
	affichage: string,
	pieces: { [string]: Piece },
	anciennes: { [string]: Piece }, -- boîtes de la première version du .glb (sans pièces mobiles)
	points: { [string]: Vector3 },
	secours: { Secours },
	triangles: number,
}
export type Skin = {
	id: string,
	nom: string,
	rarete: string,
	couleurRarete: Color3,
	neon: Color3,
	verre: Color3,
	description: string,
	secours: { { couleur: Color3, materiau: string } },
}

local armes: { [string]: Arme } = {
	Pulsar = {
		affichage = "PULSAR",
		triangles = 24824,
		pieces = {
			Corps = { nom = "Pulsar_Corps", taille = Vector3.new(0.4944, 1.2762, 3.9831), centre = Vector3.new(0.0674, 0.2331, -0.6705) },
			Corps2 = { nom = "Pulsar_Corps2", taille = Vector3.new(0.3328, 0.6655, 3.751), centre = Vector3.new(-0.0179, 0.3107, -0.6985) },
			CorpsChargeur = { nom = "Pulsar_CorpsChargeur", taille = Vector3.new(0.3132, 0.8807, 0.6039), centre = Vector3.new(0.0329, -0.1649, -0.582) },
			CorpsCulasse = { nom = "Pulsar_CorpsCulasse", taille = Vector3.new(0.0594, 0.0825, 0.297), centre = Vector3.new(0.1265, 0.407, -0.176) },
			Lumieres = { nom = "Pulsar_Lumieres", taille = Vector3.new(0.4296, 0.6385, 2.6235), centre = Vector3.new(0.0536, 0.4518, -0.6111) },
			LumieresChargeur = { nom = "Pulsar_LumieresChargeur", taille = Vector3.new(0.209, 0.275, 0.165), centre = Vector3.new(0, -0.1925, -0.4455) },
			Verre = { nom = "Pulsar_Verre", taille = Vector3.new(0.451, 0.5731, 2.0966), centre = Vector3.new(0.0616, 0.5495, -0.8349) },
		},
		anciennes = {
			Corps = { nom = "Pulsar_Corps", taille = Vector3.new(0.4944, 1.4764, 3.9831), centre = Vector3.new(0.0674, 0.133, -0.6705) },
			Corps2 = { nom = "Pulsar_Corps2", taille = Vector3.new(0.3685, 1.1552, 3.751), centre = Vector3.new(0, 0.0659, -0.6985) },
			Lumieres = { nom = "Pulsar_Lumieres", taille = Vector3.new(0.4296, 1.1011, 2.6235), centre = Vector3.new(0.0536, 0.2205, -0.6111) },
			Verre = { nom = "Pulsar_Verre", taille = Vector3.new(0.451, 0.5731, 2.0966), centre = Vector3.new(0.0616, 0.5495, -0.8349) },
		},
		points = {
			Bouche = Vector3.new(0, 0.374, -2.673),
			Viseur = Vector3.new(0, 0.7645, -0.33),
			MainGauche = Vector3.new(0, 0.154, -1.375),
		},
		secours = {
			{ forme = "Bloc", taille = Vector3.new(0.297, 0.352, 1.166), cf = CFrame.new(0, 0.396, -0.231) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Bloc", taille = Vector3.new(0.275, 0.22, 1.012), cf = CFrame.new(0, 0.121, -0.198) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Bloc", taille = Vector3.new(0.187, 0.484, 0.22), cf = CFrame.new(0, -0.121, 0.033) * CFrame.Angles(math.rad(-12), math.rad(0), math.rad(0)), zone = 2 },
			{ forme = "Bloc", taille = Vector3.new(0.198, 0.528, 0.275), cf = CFrame.new(0, -0.22, -0.451) * CFrame.Angles(math.rad(-8), math.rad(0), math.rad(0)), zone = 1 },
			{ forme = "Bloc", taille = Vector3.new(0.308, 0.374, 1.21), cf = CFrame.new(0, 0.374, -1.375) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Cylindre", taille = Vector3.new(0.682, 0.132, 0.132), cf = CFrame.new(0, 0.374, -2.321) * CFrame.Angles(math.rad(0), math.rad(90), math.rad(0)), zone = 1 },
			{ forme = "Bloc", taille = Vector3.new(0.187, 0.198, 0.242), cf = CFrame.new(0, 0.759, -0.308) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 3 },
			{ forme = "Bloc", taille = Vector3.new(0.22, 0.605, 0.77), cf = CFrame.new(0, 0.242, 0.88) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
		},
	},
	Eventail = {
		affichage = "ÉVENTAIL",
		triangles = 18942,
		pieces = {
			Corps = { nom = "Eventail_Corps", taille = Vector3.new(0.5088, 1.2635, 3.8181), centre = Vector3.new(-0.0096, 0.2494, -0.5879) },
			CorpsCulasse = { nom = "Eventail_CorpsCulasse", taille = Vector3.new(0.0814, 0.11, 0.33), centre = Vector3.new(0.1617, 0.396, -0.352) },
			CorpsPompe = { nom = "Eventail_CorpsPompe", taille = Vector3.new(0.2422, 0.22, 0.814), centre = Vector3.new(0, 0.231, -1.331) },
			Lumieres = { nom = "Eventail_Lumieres", taille = Vector3.new(0.4703, 0.6209, 3.0602), centre = Vector3.new(-0.0355, 0.4717, -0.9064) },
			LumieresCulasse = { nom = "Eventail_LumieresCulasse", taille = Vector3.new(0.066, 0.0643, 0.154), centre = Vector3.new(0.165, 0.407, -0.341) },
			Verre = { nom = "Eventail_Verre", taille = Vector3.new(0.2574, 0.4664, 0.4763), centre = Vector3.new(0.0737, 0.6083, -0.0963) },
		},
		anciennes = {
			Corps = { nom = "Eventail_Corps", taille = Vector3.new(0.5088, 1.2635, 3.8181), centre = Vector3.new(-0.0096, 0.2494, -0.5879) },
			Lumieres = { nom = "Eventail_Lumieres", taille = Vector3.new(0.4703, 0.6209, 3.0602), centre = Vector3.new(-0.0355, 0.4717, -0.9064) },
			Verre = { nom = "Eventail_Verre", taille = Vector3.new(0.2574, 0.4664, 0.4763), centre = Vector3.new(0.0737, 0.6083, -0.0963) },
		},
		points = {
			Bouche = Vector3.new(0, 0.44, -2.453),
			MainGauche = Vector3.new(0, 0.132, -1.43),
			Viseur = Vector3.new(0, 0.7755, -0.308),
		},
		secours = {
			{ forme = "Bloc", taille = Vector3.new(0.374, 0.506, 1.188), cf = CFrame.new(0, 0.319, -0.33) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Cylindre", taille = Vector3.new(0.319, 0.308, 0.308), cf = CFrame.new(0, 0.44, -2.2825) * CFrame.Angles(math.rad(0), math.rad(90), math.rad(0)), zone = 1 },
			{ forme = "Bloc", taille = Vector3.new(0.286, 0.264, 1.21), cf = CFrame.new(0, 0.451, -1.54) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Bloc", taille = Vector3.new(0.242, 0.22, 0.616), cf = CFrame.new(0, 0.231, -1.43) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 2 },
			{ forme = "Bloc", taille = Vector3.new(0.198, 0.506, 0.22), cf = CFrame.new(0, -0.11, 0.044) * CFrame.Angles(math.rad(-12), math.rad(0), math.rad(0)), zone = 2 },
			{ forme = "Bloc", taille = Vector3.new(0.242, 0.55, 1.012), cf = CFrame.new(0, 0.264, 0.726) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Bloc", taille = Vector3.new(0.154, 0.198, 0.22), cf = CFrame.new(0, 0.77, -0.308) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 3 },
		},
	},
	Comete = {
		affichage = "COMÈTE",
		triangles = 20340,
		pieces = {
			Corps = { nom = "Comete_Corps", taille = Vector3.new(0.902, 1.4469, 3.85), centre = Vector3.new(0, 0.462, -0.539) },
			Corps2 = { nom = "Comete_Corps2", taille = Vector3.new(0.6138, 0.6138, 2.0372), centre = Vector3.new(0, 0.506, -0.583) },
			CorpsOgive = { nom = "Comete_CorpsOgive", taille = Vector3.new(0.44, 0.44, 0.2255), centre = Vector3.new(0, 0.506, -2.2467) },
			Lumieres = { nom = "Comete_Lumieres", taille = Vector3.new(0.7728, 0.9738, 2.7368), centre = Vector3.new(-0.0327, 0.7157, -0.6996) },
			LumieresOgive = { nom = "Comete_LumieresOgive", taille = Vector3.new(0.4334, 0.4334, 0.011), centre = Vector3.new(0, 0.506, -2.167) },
			Verre = { nom = "Comete_Verre", taille = Vector3.new(0.4246, 0.5566, 0.2398), centre = Vector3.new(0.1441, 0.8129, -0.44) },
		},
		anciennes = {
			Corps = { nom = "Comete_Corps", taille = Vector3.new(0.902, 1.4469, 3.85), centre = Vector3.new(0, 0.462, -0.539) },
			Corps2 = { nom = "Comete_Corps2", taille = Vector3.new(0.6138, 0.6138, 2.0592), centre = Vector3.new(0, 0.506, -0.572) },
			Lumieres = { nom = "Comete_Lumieres", taille = Vector3.new(0.7728, 0.9738, 2.8413), centre = Vector3.new(-0.0327, 0.7157, -0.7519) },
			Verre = { nom = "Comete_Verre", taille = Vector3.new(0.4246, 0.5566, 0.2398), centre = Vector3.new(0.1441, 0.8129, -0.44) },
		},
		points = {
			Bouche = Vector3.new(0, 0.506, -2.475),
			Viseur = Vector3.new(0, 1.023, -0.33),
			MainGauche = Vector3.new(0, -0.055, -1.21),
		},
		secours = {
			{ forme = "Cylindre", taille = Vector3.new(3.839, 0.66, 0.66), cf = CFrame.new(0, 0.506, -0.5445) * CFrame.Angles(math.rad(0), math.rad(90), math.rad(0)), zone = 0 },
			{ forme = "Bloc", taille = Vector3.new(0.396, 0.22, 1.65), cf = CFrame.new(0, 0.792, -0.44) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 3 },
			{ forme = "Cylindre", taille = Vector3.new(0.682, 0.198, 0.198), cf = CFrame.new(0, 1.023, -0.286) * CFrame.Angles(math.rad(0), math.rad(90), math.rad(0)), zone = 1 },
			{ forme = "Bloc", taille = Vector3.new(0.198, 0.506, 0.22), cf = CFrame.new(0, 0, 0.033) * CFrame.Angles(math.rad(-10), math.rad(0), math.rad(0)), zone = 2 },
			{ forme = "Bloc", taille = Vector3.new(0.165, 0.374, 0.198), cf = CFrame.new(0, 0.055, -1.21) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 2 },
		},
	},
	Aiguille = {
		affichage = "AIGUILLE",
		triangles = 21672,
		pieces = {
			Corps = { nom = "Aiguille_Corps", taille = Vector3.new(0.3868, 1.2844, 4.6607), centre = Vector3.new(-0.0146, 0.2488, -0.8772) },
			Corps2 = { nom = "Aiguille_Corps2", taille = Vector3.new(0.2888, 0.1643, 0.4806), centre = Vector3.new(0.0344, 0.1729, -0.8377) },
			CorpsChargeur = { nom = "Aiguille_CorpsChargeur", taille = Vector3.new(0.209, 0.3905, 0.3889), centre = Vector3.new(0, -0.0633, -0.5261) },
			CorpsCulasse = { nom = "Aiguille_CorpsCulasse", taille = Vector3.new(0.132, 0.0748, 0.132), centre = Vector3.new(0.209, 0.462, 0.22) },
			Lumieres = { nom = "Aiguille_Lumieres", taille = Vector3.new(0.3608, 0.6628, 3.4003), centre = Vector3.new(-0.0248, 0.5222, -1.4939) },
			Verre = { nom = "Aiguille_Verre", taille = Vector3.new(0.2486, 0.605, 1.2705), centre = Vector3.new(0.0341, 0.5621, -0.3382) },
		},
		anciennes = {
			Corps = { nom = "Aiguille_Corps", taille = Vector3.new(0.483, 1.2844, 4.6607), centre = Vector3.new(0.0335, 0.2488, -0.8772) },
			Corps2 = { nom = "Aiguille_Corps2", taille = Vector3.new(0.3245, 0.3128, 1.6301), centre = Vector3.new(0.0165, 0.2472, -0.263) },
			Lumieres = { nom = "Aiguille_Lumieres", taille = Vector3.new(0.3608, 0.6628, 3.4003), centre = Vector3.new(-0.0248, 0.5222, -1.4939) },
			Verre = { nom = "Aiguille_Verre", taille = Vector3.new(0.2486, 0.605, 1.2705), centre = Vector3.new(0.0341, 0.5621, -0.3382) },
		},
		points = {
			Bouche = Vector3.new(0, 0.33, -3.245),
			Viseur = Vector3.new(0, 0.726, -0.33),
			MainGauche = Vector3.new(0, 0.088, -1.375),
		},
		secours = {
			{ forme = "Bloc", taille = Vector3.new(0.286, 0.44, 1.584), cf = CFrame.new(0, 0.33, -0.44) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
			{ forme = "Bloc", taille = Vector3.new(0.11, 0.352, 1.98), cf = CFrame.new(0, 0.33, -2.2) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 1 },
			{ forme = "Cylindre", taille = Vector3.new(1.375, 0.22, 0.22), cf = CFrame.new(0, 0.726, -0.3575) * CFrame.Angles(math.rad(0), math.rad(90), math.rad(0)), zone = 1 },
			{ forme = "Bloc", taille = Vector3.new(0.187, 0.484, 0.22), cf = CFrame.new(0, -0.132, 0.044) * CFrame.Angles(math.rad(-12), math.rad(0), math.rad(0)), zone = 2 },
			{ forme = "Bloc", taille = Vector3.new(0.187, 0.352, 0.352), cf = CFrame.new(0, -0.044, -0.517) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 1 },
			{ forme = "Bloc", taille = Vector3.new(0.22, 0.605, 1.045), cf = CFrame.new(0, 0.165, 0.858) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), zone = 0 },
		},
	},
}

local skins: { Skin } = {
	{ id = "Standard", nom = "Usine", rarete = "Commun", couleurRarete = Color3.fromRGB(170, 176, 190), neon = Color3.fromRGB(0, 225, 255), verre = Color3.fromRGB(120, 220, 255),
		description = "Aluminium anodisé gris acier, poignée granuleuse.",
		secours = { { couleur = Color3.fromRGB(62, 66, 76), materiau = "Metal" }, { couleur = Color3.fromRGB(30, 31, 36), materiau = "Metal" }, { couleur = Color3.fromRGB(22, 22, 26), materiau = "SmoothPlastic" }, { couleur = Color3.fromRGB(0, 140, 180), materiau = "Metal" } } },
	{ id = "Carbone", nom = "Fibre de carbone", rarete = "Rare", couleurRarete = Color3.fromRGB(60, 150, 255), neon = Color3.fromRGB(255, 120, 20), verre = Color3.fromRGB(255, 180, 120),
		description = "Tissage carbone sous vernis, titane brossé, liserés orange.",
		secours = { { couleur = Color3.fromRGB(24, 25, 28), materiau = "SmoothPlastic" }, { couleur = Color3.fromRGB(150, 150, 156), materiau = "Metal" }, { couleur = Color3.fromRGB(22, 22, 26), materiau = "SmoothPlastic" }, { couleur = Color3.fromRGB(230, 90, 20), materiau = "Metal" } } },
	{ id = "Neon", nom = "Néon digital", rarete = "Épique", couleurRarete = Color3.fromRGB(190, 70, 255), neon = Color3.fromRGB(255, 40, 190), verre = Color3.fromRGB(255, 140, 230),
		description = "Camouflage urbain pixelisé, peinture écaillée sur les arêtes, touches magenta.",
		secours = { { couleur = Color3.fromRGB(40, 40, 46), materiau = "SmoothPlastic" }, { couleur = Color3.fromRGB(16, 16, 18), materiau = "Metal" }, { couleur = Color3.fromRGB(40, 40, 44), materiau = "SmoothPlastic" }, { couleur = Color3.fromRGB(220, 30, 160), materiau = "Metal" } } },
	{ id = "Or", nom = "Or royal", rarete = "Légendaire", couleurRarete = Color3.fromRGB(255, 190, 40), neon = Color3.fromRGB(255, 200, 90), verre = Color3.fromRGB(255, 220, 150),
		description = "Or poli gravé de rinceaux, chrome noir, crosse en noyer, platine.",
		secours = { { couleur = Color3.fromRGB(230, 175, 70), materiau = "Foil" }, { couleur = Color3.fromRGB(18, 18, 20), materiau = "Metal" }, { couleur = Color3.fromRGB(90, 50, 25), materiau = "Wood" }, { couleur = Color3.fromRGB(220, 222, 228), materiau = "Foil" } } },
	{ id = "Dragon", nom = "Dragon", rarete = "Mythique", couleurRarete = Color3.fromRGB(255, 60, 60), neon = Color3.fromRGB(255, 70, 10), verre = Color3.fromRGB(255, 120, 60),
		description = "Écailles de dragon rouge sang, acier martelé, cuir noir, liserés d'or gravé.",
		secours = { { couleur = Color3.fromRGB(120, 12, 8), materiau = "Metal" }, { couleur = Color3.fromRGB(24, 20, 20), materiau = "Metal" }, { couleur = Color3.fromRGB(30, 22, 18), materiau = "Fabric" }, { couleur = Color3.fromRGB(230, 150, 50), materiau = "Foil" } } },
	{ id = "Demon", nom = "Démoniaque", rarete = "Ultime", couleurRarete = Color3.fromRGB(255, 20, 60), neon = Color3.fromRGB(255, 25, 0), verre = Color3.fromRGB(255, 50, 30),
		description = "Acier calciné fendu de lave, crosse en os, et un cercle rituel de runes qui brûle sur les flancs.",
		secours = { { couleur = Color3.fromRGB(26, 14, 14), materiau = "CrackedLava" }, { couleur = Color3.fromRGB(60, 10, 8), materiau = "Metal" }, { couleur = Color3.fromRGB(170, 150, 115), materiau = "Slate" }, { couleur = Color3.fromRGB(210, 30, 10), materiau = "Neon" } } },
}

return {
	armes = armes,
	skins = skins,
	ordre = { "Pulsar", "Eventail", "Comete", "Aiguille" },
}
