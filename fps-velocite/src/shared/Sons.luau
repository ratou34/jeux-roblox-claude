--!strict
-- 🔊 LES SONS
-- Les sons viennent de la bibliothèque professionnelle « Pro Sound Effects », que Roblox offre à
-- tous les jeux : il n'y a rien à importer. La liste (numéro, morceau utile, volume) est dans
-- SonsPro.luau, fabriqué par sons/choisir_sons.py. Chaque son a souvent plusieurs variantes, et
-- on ne joue jamais deux fois de suite la même.
--
-- Ordre de priorité : Config.SONS.SEPARES (tes propres sons) > SonsPro > l'ancien fichier unique
-- HookshotAudio.ogg (secours, voir SonsAtlas.luau) > quelques sons intégrés à Roblox.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Atlas = require(ReplicatedStorage.Shared.SonsAtlas)
local Pro = require(ReplicatedStorage.Shared.SonsPro)

export type Options = {
	position: Vector3?, -- son 3D à cet endroit
	parent: Instance?, -- son 3D qui suit cette pièce / cet attachment
	volume: number?, -- multiplie le volume de base
	vitesse: number?, -- hauteur (1 = normal)
	variation: number?, -- variation aléatoire de hauteur (0.05 = ±5 %)
	groupe: string?, -- "Effets" (défaut) ou "Interface"
	portee: number?, -- distance max des sons 3D
}

export type Boucle = {
	son: Sound?,
	volume: (self: Boucle, v: number) -> (),
	vitesse: (self: Boucle, v: number) -> (),
	arreter: (self: Boucle) -> (),
}

local Sons = {}

export type EtatAudio = "aucun" | "chargement" | "ok" | "refuse" | "mauvais"
local etatAudio: EtatAudio = "aucun" -- ce que voit le joueur
local atlasRefuse = false -- l'ancien fichier unique ne marche pas
local proRefuses: { [number]: boolean } = {} -- sons de la bibliothèque que Roblox n'a pas voulu charger
local derniere: { [string]: number } = {} -- dernière variante jouée de chaque son

-- Un vrai son accéléré ou ralenti fait tout de suite « dessin animé » : on garde seulement une
-- petite partie des changements de hauteur demandés par le jeu.
local PART_HAUTEUR = 0.3
local VARIATION_MAX = 0.03
local FONDU = 0.09 -- secondes pour éteindre en douceur un son coupé avant sa fin

local function hauteurNaturelle(v: number): number
	return math.clamp(1 + (v - 1) * PART_HAUTEUR, 0.9, 1.1)
end

-- Sons intégrés à Roblox utilisés tant que le fichier audio n'est pas importé.
local SECOURS: { [string]: string } = {
	saut = "rbxasset://sounds/action_jump.mp3",
	double_saut = "rbxasset://sounds/action_jump.mp3",
	saut_mural = "rbxasset://sounds/action_jump.mp3",
	trampoline = "rbxasset://sounds/action_jump.mp3",
	atterrissage = "rbxasset://sounds/action_jump_land.mp3",
	frappe_sol = "rbxasset://sounds/action_jump_land.mp3",
	escalade = "rbxasset://sounds/action_get_up.mp3",
	vent = "rbxasset://sounds/action_falling.mp3",
}

-- Accepte l'ID sous toutes ses formes : 1234567890, "1234567890", "rbxassetid://1234567890",
-- ou un lien create.roblox.com/.../1234567890/...
local function lireId(valeur: any): number
	if typeof(valeur) == "number" then
		return math.max(0, math.floor(valeur))
	elseif typeof(valeur) == "string" then
		local chiffres = string.match(valeur, "%d%d%d%d+")
		return if chiffres then tonumber(chiffres) or 0 else 0
	end
	return 0
end

local function idAudio(): number
	local id = lireId(SoundService:GetAttribute("IdAudio"))
	if id == 0 then
		id = lireId((Config.SONS :: any).ID_AUDIO)
	end
	return id
end

function Sons.idAudio(): number
	return idAudio()
end

function Sons.disponible(): boolean
	return Config.SONS.BIBLIOTHEQUE or idAudio() > 0 or next(Config.SONS.SEPARES) ~= nil
end

-- Une variante de la bibliothèque pour ce son (jamais deux fois de suite la même), ou nil.
local function choisirPro(nom: string): Pro.Variante?
	local liste = if Config.SONS.BIBLIOTHEQUE then Pro[nom] else nil
	if not liste then
		return nil
	end
	local possibles: { number } = {}
	for i, v in liste do
		if not proRefuses[v.id] then
			table.insert(possibles, i)
		end
	end
	if #possibles == 0 then
		return nil
	end
	local k = math.random(#possibles)
	if #possibles > 1 and possibles[k] == derniere[nom] then
		k = k % #possibles + 1
	end
	derniere[nom] = possibles[k]
	return liste[possibles[k]]
end

local function groupe(nom: string?): SoundGroup?
	return SoundService:FindFirstChild(nom or "Effets") :: SoundGroup?
end

local function lireMorceau(s: Sound, id: number, debut: number, duree: number)
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(debut, debut + duree)
	s.LoopRegion = NumberRange.new(debut, debut + duree)
	s.TimePosition = debut
end

-- Crée (sans le jouer) un Sound réglé sur une variante de « nom ». Donne aussi la durée de cette
-- variante et s'il faut l'éteindre en douceur à la fin. nil si le son n'existe pas.
local function fabriquer(nom: string, opts: Options?, boucle: boolean?): (Sound?, number, boolean)
	local o: Options = opts or {}
	local info = Atlas.sons[nom]
	local region = if info and #info.variantes > 0 then info.variantes[math.random(#info.variantes)] else nil
	local duree = if region then region.duree else 3
	local s = Instance.new("Sound")
	s.Name = nom
	local volumeBase = 0.6
	local coupe, naturel = false, false
	local idSepare = Config.SONS.SEPARES[nom]
	local pro = if idSepare and idSepare > 0 then nil else choisirPro(nom)
	if idSepare and idSepare > 0 then
		s.SoundId = "rbxassetid://" .. tostring(idSepare)
		volumeBase = if info then info.volume else 0.6
	elseif pro then
		lireMorceau(s, pro.id, pro.debut, pro.duree)
		duree, volumeBase, coupe, naturel = pro.duree, pro.volume, pro.coupe, true
	elseif idAudio() > 0 and info and region and not atlasRefuse then
		lireMorceau(s, idAudio(), region.debut, region.duree)
		volumeBase = info.volume
	elseif SECOURS[nom] then
		s.SoundId = SECOURS[nom]
		volumeBase = 0.5
	else
		s:Destroy()
		return nil, 0, false
	end
	s.Looped = boucle == true
	s.Volume = volumeBase * (o.volume or 1)
	s:SetAttribute("VolumeBase", volumeBase)
	s:SetAttribute("Naturel", naturel)
	local variation = if naturel then math.min(o.variation or 0, VARIATION_MAX) else o.variation or 0
	s.PlaybackSpeed = (if naturel then hauteurNaturelle(o.vitesse or 1) else o.vitesse or 1) * (1 + (math.random() * 2 - 1) * variation)
	s.SoundGroup = groupe(o.groupe)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = o.portee or 360
	return s, duree, coupe
end

-- Joue un son une fois. Sans position ni parent : son « dans la tête » (2D).
function Sons.jouer(nom: string, opts: Options?): Sound?
	if not RunService:IsClient() then
		return nil
	end
	local o: Options = opts or {}
	local s, dureeSon, coupe = fabriquer(nom, o, false)
	if not s then
		return nil
	end
	local support: Instance = SoundService
	local temporaire: Attachment? = nil
	if o.parent then
		support = o.parent
	elseif o.position then
		local a = Instance.new("Attachment")
		a.Name = "Son_" .. nom
		a.WorldPosition = o.position
		a.Parent = workspace.Terrain
		temporaire = a
		support = a
	end
	s.Parent = support
	s:Play()
	local duree = dureeSon / math.max(s.PlaybackSpeed, 0.05)
	if coupe then
		local fondu = math.min(FONDU, duree / 3)
		task.delay(duree - fondu, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(fondu, Enum.EasingStyle.Linear), { Volume = 0 }):Play()
			end
		end)
	end
	duree += 0.2
	task.delay(duree, function()
		s:Destroy()
		if temporaire then
			temporaire:Destroy()
		end
	end)
	return s
end

-- Un son qui tourne en boucle (glissade, vent…) dont on règle le volume en continu.
function Sons.boucle(nom: string, parent: Instance?, opts: Options?): Boucle
	local s: Sound? = if RunService:IsClient() then (fabriquer(nom, opts, true)) else nil
	local base = if s then (s:GetAttribute("VolumeBase") :: number?) or 0.5 else 0
	if s then
		s.Volume = 0
		s.Parent = parent or SoundService
	end
	local b = {} :: Boucle
	b.son = s
	function b.volume(self: Boucle, v: number)
		local son = self.son
		if not son then
			return
		end
		son.Volume = base * v
		if v > 0.005 and not son.IsPlaying then
			son:Play()
		elseif v <= 0.005 and son.IsPlaying then
			son:Pause()
		end
	end
	function b.vitesse(self: Boucle, v: number)
		if self.son then
			self.son.PlaybackSpeed = if self.son:GetAttribute("Naturel") then hauteurNaturelle(v) else v
		end
	end
	function b.arreter(self: Boucle)
		if self.son then
			self.son:Destroy()
			self.son = nil
		end
	end
	return b
end

-- Volume d'un groupe (0 à 1, multiplié par le volume par défaut du groupe).
local volumesParDefaut: { [string]: number } = {}
function Sons.volumeGroupe(nom: string, v: number)
	local g = groupe(nom)
	if not g then
		return
	end
	if not volumesParDefaut[nom] then
		volumesParDefaut[nom] = g.Volume
	end
	g.Volume = volumesParDefaut[nom] * v
end

--------------------------------------------------------------------------------
-- Diagnostic : le fichier audio est-il bien chargé ?
--------------------------------------------------------------------------------

local ecouteurs: { (EtatAudio) -> () } = {}

local function changerEtat(e: EtatAudio)
	etatAudio = e
	for _, f in ecouteurs do
		task.spawn(f, e)
	end
end

function Sons.etat(): EtatAudio
	return etatAudio
end

function Sons.surEtat(f: (EtatAudio) -> ())
	table.insert(ecouteurs, f)
end

-- Explication à montrer au joueur (et à écrire dans la fenêtre Output).
function Sons.explication(): string
	local id = idAudio()
	if etatAudio == "aucun" then
		return "Sons désactivés : remets Config.SONS.BIBLIOTHEQUE = true (voir le README)."
	elseif etatAudio == "chargement" then
		return "Chargement des sons…"
	elseif etatAudio == "refuse" then
		return "Les sons n'ont pas pu être chargés : vérifie ta connexion internet, puis relance le jeu "
			.. `(l'audio de secours {id} n'a pas marché non plus).`
	elseif etatAudio == "mauvais" then
		local attendu = math.floor(Atlas.duree + 0.5)
		return `L'audio {id} n'est pas la version actuelle de HookshotAudio.ogg (elle dure {attendu // 60} min {attendu % 60} s) : `
			.. "importe le nouveau fichier et colle son ID dans SoundService > Attributs > IdAudio."
	end
	return "Sons chargés."
end

-- Charge l'ancien fichier unique (le secours) et dit s'il marche.
local function chargerAtlas(): EtatAudio
	local id = idAudio()
	if id == 0 then
		return "aucun"
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = 0
	s.Parent = SoundService
	local statut: Enum.AssetFetchStatus? = nil
	pcall(function()
		ContentProvider:PreloadAsync({ s }, function(_, st)
			statut = st
		end)
	end)
	-- on laisse encore un peu de temps au chargement
	local debut = os.clock()
	while not s.IsLoaded and os.clock() - debut < 8 and statut ~= Enum.AssetFetchStatus.Failure do
		task.wait(0.2)
	end
	local refuse = not s.IsLoaded or statut == Enum.AssetFetchStatus.Failure
	local mauvais = not refuse and math.abs(s.TimeLength - Atlas.duree) > 0.6
	atlasRefuse = refuse or mauvais
	s:Destroy()
	return if refuse then "refuse" elseif mauvais then "mauvais" else "ok"
end

-- Charge les sons de la bibliothèque. Donne le nombre de sons chargés et refusés.
-- Les gros fichiers (2,4 Mo pour 3 secondes utiles) : chargés après les autres, le joueur est déjà au menu.
local LOURDS: { [string]: boolean } = { grappin_traction = true }

local function chargerPro(lourds: boolean): (number, number)
	local sons: { Instance } = {}
	local vus: { [number]: boolean } = {}
	for nom, liste in Pro do
		if string.find(nom, "^ambiance_") or (LOURDS[nom] == true) ~= lourds then
			continue -- (ambiances, 2 Mo chacune : celle de l'arène se charge quand on y entre)
		end
		for _, v in liste do
			if not vus[v.id] then
				vus[v.id] = true
				local s = Instance.new("Sound")
				s.SoundId = "rbxassetid://" .. tostring(v.id)
				table.insert(sons, s)
			end
		end
	end
	local bons, refuses = 0, 0
	local marche = pcall(function()
		ContentProvider:PreloadAsync(sons, function(contenu, statut)
			if statut == Enum.AssetFetchStatus.Success then
				bons += 1
			else
				refuses += 1
				proRefuses[lireId(contenu)] = true
			end
		end)
	end)
	for _, s in sons do
		s:Destroy()
	end
	if not marche then
		return 0, #sons
	end
	return bons, refuses
end

-- Charge les sons à l'avance et vérifie qu'ils marchent.
function Sons.precharger()
	if not RunService:IsClient() then
		return
	end
	task.spawn(function()
		changerEtat("chargement")
		local bons, refuses = 0, 0
		if Config.SONS.BIBLIOTHEQUE then
			bons, refuses = chargerPro(false)
		end
		if bons > 0 then
			changerEtat("ok")
			print(`[Hookshot] Sons chargés ({bons} sons de la bibliothèque Roblox).`)
			if refuses > 0 then
				warn(`[Hookshot] {refuses} sons refusés par Roblox : l'ancien audio les remplace.`)
				chargerAtlas()
			end
			chargerPro(true)
			return
		end
		local e = chargerAtlas()
		if e == "aucun" and next(Config.SONS.SEPARES) ~= nil then
			changerEtat("ok")
		else
			changerEtat(e :: EtatAudio)
		end
		if etatAudio == "ok" then
			print(`[Hookshot] Sons chargés (ancien audio {idAudio()}).`)
		else
			warn("[Hookshot] " .. Sons.explication())
		end
	end)
end

-- Si l'ID est changé pendant la partie (attribut de SoundService), on revérifie.
if RunService:IsClient() then
	SoundService:GetAttributeChangedSignal("IdAudio"):Connect(function()
		Sons.precharger()
	end)
end

return Sons
