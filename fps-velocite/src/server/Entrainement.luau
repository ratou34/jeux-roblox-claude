--!strict
-- 🏋️ LE CENTRE D'ENTRAÎNEMENT : trois parcours chronométrés et un stand de tir, loin au-dessus de l'arène.
-- Construit la première fois qu'un joueur y entre. La partie continue sans lui pendant ce temps.
-- Le serveur suit aussi les joueurs de porte en porte : un temps inventé est refusé.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Kit = require(script.Parent.Cartes.Kit)
local Combat = require(script.Parent.Combat)
local Mesures = require(script.Parent.Mesures)
local Profil = require(script.Parent.Profil)
local RecordsMonde = require(script.Parent.RecordsMonde)

local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local Entrainement = {}

local ORIGINE = Parcours.ORIGINE
local SOL = S(58, 63, 74, M.SmoothPlastic, 0, 0.06)
local DESSOUS = S(30, 33, 40, M.Metal)
local JOINT = S(82, 89, 103, M.SmoothPlastic)
local MUR = S(196, 204, 216, M.SmoothPlastic, 0, 0.04)
local ARMATURE = S(70, 76, 88, M.Metal)
local BLEU = S(70, 150, 255, M.Neon)
local VERT = S(70, 225, 140, M.Neon)
local ORANGE = S(255, 130, 45, M.Neon)
local BLANC = S(235, 242, 255, M.Neon)
local FANTOME = S(90, 120, 170, M.ForceField, 0.75)

type K = Kit.Kit

--------------------------------------------------------------------------------
-- La « tortue » : elle avance, et pose le parcours derrière elle
--------------------------------------------------------------------------------

type Tortue = {
	k: K,
	id: string,
	cf: CFrame, -- là où elle est, tournée vers la suite (-Z), au niveau du sol
	portes: number,
}

local function devant(t: Tortue, d: number, y: number?, x: number?): CFrame
	return t.cf * CFrame.new(x or 0, y or 0, -d)
end

-- Une plateforme de `long` studs, avec ses bords lumineux ; la tortue va au bout.
local function plate(t: Tortue, long: number, large: number?, bord: Kit.Style?)
	local k, l = t.k, large or 24
	local neon = bord or BLEU
	k:dans(devant(t, long / 2), function()
		k:bloc(V(l, 2, long), CFrame.new(0, -1, 0), SOL)
		k:decor(function()
			k:bloc(V(l - 3, 3, long - 3), CFrame.new(0, -3.4, 0), DESSOUS)
			for _, s in { -1, 1 } do
				k:bloc(V(0.35, 0.35, long), CFrame.new(s * l / 2, -0.1, 0), neon)
				k:bloc(V(l, 0.35, 0.35), CFrame.new(0, -0.1, s * long / 2), neon)
				k:bloc(V(0.6, 2.2, long * 0.6), CFrame.new(s * (l / 2 + 0.1), -1.1, 0), ARMATURE)
			end
			for i = 1, math.floor(long / 8) do
				k:bloc(V(l - 1, 0.05, 0.15), CFrame.new(0, 0.02, long / 2 - i * 8), JOINT)
			end
			-- un réacteur dessous : les plateformes flottent
			k:cylindre(math.min(l, long) * 0.16, 1.6, CFrame.new(0, -5.6, 0), ARMATURE)
			k:cylindre(math.min(l, long) * 0.12, 0.5, CFrame.new(0, -6.5, 0), neon)
		end)
	end)
	t.cf = devant(t, long)
end

-- Du vide : on avance de `d` et on monte de `dy`
local function vide(t: Tortue, d: number, dy: number?)
	t.cf = devant(t, d, dy or 0)
end

local function tourner(t: Tortue, degres: number)
	t.cf *= CFrame.Angles(0, math.rad(degres), 0)
end

-- Une descente (pour glisser) : `long` studs au sol, `bas` studs plus bas, puis une petite lèvre
local function descente(t: Tortue, long: number, bas: number)
	local k = t.k
	k:dans(devant(t, long / 2, -bas / 2), function()
		-- la pente de Kit.coin monte vers +Z : c'est bien là d'où l'on vient
		k:bloc(V(24, 2, long), CFrame.new(0, -bas / 2 - 1, 0), DESSOUS)
		k:coin(V(24, bas, long), CFrame.new(), SOL)
		k:decor(function()
			local pente = CFrame.Angles(math.atan2(bas, long), 0, 0)
			local n = math.floor(long / 9)
			for i = 0, n - 1 do -- des chevrons qui filent vers le bas
				local q = (i + 0.5) / n - 0.5
				for _, s in { -1, 1 } do
					k:bloc(V(5, 0.12, 0.7), CFrame.new(s * 2, -q * bas, -q * long) * pente * CFrame.Angles(0, s * -0.6, 0), VERT)
				end
			end
			for _, s in { -1, 1 } do
				k:bloc(V(0.4, 0.4, math.sqrt(long * long + bas * bas)), CFrame.new(s * 12, 0, 0) * pente, VERT)
			end
		end)
	end)
	t.cf = devant(t, long, -bas)
	plate(t, 8, 24, VERT)
end

-- Un mur pour courir, sur le côté (-1 à gauche, 1 à droite). `debut` : à combien de studs devant.
local function mur(t: Tortue, cote: number, debut: number, long: number, haut: number?, ecart: number?)
	local k, h = t.k, haut or 20
	k:dans(devant(t, debut + long / 2, h / 2 - 5, cote * (ecart or 10)), function()
		k:bloc(V(2, h, long), CFrame.new(), MUR)
		k:decor(function()
			for _, s in { -1, 1 } do
				k:bloc(V(2.6, 0.8, long + 0.6), CFrame.new(0, s * h / 2, 0), ARMATURE)
				k:bloc(V(2.6, h, 0.8), CFrame.new(0, 0, s * long / 2), ARMATURE)
			end
			-- des chevrons montrent le sens de la course
			local n = math.max(1, math.floor(long / 14))
			for i = 0, n - 1 do
				local z = long / 2 - (i + 0.5) * long / n
				for _, s in { -1, 1 } do
					k:bloc(V(0.15, 0.6, 3.6), CFrame.new(-cote * 1.05, s * 1.25, z) * CFrame.Angles(s * 0.75, 0, 0), ORANGE)
				end
			end
			k:bloc(V(0.15, 0.3, long - 2), CFrame.new(-cote * 1.05, h / 2 - 2, 0), BLANC)
			k:bloc(V(0.15, 0.3, long - 2), CFrame.new(-cote * 1.05, -h / 2 + 2, 0), BLANC)
		end)
	end)
end

local function grappin(t: Tortue, d: number, y: number, x: number?)
	t.k:grappin((devant(t, d, y, x)).Position)
	-- (Kit.grappin place dans le repère du kit : la tortue est déjà en coordonnées du monde)
end

-- Une porte à `d` studs devant : un anneau à traverser. `texte` : la leçon qui commence ici.
local function porte(t: Tortue, d: number, action: string?, texte: string?, cibles: boolean?)
	local k = t.k
	t.portes += 1
	local cf = devant(t, d, 7)
	local m = k:groupe("Porte", cf, function()
		k:decor(function()
			k:dans(cf, function()
				local n = 14
				for i = 0, n - 1 do
					local a = i / n * 2 * math.pi
					local b = k:bloc(V(3.5, 0.55, 0.9), CFrame.Angles(0, 0, a) * CFrame.new(0, 7.4, 0), BLEU)
					b.Name = "Lueur"
					if i % 2 == 0 then
						k:bloc(V(2.4, 1.1, 1.6), CFrame.Angles(0, 0, a) * CFrame.new(0, 8.1, 0), ARMATURE)
					end
				end
			end)
		end)
	end)
	m:SetAttribute("Parcours", t.id)
	m:SetAttribute("Numero", t.portes)
	m:SetAttribute("Action", action)
	m:SetAttribute("Texte", texte)
	m:SetAttribute("Cibles", cibles)
	CollectionService:AddTag(m, "PorteParcours")
end

local function trampoline(t: Tortue, d: number, saut: number, poussee: number)
	local p = devant(t, d, 0.05).Position
	t.k:trampoline(p, saut, t.cf.LookVector, poussee)
end

local function cible(t: Tortue, d: number, y: number, x: number)
	local k = t.k
	local cf = devant(t, d, y, x)
	local m = k:groupe("Cible", cf, function()
		k:dans(cf * CFrame.Angles(math.pi / 2, 0, 0), function()
			for i, r in { 3.4, 2.3, 1.1 } do
				k:cylindre(r, 0.4 + i * 0.12, CFrame.new(), if i % 2 == 1 then ORANGE else BLANC)
			end
		end)
	end)
	m:SetAttribute("Parcours", t.id)
	CollectionService:AddTag(m, "CibleParcours")
end

--------------------------------------------------------------------------------
-- Les trois parcours
--------------------------------------------------------------------------------

local TRACES: { [string]: (Tortue) -> () } = {}

function TRACES.Decouverte(t)
	plate(t, 34)
	t.cf = devant(t, -34)
	porte(t, 16, "courir", "Cours vers l'anneau. Le sprint est automatique.")
	vide(t, 34)
	vide(t, 10)
	porte(t, 11, "saut", "Saute par-dessus le vide. Un deuxième appui en l'air fait un double saut.")
	plate(t, 22)
	vide(t, 24, 2)
	porte(t, 10, "glisser", "Glisse dans la descente : tu accélères. Puis saute au bout, sans ralentir.")
	plate(t, 20)
	descente(t, 60, 20)
	vide(t, 32, -2)
	porte(t, 12, "dash", "Le vide est large : saute, resaute, puis dashe en l'air.")
	plate(t, 24)
	vide(t, 36, -2)
	porte(t, 10, "", "Saute vers le mur et longe-le : tu cours dessus tout seul.")
	plate(t, 24)
	mur(t, -1, -4, 72)
	vide(t, 62, -4)
	porte(t, 10, "saut", "D'un mur à l'autre : pendant la course murale, saute pour rebondir en face.")
	plate(t, 24)
	mur(t, -1, -4, 50)
	mur(t, 1, 42, 52)
	vide(t, 88, -4)
	porte(t, 10, "grappin", "Vise le point jaune et lance ton grappin. En l'air, il est illimité.")
	plate(t, 24)
	grappin(t, 48, 32)
	vide(t, 92, 6)
	porte(t, 10, "", "Un trampoline ! Saute dessus et garde la direction.")
	plate(t, 32)
	trampoline(t, -5, 140, 30)
	vide(t, 14, 36)
	porte(t, 16, "tirer", "Touche les trois cibles pour ouvrir l'arrivée.", false)
	plate(t, 46, 34)
	cible(t, 34, 8, -16)
	cible(t, 44, 13, 0)
	cible(t, 34, 8, 16)
	porte(t, -8, nil, nil, true)
end

function TRACES.Faille(t)
	plate(t, 30)
	porte(t, -14)
	descente(t, 72, 28)
	vide(t, 42, -4)
	plate(t, 18)
	porte(t, -9)
	mur(t, -1, -3, 60)
	vide(t, 54, -3)
	plate(t, 22)
	tourner(t, 45)
	porte(t, 0)
	plate(t, 14)
	grappin(t, 40, 30)
	vide(t, 78, 8)
	plate(t, 22)
	tourner(t, 45)
	porte(t, 0)
	plate(t, 12)
	mur(t, 1, -3, 48)
	mur(t, -1, 40, 48)
	mur(t, 1, 82, 48)
	vide(t, 126, -6)
	plate(t, 22)
	porte(t, -10)
	trampoline(t, -4, 135, 26)
	vide(t, 14, 32)
	plate(t, 36)
	tourner(t, -90)
	porte(t, 0)
	plate(t, 14)
	descente(t, 66, 26)
	vide(t, 56, -8)
	plate(t, 20)
	porte(t, -10)
	grappin(t, 52, 32, -6)
	grappin(t, 118, 38, 6)
	vide(t, 160, 10)
	plate(t, 34)
	porte(t, -16)
end

function TRACES.Vertige(t)
	-- la tour, au centre : ses faces servent de murs de course
	local k = t.k
	local cote = 64
	local centre = devant(t, 20 + cote / 2, 0, -(14 + cote / 2))
	k:dans(centre, function()
		k:bloc(V(cote, 250, cote), CFrame.new(0, 105, 0), MUR)
		k:decor(function()
			for i = 0, 9 do
				k:bloc(V(cote + 1.2, 1.4, cote + 1.2), CFrame.new(0, -12 + i * 26, 0), ARMATURE)
				k:bloc(V(cote + 1.6, 0.35, cote + 1.6), CFrame.new(0, -10.6 + i * 26, 0), if i % 2 == 0 then BLEU else ORANGE)
			end
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					k:bloc(V(2, 250, 2), CFrame.new(sx * cote / 2, 105, sz * cote / 2), ARMATURE)
				end
			end
		end)
	end)
	t.cf = devant(t, -6)
	plate(t, 26)
	porte(t, -8)
	-- on tourne autour en montant ; à chaque côté, une façon différente de grimper
	for etage = 0, 7 do
		local genre = etage % 4
		if genre == 0 then -- trampoline puis course sur la face de la tour
			trampoline(t, -5, 125, 22)
			vide(t, 12, 28)
			plate(t, 14)
			vide(t, 38, -4)
		elseif genre == 1 then -- grappin
			grappin(t, 34, 44)
			vide(t, 64, 26)
		elseif genre == 2 then -- marches flottantes
			vide(t, 14, 7)
			plate(t, 8, 14, ORANGE)
			vide(t, 16, 9)
			plate(t, 8, 14, ORANGE)
			vide(t, 18, 8)
		else -- course murale puis saut par-dessus
			mur(t, 1, 24, 26, 26, 15)
			vide(t, 64, 2)
		end
		plate(t, 28)
		t.cf = devant(t, -14)
		tourner(t, 90)
		porte(t, 0)
		t.cf = devant(t, 14)
	end
	grappin(t, 24, 40, -16)
	vide(t, 34, 30)
	plate(t, 34, 34)
	porte(t, -14)
end

-- 🎯 Le stand de tir : une plateforme face à un grand fond sombre. Les cibles, elles, sont chez le joueur
-- (Stand.client.luau) : plusieurs personnes peuvent s'y entraîner sans se gêner.
local function construireStand(dossier: Instance)
	local kit = Kit.nouveau(dossier, BLEU.couleur)
	local t: Tortue = { k = kit, id = Parcours.STAND.id, cf = CFrame.new(ORIGINE + V(#Parcours.liste * Parcours.ECART, 0, 0)), portes = 0 }
	kit:dans(t.cf, function()
		kit:decor(function()
			kit:bloc(V(130, 70, 3), CFrame.new(0, 14, -112), SOL)
			for i = -3, 3 do
				kit:bloc(V(0.3, 70, 0.4), CFrame.new(i * 18, 14, -110.4), JOINT)
			end
			for _, s in { -1, 1 } do
				kit:bloc(V(3, 70, 84), CFrame.new(s * 65, 14, -70), DESSOUS)
				kit:bloc(V(0.4, 0.4, 84), CFrame.new(s * 63.3, 40, -70), BLEU)
				kit:bloc(V(0.4, 0.4, 84), CFrame.new(s * 63.3, -14, -70), BLEU)
				kit:bloc(V(130, 0.5, 0.5), CFrame.new(0, 14 + s * 34, -110.2), BLEU)
			end
			for _, z in { 40, 60, 80, 100 } do -- des repères de distance, au fond du trou
				kit:bloc(V(126, 0.3, 0.5), CFrame.new(0, -20, -z), JOINT)
			end
		end)
		kit:lumiere(V(0, 34, -60), Color3.fromRGB(200, 220, 255), 90, 1.4)
	end)
	plate(t, 34, 60)
	kit:dans(t.cf, function()
		kit:bloc(V(60, 3, 1.2), CFrame.new(0, 1.5, 0.6), DESSOUS) -- un rebord : on ne tombe pas en visant
		kit:decor(function()
			kit:bloc(V(60, 0.3, 0.3), CFrame.new(0, 3.1, 0), BLEU)
		end)
	end)
end

local construit = false
local function construire()
	if construit then
		return
	end
	construit = true
	local dossier = Instance.new("Folder")
	dossier.Name = "Entrainement"
	for i, def in Parcours.liste do
		local kit = Kit.nouveau(dossier, BLEU.couleur)
		local depart = CFrame.new(ORIGINE + V((i - 1) * Parcours.ECART, 0, 0))
		local t: Tortue = { k = kit, id = def.id, cf = depart, portes = 0 }
		TRACES[def.id](t)
		-- quelques anneaux géants au loin : on voit qu'on avance
		kit:decor(function()
			for j = 1, 5 do
				kit:dans(depart * CFrame.new(0, 10, -j * 150) * CFrame.Angles(math.pi / 2, 0, 0), function()
					kit:anneau(110 + j * 6, 3, 5, CFrame.identity, FANTOME, 18)
				end)
			end
		end)
		for _, d in dossier:GetDescendants() do
			if d:IsA("Model") and d.Name == "Porte" and d:GetAttribute("Parcours") == def.id then
				d:SetAttribute("Derniere", d:GetAttribute("Numero") == t.portes)
			end
		end
	end
	construireStand(dossier)
	dossier.Parent = workspace
end

--------------------------------------------------------------------------------
-- Les joueurs qui s'entraînent
--------------------------------------------------------------------------------

type Course = { stand: boolean, id: string, etape: number, debut: number, avant: Vector3?, portes: { Vector3 }, depart: CFrame, attente: number?, tempsJoueur: number?, tirs: number? }
local courses: { [Player]: Course } = {}

function Entrainement.actif(joueur: Player): boolean
	return courses[joueur] ~= nil
end

-- Il part jouer ailleurs (un duel) : on l'oublie, sans le faire réapparaître
function Entrainement.oublier(joueur: Player)
	courses[joueur] = nil
	joueur:SetAttribute("Entrainement", nil)
end

-- Où le joueur doit apparaître (nil s'il n'est pas à l'entraînement)
function Entrainement.depart(joueur: Player): CFrame?
	local c = courses[joueur]
	return if c then c.depart else nil
end

local function portesDe(id: string): { Vector3 }
	local liste: { Vector3 } = {}
	for _, m in CollectionService:GetTagged("PorteParcours") do
		if m:GetAttribute("Parcours") == id then
			liste[m:GetAttribute("Numero") :: number] = (m :: Model):GetPivot().Position
		end
	end
	return liste
end

local function finir(joueur: Player, c: Course, temps: number)
	local def = Parcours.def(c.id) :: Parcours.Def
	local d = Profil.donnees(joueur)
	if not d then
		return
	end
	temps = math.floor(temps * 1000 + 0.5) / 1000
	local cle = "temps_" .. c.id
	local ancien = d.stats[cle]
	local record = ancien == nil or temps * 1000 < ancien
	if record then
		Profil.fixer(joueur, cle, math.floor(temps * 1000 + 0.5))
	end
	-- chaque médaille est payée une seule fois ; l'or paie aussi l'argent et le bronze
	local medaille = Parcours.medaille(def, temps)
	local avant = 4 - (d.stats["medaille_" .. c.id] or 0) -- gardée en 1 = bronze … 3 = or
	local gain = 0
	if medaille and medaille < avant then
		for m = medaille, math.min(avant - 1, 3) do
			gain += def.gains[m]
		end
		Profil.fixer(joueur, "medaille_" .. c.id, 4 - medaille)
		Profil.gagner(joueur, gain, `{def.nom} : médaille {string.lower(Parcours.MEDAILLES[medaille])}`)
	end
	Profil.compter(joueur, "parcours")
	local monde = RecordsMonde.proposer(c.id, temps, joueur.DisplayName) and RecordsMonde.connu(c.id)
	RecordsMonde.envoyer(joueur, c.id, d.stats[cle] or 0)
	Profil.envoyer(joueur)
	Remotes.Entrainement:FireClient(joueur, "resultat", { id = c.id, temps = temps, record = record, ancien = if ancien then ancien / 1000 else nil, medaille = medaille, gain = gain, monde = monde })
end

-- La fin d'une série au stand de tir. Les cibles sont chez le joueur : on vérifie la durée, et que le score est possible
-- (trois cibles par seconde au plus, et autant de tirs reçus ici qu'il en faut : l'Éventail peut en toucher trois d'un coup).
local function finirStand(joueur: Player, c: Course, score: number)
	local def = Parcours.STAND
	local duree = os.clock() - c.debut
	local d = Profil.donnees(joueur)
	if not d or c.etape ~= 1 or duree < def.duree - 1 or duree > def.duree + 6 or score ~= math.floor(score) or score < 0 or score > def.duree * 3 or score > (Combat.visee(joueur).tirs - (c.tirs or 0)) * 3 then
		return
	end
	c.etape = 0
	Profil.record(joueur, "score_Stand", score)
	local medaille = Parcours.medailleStand(score)
	local avant = 4 - (d.stats.medaille_Stand or 0)
	local gain = 0
	if medaille and medaille < avant then
		for m = medaille, math.min(avant - 1, 3) do
			gain += def.gains[m]
		end
		Profil.fixer(joueur, "medaille_Stand", 4 - medaille)
		Profil.gagner(joueur, gain, `{def.nom} : médaille {string.lower(Parcours.MEDAILLES[medaille])}`)
	end
	local monde = RecordsMonde.proposer(def.id, score, joueur.DisplayName) and RecordsMonde.connu(def.id)
	RecordsMonde.envoyer(joueur, def.id, d.stats.score_Stand or 0)
	Profil.envoyer(joueur)
	Remotes.Entrainement:FireClient(joueur, "resultat", { id = def.id, gain = gain, monde = monde })
end

local ECART_TEMPS = 0.3 -- secondes : au-delà, c'est le temps du serveur qui compte

-- Arrivée vue par le serveur : on garde le temps du joueur s'il est crédible (il est plus précis)
local function valider(joueur: Player, c: Course)
	local serveur, sien = c.debut, c.tempsJoueur
	c.attente, c.tempsJoueur, c.etape = nil, nil, 0
	finir(joueur, c, if sien and math.abs(sien - serveur) < ECART_TEMPS then sien else serveur)
end

local function suivre()
	local t = os.clock()
	for joueur, c in courses do
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if c.attente and t > c.attente then
			-- le joueur n'a pas annoncé d'arrivée (il lui reste des cibles à toucher) : la course continue
			c.attente, c.etape = nil, #c.portes - 1
			c.debut = t - c.debut - 2
		end
		if not racine then
			c.avant = nil
			continue
		end
		local p = racine.Position
		if c.stand then
			if p.Y < c.depart.Position.Y - 40 then
				(perso :: Model):PivotTo(c.depart) -- tombé du stand
			end
			continue
		end
		local avant = c.avant or p
		c.avant = p
		if (p - avant).Magnitude > 60 then
			continue -- ramené à une porte
		end
		-- le départ se repasse autant qu'on veut : ça relance le chrono
		if c.etape <= 1 and not c.attente and Parcours.traverse(avant, p, c.portes[1], 3) then
			c.etape = 1
			c.debut = t
			c.tempsJoueur = nil
		elseif c.etape >= 1 and c.portes[c.etape + 1] and Parcours.traverse(avant, p, c.portes[c.etape + 1], 5) then
			c.etape += 1
			if c.etape == #c.portes then
				c.debut = t - c.debut -- devient le temps vu par le serveur
				c.attente = t + 2
				if c.tempsJoueur then
					valider(joueur, c)
				end
			end
		end
	end
end

-- `replacer` : fait réapparaître le joueur (Partie.luau)
function Entrainement.demarrer(replacer: (Player) -> ())
	local derniers: { [Player]: number } = {}
	Remotes.Entrainement.OnServerEvent:Connect(function(joueur: Player, quoi: any, valeur: any)
		local c = courses[joueur]
		if quoi == "entrer" or quoi == "quitter" then
			-- entrer et sortir fait réapparaître : pas plus d'une fois par seconde
			local t = os.clock()
			if t - (derniers[joueur] or -10) < 1 then
				return
			end
			derniers[joueur] = t
		end
		if quoi == "entrer" then
			local stand = valeur == Parcours.STAND.id
			local def = if stand then Parcours.STAND else Parcours.def(valeur)
			if not def or (c and c.id == def.id) or joueur:GetAttribute("Duel") then
				return
			end
			Mesures.choix(joueur, "Entraînement")
			construire()
			local portes = portesDe(def.id)
			local depart = if stand
				then CFrame.new(Parcours.STAND_ICI)
				else CFrame.new(portes[1] + V(0, -3.4, Parcours.RECUL)) -- les parcours partent vers -Z
			courses[joueur] = { stand = stand, id = def.id, etape = 0, debut = 0, avant = nil, portes = portes, depart = depart }
			joueur:SetAttribute("Entrainement", def.id)
			replacer(joueur)
		elseif quoi == "quitter" and c then
			courses[joueur] = nil
			joueur:SetAttribute("Entrainement", nil)
			replacer(joueur)
		elseif quoi == "recommencer" and c then
			c.etape, c.avant, c.attente, c.tempsJoueur = 0, nil, nil, nil
		elseif c and c.stand then
			if quoi == "debut" then
				c.etape, c.debut, c.tirs = 1, os.clock(), Combat.visee(joueur).tirs
			elseif quoi == "fini" and typeof(valeur) == "number" and valeur == valeur then
				finirStand(joueur, c, valeur)
			end
		elseif quoi == "fini" and c and typeof(valeur) == "number" and valeur == valeur then
			c.tempsJoueur = valeur
			if c.attente then
				valider(joueur, c)
			end
		end
	end)
	RunService.Heartbeat:Connect(suivre)
	Players.PlayerRemoving:Connect(function(joueur)
		courses[joueur] = nil
		derniers[joueur] = nil
	end)
end

return Entrainement
