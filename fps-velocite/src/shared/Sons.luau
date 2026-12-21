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

local function idAudio(): number
	local attr = SoundService:GetAttribute("IdAudio")
	local id = if typeof(attr) == "number" and attr > 0 then attr else Config.SONS.ID_AUDIO
	return id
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
	elseif idAudio() > 0 and region then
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

-- Charge le fichier audio à l'avance (évite le petit silence au premier tir).
function Sons.precharger()
	if not RunService:IsClient() then
		return
	end
	task.spawn(function()
		if idAudio() > 0 then
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. tostring(idAudio())
			pcall(function()
				ContentProvider:PreloadAsync({ s })
			end)
			s:Destroy()
		elseif not Sons.disponible() then
			warn(
				"[Velocite] Pas encore de fichier audio : importe sons/VelociteAudio.ogg dans Roblox et colle son ID "
					.. "dans l'attribut IdAudio de SoundService (voir le README). Sons de secours utilisés."
			)
		end
	end)
end

return Sons
