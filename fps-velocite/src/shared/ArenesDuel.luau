--!strict
-- ⚔️ LES ARÈNES DE DUEL : petites, symétriques, faites pour courir sur les murs et se croiser en l'air.
-- Ici : leur nom et leurs couleurs. Leur construction est dans server/CartesDuel.

local ArenesDuel = {}

-- `theme` : la grande carte dont elle reprend la lumière et les décors ; `contour` : couleur du contour
-- des adversaires, choisie pour ne jamais se confondre avec le décor
export type Arene = { id: string, nom: string, description: string, theme: string, accent: Color3, contour: Color3 }

local rgb = Color3.fromRGB

ArenesDuel.ORDRE = { "Ruelle", "Terrasse", "Fournaise", "Sas", "Sanctuaire", "Crevasse", "Anneau", "Atrium", "Rebond", "Dedale", "Fonderie", "Arche" }

-- Les dernières arrivées : le menu leur met l'étiquette « NOUVEAU » jusqu'à cette date
ArenesDuel.NOUVELLES = { Fonderie = true, Arche = true } :: { [string]: boolean }
ArenesDuel.FIN_NOUVELLES = 1_799_971_200 -- le 15 janvier 2027

function ArenesDuel.nouvelle(id: string): boolean
	return ArenesDuel.NOUVELLES[id] == true and os.time() < ArenesDuel.FIN_NOUVELLES
end

-- 🗺️ Le tour des arènes : la statistique qui retient qu'on a déjà gagné dans une arène, et combien le sont
function ArenesDuel.stat(id: string): string
	return "arene_" .. id
end

function ArenesDuel.gagnees(stats: { [string]: number }): number
	local n = 0
	for _, id in ArenesDuel.ORDRE do
		if (stats[ArenesDuel.stat(id)] or 0) > 0 then
			n += 1
		end
	end
	return n
end

ArenesDuel.liste = {
	Ruelle = { id = "Ruelle", nom = "Ruelle néon", theme = "Neon", accent = rgb(0, 225, 255), contour = rgb(255, 236, 40), description = "Deux immeubles, une passerelle, des murs partout. Celui qui court le plus haut gagne." },
	Terrasse = { id = "Terrasse", nom = "Terrasse", theme = "Toits", accent = rgb(255, 132, 60), contour = rgb(120, 255, 40), description = "Deux toits face à face, une rue entre les deux. Traverse par le mur ou par en bas." },
	Fournaise = { id = "Fournaise", nom = "Fournaise", theme = "Forge", accent = rgb(255, 110, 20), contour = rgb(40, 235, 255), description = "Une enclume au centre, des colonnes de basalte autour. On s'y tourne autour." },
	Sas = { id = "Sas", nom = "Sas 7", theme = "Orbite", accent = rgb(90, 190, 255), contour = rgb(255, 48, 60), description = "Un quai de chargement dans l'espace. Des conteneurs à escalader, deux coursives." },
	Sanctuaire = { id = "Sanctuaire", nom = "Sanctuaire", theme = "Temple", accent = rgb(60, 230, 160), contour = rgb(255, 40, 90), description = "Une pyramide, le soin au sommet. Qui osera monter le chercher ?" },
	Crevasse = { id = "Crevasse", nom = "Crevasse", theme = "Glacier", accent = rgb(150, 215, 255), contour = rgb(255, 34, 60), description = "Un couloir de glace étroit et profond. Tout se joue sur les parois." },
	Anneau = { id = "Anneau", nom = "L'Anneau", theme = "Orbite", accent = rgb(176, 96, 255), contour = rgb(255, 214, 40), description = "Une centrifugeuse. Cours sur le mur sans jamais t'arrêter : il n'a pas de fin." },
	Atrium = { id = "Atrium", nom = "Atrium", theme = "Neon", accent = rgb(255, 176, 70), contour = rgb(70, 255, 225), description = "Trois étages de balcons. Petit au sol, immense en hauteur : regarde en l'air." },
	Rebond = { id = "Rebond", nom = "Rebond", theme = "Toits", accent = rgb(255, 80, 170), contour = rgb(120, 255, 40), description = "Des trampolines partout, une piste ronde au milieu. Ici, on se bat en l'air." },
	Dedale = { id = "Dedale", nom = "Dédale", theme = "Temple", accent = rgb(255, 196, 70), contour = rgb(255, 40, 90), description = "Un labyrinthe. Surprends-le au coin d'un mur, ou cours dessus pour le trouver." },
	Fonderie = { id = "Fonderie", nom = "Fonderie", theme = "Forge", accent = rgb(255, 190, 64), contour = rgb(40, 235, 255), description = "Un pont entre deux galeries, le soin au milieu. Passe dessus, ou à couvert dessous." },
	Arche = { id = "Arche", nom = "L'Arche", theme = "Glacier", accent = rgb(90, 220, 255), contour = rgb(255, 34, 60), description = "Une arche de glace géante. Glisse dessous, ou monte dessus pour tout voir." },
} :: { [string]: Arene }

return ArenesDuel
