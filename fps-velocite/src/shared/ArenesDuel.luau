--!strict
-- ⚔️ LES ARÈNES DE DUEL : petites, symétriques, faites pour courir sur les murs et se croiser en l'air.
-- Ici : leur nom et leurs couleurs. Leur construction est dans server/CartesDuel.

local ArenesDuel = {}

-- `theme` : la grande carte dont elle reprend la lumière et les décors ; `contour` : couleur du contour
-- des adversaires, choisie pour ne jamais se confondre avec le décor
export type Arene = { id: string, nom: string, description: string, theme: string, accent: Color3, contour: Color3 }

local rgb = Color3.fromRGB

ArenesDuel.ORDRE = { "Ruelle", "Terrasse", "Fournaise", "Sas", "Sanctuaire", "Crevasse" }

ArenesDuel.liste = {
	Ruelle = { id = "Ruelle", nom = "Ruelle néon", theme = "Neon", accent = rgb(0, 225, 255), contour = rgb(255, 236, 40), description = "Deux immeubles, une passerelle, des murs partout. Celui qui court le plus haut gagne." },
	Terrasse = { id = "Terrasse", nom = "Terrasse", theme = "Toits", accent = rgb(255, 132, 60), contour = rgb(120, 255, 40), description = "Deux toits face à face, une rue entre les deux. Traverse par le mur ou par en bas." },
	Fournaise = { id = "Fournaise", nom = "Fournaise", theme = "Forge", accent = rgb(255, 110, 20), contour = rgb(40, 235, 255), description = "Une enclume au centre, des colonnes de basalte autour. On s'y tourne autour." },
	Sas = { id = "Sas", nom = "Sas 7", theme = "Orbite", accent = rgb(90, 190, 255), contour = rgb(255, 48, 60), description = "Un quai de chargement dans l'espace. Des conteneurs à escalader, deux coursives." },
	Sanctuaire = { id = "Sanctuaire", nom = "Sanctuaire", theme = "Temple", accent = rgb(60, 230, 160), contour = rgb(255, 40, 90), description = "Une pyramide, le soin au sommet. Qui osera monter le chercher ?" },
	Crevasse = { id = "Crevasse", nom = "Crevasse", theme = "Glacier", accent = rgb(150, 215, 255), contour = rgb(255, 34, 60), description = "Un couloir de glace étroit et profond. Tout se joue sur les parois." },
} :: { [string]: Arene }

return ArenesDuel
