--!strict
-- ⚠️ FICHIER GÉNÉRÉ par blender/generer_armes.py (--exporter-paquets) — ne pas modifier à la main.
-- Les lunettes en rectangle (dans VelociteSkins5.glb) : elles remplacent les pièces d'origine du même nom.
export type Piece = { nom: string, taille: Vector3, centre: Vector3 }
local viseurs: { [string]: { [string]: Piece } } = {
	Pulsar = {
		Corps = { nom = "Pulsar_CorpsLarge", taille = Vector3.new(0.4944, 1.2762, 3.9831), centre = Vector3.new(0.0674, 0.2331, -0.6705) },
		Verre = { nom = "Pulsar_VerreLarge", taille = Vector3.new(0.451, 0.5731, 2.0966), centre = Vector3.new(0.0616, 0.5495, -0.8349) },
	},
	Eventail = {
		Corps = { nom = "Eventail_CorpsLarge", taille = Vector3.new(0.5088, 1.2635, 3.8181), centre = Vector3.new(-0.0096, 0.2494, -0.5879) },
		Verre = { nom = "Eventail_VerreLarge", taille = Vector3.new(0.3344, 0.4664, 0.4763), centre = Vector3.new(0.0352, 0.6083, -0.0963) },
	},
}

return viseurs
