--!strict
-- 📶 LES REMOTEEVENTS (messages entre le serveur et les joueurs), déjà typés.
-- Ils sont créés par Rojo (voir default.project.json, ReplicatedStorage > Remotes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local dossier = ReplicatedStorage:WaitForChild("Remotes")

local function remote(nom: string): RemoteEvent
	return dossier:WaitForChild(nom) :: RemoteEvent
end

return {
	ChangerArme = remote("ChangerArme"), -- joueur → serveur : arme choisie
	Tirer = remote("Tirer"), -- joueur → serveur : un tir
	Recharger = remote("Recharger"), -- joueur → serveur
	Munitions = remote("Munitions"), -- serveur → joueur : correction des munitions
	EffetTir = remote("EffetTir"), -- serveur → tous : traînées des tirs
	Touche = remote("Touche"), -- serveur → tireur : marqueur de touche
	Degats = remote("Degats"), -- serveur → victime : d'où viennent les dégâts
	Souffle = remote("Souffle"), -- serveur → joueur : souffle d'une explosion
	Explosion = remote("Explosion"), -- serveur → tous : effet d'explosion
	Grappin = remote("Grappin"), -- joueur → serveur : grappin lancé / lâché
	GrappinAutre = remote("GrappinAutre"), -- serveur → autres : grappin d'un joueur
	Elimination = remote("Elimination"), -- serveur → tous : fil des éliminations
	Mouvement = remote("Mouvement"), -- joueur → serveur : saut, dash, glissade… (pour les sons)
	MouvementAutre = remote("MouvementAutre"), -- serveur → autres : le mouvement d'un joueur
	Rejoindre = remote("Rejoindre"), -- joueur → serveur : « JOUER » dans le menu
	ChoisirSkin = remote("ChoisirSkin"), -- joueur → serveur : skin choisi pour une arme
	Profil = remote("Profil"), -- serveur → joueur : objets, coffres, stats… (et joueur → serveur : « renvoie-le »)
	Gain = remote("Gain"), -- serveur → joueur : Éclats gagnés, niveau, défi réussi
	Vote = remote("Vote"), -- joueur → serveur : carte choisie pour la prochaine partie
	Bilan = remote("Bilan"), -- serveur → joueur : résumé de la partie terminée
	Entrainement = remote("Entrainement"), -- joueur ↔ serveur : entrer, quitter, temps des parcours
	Duel = remote("Duel"), -- joueur ↔ serveur : chercher un duel, défier, résultat
	Signal = remote("Signal"), -- joueur → serveur → son équipe : un ennemi ou un endroit montré (2V2)
	Live = remote("Live"), -- le créateur allume son mode live ; joueur → serveur : aller sur son serveur
	Boutique = dossier:WaitForChild("Boutique") :: RemoteFunction, -- joueur → serveur : acheter, ouvrir, équiper…
}
