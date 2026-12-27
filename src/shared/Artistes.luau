-- 🎵 LE CATALOGUE DES ARTISTES
-- Tous les artistes sont inventés : ce sont les personnages de TON jeu.
-- Le revenu de chaque artiste est calculé automatiquement :
--   revenu du casting × multiplicateur de la rareté.

local Raretes = require(script.Parent:WaitForChild("Raretes"))
local Castings = require(script.Parent:WaitForChild("Castings"))

export type Artiste = {
	id: string,
	nom: string,
	rarete: string, -- Clé dans Raretes (Commun, PeuCommun, Rare…)
	style: string, -- Juste pour l'affichage.
	couleur: Color3, -- Couleur de la figurine qui te suit.
	instrument: string, -- guitare, micro, platines, accordeon, clavier ou violon.
	revenu: number, -- Calculé plus bas.
	casting: string, -- Calculé plus bas.
}

local liste = {
	-- Casting de quartier
	{ id = "kevin_du_metro", nom = "Kevin du Métro", rarete = "Commun", style = "Guitare de rue", couleur = Color3.fromRGB(150, 110, 80), instrument = "guitare" },
	{ id = "lulu_karaoke", nom = "Lulu Karaoké", rarete = "Commun", style = "Karaoké", couleur = Color3.fromRGB(255, 150, 200), instrument = "micro" },
	{ id = "tonton_accordeon", nom = "Tonton Accordéon", rarete = "PeuCommun", style = "Musette", couleur = Color3.fromRGB(200, 60, 60), instrument = "accordeon" },
	{ id = "mc_pigeon", nom = "MC Pigeon", rarete = "Rare", style = "Rap", couleur = Color3.fromRGB(130, 130, 160), instrument = "micro" },

	-- Casting des bars
	{ id = "dj_baguette", nom = "DJ Baguette", rarete = "Commun", style = "Électro", couleur = Color3.fromRGB(230, 180, 90), instrument = "platines" },
	{ id = "sonia_slam", nom = "Sonia Slam", rarete = "Commun", style = "Slam", couleur = Color3.fromRGB(120, 200, 180), instrument = "micro" },
	{ id = "rocco_turbo", nom = "Rocco Turbo", rarete = "PeuCommun", style = "Rock", couleur = Color3.fromRGB(40, 40, 40), instrument = "guitare" },
	{ id = "lila_neon", nom = "Lila Néon", rarete = "Rare", style = "Pop", couleur = Color3.fromRGB(255, 80, 220), instrument = "micro" },
	{ id = "mamie_metal", nom = "Mamie Métal", rarete = "Epique", style = "Métal", couleur = Color3.fromRGB(90, 0, 0), instrument = "guitare" },

	-- Casting national
	{ id = "yung_tornado", nom = "Yung Tornado", rarete = "Commun", style = "Trap", couleur = Color3.fromRGB(100, 160, 255), instrument = "micro" },
	{ id = "freres_grelot", nom = "Les Frères Grelot", rarete = "PeuCommun", style = "Folk", couleur = Color3.fromRGB(110, 170, 70), instrument = "guitare" },
	{ id = "kassandra_vortex", nom = "Kassandra Vortex", rarete = "Rare", style = "R&B", couleur = Color3.fromRGB(150, 60, 200), instrument = "micro" },
	{ id = "captain_bass", nom = "Captain Bass", rarete = "Epique", style = "Dubstep", couleur = Color3.fromRGB(0, 220, 255), instrument = "platines" },
	{ id = "zephyr", nom = "Zéphyr", rarete = "Legendaire", style = "Chanson", couleur = Color3.fromRGB(240, 240, 255), instrument = "guitare" },

	-- Casting international
	{ id = "nova_kid", nom = "Nova Kid", rarete = "Commun", style = "Hyperpop", couleur = Color3.fromRGB(255, 120, 60), instrument = "clavier" },
	{ id = "lady_turquoise", nom = "Lady Turquoise", rarete = "PeuCommun", style = "Soul", couleur = Color3.fromRGB(64, 224, 208), instrument = "micro" },
	{ id = "big_mango", nom = "Big Mango", rarete = "Rare", style = "Reggae", couleur = Color3.fromRGB(255, 190, 30), instrument = "guitare" },
	{ id = "dj_comete", nom = "DJ Comète", rarete = "Epique", style = "House", couleur = Color3.fromRGB(80, 80, 255), instrument = "platines" },
	{ id = "diva_galaxia", nom = "Diva Galaxia", rarete = "Legendaire", style = "Opéra pop", couleur = Color3.fromRGB(200, 120, 255), instrument = "micro" },

	-- Casting des légendes
	{ id = "max_volume", nom = "Max Volume", rarete = "PeuCommun", style = "Stadium rock", couleur = Color3.fromRGB(220, 30, 30), instrument = "guitare" },
	{ id = "electra_prime", nom = "Électra Prime", rarete = "Rare", style = "Synthwave", couleur = Color3.fromRGB(255, 0, 200), instrument = "clavier" },
	{ id = "roi_du_synthe", nom = "Le Roi du Synthé", rarete = "Epique", style = "Synthé", couleur = Color3.fromRGB(255, 215, 0), instrument = "clavier" },
	{ id = "orchestre_cosmique", nom = "L'Orchestre Cosmique", rarete = "Legendaire", style = "Symphonique", couleur = Color3.fromRGB(20, 20, 80), instrument = "violon" },
	{ id = "echo_eternel", nom = "L'Écho Éternel", rarete = "Mythique", style = "???", couleur = Color3.fromRGB(255, 255, 255), instrument = "micro" },

	-- Casting cosmique (après un rebirth)
	{ id = "astro_lou", nom = "Astro Lou", rarete = "Commun", style = "Pop spatiale", couleur = Color3.fromRGB(180, 200, 255), instrument = "micro" },
	{ id = "jumelles_comete", nom = "Les Jumelles Comète", rarete = "PeuCommun", style = "Synthpop", couleur = Color3.fromRGB(255, 170, 90), instrument = "clavier" },
	{ id = "reine_nebula", nom = "Reine Nébula", rarete = "Epique", style = "Opéra cosmique", couleur = Color3.fromRGB(200, 80, 255), instrument = "micro" },
	{ id = "dj_trou_noir", nom = "DJ Trou Noir", rarete = "Legendaire", style = "Techno", couleur = Color3.fromRGB(20, 10, 40), instrument = "platines" },
	{ id = "big_bang", nom = "Big Bang", rarete = "Mythique", style = "Rock de l'univers", couleur = Color3.fromRGB(255, 240, 120), instrument = "guitare" },

	-- Casting du Panthéon (après 3 rebirths)
	{ id = "freres_fanfare", nom = "Les Frères Fanfare", rarete = "PeuCommun", style = "Fanfare", couleur = Color3.fromRGB(230, 60, 60), instrument = "accordeon" },
	{ id = "diva_diamant", nom = "Diva Diamant", rarete = "Rare", style = "Soul", couleur = Color3.fromRGB(150, 230, 255), instrument = "micro" },
	{ id = "maestro_lumiere", nom = "Maestro Lumière", rarete = "Epique", style = "Classique", couleur = Color3.fromRGB(255, 250, 220), instrument = "violon" },
	{ id = "roi_du_groove", nom = "Le Roi du Groove", rarete = "Legendaire", style = "Funk", couleur = Color3.fromRGB(255, 140, 0), instrument = "guitare" },
	{ id = "apollo_platine", nom = "Apollo Platine", rarete = "Mythique", style = "Pop absolue", couleur = Color3.fromRGB(220, 220, 235), instrument = "clavier" },
}

local Artistes: { [string]: Artiste } = {}

for _, infos in liste do
	Artistes[infos.id] = infos :: any
end

-- On calcule le revenu de chaque artiste à partir de son casting et de sa rareté.
for _, casting in Castings do
	for _, chance in casting.chances do
		local artiste = Artistes[chance.artiste]
		assert(artiste, "Artiste inconnu dans le casting " .. casting.id .. " : " .. chance.artiste)
		local rarete = Raretes[artiste.rarete]
		assert(rarete, "Rareté inconnue pour " .. artiste.id .. " : " .. artiste.rarete)
		artiste.casting = casting.id
		artiste.revenu = casting.revenuDeBase * rarete.multiplicateur
	end
end

for id, artiste in Artistes do
	assert(artiste.revenu, "L'artiste " .. id .. " n'est dans aucun casting")
end

return Artistes
