-- 🎤 LES CASTINGS (les « œufs » du jeu)
-- Chaque casting coûte de l'argent et fait apparaître un artiste au hasard.
-- `chances` : plus le nombre est grand, plus l'artiste est fréquent (en %).
-- Un casting apparaît sur ton terrain quand tu achètes le bâtiment `debloquePar`
-- (et, si `rebirthsRequis` est indiqué, seulement après ce nombre de rebirths).

export type Casting = {
	id: string,
	nom: string,
	prix: number,
	revenuDeBase: number, -- Revenu par seconde d'un artiste « Commun » de ce casting.
	debloquePar: string,
	rebirthsRequis: number?,
	chances: { { artiste: string, chance: number } },
}

local Castings: { Casting } = {
	{
		id = "quartier",
		nom = "Casting de quartier",
		prix = 40,
		revenuDeBase = 0.5,
		debloquePar = "garage",
		chances = {
			{ artiste = "kevin_du_metro", chance = 50 },
			{ artiste = "lulu_karaoke", chance = 30 },
			{ artiste = "tonton_accordeon", chance = 15 },
			{ artiste = "mc_pigeon", chance = 5 },
		},
	},
	{
		id = "bars",
		nom = "Casting des bars",
		prix = 800,
		revenuDeBase = 4,
		debloquePar = "studio",
		chances = {
			{ artiste = "dj_baguette", chance = 45 },
			{ artiste = "sonia_slam", chance = 30 },
			{ artiste = "rocco_turbo", chance = 17 },
			{ artiste = "lila_neon", chance = 7 },
			{ artiste = "mamie_metal", chance = 1 },
		},
	},
	{
		id = "national",
		nom = "Casting national",
		prix = 15000,
		revenuDeBase = 30,
		debloquePar = "bureaux",
		chances = {
			{ artiste = "yung_tornado", chance = 45 },
			{ artiste = "freres_grelot", chance = 30 },
			{ artiste = "kassandra_vortex", chance = 17 },
			{ artiste = "captain_bass", chance = 7 },
			{ artiste = "zephyr", chance = 1 },
		},
	},
	{
		id = "international",
		nom = "Casting international",
		prix = 300000,
		revenuDeBase = 220,
		debloquePar = "usine",
		chances = {
			{ artiste = "nova_kid", chance = 45 },
			{ artiste = "lady_turquoise", chance = 30 },
			{ artiste = "big_mango", chance = 17 },
			{ artiste = "dj_comete", chance = 7 },
			{ artiste = "diva_galaxia", chance = 1 },
		},
	},
	{
		id = "legendes",
		nom = "Casting des légendes",
		prix = 6000000,
		revenuDeBase = 1600,
		debloquePar = "tour",
		chances = {
			{ artiste = "max_volume", chance = 50 },
			{ artiste = "electra_prime", chance = 30 },
			{ artiste = "roi_du_synthe", chance = 15 },
			{ artiste = "orchestre_cosmique", chance = 4.5 },
			{ artiste = "echo_eternel", chance = 0.5 },
		},
	},
	{
		-- 🌌 Réservé aux joueurs qui ont fait au moins 1 rebirth.
		id = "cosmique",
		nom = "Casting cosmique",
		prix = 100000000,
		revenuDeBase = 4000, -- Équilibré par simulation : plus fort, les rebirths devenaient trop rapides.
		debloquePar = "jet",
		rebirthsRequis = 1,
		chances = {
			{ artiste = "astro_lou", chance = 50 },
			{ artiste = "jumelles_comete", chance = 30 },
			{ artiste = "reine_nebula", chance = 15 },
			{ artiste = "dj_trou_noir", chance = 4.5 },
			{ artiste = "big_bang", chance = 0.5 },
		},
	},
	{
		-- 🏛️ Réservé aux joueurs qui ont fait au moins 3 rebirths : de quoi viser plus haut en fin de jeu.
		id = "pantheon",
		nom = "Casting du Panthéon",
		prix = 2000000000,
		revenuDeBase = 12000, -- Choisi par simulation : rend les rebirths 5, 6, 7… moins longs, sans toucher au début.
		debloquePar = "statue",
		rebirthsRequis = 3,
		chances = {
			{ artiste = "freres_fanfare", chance = 45 },
			{ artiste = "diva_diamant", chance = 30 },
			{ artiste = "maestro_lumiere", chance = 18 },
			{ artiste = "roi_du_groove", chance = 6 },
			{ artiste = "apollo_platine", chance = 1 },
		},
	},
}

return Castings
