--!strict
-- 🏗️ LES DÉCORS 3D DES CARTES : la liste des modèles de blender/export/VelociteDecors.glb.
-- Fichier généré par blender/generer_decors.py : ne pas modifier à la main.

local V = Vector3.new

export type Piece = { centre: Vector3, taille: Vector3 }
export type Modele = { carte: string, x: number, centre: Vector3, taille: Vector3, pieces: { [string]: Piece } }

return {
	Trampoline = { carte = "Commun", x = 8, centre = V(0, -0.105, 0), taille = V(8, 0.79, 8), pieces = {
		Corps = { centre = V(0, -0.105, 0), taille = V(8, 0.79, 8) },
		NeonA = { centre = V(0, 0.215, 0), taille = V(5.2, 0.15, 5.2) },
	} },
	PointGrappin = { carte = "Commun", x = 22.27, centre = V(0, 1.85, 0), taille = V(4.54, 6.9, 4.54), pieces = {
		Corps = { centre = V(0, 1.85, 0), taille = V(3.7, 6.9, 3.58) },
		NeonA = { centre = V(0, 0, 0), taille = V(4.54, 2.1, 4.54) },
	} },
	Soin = { carte = "Commun", x = 34.24, centre = V(0, 0, 0), taille = V(3.4, 3.4, 1), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(3.4, 3.4, 1) },
		NeonA = { centre = V(0, 0, 0), taille = V(2.5, 2.5, 0.7) },
	} },
	SoinSocle = { carte = "Commun", x = 46.34, centre = V(0, 0.06, 0), taille = V(4.8, 0.72, 4.8), pieces = {
		Corps = { centre = V(0, 0.06, 0), taille = V(4.8, 0.72, 4.8) },
		NeonA = { centre = V(0, 0.24, 0), taille = V(3.7, 0.12, 3.7) },
	} },
	Apparition = { carte = "Commun", x = 60.74, centre = V(0, 0.025, 0), taille = V(8, 0.45, 8.2), pieces = {
		Corps = { centre = V(0, 0.015, 0), taille = V(8, 0.43, 8.2) },
		NeonA = { centre = V(0, 0.195, 0), taille = V(6.82, 0.11, 6.82) },
	} },
	NeonSol = { carte = "Neon", x = 20, centre = V(0, 0, 0), taille = V(32, 0.1, 32), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32, 0.1, 32) },
	} },
	NeonMur = { carte = "Neon", x = 60.15, centre = V(0, 0, 0), taille = V(32.3, 24, 3), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(32.3, 24, 3) },
		NeonA = { centre = V(0, -0.35, -0), taille = V(28.6, 0.42, 2.36) },
		NeonB = { centre = V(0, 0.025, 0), taille = V(30.65, 21.05, 2.9) },
	} },
	NeonPilier = { carte = "Neon", x = 87.5, centre = V(0, 0, 0), taille = V(6.4, 40, 6.4), pieces = {
		Corps = { centre = V(0, 0, 0), taille = V(6.4, 40, 6.4) },
		NeonA = { centre = V(0, 0, -0), taille = V(5.7, 29.2, 5.7) },
		NeonB = { centre = V(0, 0, 0), taille = V(0.5, 29.2, 5.32) },
	} },
	NeonBloc = { carte = "Neon", x = 106.87, centre = V(0, 0.015, -0), taille = V(16.34, 8.03, 16.34), pieces = {
		Corps = { centre = V(0, 0.015, -0), taille = V(16.34, 8.03, 16.34) },
		NeonA = { centre = V(0, 2.72, -0), taille = V(15, 0.3, 15.86) },
		NeonB = { centre = V(0, 2.72, 0), taille = V(15.86, 0.3, 15) },
		NeonC = { centre = V(0, 0.7, 0), taille = V(16.04, 0.92, 16.04) },
	} },
	NeonRampe = { carte = "Neon", x = 131.16, centre = V(0, 0.5633, 0.045), taille = V(16.24, 9.1266, 32.11), pieces = {
		Corps = { centre = V(0, 0.45, 0.045), taille = V(16.24, 8.9, 32.11) },
		NeonB = { centre = V(0, 1.135, -0.35), taille = V(15.4, 7.9832, 30.5543) },
		NeonC = { centre = V(0, 0.058, -0.64), taille = V(13.2, 7.67, 30.6) },
	} },
	NeonPlateforme = { carte = "Neon", x = 155.37, centre = V(0, -0.52, -0), taille = V(16.18, 3.12, 16.18), pieces = {
		Corps = { centre = V(0, -0.48, 0), taille = V(16, 3.04, 16) },
		NeonA = { centre = V(0, -0.065, 0), taille = V(14.8, 2.13, 14.8) },
		NeonB = { centre = V(0, -0.765, -0), taille = V(16.18, 2.63, 16.18) },
	} },
	NeonCaisse = { carte = "Neon", x = 174.61, centre = V(0, 0.02, 0), taille = V(6.3, 6.04, 6.3), pieces = {
		Corps = { centre = V(0, 0.02, 0), taille = V(6.3, 6.04, 6.3) },
		NeonA = { centre = V(0, 0.825, -0), taille = V(5.86, 0.99, 5.86) },
	} },
	NeonBarriere = { carte = "Neon", x = 193.86, centre = V(0, -0.02, 0), taille = V(16.2, 3.96, 2.05), pieces = {
		Corps = { centre = V(0, -0.02, 0), taille = V(16.2, 3.96, 2.05) },
		NeonA = { centre = V(0, 1, -0), taille = V(14.2, 0.24, 1.34) },
	} },
	NeonFacadeA = { carte = "Neon", x = 219.96, centre = V(0, 5, 0.43), taille = V(20, 10, 1.46), pieces = {
		Corps = { centre = V(0, 5, 0.43), taille = V(20, 10, 1.46) },
		NeonA = { centre = V(0, 9.05, 0.4), taille = V(18.2, 0.3, 0.16) },
		NeonB = { centre = V(2.4, 1.9, 0.46), taille = V(3.2, 0.26, 0.14) },
		NeonC = { centre = V(0, 6.6, 0.46), taille = V(15.6, 3, 0.12) },
	} },
	NeonFacadeB = { carte = "Neon", x = 247.96, centre = V(0, 5, 0.3081), taille = V(20, 10, 1.2162), pieces = {
		Corps = { centre = V(0, 5, 0.3081), taille = V(20, 10, 1.2162) },
		NeonB = { centre = V(0, 4.75, 0.45), taille = V(18.2, 0.34, 0.16) },
		NeonC = { centre = V(0, 7, 0.52), taille = V(16.5, 2.1, 0.12) },
	} },
	NeonFacadeC = { carte = "Neon", x = 275.96, centre = V(0, 5, 0.71), taille = V(20, 10, 2.02), pieces = {
		Corps = { centre = V(0, 5, 0.65), taille = V(20, 10, 1.9) },
		NeonA = { centre = V(-4.6, 7.7584, 1.1325), taille = V(9.4, 2.5569, 1.175) },
		NeonB = { centre = V(4.3523, 4.5979, 0.62), taille = V(6.0802, 8.7958, 0.2) },
		NeonC = { centre = V(0.225, 3, 0.81), taille = V(17.05, 4.4, 0.52) },
	} },
	NeonCadre = { carte = "Neon", x = 314.41, centre = V(0, 8.425, 0), taille = V(40.9, 17.45, 3.9), pieces = {
		Corps = { centre = V(0, 8.425, 0), taille = V(40.9, 17.45, 3.9) },
		NeonB = { centre = V(0, 9.15, -0), taille = V(36.9957, 13.2672, 1.92) },
	} },
	NeonArtDragon = { carte = "Neon", x = 356.69, centre = V(0.5426, 0.446, 0), taille = V(28.7442, 14.068, 0.2), pieces = {
		NeonA = { centre = V(0.0698, -0.1296, 0), taille = V(27.7986, 12.9168, 0.2) },
		NeonB = { centre = V(2.5292, 0.6791, 0), taille = V(24.7711, 13.6017, 0.2) },
	} },
	NeonOni = { carte = "Neon", x = 384.705, centre = V(0, 0.8129, 0.6614), taille = V(10.201, 11.7998, 3.2486), pieces = {
		NeonA = { centre = V(0, 0.8129, 0.6614), taille = V(10.201, 11.7998, 3.2486) },
		NeonB = { centre = V(0, -1.208, 1.5008), taille = V(5.1941, 4.9282, 0.4759) },
	} },
	NeonArtOni = { carte = "Neon", x = 411.986, centre = V(0, 0.8929, 0), taille = V(28.3606, 13.1769, 0.2357), pieces = {
		NeonA = { centre = V(0, 0.8929, 0), taille = V(11.3668, 13.1769, 0.2357) },
		NeonB = { centre = V(0, -0.2221, 0), taille = V(28.3606, 7.766, 0.2) },
	} },
	NeonArtTitre = { carte = "Neon", x = 446.743, centre = V(0.3762, 0.2501, 0), taille = V(25.9076, 12.6001, 0.24), pieces = {
		NeonA = { centre = V(1.757, 0.4031, 0), taille = V(14.23, 12.2941, 0.24) },
		NeonB = { centre = V(0.3762, -0.16, 0), taille = V(25.9076, 11.78, 0.2) },
	} },
	NeonArtFleches = { carte = "Neon", x = 481.066, centre = V(0.5457, 0, 0), taille = V(27.0769, 9.2507, 0.22), pieces = {
		NeonA = { centre = V(-6.1, -2.8, 0), taille = V(13, 1.48, 0.2) },
		NeonB = { centre = V(0.5457, 0, 0), taille = V(27.0769, 9.2507, 0.22) },
	} },
	NeonEnseigne = { carte = "Neon", x = 505.731, centre = V(0, 0, 0.77), taille = V(5.162, 17, 2.14), pieces = {
		Corps = { centre = V(0, 0, 0.675), taille = V(5, 17, 1.95) },
		NeonA = { centre = V(0, 0, 1.7), taille = V(5.162, 16.83, 0.24) },
		NeonB = { centre = V(0.0228, -0.6187, 1.73), taille = V(3.0455, 13.7626, 0.22) },
	} },
	NeonTorii = { carte = "Neon", x = 529.737, centre = V(0, 10.3666, 0), taille = V(26.8502, 20.8588, 2.9248), pieces = {
		Corps = { centre = V(0, 10.2186, 0), taille = V(26.8, 20.5628, 2.9248) },
		NeonA = { centre = V(0, 8.5955, 0), taille = V(19.5806, 14.4981, 2.5) },
		NeonB = { centre = V(0, 19.718, 0), taille = V(26.8502, 2.156, 2.2) },
	} },
	NeonSocle = { carte = "Neon", x = 561.863, centre = V(0, 13.5, 0), taille = V(21.4, 27, 22.1), pieces = {
		Corps = { centre = V(0, 13.5, 0), taille = V(21.4, 27, 22.1) },
		NeonA = { centre = V(0, 13.425, 0), taille = V(17, 25.65, 17) },
		NeonB = { centre = V(0, 12.985, 0), taille = V(19.7, 24.77, 19.7) },
	} },
	NeonVoiture = { carte = "Neon", x = 583.463, centre = V(0, 2.24, -0.025), taille = V(5.8, 4.48, 12.35), pieces = {
		Corps = { centre = V(0, 2.24, -0.025), taille = V(5.8, 4.48, 12.35) },
		NeonA = { centre = V(0, 1.445, 1.04), taille = V(5.58, 1.73, 10.08) },
		NeonB = { centre = V(0, 1.27, 0), taille = V(5.68, 1.96, 11.2027) },
		NeonC = { centre = V(0, 1.7, -5.9), taille = V(4.5, 0.24, 0.3) },
	} },
	NeonVolante = { carte = "Neon", x = 597.863, centre = V(0, 0.495, -0.2), taille = V(7, 2.81, 10.8), pieces = {
		Corps = { centre = V(0, 0.55, -0.2), taille = V(7, 2.7, 10.8) },
		NeonA = { centre = V(0, 0.4, 5.05), taille = V(3.2, 0.2, 0.2) },
		NeonB = { centre = V(0, -0.195, -0.2494), taille = V(6.44, 1.43, 7.9027) },
		NeonC = { centre = V(0, 0.1, -5), taille = V(3.3, 0.2, 0.2) },
	} },
	NeonLampadaire = { carte = "Neon", x = 613.663, centre = V(0, 6.65, 0), taille = V(8.6, 13.3, 1.5), pieces = {
		Corps = { centre = V(0, 6.65, 0), taille = V(8.6, 13.3, 1.5) },
		NeonA = { centre = V(0, 6.2, 0.4), taille = V(0.16, 8.6, 0.16) },
		NeonB = { centre = V(0, 10.736, 0.16), taille = V(8.2, 4.388, 1.02) },
	} },
	NeonPile = { carte = "Neon", x = 631.363, centre = V(0, 10, 0), taille = V(10.8, 20, 5.2), pieces = {
		Corps = { centre = V(0, 10, 0), taille = V(10.8, 20, 5.2) },
		NeonA = { centre = V(0, 9, 0), taille = V(3.84, 11, 0.36) },
		NeonB = { centre = V(0, 9, 0), taille = V(0.36, 11, 3.84) },
	} },
	NeonRoute = { carte = "Neon", x = 657.513, centre = V(0, -0.675, 0), taille = V(25.5, 2.95, 15), pieces = {
		Corps = { centre = V(0, -0.75, 0), taille = V(25.5, 2.8, 15) },
		NeonA = { centre = V(0, 0.1, 0), taille = V(25.5, 0.24, 14.92) },
		NeonB = { centre = V(0, 0.72, 0), taille = V(25.5, 0.16, 14.2) },
	} },
	NeonTourA = { carte = "Neon", x = 697.133, centre = V(0, 75.3, 0), taille = V(37.74, 150.6, 37.74), pieces = {
		Corps = { centre = V(0, 75, 0), taille = V(35.6, 150, 35.6) },
		NeonA = { centre = V(0, 77.75, 0), taille = V(35.6, 145.7, 31.6) },
		NeonB = { centre = V(0, 59.89, 0), taille = V(31.6, 109.98, 35.6) },
		NeonC = { centre = V(0, 57.5, 0), taille = V(37.74, 109.2, 37.74) },
	} },
	NeonTourB = { carte = "Neon", x = 742.873, centre = V(0, 71, 0), taille = V(37.74, 142, 37.74), pieces = {
		Corps = { centre = V(0, 71, 0), taille = V(35.6, 142, 35.6) },
		NeonA = { centre = V(0, 60.42, 0), taille = V(35.6, 114.4, 31.6) },
		NeonB = { centre = V(0, 62.86, 0), taille = V(31.6, 119.28, 35.6) },
		NeonC = { centre = V(0, 57.5, 0), taille = V(37.74, 109.2, 37.74) },
	} },
	NeonToiture = { carte = "Neon", x = 775.743, centre = V(0, 2.93, 0), taille = V(12, 5.86, 8), pieces = {
		Corps = { centre = V(0, 2.93, 0), taille = V(12, 5.86, 8) },
		NeonB = { centre = V(0, 3.4, -0), taille = V(10.4, 0.24, 7.24) },
	} },
} :: { [string]: Modele }
