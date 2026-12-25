--!strict
-- 💡 LES CONSEILS DES PREMIERS DUELS : au début d'une manche, un geste que le joueur n'a encore jamais fait,
-- avec sa touche. Un seul à la fois, un autre à la manche suivante ; il disparaît dès que c'est fait, et plus rien après trois duels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local ProfilLocal = require(script.Parent.ProfilLocal)
local Reglages = require(script.Parent.Reglages)
local Sons = require(ReplicatedStorage.Shared.Sons)
local UI = require(script.Parent.UI)

local Conseils = {}

local DUELS = 3 -- pendant ses premiers duels
local ATTENTE, DUREE = 2.5, 8 -- secondes après le début de la manche, puis à l'écran

type Geste = { nom: string, touche: string, texte: string, doigt: boolean? } -- doigt : seulement sur téléphone et tablette
local GESTES: { Geste } = {
	{ nom = "grappin", touche = "grappin", texte = "Vise un mur et lance ton grappin : tu voles jusqu'à lui." },
	{ nom = "auto", touche = "auto", texte = "Appuie sur AUTO : l'arme tire toute seule quand tu vises un ennemi.", doigt = true },
	{ nom = "glisse", touche = "glisser", texte = "Cours puis glisse : tu vas plus vite et tu es dur à toucher." },
	{ nom = "double_saut", touche = "saut", texte = "Appuie encore en l'air pour sauter une deuxième fois." },
	{ nom = "dash", touche = "dash", texte = "Le dash te sort du danger, même en l'air." },
	{ nom = "saut_mural", touche = "saut", texte = "Saute contre un mur, puis encore : tu rebondis dessus." },
}

local AU_DOIGT: { [string]: string } = { -- ce qui change sur téléphone et tablette
	grappin = "Regarde un mur devant toi et lance ton grappin : tu t'envoles vers lui.",
	glisse = "Un petit appui en courant : tu vas plus vite et tu es dur à toucher.",
}

local faits: { [string]: boolean } = {}
local vus: { [string]: number } = {} -- combien de fois on a montré chaque geste
local montre: string? = nil
local jeton = 0

local _, racine = UI.ecran("ConseilsHookshot", 6)
local cadre = UI.panneau({ Size = UDim2.fromOffset(650, 58), Position = UDim2.new(0.5, 0, 0, 196), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.12, Visible = false }, racine)
local fond = UI.cadre({ Size = UDim2.fromOffset(130, 36), Position = UDim2.fromOffset(11, 11), BackgroundColor3 = UI.BLANC }, cadre)
UI.arrondi(fond)
local touche = UI.riche({ Size = UDim2.fromScale(1, 1), TextSize = 20, TextColor3 = UI.FOND, TextXAlignment = Enum.TextXAlignment.Center }, fond)
local texte = UI.texte({ Size = UDim2.new(1, -166, 1, 0), Position = UDim2.fromOffset(158, 0), TextSize = 20, Font = UI.TEXTE, TextWrapped = true }, cadre)

local function cacher()
	jeton += 1
	montre = nil
	cadre.Visible = false
end
Conseils.cacher = cacher

-- Le joueur vient de faire ce mouvement
function Conseils.fait(nom: string)
	faits[nom] = true
	if montre == nom then
		jeton += 1
		local mien = jeton
		montre = nil
		texte.Text = "Bien joué !"
		texte.TextColor3 = UI.VERT
		Sons.jouer("serie", { groupe = "Interface", volume = 0.5 })
		task.delay(1.2, function()
			if mien == jeton then
				cacher()
			end
		end)
	end
end
Etat.gesteFait = Conseils.fait

-- Une manche commence
function Conseils.manche()
	cacher()
	if not ProfilLocal.recu or (ProfilLocal.donnees.stats.duels or 0) >= DUELS then
		return
	end
	faits.auto = faits.auto or Reglages.valeurs.tirAuto -- (déjà allumé : rien à lui apprendre)
	local mien = jeton
	task.delay(ATTENTE, function()
		if mien ~= jeton or not Etat.duel then
			return
		end
		-- le moins montré d'abord : ces duels sont courts, il doit quand même tous les voir
		local auDoigt = Entrees.genre() == "Tactile"
		local g: Geste? = nil
		for _, x in GESTES do
			if not faits[x.nom] and (auDoigt or not x.doigt) and (not g or (vus[x.nom] or 0) < (vus[g.nom] or 0)) then
				g = x
			end
		end
		if not g then
			return
		end
		montre = g.nom
		vus[g.nom] = (vus[g.nom] or 0) + 1
		touche:texte(Entrees.touche(g.touche))
		touche:icone(Entrees.icone(g.touche))
		texte.Text = if auDoigt then AU_DOIGT[g.nom] or g.texte else g.texte
		texte.TextColor3 = UI.BLANC
		cadre.Visible = true
		task.delay(DUREE, function()
			if mien == jeton then
				cacher()
			end
		end)
	end)
end

return Conseils
