--!strict
-- ⏳ L'ÉCRAN DE CHARGEMENT : tout est prêt AVANT de voir le menu, rien n'apparaît en plein duel.
-- Ce script est dans ReplicatedFirst : c'est le premier que Roblox envoie, avant même le reste du jeu. Il dessine
-- donc son écran tout seul, puis attend dans l'ordre :
--   le jeu > le serveur (carte, armes, décors) > les images et formes 3D > les sons > le profil et le menu.
--
-- Ordinateur, console : absolument tout est préchargé (armes, tous les skins, tous les décors).
-- Téléphone, tablette : la carte, les armes et les skins qu'on porte. Garder les 128 skins en mémoire ferait fermer le
-- jeu sur un petit téléphone ; les autres se chargent quand on les regarde, comme avant.
-- On ne reste jamais bloqué : un bouton PASSER arrive au bout de quelques secondes, et il y a une durée maximale.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local PASSER = 10 -- secondes avant de proposer de passer
local LIMITE = 90 -- secondes : on entre quoi qu'il arrive
local EQUIPES = 6 -- téléchargements en même temps
local DUREE_SKIN = 4.5 -- secondes pour chaque skin montré

local joueur = Players.LocalPlayer
-- (le dictionnaire du jeu n'est pas encore arrivé : cet écran a ses quatre langues sur place)
local pays = string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2)
local function L(francais: string, en: string, es: string, pt: string): string
	return if pays == "fr" then francais elseif pays == "es" then es elseif pays == "pt" then pt else en
end
local debut = os.clock()
local mobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

-- on arrive d'un autre serveur pour un duel (server/Rencontres.luau) : l'adversaire attend, on va à l'essentiel
local voyage = false
pcall(function()
	local d: any = TeleportService:GetLocalPlayerTeleportData()
	voyage = typeof(d) == "table" and typeof(d.duel) == "string"
end)

--------------------------------------------------------------------------------
-- L'écran (mêmes couleurs et mêmes polices que client/UI.luau, pas encore arrivé)
--------------------------------------------------------------------------------

local rgb = Color3.fromRGB
local FOND, BLANC, GRIS, LIGNE, ACCENT = rgb(13, 14, 16), rgb(243, 242, 238), rgb(158, 162, 169), rgb(40, 43, 48), rgb(38, 98, 240)
local FAMILLE = "rbxasset://fonts/families/RobotoCondensed.json"
local TITRE = Font.new(FAMILLE, Enum.FontWeight.Bold, Enum.FontStyle.Italic)
local GRAS = Font.new(FAMILLE, Enum.FontWeight.Bold)
local TEXTE = Font.new(FAMILLE, Enum.FontWeight.Regular)

local function creer(classe: string, proprietes: { [string]: any }, parent: Instance?): any
	local o: any = Instance.new(classe :: any)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for cle, v in proprietes do
		o[cle] = v
	end
	o.Parent = parent
	return o
end

local function texte(proprietes: { [string]: any }, parent: Instance): TextLabel
	proprietes.BackgroundTransparency = 1
	proprietes.TextColor3 = proprietes.TextColor3 or BLANC
	proprietes.TextXAlignment = proprietes.TextXAlignment or Enum.TextXAlignment.Left
	return creer("TextLabel", proprietes, parent)
end

local gui: ScreenGui = creer("ScreenGui", { Name = "Chargement", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, joueur:WaitForChild("PlayerGui"))
-- un vrai fond, qui arrête aussi les clics destinés au menu caché derrière
local fond: TextButton = creer("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = FOND, AutoButtonColor = false, Text = "", Modal = true, Selectable = false, ClipsDescendants = true }, gui)
local racine: Frame = creer("Frame", { Name = "Racine", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, fond)
local echelle: UIScale = creer("UIScale", {}, racine)

local camera = workspace.CurrentCamera
local vuEcran = camera.ViewportSize
local telephone = UserInputService.TouchEnabled and math.min(vuEcran.X, vuEcran.Y) <= 500
local MARGE = if telephone then 112 else 64 -- (sur un téléphone, l'encoche mange un bout du côté)
local PETIT = if telephone then 25 else 20
local GRAND = if telephone then 1 else 1.34 -- taille de l'arme montrée

-- des traits de vitesse, très discrets, qui filent derrière
local traits: { { cadre: Frame, x: number, vitesse: number } } = {}
for k = 1, 9 do
	local cadre: Frame = creer("Frame", {
		Size = UDim2.fromOffset(150 + (k * 137) % 330, if k % 3 == 0 then 3 else 2), Position = UDim2.new(0, 0, 0, 70 + (k * 211) % 560),
		BackgroundColor3 = if k % 4 == 0 then ACCENT else LIGNE, BackgroundTransparency = if k % 4 == 0 then 0.55 else 0.35,
	}, racine)
	table.insert(traits, { cadre = cadre, x = (k * 0.37) % 1, vitesse = 0.1 + (k * 0.053) % 0.16 })
end

local vitrine: Frame = creer("Frame", { Size = UDim2.fromOffset(1000 * GRAND, 480 * GRAND), Position = UDim2.new(0.5, 0, 0.4, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, racine)
local nomSkin = texte({ Size = UDim2.new(0.5, -MARGE, 0, 34), Position = UDim2.new(0.5, 0, 1, -190), FontFace = GRAS, TextSize = 28, Text = "", TextXAlignment = Enum.TextXAlignment.Right }, racine)
local rareteSkin = texte({ Size = UDim2.new(0.5, -MARGE, 0, 28), Position = UDim2.new(0.5, 0, 1, -222), FontFace = TEXTE, TextSize = PETIT, Text = "", TextXAlignment = Enum.TextXAlignment.Right }, racine)

texte({ Size = UDim2.new(0.6, 0, 0, 100), Position = UDim2.new(0, MARGE, 1, -250), FontFace = TITRE, TextSize = 104, Text = "HOOKSHOT" }, racine)
local etape = texte({ Size = UDim2.new(0.5, 0, 0, 30), Position = UDim2.new(0, MARGE, 1, -134), FontFace = GRAS, TextSize = PETIT + 4, Text = L("Connexion au serveur", "Connecting to the server", "Conectando al servidor", "Conectando ao servidor") }, racine)
local pourcent = texte({ Size = UDim2.new(0, 160, 0, 40), Position = UDim2.new(1, -MARGE, 1, -142), AnchorPoint = Vector2.new(1, 0), FontFace = TITRE, TextSize = 38, Text = "0 %", TextXAlignment = Enum.TextXAlignment.Right }, racine)
local rail: Frame = creer("Frame", { Size = UDim2.new(1, -2 * MARGE, 0, 6), Position = UDim2.new(0, MARGE, 1, -92), BackgroundColor3 = LIGNE }, racine)
local barre: Frame = creer("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT }, rail)
local astuce = texte({ Size = UDim2.new(1, -2 * MARGE - 220, 0, 30), Position = UDim2.new(0, MARGE, 1, -70), FontFace = TEXTE, TextSize = PETIT, TextColor3 = GRIS, Text = "" }, racine)
local passer: TextButton = creer("TextButton", { Size = UDim2.fromOffset(200, if telephone then 66 else 46), Position = UDim2.new(1, -MARGE, 1, -76), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = LIGNE, FontFace = GRAS, TextSize = PETIT, TextColor3 = BLANC, Text = L("PASSER", "SKIP", "SALTAR", "PULAR"), Visible = false }, racine)
creer("UICorner", { CornerRadius = UDim.new(0, 3) }, passer)

local function adapter()
	local v = camera.ViewportSize
	local s = if telephone then math.clamp(math.min(v.X / 1360, v.Y / 720), 0.44, 0.8) else math.clamp(math.min(v.X / 1600, v.Y / 900), 0.42, 2.2)
	echelle.Scale = s
	racine.Size = UDim2.fromScale(1 / s, 1 / s)
end
adapter()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(adapter)

ReplicatedFirst:RemoveDefaultLoadingScreen()

--------------------------------------------------------------------------------
-- L'avancement
--------------------------------------------------------------------------------

type Etape = { nom: string, poids: number, part: number }
local ETAPES: { Etape } = {
	{ nom = L("Connexion au serveur", "Connecting to the server", "Conectando al servidor", "Conectando ao servidor"), poids = 8, part = 0 },
	{ nom = L("Préparation des cartes", "Preparing the maps", "Preparando los mapas", "Preparando os mapas"), poids = 12, part = 0 },
	{ nom = L("Armes, skins et décors", "Weapons, skins and scenery", "Armas, skins y decorados", "Armas, skins e cenários"), poids = 60, part = 0 },
	{ nom = L("Sons", "Sounds", "Sonidos", "Sons"), poids = 10, part = 0 },
	{ nom = L("Ton profil", "Your profile", "Tu perfil", "Seu perfil"), poids = 10, part = 0 },
}
local fini = false
local passe = false
passer.Activated:Connect(function()
	passe = true
end)

local ASTUCES = {
	L("Trouve ton adversaire, vise, tire : le premier qui gagne assez de manches gagne le duel.", "Find your opponent, aim, shoot: the first to win enough rounds wins the duel.", "Encuentra a tu rival, apunta y dispara: gana el duelo quien gane antes las rondas necesarias.", "Encontre seu adversário, mire e atire: quem vencer rodadas suficientes primeiro ganha o duelo."),
	L("Le grappin n'a pas de recharge tant que tu ne touches pas le sol.", "The grapple has no cooldown as long as you don't touch the ground.", "El gancho no tiene recarga mientras no toques el suelo.", "O gancho não tem recarga enquanto você não toca o chão."),
	L("Vise en l'air avec le clic droit : tu planes un instant.", "Aim in the air with right click: you glide for a moment.", "Apunta en el aire con el clic derecho: planeas un instante.", "Mire no ar com o botão direito: você plana por um instante."),
	L("Glisse avant de sauter : tu gardes toute ta vitesse.", "Slide before you jump: you keep all your speed.", "Deslízate antes de saltar: conservas toda tu velocidad.", "Deslize antes de pular: você mantém toda a velocidade."),
	L("Cours le long d'un mur, puis saute pour repartir plus vite.", "Run along a wall, then jump off to go even faster.", "Corre por una pared y salta para salir aún más rápido.", "Corra por uma parede e pule para sair ainda mais rápido."),
	L("Avant chaque duel, tu vois l'arme et le style de ton adversaire.", "Before each duel, you see your opponent's weapon and style.", "Antes de cada duelo, ves el arma y el estilo de tu rival.", "Antes de cada duelo, você vê a arma e o estilo do adversário."),
	L("Le centre d'entraînement a des parcours chronométrés avec des médailles.", "The training center has timed courses with medals.", "El centro de entrenamiento tiene circuitos cronometrados con medallas.", "O centro de treino tem percursos cronometrados com medalhas."),
}
if mobile then
	ASTUCES[3] = L("Vise en l'air : tu planes un instant.", "Aim in the air: you glide for a moment.", "Apunta en el aire: planeas un instante.", "Mire no ar: você plana por um instante.")
end

local affiche = 0
local lien = RunService.RenderStepped:Connect(function(dt: number)
	local total, courante = 0, ETAPES[#ETAPES].nom
	for i = #ETAPES, 1, -1 do
		local e = ETAPES[i]
		total += e.poids * e.part
		if e.part < 1 then
			courante = e.nom
		end
	end
	if fini then
		total = 100
	end
	-- la barre glisse vers sa vraie valeur et ne recule jamais
	affiche = math.max(affiche, math.min(total, affiche + math.max(8, (total - affiche) * 5) * dt))
	barre.Size = UDim2.fromScale(affiche / 100, 1)
	pourcent.Text = `{math.floor(affiche + 0.5)} %`
	etape.Text = if total >= 100 then L("C'est prêt", "Ready", "Listo", "Pronto") elseif voyage then L("Adversaire trouvé, le duel arrive", "Opponent found, the duel is coming", "Rival encontrado, llega el duelo", "Adversário encontrado, o duelo vai começar") else courante
	astuce.Text = ASTUCES[math.floor((os.clock() - debut) / 6) % #ASTUCES + 1]
	local large = camera.ViewportSize.X / echelle.Scale
	for _, t in traits do
		t.x += t.vitesse * dt
		if t.x > 1.05 then
			t.x = -0.35
		end
		t.cadre.Position = UDim2.new(0, t.x * large, 0, t.cadre.Position.Y.Offset)
	end
	if UserInputService.GamepadEnabled then -- (le menu, derrière, voudrait la sélection)
		GuiService.SelectedObject = if passer.Visible then passer else nil
	end
end)

-- Les modules du jeu n'existent pas encore quand ce script démarre : on les prend quand ils arrivent
local requerir: any = require
local function module(parent: Instance, nom: string): any
	return requerir(parent:WaitForChild(nom))
end

-- Attend que ce soit vrai, sans dépasser la durée donnée
local function attendre(f: () -> boolean, duree: number): boolean
	local fin = os.clock() + duree
	while not fini and os.clock() < fin do
		if f() then
			return true
		end
		task.wait(0.05)
	end
	return f()
end

--------------------------------------------------------------------------------
-- Montrer les skins déjà chargés, un par un
--------------------------------------------------------------------------------

type Montrable = { arme: string, skin: string }
local montrables: { Montrable } = {}

local function defiler()
	local client = joueur:WaitForChild("PlayerScripts"):WaitForChild("Client", 30)
	if not client or not attendre(function()
		return #montrables > 0 and joueur:GetAttribute("InterfacePrete") == true
	end, LIMITE) then
		return
	end
	local Vignettes: any = module(client, "Vignettes")
	local Assembleur: any = module(ReplicatedStorage.Shared, "Assembleur")
	local Economie: any = module(ReplicatedStorage.Shared, "Economie")
	local montres = 0
	while not fini do
		-- le dernier arrivé d'abord, puis au hasard
		local m = if montres == 0 then montrables[#montrables] else montrables[math.random(#montrables)]
		montres += 1
		local skin = Assembleur.skin(m.skin)
		vitrine:ClearAllChildren()
		Vignettes.arme(vitrine, m.arme, m.skin, skin.neon)
		nomSkin.Text = skin.nom
		rareteSkin.Text = skin.rarete
		rareteSkin.TextColor3 = Economie.rarete(skin.rarete).couleur:Lerp(BLANC, 0.25)
		vitrine.Position = UDim2.new(0.5, 40, 0.4, 0)
		local vue = vitrine:FindFirstChildOfClass("ViewportFrame")
		if vue then
			vue.ImageTransparency = 1
			TweenService:Create(vue, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { ImageTransparency = 0 }):Play()
		end
		TweenService:Create(vitrine, TweenInfo.new(DUREE_SKIN, Enum.EasingStyle.Linear), { Position = UDim2.new(0.5, -40, 0.4, 0) }):Play()
		attendre(function()
			return false
		end, DUREE_SKIN - 0.4)
		if fini then
			return
		end
		if vue then
			TweenService:Create(vue, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play()
		end
		task.wait(0.4)
	end
end

--------------------------------------------------------------------------------
-- Les images et les formes 3D
--------------------------------------------------------------------------------

type Lot = { pieces: { Instance }, arme: string?, skin: string? }

local function nouveauLot(arme: string?, skin: string?): Lot
	return { pieces = {}, arme = arme, skin = skin }
end

-- Une pièce, et la texture qu'elle porte (on donne les deux à Roblox, pour être sûr)
local function ajouter(lot: Lot, piece: Instance)
	table.insert(lot.pieces, piece)
	for _, d in piece:GetChildren() do
		if d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") then
			table.insert(lot.pieces, d)
		end
	end
end

local function lister(): { Lot }
	local Shared = ReplicatedStorage.Shared
	local Config: any = module(Shared, "Config")
	local Armes3D: any = module(Shared, "Armes3D")
	local essentiel = mobile or voyage

	local premiers: { Lot } = {} -- (ce qui sert tout de suite)
	local autres: { Lot } = {}
	local base: Lot = nouveauLot() -- les armes elles-mêmes, communes à tous les skins
	for _, d in Lighting:GetDescendants() do
		if d:IsA("Sky") then
			table.insert(base.pieces, d)
		end
	end
	-- un lot par arme et par skin : la texture et toutes ses sculptures
	local lots: { [string]: Lot } = {}
	local armes = ReplicatedStorage:FindFirstChild(Config.ARMES_3D.NOM_MODELE)
	for _, piece in if armes then armes:GetChildren() else {} do
		local arme, skin = string.match(piece.Name, "_(%a+)_(%w+)$")
		if arme and skin and Armes3D.armes[arme] then
			local cle = `{arme}_{skin}`
			local lot = lots[cle] or nouveauLot(arme, skin)
			lots[cle] = lot
			ajouter(lot, piece)
		else
			ajouter(base, piece)
		end
	end
	local portes: { [string]: boolean } = {}
	for _, j in Players:GetPlayers() do
		for arme in Armes3D.armes do
			portes[`{arme}_{j:GetAttribute("Skin_" .. arme)}`] = true
		end
	end
	local enPlus = if essentiel then 3 else math.huge -- quelques skins à montrer pendant l'attente
	for cle, lot in lots do -- (l'ordre d'un dictionnaire : à peu près au hasard, c'est voulu)
		if portes[cle] then
			table.insert(premiers, lot)
		elseif enPlus > 0 and not voyage then
			enPlus -= 1
			table.insert(autres, lot)
		end
	end
	-- les décors : tous, ou seulement ceux de la carte en cours
	local ici: { [string]: boolean } = {}
	if essentiel then
		for _, d in workspace:GetDescendants() do
			if d:IsA("MeshPart") then
				ici[d.Name] = true
			end
		end
	end
	local decors = ReplicatedStorage:FindFirstChild("DecorsRanges")
	local lot: Lot = nouveauLot()
	for _, piece in if decors then decors:GetChildren() else {} do
		if not essentiel or ici[piece.Name] then
			ajouter(lot, piece)
			if #lot.pieces >= 10 then
				table.insert(premiers, lot)
				lot = nouveauLot()
			end
		end
	end
	table.insert(premiers, lot)
	table.insert(premiers, 1, base)
	return table.move(autres, 1, #autres, #premiers + 1, premiers)
end

local function precharger()
	local lots = lister()
	local total, faits, suivant = 0, 0, 1
	for _, l in lots do
		total += #l.pieces
	end
	local e = ETAPES[3]
	local enCours = EQUIPES
	for _ = 1, EQUIPES do
		task.spawn(function()
			-- (« passer » n'arrête pas les téléchargements : ils continuent doucement derrière le menu)
			while lots[suivant] do
				local l = lots[suivant]
				suivant += 1
				if #l.pieces > 0 then
					pcall(function()
						ContentProvider:PreloadAsync(l.pieces)
					end)
				end
				faits += #l.pieces
				e.part = math.min(0.999, faits / math.max(1, total))
				if l.arme and l.skin then
					table.insert(montrables, { arme = l.arme, skin = l.skin })
				end
			end
			enCours -= 1
		end)
	end
	attendre(function()
		return enCours == 0
	end, LIMITE)
	e.part = 1
end

--------------------------------------------------------------------------------
-- Le déroulement
--------------------------------------------------------------------------------

local function charger()
	attendre(function()
		return game:IsLoaded()
	end, LIMITE)
	local Shared = ReplicatedStorage:WaitForChild("Shared", LIMITE)
	ETAPES[1].part = 1
	if not Shared then
		return
	end
	-- le serveur vient peut-être d'ouvrir : il télécharge encore les armes et construit la première carte
	attendre(function()
		local armes = ReplicatedStorage:GetAttribute("EtatArmes")
		ETAPES[2].part = (if ReplicatedStorage:GetAttribute("ServeurPret") then 0.5 else 0) + (if armes ~= nil and armes ~= "chargement" then 0.499 else 0)
		return ETAPES[2].part > 0.99
	end, LIMITE)
	ETAPES[2].part = 1
	-- le profil dit quels skins on porte
	attendre(function()
		return joueur:GetAttribute("Eclats") ~= nil
	end, 15)
	ETAPES[5].part = 0.5
	task.spawn(defiler)
	precharger()
	-- les sons ont commencé à se charger avec le menu
	attendre(function()
		return joueur:GetAttribute("InterfacePrete") == true
	end, LIMITE)
	ETAPES[5].part = 1
	local Sons: any = module(Shared, "Sons")
	attendre(function()
		return Sons.etat() ~= "chargement"
	end, 30)
	ETAPES[4].part = 1
end

local termine = false
task.spawn(function()
	local ok, err = pcall(charger :: any)
	if not ok then
		warn(`[Hookshot] Écran de chargement : {err}`)
	end
	termine = true
end)

while not termine and not passe and os.clock() - debut < LIMITE do
	local pret = joueur:GetAttribute("InterfacePrete") == true
	if joueur:GetAttribute("Duel") ~= nil and pret then
		break -- le duel commence : plus une seconde à perdre
	end
	passer.Visible = pret and os.clock() - debut > PASSER
	task.wait(0.1)
end
fini = true
passer.Visible = false
-- la barre finit sa course, puis l'écran se lève comme un rideau
local fin = os.clock() + (if passe or not termine then 0 else 0.6)
while os.clock() < fin and affiche < 99.5 do
	task.wait()
end
TweenService:Create(fond, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(0, -1) }):Play()
task.wait(0.6)
lien:Disconnect()
gui:Destroy()
joueur:SetAttribute("Charge", true)
