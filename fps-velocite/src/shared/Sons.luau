--!strict
-- 🔊 LES SONS
-- Tous les bruitages et les deux musiques sont dans UN SEUL fichier audio, fabriqué par
-- sons/generer_sons.py : sons/VelociteAudio.ogg. Chaque son en est une « région »
-- (début + durée, voir SonsAtlas.luau) que l'on lit avec Sound.PlaybackRegion.
--
-- Pour entendre le jeu : importe VelociteAudio.ogg dans Roblox (une seule fois), puis colle
-- son ID dans l'attribut « IdAudio » de SoundService (ou dans Config.SONS.ID_AUDIO).
-- Sans ID, quelques sons de secours intégrés à Roblox sont utilisés.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Atlas = require(ReplicatedStorage.Shared.SonsAtlas)

export type Options = {
	position: Vector3?, -- son 3D à cet endroit
	parent: Instance?, -- son 3D qui suit cette pièce / cet attachment
	volume: number?, -- multiplie le volume de base
	vitesse: number?, -- hauteur (1 = normal)
	variation: number?, -- variation aléatoire de hauteur (0.05 = ±5 %)
	groupe: string?, -- "Effets" (défaut), "Interface", "Musique"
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
local etatAudio: EtatAudio = "aucun"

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
	touche = "rbxasset://sounds/electronicpingshort.wav",
	touche_tete = "rbxasset://sounds/electronicpingshort.wav",
	elimination = "rbxasset://sounds/electronicpingshort.wav",
	menu_clic = "rbxasset://sounds/electronicpingshort.wav",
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
	return idAudio() > 0 or next(Config.SONS.SEPARES) ~= nil
end

local function groupe(nom: string?): SoundGroup?
	return SoundService:FindFirstChild(nom or "Effets") :: SoundGroup?
end

-- Crée (sans le jouer) un Sound réglé sur la région « nom ». nil si le son n'existe pas.
local function fabriquer(nom: string, opts: Options?, boucle: boolean?): Sound?
	local o: Options = opts or {}
	local region = Atlas[nom]
	local s = Instance.new("Sound")
	s.Name = nom
	local volumeBase = 0.6
	local idSepare = Config.SONS.SEPARES[nom]
	if idSepare and idSepare > 0 then
		s.SoundId = "rbxassetid://" .. tostring(idSepare)
		volumeBase = if region then region.volume else 0.6
	elseif idAudio() > 0 and region and etatAudio ~= "refuse" and etatAudio ~= "mauvais" then
		s.SoundId = "rbxassetid://" .. tostring(idAudio())
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(region.debut, region.debut + region.duree)
		s.LoopRegion = NumberRange.new(region.debut, region.debut + region.duree)
		s.TimePosition = region.debut
		volumeBase = region.volume
	elseif SECOURS[nom] then
		s.SoundId = SECOURS[nom]
		volumeBase = 0.5
	else
		s:Destroy()
		return nil
	end
	s.Looped = boucle == true
	s.Volume = volumeBase * (o.volume or 1)
	s:SetAttribute("VolumeBase", volumeBase)
	local variation = o.variation or 0
	s.PlaybackSpeed = (o.vitesse or 1) * (1 + (math.random() * 2 - 1) * variation)
	s.SoundGroup = groupe(o.groupe)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = o.portee or 360
	return s
end

-- Joue un son une fois. Sans position ni parent : son « dans la tête » (2D).
function Sons.jouer(nom: string, opts: Options?): Sound?
	if not RunService:IsClient() then
		return nil
	end
	local o: Options = opts or {}
	local s = fabriquer(nom, o, false)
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
	local region = Atlas[nom]
	local duree = (if region then region.duree else 3) / math.max(s.PlaybackSpeed, 0.05) + 0.2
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
	local s = if RunService:IsClient() then fabriquer(nom, opts, true) else nil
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
			self.son.PlaybackSpeed = v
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

--------------------------------------------------------------------------------
-- Musique : deux pistes en boucle, avec fondu enchaîné
--------------------------------------------------------------------------------

local pistes: { [string]: Sound } = {}
local pisteActuelle: string? = nil

function Sons.musique(nom: string?)
	if not RunService:IsClient() or nom == pisteActuelle then
		return
	end
	pisteActuelle = nom
	local info = TweenInfo.new(2.5, Enum.EasingStyle.Sine)
	for cle, s in pistes do
		if cle ~= nom then
			TweenService:Create(s, info, { Volume = 0 }):Play()
		end
	end
	if not nom then
		return
	end
	local s = pistes[nom]
	if not s then
		local nouveau = fabriquer(nom, { groupe = "Musique" }, true)
		if not nouveau then
			return
		end
		nouveau.Volume = 0
		nouveau.Parent = SoundService
		nouveau:Play()
		pistes[nom] = nouveau
		s = nouveau
	end
	local cible = (s:GetAttribute("VolumeBase") :: number?) or 0.45
	TweenService:Create(s, info, { Volume = cible }):Play()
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
		return "Sons désactivés : importe sons/VelociteAudio.ogg dans Roblox, puis colle son ID dans "
			.. "SoundService > Attributs > IdAudio (voir le README)."
	elseif etatAudio == "chargement" then
		return `Chargement des sons (audio {id})…`
	elseif etatAudio == "refuse" then
		return `Roblox refuse l'audio {id} : il est peut-être encore en vérification (attends quelques minutes), `
			.. "ou le jeu n'appartient pas au compte qui a importé l'audio (publie le jeu avec ce compte)."
	elseif etatAudio == "mauvais" then
		return `L'audio {id} n'est pas VelociteAudio.ogg (il doit durer 1 min 47). Vérifie le fichier importé.`
	end
	return "Sons chargés."
end

-- Charge le fichier audio à l'avance et vérifie qu'il marche.
function Sons.precharger()
	if not RunService:IsClient() then
		return
	end
	task.spawn(function()
		local id = idAudio()
		if id == 0 then
			changerEtat(if next(Config.SONS.SEPARES) ~= nil then "ok" else "aucun")
			if etatAudio == "aucun" then
				warn("[Velocite] " .. Sons.explication())
			end
			return
		end
		changerEtat("chargement")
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
		if not s.IsLoaded or statut == Enum.AssetFetchStatus.Failure then
			changerEtat("refuse")
			warn("[Velocite] " .. Sons.explication())
		elseif s.TimeLength < 100 or s.TimeLength > 115 then
			changerEtat("mauvais")
			warn(`[Velocite] {Sons.explication()} (durée lue : {math.floor(s.TimeLength)} s)`)
		else
			changerEtat("ok")
			print(`[Velocite] Sons chargés (audio {id}, {math.floor(s.TimeLength)} s).`)
		end
		s:Destroy()
	end)
end

-- Si l'ID est changé pendant la partie (attribut de SoundService), on revérifie.
if RunService:IsClient() then
	SoundService:GetAttributeChangedSignal("IdAudio"):Connect(function()
		for _, piste in pistes do
			piste:Destroy()
		end
		table.clear(pistes)
		local voulue = pisteActuelle
		pisteActuelle = nil
		Sons.precharger()
		if voulue then
			Sons.musique(voulue)
		end
	end)
end

return Sons
