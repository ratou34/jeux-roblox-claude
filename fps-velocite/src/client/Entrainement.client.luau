--!strict
-- ⏱️ L'ENTRAÎNEMENT, CÔTÉ JOUEUR : chrono, portes, retour après une chute, leçons du tutoriel,
-- et le fantôme de ta meilleure course. Le serveur (server/Entrainement.luau) vérifie les temps.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Client = script.Parent
local Eclairage = require(Client.Eclairage)
local Entrees = require(Client.Entrees)
local Etat = require(Client.Etat)
local Nouveautes = require(Client.Nouveautes)
local ProfilLocal = require(Client.ProfilLocal)
local UI = require(Client.UI)

local joueur = Players.LocalPlayer
local AUCUN = Enum.TextXAlignment.Center

--------------------------------------------------------------------------------
-- L'affichage
--------------------------------------------------------------------------------

local gui, racine = UI.ecran("EntrainementHookshot", 3)
gui.Enabled = false

local haut = UI.panneau({ Size = UDim2.fromOffset(460, 118), Position = UDim2.new(0.5, 0, 0, 20), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.15 }, racine)
local nomTexte = UI.texte({ Size = UDim2.fromOffset(240, 22), Position = UDim2.fromOffset(20, 12), TextSize = 19, Fixe = true, TextColor3 = UI.GRIS }, haut)
local porteTexte = UI.texte({ Size = UDim2.fromOffset(180, 22), Position = UDim2.new(1, -20, 0, 12), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, haut)
local chrono = UI.texte({ Size = UDim2.fromOffset(280, 54), Position = UDim2.fromOffset(20, 34), Text = "0:00,00", Font = UI.TITRE, TextSize = 58 }, haut)
local ecartTexte = UI.texte({ Size = UDim2.fromOffset(150, 30), Position = UDim2.new(1, -20, 0, 48), AnchorPoint = Vector2.new(1, 0), TextSize = 26, TextXAlignment = Enum.TextXAlignment.Right }, haut)
local buts = UI.boite({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 92) }, haut)
local butsTextes: { TextLabel } = {}
for i, nom in Parcours.MEDAILLES do
	butsTextes[i] = UI.texte({ Size = UDim2.fromScale(1 / 3, 1), Position = UDim2.fromScale((i - 1) / 3, 0), Text = nom, TextSize = 17, TextColor3 = Parcours.COULEURS[i] }, buts)
end

-- la leçon : la touche, et ce qu'il faut faire
local lecon = UI.panneau({ Size = UDim2.fromOffset(820, 62), Position = UDim2.new(0.5, 0, 0, 154), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.12, Visible = false }, racine)
local leconFond = UI.cadre({ Size = UDim2.fromOffset(150, 38), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = UI.BLANC }, lecon)
UI.arrondi(leconFond)
local leconTouche = UI.riche({ Size = UDim2.fromScale(1, 1), TextSize = 21, TextColor3 = UI.FOND, TextXAlignment = AUCUN }, leconFond)
local leconTexte = UI.texte({ Size = UDim2.new(1, -190, 1, 0), Position = UDim2.fromOffset(178, 0), TextSize = 21, Font = UI.TEXTE, TextWrapped = true }, lecon)

-- le résultat
local bilan = UI.panneau({ Size = UDim2.fromOffset(520, 214), Position = UDim2.fromScale(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.08, Visible = false }, racine)
local bilanTitre = UI.texte({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 20), TextSize = 25, TextXAlignment = AUCUN }, bilan)
local bilanTemps = UI.texte({ Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 52), Font = UI.TITRE, TextSize = 76, TextXAlignment = AUCUN }, bilan)
local detail = "" -- la médaille gagnée, avant d'y ajouter ce qu'elle rapporte
local bilanDetail = UI.riche({ Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 130), TextSize = 21, TextColor3 = UI.JAUNE, TextXAlignment = AUCUN }, bilan)
local bilanSuite = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 172), TextSize = 18, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = AUCUN }, bilan)

local recommencer: () -> ()
local boutonRecommencer = UI.bouton("RECOMMENCER", UDim2.fromOffset(250, 48), UDim2.fromOffset(40, 90), racine, { taille = 18, clic = function()
	recommencer()
end })
local boutonQuitter = UI.bouton("RETOUR À L'ARÈNE", UDim2.fromOffset(250, 48), UDim2.fromOffset(40, 146), racine, { taille = 18, clic = function()
	Remotes.Entrainement:FireServer("quitter")
end })
local rappel = UI.ombre(UI.texte({ Size = UDim2.fromOffset(500, 24), Position = UDim2.fromOffset(40, 90), TextSize = 18, Font = UI.TEXTE }, racine))
local function placerAides()
	local tactile = Entrees.genre() == "Tactile"
	boutonRecommencer.objet.Visible = tactile
	boutonQuitter.objet.Visible = tactile
	rappel.Visible = not tactile
	rappel.Text = if Entrees.genre() == "Manette" then "Croix bas : recommencer.  Start : menu et retour à l'arène." else "T : recommencer.  M : menu et retour à l'arène."
end
Entrees.surChangement(placerAides)
placerAides()

--------------------------------------------------------------------------------
-- Les portes
--------------------------------------------------------------------------------

type Porte = { modele: Model, position: Vector3, lueurs: { BasePart }, action: string?, texte: string?, cibles: boolean }
local portes: { Porte } = {}
local def: Parcours.Def? = nil
local etape = 0 -- la dernière porte passée
local debut = 0
local enCourse = false
local passages: { number } = {} -- temps à chaque porte, cette fois…
local meilleursPassages: { [string]: { number } } = {} -- … et pendant la meilleure course
local avant: Vector3? = nil

local VERT, JAUNE, BLEU = Color3.fromRGB(70, 225, 140), Color3.fromRGB(255, 205, 60), Color3.fromRGB(70, 150, 255)

-- une colonne de lumière sur la prochaine porte : on la voit de loin, même derrière un mur bas
local colonne = Instance.new("Part")
colonne.Name = "ColonnePorte"
colonne.Shape = Enum.PartType.Cylinder
colonne.Size = Vector3.new(160, 1.6, 1.6)
colonne.Color = JAUNE
colonne.Material = Enum.Material.Neon
colonne.Transparency = 0.55
colonne.Anchored = true
colonne.CanCollide = false
colonne.CanQuery = false
colonne.CanTouch = false
colonne.CastShadow = false

local function colorer()
	for i, p in portes do
		local prochaine = i == etape + 1
		for _, l in p.lueurs do
			l.Color = if i <= etape then VERT elseif prochaine then JAUNE else BLEU
			l.Transparency = if prochaine then 0 elseif i <= etape then 0.65 else 0.3
		end
	end
	local p = portes[etape + 1]
	colonne.Parent = if p then workspace else nil
	if p then
		colonne.CFrame = CFrame.new(p.position + Vector3.new(0, 88, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

-- Les cibles du tutoriel : la dernière porte s'ouvre quand elles sont toutes touchées
type Cible = { modele: Model, touchee: boolean, couleurs: { [BasePart]: Color3 } }
local cibles: { Cible } = {}
local function ciblesRestantes(): number
	local n = 0
	for _, c in cibles do
		if not c.touchee then
			n += 1
		end
	end
	return n
end
local function relever()
	for _, c in cibles do
		c.touchee = false
		for part, couleur in c.couleurs do
			part.Color, part.Transparency = couleur, 0
		end
	end
end

local function majLecon()
	local p = portes[math.max(etape, 1)]
	local texte = if p and p.texte then p.texte else nil
	lecon.Visible = texte ~= nil and not bilan.Visible
	if p and texte then
		local touche = if p.action and p.action ~= "" then Entrees.touche(p.action) else ""
		leconFond.Visible = touche ~= ""
		leconTouche:icone(if p.action then Entrees.icone(p.action) else nil)
		leconTouche:texte(touche)
		leconTexte.Text = texte
		leconTexte.Position = UDim2.fromOffset(if touche ~= "" then 178 else 22, 0)
		leconTexte.Size = UDim2.new(1, if touche ~= "" then -190 else -34, 1, 0)
	end
end
Entrees.surChangement(majLecon)

--------------------------------------------------------------------------------
-- Le fantôme de la meilleure course (gardé tant qu'on ne quitte pas le jeu)
--------------------------------------------------------------------------------

type Image = { t: number, cf: CFrame }
local trace: { Image } = {}
local fantomes: { [string]: { Image } } = {}
local fantome: Model? = nil
local indexFantome = 1

local function creerFantome(): Model
	local m = Instance.new("Model")
	m.Name = "Fantome"
	for _, d in {
		{ Vector3.new(2, 2.2, 1), Vector3.new(0, 0, 0) },
		{ Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.8, 0) },
		{ Vector3.new(0.8, 2.2, 0.8), Vector3.new(-0.5, -2, 0) },
		{ Vector3.new(0.8, 2.2, 0.8), Vector3.new(0.5, -2, 0) },
	} do
		local p = Instance.new("Part")
		p.Size = d[1]
		p.CFrame = CFrame.new(d[2])
		p.Color = Color3.fromRGB(120, 180, 255)
		p.Material = Enum.Material.Neon
		p.Transparency = 0.72
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = m
	end
	m.WorldPivot = CFrame.identity
	return m
end

local function majFantome(t: number)
	local images = if def then fantomes[def.id] else nil
	if not images or not enCourse or #images < 2 then
		if fantome then
			fantome.Parent = nil
		end
		return
	end
	while indexFantome < #images - 1 and images[indexFantome + 1].t < t do
		indexFantome += 1
	end
	local a, b = images[indexFantome], images[indexFantome + 1]
	local f = fantome or creerFantome()
	fantome = f
	f:PivotTo(a.cf:Lerp(b.cf, math.clamp((t - a.t) / math.max(b.t - a.t, 1e-3), 0, 1)))
	if f.Parent ~= workspace then
		f.Parent = workspace
	end
end

--------------------------------------------------------------------------------
-- Le déroulement
--------------------------------------------------------------------------------

local function racineDe(): BasePart?
	local perso = joueur.Character
	return if perso then perso:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function record(id: string): number?
	local ms = ProfilLocal.donnees.stats["temps_" .. id]
	return if ms then ms / 1000 else nil
end

local function majButs()
	local d = def
	if d then
		for i, t in butsTextes do
			t.Text = if d.temps[i] >= 600 then `{Parcours.MEDAILLES[i]}  à l'arrivée` else `{Parcours.MEDAILLES[i]}  {Parcours.format(d.temps[i])}`
		end
		local r = record(d.id)
		nomTexte.Text = d.nom .. (if r then `   record {Parcours.format(r)}` else "")
	end
end

local function remettre()
	etape, enCourse, avant = 0, false, nil
	table.clear(passages)
	table.clear(trace)
	chrono.Text = Parcours.format(0)
	chrono.TextColor3 = UI.BLANC
	ecartTexte.Text = ""
	bilan.Visible = false
	porteTexte.Text = `Porte 0 / {#portes}`
	relever()
	colorer()
	majLecon()
	majButs()
end

-- Pose le joueur à une porte, tourné vers la suivante
local function poserA(i: number)
	local p = portes[math.max(i, 1)]
	local suivante = portes[math.max(i, 1) + 1]
	local replacer = Etat.replacer
	if not p or not replacer then
		return
	end
	local ici = p.position - Vector3.new(0, 3.4, 0)
	local vers = if suivante then suivante.position - p.position else Vector3.new(0, 0, -1)
	local plat = Vector3.new(vers.X, 0, vers.Z)
	if i == 0 then -- le départ : un peu avant la première porte
		ici -= plat.Unit * Parcours.RECUL
	end
	replacer(CFrame.lookAt(ici, ici + plat))
	avant = nil
end

recommencer = function()
	if not def then
		return
	end
	Remotes.Entrainement:FireServer("recommencer")
	remettre()
	poserA(0)
	Sons.jouer("menu_clic", { groupe = "Interface" })
end

local function arrivee(t: number)
	local d = def :: Parcours.Def
	enCourse = false
	Remotes.Entrainement:FireServer("fini", t)
	local ancien = record(d.id)
	local mieux = ancien == nil or t < ancien
	if mieux or not fantomes[d.id] then
		fantomes[d.id] = table.clone(trace)
		meilleursPassages[d.id] = table.clone(passages)
	end
	local m = Parcours.medaille(d, t)
	bilanTitre.Text = if mieux and ancien then "NOUVEAU RECORD !" else d.nom
	bilanTemps.Text = Parcours.format(t)
	bilanTemps.TextColor3 = if m then Parcours.COULEURS[m] else UI.BLANC
	detail = if m then `Médaille {string.lower(Parcours.MEDAILLES[m])}` else `Il manque {Parcours.format(t - d.temps[3])} pour le bronze`
	bilanDetail:texte(detail)
	bilanSuite.Text = if Entrees.genre() == "Tactile" then "RECOMMENCER pour battre ce temps" elseif Entrees.genre() == "Manette" then "Croix bas pour battre ce temps" else "T pour battre ce temps"
	bilan.Visible = true
	majLecon()
	Sons.jouer("partie_fin", { groupe = "Interface" })
end

local function passer(i: number, t: number)
	etape = i
	local d = def :: Parcours.Def
	if i == 1 then
		debut = t
		enCourse = true
		indexFantome = 1
		table.clear(passages)
		table.clear(trace)
		bilan.Visible = false
		Sons.jouer("partie_debut", { groupe = "Interface", volume = 0.7 })
	else
		local ecoule = t - debut
		passages[i] = ecoule
		local ref = meilleursPassages[d.id]
		if ref and ref[i] then
			local e = ecoule - ref[i]
			ecartTexte.Text = string.gsub(string.format("%+.2f", e), "%.", ",")
			ecartTexte.TextColor3 = if e <= 0 then UI.VERT else UI.ROUGE
		end
		Sons.jouer("touche_tete", { groupe = "Interface", volume = 0.8, vitesse = 0.9 + 0.5 * i / #portes })
	end
	porteTexte.Text = `Porte {i} / {#portes}`
	colorer()
	majLecon()
	if i == #portes then
		arrivee(t - debut)
	end
end

local function entrer(id: string)
	local d = Parcours.def(id)
	if not d then
		return
	end
	-- le centre vient peut-être d'être construit : on attend que toutes ses portes soient arrivées
	local fin = os.clock() + 8
	repeat
		table.clear(portes)
		table.clear(cibles)
		local derniere = 0
		for _, m in CollectionService:GetTagged("PorteParcours") do
			if m:IsA("Model") and m:GetAttribute("Parcours") == id then
				local n = m:GetAttribute("Numero") :: number
				local lueurs: { BasePart } = {}
				for _, l in m:GetChildren() do
					if l:IsA("BasePart") and l.Name == "Lueur" then
						table.insert(lueurs, l)
					end
				end
				portes[n] = {
					modele = m, position = m:GetPivot().Position, lueurs = lueurs, action = m:GetAttribute("Action") :: string?,
					texte = m:GetAttribute("Texte") :: string?, cibles = m:GetAttribute("Cibles") == true,
				}
				if m:GetAttribute("Derniere") then
					derniere = n
				end
			end
		end
		local complet = derniere > 0 and #portes == derniere
		if not complet then
			task.wait(0.1)
		end
	until complet or os.clock() > fin
	for _, m in CollectionService:GetTagged("CibleParcours") do
		if m:IsA("Model") and m:GetAttribute("Parcours") == id then
			local c: Cible = { modele = m, touchee = false, couleurs = {} }
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Name ~= "Racine" then
					c.couleurs[p] = p.Color
				end
			end
			table.insert(cibles, c)
		end
	end
	if joueur:GetAttribute("Entrainement") ~= id then
		return -- déjà reparti
	end
	def = d
	Etat.entrainement = id
	workspace.Gravity = Parcours.GRAVITE
	Eclairage.entrainement(true)
	remettre()
end

local function quitter()
	def = nil
	table.clear(portes)
	table.clear(cibles)
	enCourse = false
	colonne.Parent = nil
	if fantome then
		fantome.Parent = nil
	end
	if joueur:GetAttribute("Entrainement") then
		return -- il passe au stand de tir : il est toujours au centre
	end
	Etat.entrainement = nil
	local g = ReplicatedStorage:GetAttribute("Gravite")
	if typeof(g) == "number" then
		workspace.Gravity = g
	end
	Eclairage.entrainement(false)
end

local function changer()
	local id = joueur:GetAttribute("Entrainement")
	if def and not Parcours.def(id) then
		quitter() -- (il peut être parti au stand de tir : Stand.client.luau)
	end
	if typeof(id) == "string" then
		entrer(id)
	end
end
joueur:GetAttributeChangedSignal("Entrainement"):Connect(changer)
changer()

-- la carte de la partie change pendant l'entraînement : ici, la gravité reste la même
workspace:GetPropertyChangedSignal("Gravity"):Connect(function()
	if def and workspace.Gravity ~= Parcours.GRAVITE then
		workspace.Gravity = Parcours.GRAVITE
	end
end)

table.insert(Etat.surCible, function(objet: Instance): boolean
	for _, c in cibles do
		if not c.touchee and objet:IsDescendantOf(c.modele) then
			return true
		end
	end
	return false
end)
table.insert(Etat.surImpact, function(objet: Instance)
	if not def then
		return
	end
	for _, c in cibles do
		if not c.touchee and objet:IsDescendantOf(c.modele) then
			c.touchee = true
			for part in c.couleurs do
				part.Color, part.Transparency = VERT, 0.4
			end
			Sons.jouer("elimination", { groupe = "Interface" })
			local reste = ciblesRestantes()
			if reste == 0 then
				Sons.jouer("serie", { groupe = "Interface" })
			end
		end
	end
end)

UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if def and not pris and not Etat.menuOuvert and (e.KeyCode == Enum.KeyCode.T or e.KeyCode == Enum.KeyCode.DPadDown) then
		recommencer()
	end
end)

Remotes.Entrainement.OnClientEvent:Connect(function(quoi: any, r: any)
	if quoi == "resultat" and typeof(r) == "table" and def and r.id == def.id then
		if typeof(r.gain) == "number" and r.gain > 0 then
			bilanDetail:texte(`{detail}   +{r.gain} {Economie.SYMBOLE}`)
		end
		majButs()
		if r.monde then
			Nouveautes.dire("record", "RECORD DU MONDE !", `{def.nom} : personne n'a fait mieux.`, UI.JAUNE)
		end
	end
end)

local prochaineImage = 0
RunService.RenderStepped:Connect(function()
	local visible = def ~= nil and not Etat.menuOuvert
	if gui.Enabled ~= visible then
		gui.Enabled = visible
	end
	local r = racineDe()
	if not def or not r or #portes == 0 then
		avant = nil
		return
	end
	local t = os.clock()
	local p = r.Position
	local depuis = avant or p
	avant = p
	if (p - depuis).Magnitude < 60 then
		-- repasser le départ relance le chrono ; sinon, on attend la porte suivante
		if etape <= 1 and Parcours.traverse(depuis, p, portes[1].position, 0) then
			passer(1, t)
		elseif enCourse then
			local suivante = portes[etape + 1]
			if suivante and Parcours.traverse(depuis, p, suivante.position, 0) then
				if suivante.cibles and ciblesRestantes() > 0 then
					leconTexte.Text = `Encore {ciblesRestantes()} cible{if ciblesRestantes() > 1 then "s" else ""} à toucher !`
				else
					passer(etape + 1, t)
				end
			end
		end
	end
	-- tombé : retour à la dernière porte (le chrono continue)
	local ici, suite = portes[math.max(etape, 1)], portes[math.max(etape, 1) + 1]
	local plancher = math.min(ici.position.Y, if suite then suite.position.Y else ici.position.Y) - 48
	if p.Y < plancher then
		Sons.jouer("degats", { volume = 0.5 })
		poserA(etape)
	end
	if enCourse then
		local ecoule = t - debut
		chrono.Text = Parcours.format(ecoule)
		if t >= prochaineImage and #trace < 6000 then
			prochaineImage = t + 1 / 15
			table.insert(trace, { t = ecoule, cf = r.CFrame })
		end
	end
	majFantome(t - debut)
end)
