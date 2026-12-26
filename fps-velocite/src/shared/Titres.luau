--!strict
-- 🎖️ LES TITRES : de petits surnoms gagnés en jouant, affichés sous le nom à la présentation des duels.
-- Tout vient des statistiques déjà sauvegardées : un ancien joueur retrouve donc ceux qu'il a mérités.
-- Le titre porté est rangé avec l'équipement (`equipe.titre`) : un identifiant, "aucun", ou rien (= le plus rare).

local ArenesDuel = require(script.Parent.ArenesDuel)
local Economie = require(script.Parent.Economie)
local Rangs = require(script.Parent.Rangs)

local Titres = {}

export type Titre = { id: string, nom: string, rarete: string, stat: string, but: number, comment: string, ordre: number }

Titres.AUCUN = "aucun"

-- { identifiant, nom, rareté, statistique, but, comment l'avoir }
local BRUT: { { any } } = {
	{ "recrue", "Recrue", "Commun", "duels", 1, "Joue un duel" },
	{ "vainqueur", "Premier sang", "Commun", "duels_gagnes", 1, "Gagne un duel" },
	{ "acrobate", "Acrobate", "Commun", "saut_mural", 150, "Fais des sauts muraux" },
	{ "curieux", "Chasseur de coffres", "Commun", "coffres", 15, "Ouvre des coffres" },
	{ "duelliste", "Duelliste", "Rare", "duels_gagnes", 15, "Gagne des duels" },
	{ "equipier", "Bon équipier", "Rare", "gagnes_2V2", 10, "Gagne des 2V2" },
	{ "pulsar", "Main sûre", "Rare", "elims_Pulsar", 100, "Élimine au Pulsar" },
	{ "eventail", "Porte à porte", "Rare", "elims_Eventail", 100, "Élimine à l'Éventail" },
	{ "comete", "Artificier", "Rare", "elims_Comete", 100, "Élimine à la Comète" },
	{ "aiguille", "Œil de lynx", "Rare", "elims_Aiguille", 100, "Élimine à l'Aiguille" },
	{ "folie", "Grain de folie", "Rare", "gagnes_Folie", 3, "Gagne la Folie du jour" },
	{ "serie5", "En feu", "Épique", "meilleure_serie_duels", 5, "Gagne des duels d'affilée" },
	{ "champion", "Champion", "Épique", "coupes", 1, "Gagne la Coupe" },
	{ "fantome", "Fantôme", "Épique", "manches_parfaites", 30, "Gagne des manches sans être touché" },
	{ "arenes", "Globe-trotteur", "Épique", "arenes_gagnees", #ArenesDuel.ORDRE, "Gagne dans chaque arène de duel" },
	{ "tetes", "Chirurgien", "Épique", "tetes", 150, "Élimine d'un tir dans la tête" },
	{ "faucon", "Faucon", "Épique", "elims_air", 100, "Élimine en étant en l'air" },
	{ "courant", "Courant d'air", "Épique", "elims_style", 150, "Élimine en plein enchaînement" },
	{ "folie20", "Complètement fou", "Épique", "gagnes_Folie", 20, "Gagne la Folie du jour" },
	{ "gladiateur", "Gladiateur", "Légendaire", "duels_gagnes", 75, "Gagne des duels" },
	{ "vitrine", "Vitrine pleine", "Légendaire", "coupes", 15, "Gagne des Coupes" },
	{ "diamant", "Taillé dans le diamant", "Légendaire", "record_trophees", 5, "Atteins le rang Diamant" },
	{ "serie10", "Intouchable", "Mythique", "meilleure_serie_duels", 10, "Gagne des duels d'affilée" },
	{ "maitre", "Maître d'armes", "Mythique", "record_trophees", 6, "Atteins le rang Maître" },
	{ "createur", "A battu le créateur", "Mythique", "bat_createur", 1, "Bats le créateur du jeu en duel" },
	{ "legende", "Légende", "Ultime", "duels_gagnes", 250, "Gagne des duels" },
	{ "velocite", "Plus vite que son ombre", "Ultime", "record_trophees", 7, "Atteins le rang Hookshot" },
}

local liste: { Titre } = {}
local parId: { [string]: Titre } = {}
for i, b in BRUT do
	local but = if b[4] == "record_trophees" then Rangs.liste[b[5]].mini else b[5]
	local t: Titre = { id = b[1], nom = b[2], rarete = b[3], stat = b[4], but = but, comment = b[6], ordre = i }
	liste[i] = t
	parId[t.id] = t
end
Titres.liste = liste

-- le propriétaire du jeu peut porter tous les titres (server/Profil.luau) ; jamais sauvegardé
Titres.TOUT = "tout_debloque"

function Titres.titre(id: any): Titre?
	return if typeof(id) == "string" then parId[id] else nil
end

function Titres.couleur(t: Titre): Color3
	return Economie.rarete(t.rarete).couleur:Lerp(Color3.new(1, 1, 1), 0.35)
end

function Titres.gagne(t: Titre, stats: { [string]: number }): boolean
	return stats[Titres.TOUT] == 1 or (stats[t.stat] or 0) >= t.but
end

-- Celui qu'on voit : le titre choisi s'il est mérité, sinon le plus rare qu'on ait
function Titres.porte(stats: { [string]: number }, choix: string?): Titre?
	if choix == Titres.AUCUN then
		return nil
	end
	local choisi = Titres.titre(choix)
	if choisi and Titres.gagne(choisi, stats) then
		return choisi
	end
	for i = #liste, 1, -1 do
		if (stats[liste[i].stat] or 0) >= liste[i].but then
			return liste[i]
		end
	end
	return nil
end

return Titres
