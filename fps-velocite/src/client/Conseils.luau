--!strict
-- 💡 LES CONSEILS DES PREMIERS DUELS, un seul à la fois, avec sa touche.
--   • Au tout premier duel, d'abord l'essentiel : courir, regarder, toucher son adversaire. Seulement ce qu'il n'a pas fait tout seul.
--   • Ensuite, à chaque manche, un geste qu'il n'a encore jamais fait (grappin, glissade…).
-- Un conseil disparaît dès que c'est fait. Au doigt, le bouton dont il parle s'allume. Plus rien après trois duels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local ProfilLocal = require(script.Parent.ProfilLocal)
local Reglages = require(script.Parent.Reglages)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local TirAuto = require(script.Parent.TirAuto)
local UI = require(script.Parent.UI)

local Conseils = {}

local DUELS = 3 -- pendant ses premiers duels
local ATTENTE, DUREE = 2.5, 8 -- secondes après le début de la manche, puis à l'écran
local DUREE_BASE = 14 -- l'essentiel reste plus longtemps
local MARCHE, TOUR = 10, 1.2 -- studs parcourus et radians tournés : il a compris tout seul

type Geste = { nom: string, touche: string, texte: string, doigt: boolean? } -- doigt : seulement sur téléphone et tablette
local BASES: { Geste } = {
	{ nom = "bouger", touche = "courir", texte = "Avance : la flèche te montre où est ton adversaire." },
	{ nom = "regarder", touche = "regarder", texte = "Fais glisser ton pouce à droite de l'écran pour regarder autour de toi.", doigt = true },
	{ nom = "tirer", touche = "tirer", texte = "Suis la flèche, mets ton adversaire dans le viseur et tire." },
}
local AUTO: Geste = { nom = "auto", touche = "auto", texte = "Appuie sur AUTO : l'arme tire toute seule quand tu vises un ennemi.", doigt = true }
local GESTES: { Geste } = {
	{ nom = "grappin", touche = "grappin", texte = "Vise un mur et lance ton grappin : tu voles jusqu'à lui." },
	AUTO,
	{ nom = "escalade", touche = "courir", texte = "Cours tout droit contre un mur : tu grimpes jusqu'en haut.", doigt = true },
	{ nom = "glisse", touche = "glisser", texte = "Cours puis glisse : tu vas plus vite et tu es dur à toucher." },
	{ nom = "double_saut", touche = "saut", texte = "Appuie encore en l'air pour sauter une deuxième fois." },
	{ nom = "dash", touche = "dash", texte = "Le dash te sort du danger, même en l'air." },
	{ nom = "saut_mural", touche = "saut", texte = "Saute contre un mur, puis encore : tu rebondis dessus." },
}

local AU_DOIGT: { [string]: string } = { -- ce qui change sur téléphone et tablette
	bouger = "Fais glisser ton pouce à gauche de l'écran pour courir.",
	tirer = "Mets ton adversaire au centre de l'écran et garde le bouton TIR appuyé.",
	grappin = "La flèche jaune montre un toit : lance ton grappin, tu te poses dessus.",
	glisse = "Un petit appui en courant : tu vas plus vite et tu es dur à toucher.",
}

local faits: { [string]: boolean } = {}
local vus: { [string]: number } = {} -- combien de fois on a montré chaque geste
local montre: string? = nil
local jeton = 0
local perdue = false -- la manche d'avant est perdue : au doigt, le tir automatique peut l'aider

local _, racine = UI.ecran("ConseilsHookshot", 6)
local cadre = UI.panneau({ Size = UDim2.fromOffset(650, 58), Position = UDim2.new(0.5, 0, 0, 196), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.12, Visible = false }, racine)
local fond = UI.cadre({ Size = UDim2.fromOffset(150, 36), Position = UDim2.fromOffset(11, 11), BackgroundColor3 = UI.BLANC }, cadre)
UI.arrondi(fond)
local touche = UI.riche({ Size = UDim2.fromScale(1, 1), TextSize = 20, TextColor3 = UI.FOND, TextXAlignment = Enum.TextXAlignment.Center }, fond)
local texte = UI.texte({ Size = UDim2.new(1, -184, 1, 0), Position = UDim2.fromOffset(176, 0), TextSize = 20, Font = UI.TEXTE, TextWrapped = true }, cadre)

local function cacher()
	jeton += 1
	montre = nil
	Etat.boutonConseil = nil
	cadre.Visible = false
end
Conseils.cacher = cacher

local suivant: () -> ()

-- Le joueur vient de faire ce mouvement
function Conseils.fait(nom: string)
	faits[nom] = true
	if montre == nom then
		jeton += 1
		local mien = jeton
		montre = nil
		Etat.boutonConseil = nil
		texte.Text = "Bien joué !"
		texte.TextColor3 = UI.VERT
		Sons.jouer("serie", { groupe = "Interface", volume = 0.5 })
		task.delay(1.2, function()
			if mien == jeton then
				cacher()
				suivant()
			end
		end)
	end
end
Etat.gesteFait = Conseils.fait
Remotes.Touche.OnClientEvent:Connect(function()
	Conseils.fait("tirer")
end)

-- « Moins montré d'abord » : ces duels sont courts, il doit quand même tous les voir
local function choisir(liste: { Geste }): Geste?
	local auDoigt = Entrees.genre() == "Tactile"
	local g: Geste? = nil
	for _, x in liste do
		if not faits[x.nom] and (auDoigt or not x.doigt) and (not g or (vus[x.nom] or 0) < (vus[g.nom] or 0)) then
			g = x
		end
	end
	return g
end

local function montrer(g: Geste, duree: number)
	jeton += 1
	local mien = jeton
	montre = g.nom
	vus[g.nom] = (vus[g.nom] or 0) + 1
	Etat.boutonConseil = g.touche
	touche:texte(Entrees.touche(g.touche))
	touche:icone(Entrees.icone(g.touche))
	texte.Text = if Entrees.genre() == "Tactile" then AU_DOIGT[g.nom] or g.texte else g.texte
	if g.nom == "tirer" and TirAuto.actif() then
		texte.Text = "Garde ton adversaire au centre de l'écran : l'arme tire toute seule."
	end
	texte.TextColor3 = UI.BLANC
	cadre.Visible = true
	task.delay(duree, function()
		if mien == jeton then
			cacher()
			suivant()
		end
	end)
end

-- Le conseil d'après, dans la même manche : l'essentiel qui manque encore, puis un seul geste
local gesteMontre = false
local basesMontrees: { [string]: boolean } = {}
suivant = function()
	if not Etat.duel or gesteMontre then
		return
	end
	if (ProfilLocal.donnees.stats.duels or 0) == 0 then
		for _, b in BASES do
			if not faits[b.nom] and not basesMontrees[b.nom] and (Entrees.genre() == "Tactile" or not b.doigt) then
				basesMontrees[b.nom] = true
				montrer(b, DUREE_BASE)
				return
			end
		end
		if not faits.tirer then
			return -- il cherche encore à toucher son adversaire : pas le moment de lui parler du grappin
		end
	end
	gesteMontre = true
	local g = choisir(GESTES)
	if perdue and Entrees.genre() == "Tactile" and not faits.auto and (vus.auto or 0) < 2 then
		g = AUTO -- il vient de perdre une manche : c'est ce qui peut l'aider le plus
	end
	if g then
		montrer(g, DUREE)
	end
end

-- Il court ? Il regarde autour de lui ? Alors inutile de le lui apprendre.
local function observer(mien: () -> boolean)
	local camera = workspace.CurrentCamera
	local place: Vector3?, regard = nil, camera.CFrame.LookVector
	local marche, tour = 0, 0
	while mien() and not (faits.bouger and faits.regarder) do
		local corps = Players.LocalPlayer.Character
		local racine = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		if racine then
			local ou = racine.Position * Vector3.new(1, 0, 1)
			marche += if place then (ou - place).Magnitude else 0
			place = ou
		end
		local vers = camera.CFrame.LookVector
		tour += math.acos(math.clamp(vers:Dot(regard), -1, 1))
		regard = vers
		if marche > MARCHE and not faits.bouger then
			Conseils.fait("bouger")
		end
		if tour > TOUR and not faits.regarder then
			Conseils.fait("regarder")
		end
		task.wait(0.1)
	end
end

-- La manche est finie : gagnée ou perdue ?
function Conseils.fin(gagnee: boolean)
	perdue = not gagnee
end

-- Une manche commence
local manche = 0
function Conseils.manche()
	cacher()
	if not ProfilLocal.recu or (ProfilLocal.donnees.stats.duels or 0) >= DUELS then
		return
	end
	faits.auto = faits.auto or Reglages.valeurs.tirAuto -- (déjà allumé : rien à lui apprendre)
	gesteMontre = false
	table.clear(basesMontrees)
	manche += 1
	local mienne, duel = manche, Etat.duel
	local function enCours(): boolean
		return mienne == manche and duel ~= nil and Etat.duel == duel and duel:GetAttribute("Etat") == "EnCours"
	end
	task.spawn(observer, enCours)
	task.delay(ATTENTE, function()
		if enCours() then
			suivant()
		end
	end)
end

return Conseils
