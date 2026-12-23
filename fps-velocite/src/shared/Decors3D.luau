--!strict
-- 🏗️ LES DÉCORS 3D DES CARTES : la liste des modèles de blender/export/HookshotDecors.glb et HookshotDecors2.glb.
-- Fichier généré par blender/generer_decors.py : ne pas modifier à la main.

local V = Vector3.new

export type Piece = { centre: Vector3, taille: Vector3 }
export type Modele = { carte: string, paquet: number, x: number, centre: Vector3, taille: Vector3, pieces: { [string]: Piece } }

return {
	Trampoline = { carte = "Commun", paquet = 1, x = 8, centre = V(0, -0.105, 0), taille = V(8, 0.79, 8), pieces = {
		Corps = { centre = V(0, -0.105, 0), taille = V(8, 0.79, 8) },
		NeonA = { centre = V(0, 0.215, 0), taille = V(5.2, 0.15, 5.2) },
	} },
	PointGrappin = { carte = "Commun", paquet = 1, x = 22.27, centre = V(0, 1.85, 0), taille = V(4.54, 6.9, 4.54), pieces = {
		Corps = { centre = V(0, 1.85, 0), taille = V(3.7, 6.9, 3.58) },
		NeonA = { centre = V(0, 0, 0), taille = V(4.54, 2.1, 4.54) },
	} },
	Soin = { carte = "Commun", paquet = 1, x = 34.24, centre = V(0, 0, 0), taille = V(3.4, 3.4, 1), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(3.4, 3.4, 1) },
		NeonA = { centre = V(0, 0, 0), taille = V(2.5, 2.5, 0.7) },
	} },
	SoinSocle = { carte = "Commun", paquet = 1, x = 46.34, centre = V(0, 0.06, 0), taille = V(4.8, 0.72, 4.8), pieces = {
		Corps = { centre = V(0, 0.06, 0), taille = V(4.8, 0.72, 4.8) },
		NeonA = { centre = V(0, 0.24, 0), taille = V(3.7, 0.12, 3.7) },
	} },
	Apparition = { carte = "Commun", paquet = 1, x = 60.74, centre = V(0, 0.025, 0), taille = V(8, 0.45, 8.2), pieces = {
		Corps = { centre = V(0, 0.015, 0), taille = V(8, 0.43, 8.2) },
		NeonA = { centre = V(0, 0.195, 0), taille = V(6.82, 0.11, 6.82) },
	} },
	NeonSol = { carte = "Neon", paquet = 1, x = 20, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	NeonMur = { carte = "Neon", paquet = 1, x = 60.15, centre = V(0, 0, 0), taille = V(32.3, 24, 3), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32.3, 24, 3) },
		NeonA = { centre = V(0, -0.35, -0), taille = V(28.6, 0.42, 2.36) },
		NeonB = { centre = V(0, 0.025, 0), taille = V(30.65, 21.05, 2.9) },
	} },
	NeonPilier = { carte = "Neon", paquet = 1, x = 87.5, centre = V(0, 0, 0), taille = V(6.4, 40, 6.4), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(6.4, 40, 6.4) },
		NeonA = { centre = V(0, 0, -0), taille = V(5.7, 29.2, 5.7) },
		NeonB = { centre = V(0, 0, 0), taille = V(0.5, 29.2, 5.32) },
	} },
	NeonBloc = { carte = "Neon", paquet = 1, x = 106.87, centre = V(0, 0.015, -0), taille = V(16.34, 8.03, 16.34), pieces = {
		Corps = { centre = V(0, 0.015, -0), taille = V(16.34, 8.03, 16.34) },
		NeonA = { centre = V(0, 2.72, -0), taille = V(15, 0.3, 15.86) },
		NeonB = { centre = V(0, 2.72, 0), taille = V(15.86, 0.3, 15) },
		NeonC = { centre = V(0, 0.7, 0), taille = V(16.04, 0.92, 16.04) },
	} },
	NeonRampe = { carte = "Neon", paquet = 1, x = 131.16, centre = V(0, 0.5633, 0.045), taille = V(16.24, 9.1266, 32.11), pieces = {
		Corps = { centre = V(0, 0.45, 0.045), taille = V(16.24, 8.9, 32.11) },
		NeonB = { centre = V(0, 1.135, -0.35), taille = V(15.4, 7.9832, 30.5543) },
		NeonC = { centre = V(0, 0.058, -0.64), taille = V(13.2, 7.67, 30.6) },
	} },
	NeonPlateforme = { carte = "Neon", paquet = 1, x = 155.37, centre = V(0, -0.52, -0), taille = V(16.18, 3.12, 16.18), pieces = {
		Corps = { centre = V(0, -0.48, 0), taille = V(16, 3.04, 16) },
		NeonA = { centre = V(0, -0.065, 0), taille = V(14.8, 2.13, 14.8) },
		NeonB = { centre = V(0, -0.765, -0), taille = V(16.18, 2.63, 16.18) },
	} },
	NeonCaisse = { carte = "Neon", paquet = 1, x = 174.61, centre = V(0, 0.02, 0), taille = V(6.3, 6.04, 6.3), pieces = {
		Corps = { centre = V(0, 0.02, 0), taille = V(6.3, 6.04, 6.3) },
		NeonA = { centre = V(0, 0.825, -0), taille = V(5.86, 0.99, 5.86) },
	} },
	NeonBarriere = { carte = "Neon", paquet = 1, x = 193.86, centre = V(0, -0.02, 0), taille = V(16.2, 3.96, 2.05), pieces = {
		Corps = { centre = V(0, -0.02, 0), taille = V(16.2, 3.96, 2.05) },
		NeonA = { centre = V(0, 1, -0), taille = V(14.2, 0.24, 1.34) },
	} },
	NeonFacadeA = { carte = "Neon", paquet = 1, x = 219.96, centre = V(0, 5, 0.43), taille = V(20, 10, 1.46), pieces = {
		Corps = { centre = V(0, 5, 0.43), taille = V(20, 10, 1.46) },
		NeonA = { centre = V(0, 9.05, 0.4), taille = V(18.2, 0.3, 0.16) },
		NeonB = { centre = V(2.4, 1.9, 0.46), taille = V(3.2, 0.26, 0.14) },
		NeonC = { centre = V(0, 6.6, 0.46), taille = V(15.6, 3, 0.12) },
	} },
	NeonFacadeB = { carte = "Neon", paquet = 1, x = 247.96, centre = V(0, 5, 0.3081), taille = V(20, 10, 1.2162), pieces = {
		Corps = { centre = V(0, 5, 0.3081), taille = V(20, 10, 1.2162) },
		NeonB = { centre = V(0, 4.75, 0.45), taille = V(18.2, 0.34, 0.16) },
		NeonC = { centre = V(0, 7, 0.52), taille = V(16.5, 2.1, 0.12) },
	} },
	NeonFacadeC = { carte = "Neon", paquet = 1, x = 275.96, centre = V(0, 5, 0.71), taille = V(20, 10, 2.02), pieces = {
		Corps = { centre = V(0, 5, 0.65), taille = V(20, 10, 1.9) },
		NeonA = { centre = V(-4.6, 7.7584, 1.1325), taille = V(9.4, 2.5569, 1.175) },
		NeonB = { centre = V(4.3523, 4.5979, 0.62), taille = V(6.0802, 8.7958, 0.2) },
		NeonC = { centre = V(0.225, 3, 0.81), taille = V(17.05, 4.4, 0.52) },
	} },
	NeonCadre = { carte = "Neon", paquet = 1, x = 314.41, centre = V(0, 8.425, 0), taille = V(40.9, 17.45, 3.9), pieces = {
		Corps = { centre = V(0, 8.425, 0), taille = V(40.9, 17.45, 3.9) },
		NeonB = { centre = V(0, 9.15, -0), taille = V(36.9957, 13.2672, 1.92) },
	} },
	NeonArtDragon = { carte = "Neon", paquet = 1, x = 356.69, centre = V(0.5426, 0.446, 0), taille = V(28.7442, 14.068, 0.2), pieces = {
		NeonA = { centre = V(0.0698, -0.1296, 0), taille = V(27.7986, 12.9168, 0.2) },
		NeonB = { centre = V(2.5292, 0.6791, 0), taille = V(24.7711, 13.6017, 0.2) },
	} },
	NeonOni = { carte = "Neon", paquet = 1, x = 384.705, centre = V(0, 0.8129, 0.6614), taille = V(10.201, 11.7998, 3.2486), pieces = {
		NeonA = { centre = V(0, 0.8129, 0.6614), taille = V(10.201, 11.7998, 3.2486) },
		NeonB = { centre = V(0, -1.208, 1.5008), taille = V(5.1941, 4.9282, 0.4759) },
	} },
	NeonArtOni = { carte = "Neon", paquet = 1, x = 411.986, centre = V(0, 0.8929, 0), taille = V(28.3606, 13.1769, 0.2357), pieces = {
		NeonA = { centre = V(0, 0.8929, 0), taille = V(11.3668, 13.1769, 0.2357) },
		NeonB = { centre = V(0, -0.2221, 0), taille = V(28.3606, 7.766, 0.2) },
	} },
	NeonArtTitre = { carte = "Neon", paquet = 1, x = 446.743, centre = V(0.3762, 0.2501, 0), taille = V(25.9076, 12.6001, 0.24), pieces = {
		NeonA = { centre = V(1.757, 0.4031, 0), taille = V(14.23, 12.2941, 0.24) },
		NeonB = { centre = V(0.3762, -0.16, 0), taille = V(25.9076, 11.78, 0.2) },
	} },
	NeonArtFleches = { carte = "Neon", paquet = 1, x = 481.066, centre = V(0.5457, 0, 0), taille = V(27.0769, 9.2507, 0.22), pieces = {
		NeonA = { centre = V(-6.1, -2.8, 0), taille = V(13, 1.48, 0.2) },
		NeonB = { centre = V(0.5457, 0, 0), taille = V(27.0769, 9.2507, 0.22) },
	} },
	NeonEnseigne = { carte = "Neon", paquet = 1, x = 505.731, centre = V(0, 0, 0.77), taille = V(5.162, 17, 2.14), pieces = {
		Corps = { centre = V(0, 0, 0.675), taille = V(5, 17, 1.95) },
		NeonA = { centre = V(0, 0, 1.7), taille = V(5.162, 16.83, 0.24) },
		NeonB = { centre = V(0.0228, -0.6187, 1.73), taille = V(3.0455, 13.7626, 0.22) },
	} },
	NeonTorii = { carte = "Neon", paquet = 1, x = 529.737, centre = V(0, 10.3666, 0), taille = V(26.8502, 20.8588, 2.9248), pieces = {
		Corps = { centre = V(0, 10.2186, 0), taille = V(26.8, 20.5628, 2.9248) },
		NeonA = { centre = V(0, 8.5955, 0), taille = V(19.5806, 14.4981, 2.5) },
		NeonB = { centre = V(0, 19.718, 0), taille = V(26.8502, 2.156, 2.2) },
	} },
	NeonSocle = { carte = "Neon", paquet = 1, x = 561.863, centre = V(0, 13.5, 0), taille = V(21.4, 27, 22.1), pieces = {
		Corps = { centre = V(0, 13.5, 0), taille = V(21.4, 27, 22.1) },
		NeonA = { centre = V(0, 13.425, 0), taille = V(17, 25.65, 17) },
		NeonB = { centre = V(0, 12.985, 0), taille = V(19.7, 24.77, 19.7) },
	} },
	NeonVoiture = { carte = "Neon", paquet = 1, x = 583.463, centre = V(0, 2.24, -0.025), taille = V(5.8, 4.48, 12.35), pieces = {
		Corps = { centre = V(0, 2.24, -0.025), taille = V(5.8, 4.48, 12.35) },
		NeonA = { centre = V(0, 1.445, 1.04), taille = V(5.58, 1.73, 10.08) },
		NeonB = { centre = V(0, 1.27, 0), taille = V(5.68, 1.96, 11.2027) },
		NeonC = { centre = V(0, 1.7, -5.9), taille = V(4.5, 0.24, 0.3) },
	} },
	NeonVolante = { carte = "Neon", paquet = 1, x = 597.863, centre = V(0, 0.495, -0.2), taille = V(7, 2.81, 10.8), pieces = {
		Corps = { centre = V(0, 0.55, -0.2), taille = V(7, 2.7, 10.8) },
		NeonA = { centre = V(0, 0.4, 5.05), taille = V(3.2, 0.2, 0.2) },
		NeonB = { centre = V(0, -0.195, -0.2494), taille = V(6.44, 1.43, 7.9027) },
		NeonC = { centre = V(0, 0.1, -5), taille = V(3.3, 0.2, 0.2) },
	} },
	NeonLampadaire = { carte = "Neon", paquet = 1, x = 613.663, centre = V(0, 6.65, 0), taille = V(8.6, 13.3, 1.5), pieces = {
		Corps = { centre = V(0, 6.65, 0), taille = V(8.6, 13.3, 1.5) },
		NeonA = { centre = V(0, 6.2, 0.4), taille = V(0.16, 8.6, 0.16) },
		NeonB = { centre = V(0, 10.736, 0.16), taille = V(8.2, 4.388, 1.02) },
	} },
	NeonPile = { carte = "Neon", paquet = 1, x = 631.363, centre = V(0, 10, 0), taille = V(10.8, 20, 5.2), pieces = {
		Corps = { centre = V(0, 10, 0), taille = V(10.8, 20, 5.2) },
		NeonA = { centre = V(0, 9, 0), taille = V(3.84, 11, 0.36) },
		NeonB = { centre = V(0, 9, 0), taille = V(0.36, 11, 3.84) },
	} },
	NeonRoute = { carte = "Neon", paquet = 1, x = 657.513, centre = V(0, -0.675, 0), taille = V(25.5, 2.95, 15), pieces = {
		Corps = { centre = V(0, -0.75, 0), taille = V(25.5, 2.8, 15) },
		NeonA = { centre = V(0, 0.1, 0), taille = V(25.5, 0.24, 14.92) },
		NeonB = { centre = V(0, 0.72, 0), taille = V(25.5, 0.16, 14.2) },
	} },
	NeonTourA = { carte = "Neon", paquet = 1, x = 697.133, centre = V(0, 75.3, 0), taille = V(37.74, 150.6, 37.74), pieces = {
		Corps = { centre = V(0, 75, 0), taille = V(35.6, 150, 35.6) },
		NeonA = { centre = V(0, 77.75, 0), taille = V(35.6, 145.7, 31.6) },
		NeonB = { centre = V(0, 59.89, 0), taille = V(31.6, 109.98, 35.6) },
		NeonC = { centre = V(0, 57.5, 0), taille = V(37.74, 109.2, 37.74) },
	} },
	NeonTourB = { carte = "Neon", paquet = 1, x = 742.873, centre = V(0, 71, 0), taille = V(37.74, 142, 37.74), pieces = {
		Corps = { centre = V(0, 71, 0), taille = V(35.6, 142, 35.6) },
		NeonA = { centre = V(0, 60.42, 0), taille = V(35.6, 114.4, 31.6) },
		NeonB = { centre = V(0, 62.86, 0), taille = V(31.6, 119.28, 35.6) },
		NeonC = { centre = V(0, 57.5, 0), taille = V(37.74, 109.2, 37.74) },
	} },
	NeonToiture = { carte = "Neon", paquet = 1, x = 775.743, centre = V(0, 2.93, 0), taille = V(12, 5.86, 8), pieces = {
		Corps = { centre = V(0, 2.93, 0), taille = V(12, 5.86, 8) },
		NeonB = { centre = V(0, 3.4, -0), taille = V(10.4, 0.24, 7.24) },
	} },
	ToitsSol = { carte = "Toits", paquet = 1, x = 20, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	ToitsRueSol = { carte = "Toits", paquet = 1, x = 60, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	ToitsFacadeA = { carte = "Toits", paquet = 1, x = 94, centre = V(0, 5, 0.775), taille = V(20, 10, 2.15), pieces = {
		Corps = { centre = V(0, 5, 0.775), taille = V(20, 10, 2.15) },
		NeonB = { centre = V(0, 8.4, 0.5), taille = V(5.2, 0.22, 0.2) },
		NeonC = { centre = V(0, 5.2, 0.46), taille = V(13.8, 5, 0.12) },
	} },
	ToitsFacadeB = { carte = "Toits", paquet = 1, x = 122, centre = V(0, 5, 0.8587), taille = V(20, 10, 2.3175), pieces = {
		Corps = { centre = V(0, 5, 0.8587), taille = V(20, 10, 2.3175) },
		NeonC = { centre = V(0, 6.2, 0.46), taille = V(16, 3, 0.12) },
	} },
	ToitsFacadeC = { carte = "Toits", paquet = 1, x = 150, centre = V(0, 5, 1.4913), taille = V(20, 10, 3.5827), pieces = {
		Corps = { centre = V(0, 5, 1.4913), taille = V(20, 10, 3.5827) },
		NeonA = { centre = V(0, 8.5, 0.4), taille = V(18, 0.24, 0.16) },
		NeonB = { centre = V(5.656, 7.4995, 0.6), taille = V(0.9585, 0.8385, 0.1) },
		NeonC = { centre = V(-1.075, 3.45, 0.56), taille = V(15.35, 4.7, 0.14) },
	} },
	ToitsFacadeD = { carte = "Toits", paquet = 1, x = 178, centre = V(0, 10, 0.375), taille = V(20, 20, 1.35), pieces = {
		Corps = { centre = V(0, 10, 0.375), taille = V(20, 20, 1.35) },
		NeonC = { centre = V(0, 10.2, 0.46), taille = V(14.3, 14.3, 0.12) },
	} },
	ToitsClim = { carte = "Toits", paquet = 1, x = 199.49, centre = V(0.285, 2.3175, -0), taille = V(7.55, 4.635, 4.82), pieces = {
		Corps = { centre = V(0.285, 2.3175, -0), taille = V(7.55, 4.635, 4.82) },
	} },
	ToitsCiterne = { carte = "Toits", paquet = 1, x = 216.15, centre = V(0, 7.3496, 0), taille = V(9.2, 14.7007, 9.2), pieces = {
		Corps = { centre = V(0, 7.3496, 0), taille = V(9.2, 14.7007, 9.2) },
	} },
	ToitsAntenne = { carte = "Toits", paquet = 1, x = 230.45, centre = V(0.1123, 13.4, 0), taille = V(3.6246, 26.8, 3.5999), pieces = {
		Corps = { centre = V(0.1123, 13, 0), taille = V(3.6246, 26, 3.5999) },
		NeonA = { centre = V(0, 26.3, 0), taille = V(1, 1, 1) },
	} },
	ToitsAbri = { carte = "Toits", paquet = 1, x = 245.375, centre = V(0, 5.25, 0.05), taille = V(10, 10.5, 8.1), pieces = {
		Corps = { centre = V(0, 5.25, 0.05), taille = V(10, 10.5, 8.1) },
		NeonA = { centre = V(-1.5, 6.9, 3.8), taille = V(4, 0.24, 0.4) },
		NeonC = { centre = V(2.7, 4.6, 3.58), taille = V(2.2, 2.4, 0.14) },
	} },
	ToitsPanneau = { carte = "Toits", paquet = 1, x = 278.725, centre = V(0, 0.3548, -0), taille = V(40.7, 21.0096, 6.0159), pieces = {
		Corps = { centre = V(0, 0.3548, -0), taille = V(40.7, 21.0096, 6.0159) },
		NeonB = { centre = V(0, 0, -0), taille = V(38.0195, 18.0714, 1.7) },
	} },
	ToitsArtSoleil = { carte = "Toits", paquet = 1, x = 323.119, centre = V(-0.0032, -0.2517, 0), taille = V(32.0823, 14.3495, 0.2), pieces = {
		NeonA = { centre = V(0, 1.7602, 0), taille = V(13.5394, 7.0203, 0.2) },
		NeonB = { centre = V(-0.0032, -0.2517, 0), taille = V(32.0823, 14.3495, 0.2) },
	} },
	ToitsArtChat = { carte = "Toits", paquet = 1, x = 362.157, centre = V(0, 0.3275, 0), taille = V(30, 12.155, 0.2), pieces = {
		NeonA = { centre = V(-0.0586, 0.5844, 0), taille = V(15.0233, 11.6412, 0.2) },
		NeonB = { centre = V(0, 0.0982, 0), taille = V(30, 11.6964, 0.2) },
	} },
	ToitsArtSaut = { carte = "Toits", paquet = 1, x = 402.157, centre = V(-0.1647, -0.86, 0), taille = V(33.6706, 12.92, 0.22), pieces = {
		NeonA = { centre = V(-5.675, -0.86, 0), taille = V(22.65, 12.92, 0.22) },
		NeonB = { centre = V(2.1954, -2.9, 0), taille = V(28.9503, 6.5687, 0.22) },
	} },
	ToitsPasserelle = { carte = "Toits", paquet = 1, x = 430.368, centre = V(0, 0.995, 0), taille = V(7.08, 4.39, 8), pieces = {
		Corps = { centre = V(0, 0.995, 0), taille = V(7.08, 4.39, 8) },
		NeonB = { centre = V(0, 0.08, 0), taille = V(6.38, 0.14, 8) },
	} },
	ToitsVoiture = { carte = "Toits", paquet = 1, x = 444.748, centre = V(0, 2.85, 0), taille = V(5.68, 5.7, 12.3), pieces = {
		Corps = { centre = V(0, 2.85, 0), taille = V(5.68, 5.7, 12.3) },
		NeonA = { centre = V(0, 2.6, 5.94), taille = V(4.4, 0.8, 0.16) },
		NeonC = { centre = V(0, 1.9, -5.86), taille = V(4.2, 0.9749, 0.2) },
	} },
	ToitsJardin = { carte = "Toits", paquet = 1, x = 458.273, centre = V(-0.0118, 5.1537, -0.0248), taille = V(5.3477, 10.4074, 18.6125), pieces = {
		Corps = { centre = V(-0.0118, 5.1537, -0.0248), taille = V(5.3477, 10.4074, 18.6125) },
		NeonB = { centre = V(0, 1.6, 0), taille = V(4.28, 0.16, 17.8) },
	} },
	ToitsSolaire = { carte = "Toits", paquet = 1, x = 476.935, centre = V(0, -0.0049, 0.0648), taille = V(16, 4.2698, 6.1703), pieces = {
		Corps = { centre = V(0, -0.0298, 0.0277), taille = V(16, 4.2199, 6.0962) },
		NeonB = { centre = V(0, 2.05, 3.05), taille = V(15.6, 0.16, 0.2) },
	} },
	ToitsBus = { carte = "Toits", paquet = 1, x = 499.135, centre = V(0, 4.775, -0.07), taille = V(12.4, 9.55, 5.54), pieces = {
		Corps = { centre = V(0, 4.775, 0), taille = V(12.4, 9.55, 5.4) },
		NeonA = { centre = V(0, 7.0291, -0.515), taille = V(12.2, 4.0817, 4.65) },
		NeonB = { centre = V(-4, 4.6, 1.75), taille = V(2.4, 0.16, 0.12) },
		Verre = { centre = V(0, 5.4, 2.2), taille = V(11.4, 5.4, 0.12) },
	} },
	ToitsLampadaire = { carte = "Toits", paquet = 1, x = 516.835, centre = V(0, 6.77, 0.5225), taille = V(7, 13.54, 2.8451), pieces = {
		Corps = { centre = V(0, 6.77, 0.5225), taille = V(7, 13.54, 2.8451) },
		NeonC = { centre = V(0, 12, 0), taille = V(6.44, 1.24, 1.24) },
	} },
	ToitsHeliport = { carte = "Toits", paquet = 1, x = 543.535, centre = V(0, 0.81, 0), taille = V(30.4, 1.62, 30.4), pieces = {
		Corps = { centre = V(0, 0.73, 0), taille = V(30.4, 1.46, 30.4) },
		NeonA = { centre = V(0, 1.5, -0), taille = V(28.72, 0.24, 24.9442) },
		NeonB = { centre = V(0, 1.5, 0), taille = V(24.9442, 0.24, 28.72) },
	} },
	ToitsMuret = { carte = "Toits", paquet = 1, x = 571.835, centre = V(0, 2.0156, 0), taille = V(10.2, 4.0311, 3.1), pieces = {
		Corps = { centre = V(0, 2.0156, 0), taille = V(10.2, 4.0311, 3.1) },
	} },
	ToitsBloc = { carte = "Toits", paquet = 1, x = 587.095, centre = V(0, 2.575, -0), taille = V(4.32, 5.15, 4.28), pieces = {
		Corps = { centre = V(0, 2.575, 0), taille = V(4.32, 5.15, 4.2) },
		NeonB = { centre = V(0, 3.9, -0), taille = V(1.6, 0.2, 4.28) },
	} },
	ToitsTour = { carte = "Toits", paquet = 1, x = 614.255, centre = V(0, 71, 0), taille = V(34, 142, 34), pieces = {
		Corps = { centre = V(0, 71, 0), taille = V(34, 142, 34) },
		NeonA = { centre = V(0, 100, 13.6), taille = V(22, 0.9, 0.8) },
		NeonB = { centre = V(0, 100, -13.6), taille = V(22, 0.9, 0.8) },
		NeonC = { centre = V(0, 58, -0), taille = V(32.54, 107.6, 32.54) },
	} },
	ToitsDirigeable = { carte = "Toits", paquet = 1, x = 642.045, centre = V(0, -0.44, 0), taille = V(5.58, 6.32, 14), pieces = {
		Corps = { centre = V(0, -0.44, 0), taille = V(5.58, 6.32, 14) },
		NeonB = { centre = V(0, -0.9, 0), taille = V(5.16, 0.16, 8) },
		NeonC = { centre = V(0, -2.9, -0.8), taille = V(1.56, 0.5, 3) },
	} },
	ForgeSol = { carte = "Forge", paquet = 1, x = 20, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	ForgeBraises = { carte = "Forge", paquet = 1, x = 59.414, centre = V(-4.3412, 0.03, -0.0769), taille = V(22.1452, 0.06, 30.6737), pieces = {
		NeonA = { centre = V(-6.5232, 0.03, 0.5521), taille = V(17.7811, 0.06, 29.4157) },
		NeonC = { centre = V(-3.8248, 0.03, -4.4206), taille = V(21.1125, 0.06, 21.9864) },
	} },
	ForgePaveSol = { carte = "Forge", paquet = 1, x = 90.145, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	ForgeOrgue = { carte = "Forge", paquet = 1, x = 118.005, centre = V(0, 10, 0), taille = V(7.7188, 20, 7.9344), pieces = {
		Corps = { centre = V(0, 10, 0), taille = V(7.7188, 20, 7.9344) },
		NeonA = { centre = V(-0.3947, 7.4987, -0.355), taille = V(5.6387, 11.0214, 5.5738) },
	} },
	ForgeFalaise = { carte = "Forge", paquet = 1, x = 143.146, centre = V(0, 40, -3.3004), taille = V(26.5634, 80, 17.3993), pieces = {
		Corps = { centre = V(0, 40, -3.3004), taille = V(26.5634, 80, 17.3993) },
		NeonA = { centre = V(-0.197, 25.9362, 5.1186), taille = V(19.5306, 40.0992, 0.5514) },
	} },
	ForgeStele = { carte = "Forge", paquet = 1, x = 185.127, centre = V(0, -7.3, -0), taille = V(41.4, 32.6, 6.1356), pieces = {
		Corps = { centre = V(0, -7.3, -0), taille = V(41.4, 32.6, 6.1356) },
		NeonA = { centre = V(0, -2.9283, 0), taille = V(35.2, 4.7834, 5.6008) },
		NeonB = { centre = V(0.0319, 2.5048, -0), taille = V(29.9437, 8.7104, 2.68) },
	} },
	ForgeCrane = { carte = "Forge", paquet = 1, x = 220.205, centre = V(0.0123, 1.695, 0.0506), taille = V(12.7797, 14.2856, 5.6038), pieces = {
		Corps = { centre = V(0.0123, 1.695, 0.0506), taille = V(12.7797, 14.2856, 5.6038) },
		NeonA = { centre = V(0, 0.75, 2.12), taille = V(3.64, 0.64, 0.6) },
		NeonC = { centre = V(0.1778, -3.3787, 0.3906), taille = V(3.4362, 1.7384, 2.0833) },
	} },
	ForgeFourneau = { carte = "Forge", paquet = 1, x = 246.246, centre = V(0, 17.9201, 0.8265), taille = V(23.2784, 36.1599, 24.8529), pieces = {
		Corps = { centre = V(0, 17.9201, 0.8265), taille = V(23.2784, 36.1599, 24.8529) },
		NeonA = { centre = V(0, 9.6, 10.3212), taille = V(15.2, 16.8, 5.2424) },
		NeonC = { centre = V(0, 35.4, 0), taille = V(13.4, 0.5, 13.4) },
	} },
	ForgeWagonnet = { carte = "Forge", paquet = 1, x = 268.68, centre = V(0, 2.7095, 0), taille = V(5.5899, 5.4189, 8.2), pieces = {
		Corps = { centre = V(0, 2.7095, 0), taille = V(5.5899, 5.4189, 8.2) },
		NeonA = { centre = V(-1.241, 4.3582, 0.1385), taille = V(2.7117, 1.5165, 7.1553) },
	} },
	ForgeBrasero = { carte = "Forge", paquet = 1, x = 281.863, centre = V(0, 3.6159, 0), taille = V(4.7748, 7.2318, 4.7748), pieces = {
		Corps = { centre = V(0, 3.6159, 0), taille = V(4.7748, 7.2318, 4.7748) },
		NeonC = { centre = V(0.1067, 5.8087, 0.0368), taille = V(2.2223, 1.1175, 2.5889) },
	} },
	ForgeEpee = { carte = "Forge", paquet = 1, x = 294.587, centre = V(1.2031, 12.9933, 0), taille = V(7.0799, 26.6666, 13.0896), pieces = {
		Corps = { centre = V(1.2031, 12.9933, 0), taille = V(7.0799, 26.6666, 13.0896) },
		NeonA = { centre = V(0, 13.4509, 0.0127), taille = V(3.4456, 24.9018, 2.6375) },
		NeonB = { centre = V(0, 7.7765, 0), taille = V(1.54, 10.7529, 3.66) },
	} },
	ForgeEnclume = { carte = "Forge", paquet = 1, x = 314.93, centre = V(2.8, 4.65, -0), taille = V(20.8, 9.3, 7.0045), pieces = {
		Corps = { centre = V(2.8, 4.65, -0), taille = V(20.8, 9.3, 7.0045) },
		NeonA = { centre = V(0, 6.7225, -0), taille = V(11.14, 1.7018, 6.2) },
		NeonC = { centre = V(-0.8, 8.1, 0), taille = V(12.4, 0.24, 1.2) },
	} },
	ForgeMarteau = { carte = "Forge", paquet = 1, x = 347.63, centre = V(0, 15.05, 0), taille = V(23, 41.9, 13.1621), pieces = {
		Corps = { centre = V(0, 15.05, 0), taille = V(23, 41.9, 13.1621) },
		NeonA = { centre = V(0, 0.3, 0), taille = V(2.912, 0.512, 12.472) },
		NeonB = { centre = V(0, 0, -0), taille = V(10.85, 4.216, 9.5) },
	} },
	ForgeFoyer = { carte = "Forge", paquet = 1, x = 373.428, centre = V(-0.0488, 12.5, 0), taille = V(12.4975, 25, 12.6), pieces = {
		Corps = { centre = V(-0.0488, 12.5, 0), taille = V(12.4975, 25, 12.6) },
		NeonA = { centre = V(-5.6832, 5.1247, 0), taille = V(0.8664, 7.4494, 5.6) },
		NeonC = { centre = V(2, 24.4, 0), taille = V(5.6, 0.4, 5.3259) },
	} },
	ForgeAnneau = { carte = "Forge", paquet = 1, x = 398.37, centre = V(0, 0.025, 0), taille = V(21.4853, 12.25, 17), pieces = {
		Corps = { centre = V(0, -0.045, 0), taille = V(20.9838, 12.11, 17) },
		NeonA = { centre = V(0, 1.0611, 0), taille = V(21.4853, 10.1779, 17) },
	} },
	ForgePont = { carte = "Forge", paquet = 1, x = 431.113, centre = V(0, -0.825, 0), taille = V(28, 2.55, 9.8), pieces = {
		Corps = { centre = V(0, -0.825, 0), taille = V(28, 2.55, 9.8) },
		NeonA = { centre = V(0, -0.4, 0), taille = V(27, 0.24, 9.7) },
	} },
	ForgeGalerie = { carte = "Forge", paquet = 1, x = 464.763, centre = V(-0.475, -11.875, 0), taille = V(22.35, 24.05, 28), pieces = {
		Corps = { centre = V(-0.4, -11.875, 0), taille = V(22.2, 24.05, 28) },
		NeonA = { centre = V(-11.55, -0.7, 0), taille = V(0.2, 0.4, 27) },
	} },
	ForgeAutel = { carte = "Forge", paquet = 1, x = 513.863, centre = V(0, -2.0234, 0), taille = V(60.8, 13.9531, 60.8), pieces = {
		Corps = { centre = V(0, -2.1, 0), taille = V(60.8, 13.8, 60.8) },
		NeonA = { centre = V(0, -1.75, 0), taille = V(58.5, 8.5, 58.5) },
		NeonB = { centre = V(0, 3.6716, 0), taille = V(42.36, 2.5631, 42.36) },
	} },
	ForgeDisque = { carte = "Forge", paquet = 1, x = 579.663, centre = V(0, 4.065, 0), taille = V(54.8, 8.13, 54.8), pieces = {
		Corps = { centre = V(0, 4, 0), taille = V(54.8, 8, 54.8) },
		NeonA = { centre = V(0, 5.055, 0), taille = V(52.46, 0.15, 52.46) },
		NeonB = { centre = V(0, 6.56, 0), taille = V(34.36, 3.14, 34.1718) },
	} },
	ForgeMur = { carte = "Forge", paquet = 1, x = 625.063, centre = V(0, 5.125, 0.4), taille = V(20, 10.25, 1.8), pieces = {
		Corps = { centre = V(0, 5.125, 0.4), taille = V(20, 10.25, 1.8) },
		NeonA = { centre = V(0, 4.55, 0.46), taille = V(12.8, 5.1, 0.2) },
	} },
	ForgeRampe = { carte = "Forge", paquet = 1, x = 651.063, centre = V(0, 0.5633, 0), taille = V(16, 9.1266, 32.02), pieces = {
		Corps = { centre = V(0, 0.45, 0), taille = V(16, 8.9, 32.02) },
		NeonA = { centre = V(0, 1.135, -0.35), taille = V(15.36, 7.9832, 30.5543) },
	} },
	ForgeChaine = { carte = "Forge", paquet = 1, x = 667.844, centre = V(0, 0, -0.0025), taille = V(1.5625, 1.5625, 11.1633), pieces = {
		Corps = { centre = V(0, 0, -0.0025), taille = V(1.5625, 1.5625, 11.1633) },
	} },
	ForgeStalactite = { carte = "Forge", paquet = 1, x = 682.74, centre = V(0.0635, -15, -0.5773), taille = V(12.3571, 30, 11.3846), pieces = {
		Corps = { centre = V(0.0635, -15, -0.5773), taille = V(12.3571, 30, 11.3846) },
		NeonA = { centre = V(1.0557, -16.4831, 0.9564), taille = V(1.582, 15.045, 1.3837) },
	} },
	ForgeMuret = { carte = "Forge", paquet = 1, x = 702.082, centre = V(0, 1.7, -0), taille = V(10.2, 3.4, 3.14), pieces = {
		Corps = { centre = V(0, 1.7, -0), taille = V(10.2, 3.4, 3.14) },
		NeonA = { centre = V(0, 2.5, -0), taille = V(8.6, 0.24, 3.08) },
	} },
	OrbiteSol = { carte = "Orbite", paquet = 1, x = 20, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	OrbiteModule = { carte = "Orbite", paquet = 1, x = 62.85, centre = V(0, -7.685, -0), taille = V(37.7, 15.43, 31.7), pieces = {
		Corps = { centre = V(0, -7.685, -0), taille = V(37.7, 15.43, 31.7) },
		NeonA = { centre = V(0, -1.75, -0), taille = V(37.24, 0.3, 31.24) },
		NeonB = { centre = V(0, -14.9, 0), taille = V(19.8, 0.2, 3.7047) },
		NeonC = { centre = V(0, -4.4, -0), taille = V(37.52, 1.8524, 31.52) },
	} },
	OrbiteToit = { carte = "Orbite", paquet = 1, x = 107.9, centre = V(0, 11.0436, 0.45), taille = V(36.4, 22.0872, 29.5), pieces = {
		Corps = { centre = V(0, 11.0436, 0.35), taille = V(36.4, 22.0872, 29.3) },
		NeonA = { centre = V(0, 8.475, 1.56), taille = V(35, 12.95, 27.28) },
		NeonB = { centre = V(9.8678, 21.2683, 9.503), taille = V(0.5949, 0.5937, 0.5817) },
		NeonC = { centre = V(0, 13.94, 2), taille = V(24, 0.24, 9) },
		Verre = { centre = V(0, 4.5, 14), taille = V(26, 8, 0.3) },
	} },
	OrbiteAile = { carte = "Orbite", paquet = 1, x = 152.2, centre = V(0, 0.61, 0), taille = V(36.2, 17.62, 2.6), pieces = {
		Corps = { centre = V(0, 0.325, 0), taille = V(36.2, 17.05, 2.6) },
		NeonA = { centre = V(0, 9, 0), taille = V(34.84, 0.84, 0.84) },
		NeonB = { centre = V(0, 0, 0), taille = V(33, 14.1, 2.2) },
	} },
	OrbiteCaisse = { carte = "Orbite", paquet = 1, x = 180.75, centre = V(0, 2.2364, -0), taille = V(4.9, 4.5128, 4.52), pieces = {
		Corps = { centre = V(0, 2.2364, -0), taille = V(4.9, 4.5128, 4.52) },
		NeonA = { centre = V(0, 3.2, -0), taille = V(3.4, 0.24, 4.08) },
	} },
	OrbiteConteneurA = { carte = "Orbite", paquet = 1, x = 195.4, centre = V(-0, 4.1, 0), taille = V(8.4, 8.2, 18.36), pieces = {
		Corps = { centre = V(0, 4.1, 0), taille = V(8.4, 8.2, 18.36) },
		NeonC = { centre = V(-0, 7.25, -0), taille = V(8.4, 0.24, 15.6) },
	} },
	OrbiteConteneurB = { carte = "Orbite", paquet = 1, x = 211.8, centre = V(-0, 4.1, 0), taille = V(8.4, 8.2, 18.36), pieces = {
		Corps = { centre = V(0, 4.1, 0), taille = V(8.4, 8.2, 18.36) },
		NeonC = { centre = V(-0, 7.25, -0), taille = V(8.4, 0.24, 15.6) },
	} },
	OrbiteHangar = { carte = "Orbite", paquet = 1, x = 246.5, centre = V(0, 10.005, 0), taille = V(45, 20.01, 47.5), pieces = {
		Corps = { centre = V(0, 10.005, 0), taille = V(45, 20.01, 47.2) },
		NeonA = { centre = V(0, 10.8, 0), taille = V(44.2, 15.96, 47.5) },
		NeonC = { centre = V(0, 13.2, -1.85), taille = V(39.54, 9.64, 32.9) },
	} },
	OrbiteNavette = { carte = "Orbite", paquet = 1, x = 288.05, centre = V(0, 5.4653, -2.525), taille = V(22.1, 11.0183, 24.15), pieces = {
		Corps = { centre = V(0, 5.4653, -2.6), taille = V(22.1, 11.0183, 24) },
		NeonA = { centre = V(0, 2.6, 7.9), taille = V(22, 0.24, 0.4) },
		NeonB = { centre = V(0, 3.6, 9.35), taille = V(12.8, 4.4, 0.4) },
		NeonC = { centre = V(0, 5.2995, 0.6), taille = V(7.0855, 1.0651, 5.4462) },
	} },
	OrbiteAsteroide = { carte = "Orbite", paquet = 1, x = 320.81, centre = V(-1.1735, 0.7505, -0.2804), taille = V(25.0723, 15.8124, 22.5663), pieces = {
		Corps = { centre = V(-1.1735, 0.7505, -0.2804), taille = V(25.0723, 15.8124, 22.5663) },
		NeonB = { centre = V(0.2658, 3.4522, 0.1286), taille = V(17.4125, 6.5095, 16.6447) },
	} },
	OrbiteCristaux = { carte = "Orbite", paquet = 1, x = 347.641, centre = V(-0.6102, 2.2959, 0.3185), taille = V(13.7167, 5.9918, 4.7271), pieces = {
		Corps = { centre = V(-0.0035, 0.0626, 0.2183), taille = V(12.5033, 1.5252, 4.5267) },
		NeonB = { centre = V(-1.3326, 2.3287, 0.4472), taille = V(12.2719, 5.9262, 4.4697) },
	} },
	OrbiteMoyeu = { carte = "Orbite", paquet = 1, x = 387.689, centre = V(0, -14.08, 0), taille = V(51.6, 28.44, 51.6), pieces = {
		Corps = { centre = V(0, -13.93, 0), taille = V(51.6, 28.14, 51.6) },
		NeonA = { centre = V(0, -1.2, 0), taille = V(49.6, 0.5, 49.6) },
		NeonB = { centre = V(0, -28.1, 0), taille = V(10.8, 0.4, 10.8) },
		NeonC = { centre = V(0, -5.6, 0), taille = V(49.8486, 2.4, 49.8486) },
	} },
	OrbiteColonne = { carte = "Orbite", paquet = 1, x = 427.889, centre = V(0, 13, 0), taille = V(12.8, 26, 12.8), pieces = {
		Corps = { centre = V(0, 13, 0), taille = V(12.8, 26, 12.8) },
		NeonA = { centre = V(0, 12, 0), taille = V(11.24, 16.4, 11.24) },
		NeonB = { centre = V(0, 13, 0), taille = V(9.1547, 18, 10.34) },
	} },
	OrbitePlateforme = { carte = "Orbite", paquet = 1, x = 466.989, centre = V(0, -2.375, 0), taille = V(49.4, 5.25, 49.4), pieces = {
		Corps = { centre = V(0, -2.46, 0), taille = V(49.4, 5.08, 49.4) },
		NeonA = { centre = V(0, 0.06, 0), taille = V(46.9, 0.16, 46.9) },
		NeonB = { centre = V(0, 0.1, 0), taille = V(45, 0.3, 45) },
	} },
	OrbitePilier = { carte = "Orbite", paquet = 1, x = 510.689, centre = V(0, 13, 0), taille = V(22, 26, 22), pieces = {
		Corps = { centre = V(0, 13, 0), taille = V(22, 26, 22) },
		NeonB = { centre = V(0, 13, 0), taille = V(18.66, 16.5, 18.66) },
	} },
	OrbiteBras = { carte = "Orbite", paquet = 1, x = 535.513, centre = V(0, 2.744, 0.0019), taille = V(11.648, 12.488, 8.2392), pieces = {
		Corps = { centre = V(0, 2.744, 0.0019), taille = V(11.648, 12.488, 8.2392) },
		NeonA = { centre = V(0, 4.3, 0), taille = V(9.2, 8.08, 8) },
	} },
	OrbiteMur = { carte = "Orbite", paquet = 1, x = 569.437, centre = V(0, 8.05, -0), taille = V(40.2, 16.1, 3.5), pieces = {
		Corps = { centre = V(0, 8.05, -0), taille = V(40.2, 16.1, 3.5) },
		NeonA = { centre = V(0, 9.7, -0), taille = V(37, 0.36, 3) },
		NeonB = { centre = V(0, 14.4, -0), taille = V(37, 0.24, 3) },
		NeonC = { centre = V(0, 5.6, -0), taille = V(31, 2.8, 3.2) },
	} },
	OrbiteBalise = { carte = "Orbite", paquet = 1, x = 599.037, centre = V(0, 4.55, 0), taille = V(3, 9.1, 3), pieces = {
		Corps = { centre = V(0, 4.55, 0), taille = V(3, 9.1, 3) },
		NeonA = { centre = V(0, 8.1, 0), taille = V(1.7, 0.8, 2) },
		NeonB = { centre = V(0, 4.4, 0), taille = V(0.36, 5, 1.98) },
	} },
	OrbiteAnneaux = { carte = "Orbite", paquet = 1, x = 629.737, centre = V(0, 0, 0), taille = V(42.4, 18.5133, 40.3218), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(42.4, 18.5133, 40.3218) },
		NeonA = { centre = V(0, 0, 0), taille = V(27.0232, 16.9472, 26.2448) },
		NeonB = { centre = V(0, 0, 0), taille = V(42.04, 14.8484, 39.6757) },
		NeonC = { centre = V(0.0363, -0.046, 0.133), taille = V(7.6267, 7.508, 7.6354) },
	} },
	TempleSol = { carte = "Temple", paquet = 1, x = 20, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	TempleMur = { carte = "Temple", paquet = 1, x = 60.7, centre = V(0, 10.4677, -0), taille = V(33.4, 20.9355, 6.72), pieces = {
		Corps = { centre = V(0, 10.4677, -0), taille = V(33.4, 20.9355, 6.72) },
		NeonA = { centre = V(0, 10.416, -0), taille = V(27.8125, 2.8479, 5.3984) },
	} },
	TempleFacade = { carte = "Temple", paquet = 1, x = 93.982, centre = V(-0.2912, 5.2444, 0.6762), taille = V(16.5824, 11.0498, 2.5542), pieces = {
		Corps = { centre = V(-0.2912, 5.2444, 0.6762), taille = V(16.5824, 11.0498, 2.5542) },
		NeonA = { centre = V(0.2052, 4.6052, 0.96), taille = V(2.9227, 2.4774, 0.2) },
		NeonB = { centre = V(0.0014, 4.4105, 0.9), taille = V(13.0927, 1.8689, 0.2) },
	} },
	TempleColonne = { carte = "Temple", paquet = 1, x = 112.982, centre = V(0.6163, 11.547, 0.5874), taille = V(7.2326, 23.094, 7.1748), pieces = {
		Corps = { centre = V(0.6163, 11.547, 0.5874), taille = V(7.2326, 23.094, 7.1748) },
		NeonA = { centre = V(0, 7.009, 0), taille = V(4.68, 1.6019, 4.68) },
	} },
	TempleRuine = { carte = "Temple", paquet = 1, x = 128.872, centre = V(0.1997, 5.514, 0.0719), taille = V(7.714, 11.428, 7.5097), pieces = {
		Corps = { centre = V(0.1997, 5.514, 0.0719), taille = V(7.714, 11.428, 7.5097) },
		NeonA = { centre = V(0, 5.409, 0), taille = V(4.68, 1.6019, 4.68) },
	} },
	TempleArbre = { carte = "Temple", paquet = 1, x = 167.653, centre = V(-1.845, 30.3768, 1.889), taille = V(49.7583, 62.4811, 50.7611), pieces = {
		Corps = { centre = V(-1.845, 30.3768, 1.889), taille = V(49.7583, 62.4811, 50.7611) },
	} },
	TempleFougere = { carte = "Temple", paquet = 1, x = 201.982, centre = V(-0.1472, 1.5908, 0.0283), taille = V(6.2952, 3.2083, 6.0367), pieces = {
		Corps = { centre = V(-0.1472, 1.5908, 0.0283), taille = V(6.2952, 3.2083, 6.0367) },
		NeonB = { centre = V(-0.3501, 2.649, -0.0421), taille = V(1.1174, 0.8688, 1.2197) },
	} },
	TempleTete = { carte = "Temple", paquet = 1, x = 228.086, centre = V(-0.0363, 14.5279, -0.1732), taille = V(30.1334, 31.2164, 27.6664), pieces = {
		Corps = { centre = V(-0.0363, 14.5279, -0.1732), taille = V(30.1334, 31.2164, 27.6664) },
		NeonA = { centre = V(0, 16.2, -8.9), taille = V(11.7, 1.6574, 0.5) },
	} },
	TempleCabane = { carte = "Temple", paquet = 1, x = 265.416, centre = V(0, 8.7855, 0), taille = V(28.6, 21.2711, 24.8337), pieces = {
		Corps = { centre = V(0, 8.7855, 0), taille = V(28.6, 21.2711, 24.8337) },
		NeonB = { centre = V(0, 8.5, -9.4), taille = V(21.5, 1.6, 1.5) },
	} },
	TemplePilotis = { carte = "Temple", paquet = 1, x = 289.424, centre = V(0.0969, 11.6527, 0.0347), taille = V(3.6099, 24.7055, 3.4958), pieces = {
		Corps = { centre = V(0.0969, 11.6527, 0.0347), taille = V(3.6099, 24.7055, 3.4958) },
	} },
	TemplePont = { carte = "Temple", paquet = 1, x = 303.196, centre = V(0.0197, 1.5419, 0), taille = V(7.78, 4.1881, 7.2314), pieces = {
		Corps = { centre = V(0.0197, 1.5419, 0), taille = V(7.78, 4.1881, 7.2314) },
	} },
	TempleBloc = { carte = "Temple", paquet = 1, x = 319.374, centre = V(0.1468, 2.9035, 0.1213), taille = V(8.8297, 6.207, 6.6898), pieces = {
		Corps = { centre = V(0.1468, 2.9035, 0.1213), taille = V(8.8297, 6.207, 6.6898) },
		NeonA = { centre = V(0.0181, 2.37, 0), taille = V(2.5562, 2.38, 5.4) },
	} },
	TempleFalaise = { carte = "Temple", paquet = 1, x = 349.497, centre = V(0.5637, 37.7222, -0.5206), taille = V(36.251, 81.911, 22.9588), pieces = {
		Corps = { centre = V(0.5637, 37.7222, -0.5206), taille = V(36.251, 81.911, 22.9588) },
	} },
	TempleRelique = { carte = "Temple", paquet = 1, x = 379.675, centre = V(0, 0, 0), taille = V(6.9771, 4.2, 6.8304), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(6.9771, 4.1498, 6.8304) },
		NeonA = { centre = V(0, 0, 0), taille = V(2.7, 4.2, 2.3383) },
	} },
	TempleSerpent = { carte = "Temple", paquet = 1, x = 396.542, centre = V(0, 3.0294, 0.65), taille = V(10.7562, 5.8588, 7.3), pieces = {
		Corps = { centre = V(0, 3.0294, 0.65), taille = V(10.7562, 5.8588, 7.3) },
		NeonA = { centre = V(0, 3.9, 0.7), taille = V(4.14, 0.68, 0.6467) },
	} },
	TempleObelisque = { carte = "Temple", paquet = 1, x = 412.42, centre = V(0, 7.8, 0), taille = V(5, 15.6, 5), pieces = {
		Corps = { centre = V(0, 7.8, 0), taille = V(5, 15.6, 5) },
		NeonB = { centre = V(0, 6.71, -0), taille = V(3.92, 7.9799, 3.92) },
	} },
	TempleArche = { carte = "Temple", paquet = 1, x = 444.586, centre = V(0.1855, 16.8878, 0), taille = V(43.7032, 33.8755, 13.125), pieces = {
		Corps = { centre = V(0.1855, 16.8878, 0), taille = V(43.7032, 33.8755, 13.125) },
		NeonA = { centre = V(-0.0156, 17.4563, -0), taille = V(32.7346, 22.3954, 12.004) },
		NeonB = { centre = V(0, 27.8, -0), taille = V(28.0882, 2.8158, 9.44) },
	} },
	TempleRampe = { carte = "Temple", paquet = 1, x = 482.623, centre = V(0, 0.5633, 0), taille = V(16, 9.1266, 32.02), pieces = {
		Corps = { centre = V(0, 0.45, 0), taille = V(16, 8.9, 32.02) },
		NeonA = { centre = V(0, 1.135, -0.35), taille = V(15.36, 7.9832, 30.5543) },
	} },
	TempleGueule = { carte = "Temple", paquet = 1, x = 509.274, centre = V(-0.0757, 9.0117, 0.5065), taille = V(21.1514, 18.0235, 4.1703), pieces = {
		Corps = { centre = V(-0.0757, 9.0117, 0.5065), taille = V(21.1514, 18.0235, 4.1703) },
		NeonA = { centre = V(0, 9.5711, 1.5), taille = V(19.4711, 9.0578, 1) },
	} },
	TempleSanctuaire = { carte = "Temple", paquet = 1, x = 543.152, centre = V(-0.1332, 8.6, 0.0332), taille = V(30.4885, 17.2, 30.4431), pieces = {
		Corps = { centre = V(-0.1332, 8.6, 0.0332), taille = V(30.4885, 17.2, 30.4431) },
		NeonA = { centre = V(0, 7.635, -0), taille = V(25.12, 15.25, 25.12) },
	} },
	NavireCoque = { carte = "Navire", paquet = 2, x = 17.424, centre = V(0.0382, 8.75, -7), taille = V(26.9236, 21.9, 108), pieces = {
		Corps = { centre = V(0.0382, 8.75, -7), taille = V(26.9236, 21.9, 108) },
		NeonB = { centre = V(0, 10.6, 1), taille = V(18, 0.24, 6.4) },
		NeonC = { centre = V(0, 9.2, 2.8), taille = V(25.56, 1.7, 77.3) },
	} },
	NavireChateau = { carte = "Navire", paquet = 2, x = 51.684, centre = V(0, 12, 3.2), taille = V(25.52, 24.1, 32.8), pieces = {
		Corps = { centre = V(0, 12, 3.2), taille = V(25.52, 24.1, 32.8) },
		NeonA = { centre = V(0, 20.35, -0), taille = V(17.3, 0.22, 17.3) },
		NeonB = { centre = V(0, 10.4, -12.15), taille = V(13, 0.24, 0.3) },
		NeonC = { centre = V(0, 14.985, -3.345), taille = V(18.48, 17.87, 17.79) },
	} },
	NavireMat = { carte = "Navire", paquet = 2, x = 78.5, centre = V(0, 10.7212, -0.255), taille = V(12.1131, 21.5575, 5.49), pieces = {
		Corps = { centre = V(0, 10.7212, -0.255), taille = V(12.1131, 21.5575, 5.49) },
		NeonA = { centre = V(0, 13.6, 0), taille = V(6.8, 0.8, 0.8) },
		NeonC = { centre = V(0, 17.6, 0), taille = V(4.3, 0.8, 0.8) },
	} },
	NavireGrue = { carte = "Navire", paquet = 2, x = 109.954, centre = V(-6.2331, 13.9605, -5.0134), taille = V(22.3287, 27.921, 18.8268), pieces = {
		Corps = { centre = V(-6.2331, 13.7346, -5.0134), taille = V(22.3287, 27.4692, 18.8268) },
		NeonA = { centre = V(-16.2934, 27.6314, -13.4181), taille = V(0.765, 0.5792, 0.7542) },
	} },
	NavirePasserelle = { carte = "Navire", paquet = 2, x = 128.685, centre = V(0, 0.8495, -0.2296), taille = V(11.6, 19.7216, 32.4499), pieces = {
		Corps = { centre = V(0, 0.8495, -0.2296), taille = V(11.3, 19.7216, 32.4499) },
		NeonA = { centre = V(0, -0.3554, 0.1835), taille = V(11.6, 15.2604, 29.3145) },
	} },
	GlacierSeracA = { carte = "Glacier", paquet = 2, x = 12.458, centre = V(-0.2279, 9.6389, -0.2905), taille = V(16.4598, 22.2779, 13.557), pieces = {
		Corps = { centre = V(-0.2279, 9.6389, -0.2905), taille = V(16.4598, 22.2779, 13.557) },
	} },
	GlacierSeracB = { carte = "Glacier", paquet = 2, x = 36.54, centre = V(-0.0487, 10.1817, 0.3857), taille = V(16.0621, 23.4416, 13.4655), pieces = {
		Corps = { centre = V(-0.0487, 10.1817, 0.3857), taille = V(16.0621, 23.4416, 13.4655) },
	} },
	GlacierFalaiseA = { carte = "Glacier", paquet = 2, x = 70.074, centre = V(0.4558, 10.3074, 0.4109), taille = V(36.0161, 24.1131, 4.0218), pieces = {
		Corps = { centre = V(0.4558, 10.3074, 0.4109), taille = V(36.0161, 24.1131, 4.0218) },
	} },
	GlacierFalaiseB = { carte = "Glacier", paquet = 2, x = 113.642, centre = V(0.8966, 10.338, 0.4109), taille = V(36.0011, 24.0483, 4.0218), pieces = {
		Corps = { centre = V(0.8966, 10.338, 0.4109), taille = V(36.0011, 24.0483, 4.0218) },
	} },
	GlacierLame = { carte = "Glacier", paquet = 2, x = 160.526, centre = V(0.2711, 9.7147, -0.0464), taille = V(40.5168, 22.8643, 9.043), pieces = {
		Corps = { centre = V(0.2711, 9.7147, -0.0464), taille = V(40.5168, 22.8643, 9.043) },
		NeonB = { centre = V(0, 13.7, -0), taille = V(37.4, 0.5, 3.9) },
	} },
	GlacierArche = { carte = "Glacier", paquet = 2, x = 198.68, centre = V(0.1239, 16.717, -0.0351), taille = V(19.4967, 38.4341, 67.878), pieces = {
		Corps = { centre = V(0.1239, 16.717, -0.0351), taille = V(19.4967, 38.4341, 67.878) },
	} },
	GlacierCristaux = { carte = "Glacier", paquet = 2, x = 220.126, centre = V(0.2155, 2.8919, -0.1178), taille = V(7.5779, 7.3838, 7.7332), pieces = {
		Corps = { centre = V(0.2155, 2.8919, -0.1178), taille = V(7.5779, 7.3838, 7.7332) },
		NeonB = { centre = V(0.0643, 2.736, 1.3655), taille = V(5.5603, 6.6168, 4.2942) },
	} },
	GlacierBlocA = { carte = "Glacier", paquet = 2, x = 236.75, centre = V(0.2849, 0.3481, 0.0899), taille = V(9.8086, 4.2937, 7.2137), pieces = {
		Corps = { centre = V(0.2849, 0.3481, 0.0899), taille = V(9.8086, 4.2937, 7.2137) },
	} },
	GlacierBlocB = { carte = "Glacier", paquet = 2, x = 254.347, centre = V(-0.1617, 0.5179, 0.1953), taille = V(8.4919, 4.0355, 5.882), pieces = {
		Corps = { centre = V(-0.1617, 0.5179, 0.1953), taille = V(8.4919, 4.0355, 5.882) },
	} },
	GlacierCreteA = { carte = "Glacier", paquet = 2, x = 281.161, centre = V(0.0035, 10.1267, -1.1819), taille = V(29.4663, 28.0726, 11.4663), pieces = {
		Corps = { centre = V(0.0035, 10.1267, -1.1819), taille = V(29.4663, 28.0726, 11.4663) },
	} },
	GlacierCreteB = { carte = "Glacier", paquet = 2, x = 319.004, centre = V(-0.1137, 13.5503, -1.3244), taille = V(29.9853, 36.9813, 11.4028), pieces = {
		Corps = { centre = V(-0.1137, 13.5503, -1.3244), taille = V(29.9853, 36.9813, 11.4028) },
	} },
	GlacierMontagneA = { carte = "Glacier", paquet = 2, x = 358.883, centre = V(-0.4048, 9.8511, 0.3095), taille = V(33.1905, 20.5023, 25.381), pieces = {
		Corps = { centre = V(-0.4048, 9.8511, 0.3095), taille = V(33.1905, 20.5023, 25.381) },
	} },
	GlacierMontagneB = { carte = "Glacier", paquet = 2, x = 400.073, centre = V(-0.4048, 9.0583, 0), taille = V(33.1905, 18.9167, 23.5238), pieces = {
		Corps = { centre = V(-0.4048, 9.0583, 0), taille = V(33.1905, 18.9167, 23.5238) },
	} },
	GlacierMontagneC = { carte = "Glacier", paquet = 2, x = 441.264, centre = V(-0.8095, 10.0418, -0.3095), taille = V(32.381, 20.8837, 25.381), pieces = {
		Corps = { centre = V(-0.8095, 10.0418, -0.3095), taille = V(32.381, 20.8837, 25.381) },
	} },
	GlacierLaboA = { carte = "Glacier", paquet = 2, x = 488.795, centre = V(0, 11.15, -0), taille = V(48.3, 23.3, 32), pieces = {
		Corps = { centre = V(0, 10.95, -0), taille = V(48.3, 22.9, 32) },
		NeonA = { centre = V(-6.45, 16.305, -0), taille = V(24.3, 12.99, 22.8) },
		NeonB = { centre = V(21.16, 6.7, 0), taille = V(0.24, 2.2, 11.5) },
		NeonC = { centre = V(1.3, 9.3, 0), taille = V(40.6, 5.8, 22.56) },
	} },
	GlacierLaboB = { carte = "Glacier", paquet = 2, x = 545.095, centre = V(0, 11.15, -0), taille = V(48.3, 23.3, 32), pieces = {
		Corps = { centre = V(0, 10.95, -0), taille = V(48.3, 22.9, 32) },
		NeonA = { centre = V(-6.45, 16.305, -0), taille = V(24.3, 12.99, 22.8) },
		NeonB = { centre = V(21.16, 6.7, 0), taille = V(0.24, 2.2, 11.5) },
		NeonC = { centre = V(1.3, 9.3, 0), taille = V(40.6, 5.8, 22.56) },
	} },
	GlacierDome = { carte = "Glacier", paquet = 2, x = 602.245, centre = V(0, 12.55, 0), taille = V(50, 26.1, 50), pieces = {
		Corps = { centre = V(0, 12.55, 0), taille = V(50, 26.1, 50) },
		NeonA = { centre = V(-0, 6.3, -0), taille = V(38.3959, 0.24, 38.3959) },
	} },
	GlacierTour = { carte = "Glacier", paquet = 2, x = 659.245, centre = V(-5.875, 21.3618, -0), taille = V(36.25, 44.3236, 24.5), pieces = {
		Corps = { centre = V(-5.875, 21.3618, -0), taille = V(36.25, 44.3236, 24.5) },
		NeonA = { centre = V(0, 18.02, -0), taille = V(12.6, 24.22, 12.6) },
		NeonB = { centre = V(-15, 20, 0), taille = V(17.6, 0.3, 7.3) },
		NeonC = { centre = V(0, 21.8, -0), taille = V(12.1, 26.9, 12.1) },
	} },
	GlacierParabole = { carte = "Glacier", paquet = 2, x = 688.645, centre = V(0, -0.0174, 1.8014), taille = V(18.3, 17.9652, 15.0585), pieces = {
		Corps = { centre = V(0, -0.0174, 1.8014), taille = V(18.3, 17.9652, 15.0585) },
		NeonB = { centre = V(0, 6.816, 4.0724), taille = V(1.1, 0.8767, 1.0731) },
	} },
	GlacierMotoneige = { carte = "Glacier", paquet = 2, x = 707.232, centre = V(0.0162, 1.9389, -0.6366), taille = V(2.9075, 3.9611, 9.0932), pieces = {
		Corps = { centre = V(0.0162, 1.9389, -0.7416), taille = V(2.9075, 3.9611, 8.8832) },
		NeonA = { centre = V(0, 1.9, 3.85), taille = V(0.9, 0.22, 0.12) },
		NeonC = { centre = V(0, 1.75, -3.72), taille = V(1.7, 0.3862, 0.2547) },
	} },
	GlacierManchot = { carte = "Glacier", paquet = 2, x = 717.81, centre = V(0, 1.635, -0.11), taille = V(2.2168, 3.23, 1.74), pieces = {
		Corps = { centre = V(0, 1.635, -0.11), taille = V(2.2168, 3.23, 1.74) },
	} },
	GlacierCuve = { carte = "Glacier", paquet = 2, x = 733.319, centre = V(1.195, 7.1071, 0.41), taille = V(15.19, 14.8141, 13.62), pieces = {
		Corps = { centre = V(1.195, 7.1071, 0.41), taille = V(15.19, 14.8141, 13.62) },
	} },
	GlacierLuge = { carte = "Glacier", paquet = 2, x = 761.609, centre = V(0, 0.45, 0), taille = V(23, 5.1, 10), pieces = {
		Corps = { centre = V(0, 0.45, 0), taille = V(23, 5.1, 10) },
		NeonA = { centre = V(0, 0.09, 0.5), taille = V(4.8, 0.08, 3.8) },
		NeonB = { centre = V(0, 2.2, 0), taille = V(22.76, 0.24, 9.6) },
	} },
	GlacierDepart = { carte = "Glacier", paquet = 2, x = 794.713, centre = V(-0.3022, -13.4449, -0.0681), taille = V(26.6045, 53.1102, 20.4942), pieces = {
		Corps = { centre = V(-0.3022, -13.4449, -0.0681), taille = V(26.6045, 53.1102, 20.4942) },
		NeonA = { centre = V(0, 8.7, -7), taille = V(20, 0.26, 0.4) },
		NeonB = { centre = V(0, 5, -7.1), taille = V(21.04, 8, 0.3) },
	} },
	GlacierPont = { carte = "Glacier", paquet = 2, x = 821.089, centre = V(0.1036, 1.007, 0), taille = V(10.9582, 4.214, 8.1), pieces = {
		Corps = { centre = V(0.1036, 1.007, 0), taille = V(10.9582, 4.214, 8.1) },
	} },
	GlacierPylone = { carte = "Glacier", paquet = 2, x = 843.912, centre = V(-0.1476, 7.4342, 0.6782), taille = V(18.1858, 15.835, 5.0934), pieces = {
		Corps = { centre = V(-0.1476, 7.4342, 0.6782), taille = V(18.1858, 15.835, 5.0934) },
		NeonA = { centre = V(0, 7.5, 0), taille = V(13.1, 6, 2.1) },
	} },
	GlacierCascade = { carte = "Glacier", paquet = 2, x = 882.148, centre = V(-0.0728, 2.5241, -0.4103), taille = V(42.4357, 7.0483, 5.4974), pieces = {
		Corps = { centre = V(-0.0728, 2.5241, -0.4103), taille = V(42.4357, 7.0483, 5.4974) },
	} },
	GlacierLampe = { carte = "Glacier", paquet = 2, x = 913.979, centre = V(-0.1633, 6.0006, -1.1575), taille = V(5.0449, 12.9264, 6.8851), pieces = {
		Corps = { centre = V(-0.1633, 6.0006, -1.1575), taille = V(5.0449, 12.9264, 6.8851) },
		NeonC = { centre = V(0, 11.62, -3.4), taille = V(1.1, 0.16, 1.9) },
	} },
	GlacierBalise = { carte = "Glacier", paquet = 2, x = 925.697, centre = V(0.3019, 3.6082, 0.0045), taille = V(3.3227, 8.1237, 3.4702), pieces = {
		Corps = { centre = V(0.3019, 3.6082, 0.0045), taille = V(3.3227, 8.1237, 3.4702) },
		NeonA = { centre = V(0, 7, 0), taille = V(0.9, 0.9, 0.856) },
	} },
} :: { [string]: Modele }
