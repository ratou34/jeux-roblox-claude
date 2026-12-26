--!strict
-- 🪖 TENIR SON ARME À DEUX MAINS (vu par les autres). Roblox tient tout objet d'une main, bras tendu : ici le corps se met
-- de trois quarts, l'arme contre l'épaule, la main gauche dessous. La tête, elle, continue de regarder devant.
-- Seulement à l'écran : le serveur n'en sait rien. Le corps doit être en R15 (sinon rien ne change).
--
-- Tout se calcule une fois, dans le repère du buste ; ensuite il suffit de reposer les articulations à chaque image, juste
-- après l'animation de Roblox (RunService.PreSimulation) : c'est l'usage prévu de « Transform ».

local Tenue = {}

local V = Vector3.new

type Articulation = { objet: any, a: CFrame, b: CFrame } -- pièce 2 = pièce 1 * a * Transform * b:Inverse()
type Pose = { articulation: Articulation, valeur: CFrame }
export type Tenue = {
	poses: { Pose }, -- les bras : toujours la même valeur
	taille: Articulation?, -- le buste et la tête : ajoutés au mouvement de l'animation
	cou: Articulation?,
	quart: number, -- de combien le buste tourne
	bassin: Articulation?,
	jambes: { Pose }, -- en glissade
	ecrits: { [any]: { base: CFrame, ecrit: CFrame } },
}

-- Les postures des mouvements, de 0 (rien) à 1. mur : de -1 (le mur est à sa gauche) à 1 (à sa droite)
export type Posture = { glisse: number, mur: number, vol: number }

local QUART = math.rad(38) -- le buste tourne d'autant
-- où est la poignée, devant le corps (avant de tourner le buste), en longueurs de bras à partir du milieu des épaules
local PLACES: { [string]: Vector3 } = {
	Pulsar = V(0.36, -0.22, -0.62),
	Eventail = V(0.36, -0.22, -0.62),
	Aiguille = V(0.36, -0.2, -0.62),
	Comete = V(0.5, -0.16, -0.6),
}

-- La pose de vitrine (accueil) : l'arme en travers de la poitrine, on la voit de côté en entier
local VITRINE = V(0.26, -0.62, -0.72)
local TRAVERS = CFrame.lookAt(Vector3.zero, V(-0.88, 0.42, -0.2))

-- En glissade : assis en arrière, une jambe tendue devant, l'autre repliée
local GLISSE = CFrame.new(0, -1.3, 0) * CFrame.Angles(math.rad(24), 0, 0)
local GLISSE_JAMBES: { [string]: number } = { RightHip = 56, RightKnee = -6, LeftHip = 84, LeftKnee = -98 }

-- Les anciens corps ont des Motor6D, les nouveaux des AnimationConstraint : même calcul.
local function articulation(perso: Model, nom: string): Articulation?
	for _, d in perso:GetDescendants() do
		if d.Name == nom then
			if d:IsA("Motor6D") then
				return { objet = d, a = d.C0, b = d.C1 }
			elseif d.ClassName == "AnimationConstraint" then
				local c = d :: any
				if c.Attachment0 and c.Attachment1 then
					return { objet = d, a = c.Attachment0.CFrame, b = c.Attachment1.CFrame }
				end
			end
		end
	end
	return nil
end

-- La place d'une pièce au repos, dans le repère de celle qui la porte (« Neck » : la tête dans celui du buste)
function Tenue.repos(perso: Model, nom: string): CFrame?
	local a = articulation(perso, nom)
	return if a then a.a * a.b:Inverse() else nil
end

-- Un repère dont -Y suit `bas` et -Z va plutôt vers `devant` : un bras au repos pend le long de -Y et se plie vers -Z.
local function repere(bas: Vector3, devant: Vector3): CFrame
	local y = -bas.Unit
	local x = y:Cross(-devant).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end

-- La pièce dont le point `p` va en `ici` et le point `q` dans la direction de `la`
local function placer(p: Vector3, q: Vector3, ici: Vector3, la: Vector3, pli: Vector3, pliLocal: Vector3): CFrame
	local rotation = repere(la - ici, pli) * repere(q - p, pliLocal):Inverse()
	return CFrame.new(ici) * rotation * CFrame.new(-p)
end

type Bras = { epaule: Articulation, coude: Articulation, poignet: Articulation }
local function bras(perso: Model, cote: string): Bras?
	local e, c, p = articulation(perso, cote .. "Shoulder"), articulation(perso, cote .. "Elbow"), articulation(perso, cote .. "Wrist")
	return if e and c and p then { epaule = e, coude = c, poignet = p } else nil
end

local function longueurs(b: Bras): (number, number)
	return (b.coude.a.Position - b.epaule.b.Position).Magnitude, (b.poignet.a.Position - b.coude.b.Position).Magnitude
end

-- Plie un bras pour que son poignet arrive en `cible` ; le coude part vers `coude`. Renvoie l'avant-bras.
local function plier(b: Bras, cible: Vector3, coude: Vector3, poses: { Pose }): CFrame
	local s = b.epaule.a.Position
	local l1, l2 = longueurs(b)
	local vers = cible - s
	local d = math.clamp(vers.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.985)
	local axe = vers.Unit
	local cosinus = math.clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
	local cotePli = (coude - axe * coude:Dot(axe)).Unit
	local e = s + axe * (l1 * cosinus) + cotePli * (l1 * math.sqrt(1 - cosinus * cosinus))
	local poignet = s + axe * d
	local haut = placer(b.epaule.b.Position, b.coude.a.Position, s, e, poignet - e, -Vector3.zAxis)
	local avant = placer(b.coude.b.Position, b.poignet.a.Position, e, poignet, s - e, -Vector3.zAxis)
	table.insert(poses, { articulation = b.epaule, valeur = b.epaule.a:Inverse() * haut * b.epaule.b })
	table.insert(poses, { articulation = b.coude, valeur = b.coude.a:Inverse() * haut:Inverse() * avant * b.coude.b })
	return avant
end

-- prise : la poignée de l'arme dans le repère de la main droite ; gauche : où se met la main gauche, dans celui de l'arme ;
-- vitrine : la pose pour montrer son arme
function Tenue.creer(perso: Model, nomArme: string, prise: CFrame, gauche: Vector3, vitrine: boolean?): Tenue?
	if not perso:FindFirstChild("UpperTorso") then
		return nil
	end
	local droit, gaucher = bras(perso, "Right"), bras(perso, "Left")
	local taille, cou = articulation(perso, "Waist"), articulation(perso, "Neck")
	if not droit or not gaucher or not taille or not cou then
		return nil
	end
	local poses: { Pose } = {}
	local quart = if vitrine then 0 else QUART
	local tourne = CFrame.Angles(0, -quart, 0) -- le buste, vu du bassin
	local l1, l2 = longueurs(droit)
	local milieu = (droit.epaule.a.Position + gaucher.epaule.a.Position) / 2
	local longueur = l1 + l2
	local place = if vitrine then VITRINE else PLACES[nomArme] or PLACES.Pulsar
	local arme = tourne:Inverse() * CFrame.new(milieu + place * longueur) -- (tout est dans le repère du buste)
	if vitrine then
		arme *= TRAVERS
	end
	-- la main droite est exactement sur la poignée, le canon vers l'avant
	local main = arme * prise:Inverse()
	local avant = plier(droit, (main * droit.poignet.b).Position, V(0.75, -1, 0.35), poses)
	-- (trop loin pour ce corps ? l'arme vient à la main : c'est toujours la main qui commande)
	local poignet = avant * droit.poignet.a
	main = CFrame.new(poignet.Position) * (main * droit.poignet.b).Rotation * droit.poignet.b:Inverse()
	table.insert(poses, { articulation = droit.poignet, valeur = poignet:Inverse() * main * droit.poignet.b })
	arme = main * prise
	-- la main gauche va sous le canon, aussi loin que le bras le permet
	local g1, g2 = longueurs(gaucher)
	local epaule = gaucher.epaule.a.Position
	local portee = (g1 + g2) * 0.96
	local paume = gaucher.poignet.b.Position.Magnitude + 0.12
	local cible = arme * gauche
	for i = 0, 10 do
		cible = arme * V(gauche.X, gauche.Y, gauche.Z * (1 - i * 0.06)) - Vector3.yAxis * (if vitrine then 0.34 else 0.24)
		if (cible - epaule).Magnitude - paume <= portee then
			break
		end
	end
	plier(gaucher, cible - (cible - epaule).Unit * paume, if vitrine then V(-0.12, -1, 0.3) else V(-0.35, -1, 0.1), poses)
	table.insert(poses, { articulation = gaucher.poignet, valeur = CFrame.identity })
	local jambes: { Pose } = {}
	for nom: string, degres: number in GLISSE_JAMBES :: { [string]: number } do
		local a = articulation(perso, nom)
		if a then
			table.insert(jambes, { articulation = a, valeur = CFrame.Angles(math.rad(degres), 0, 0) })
		end
	end
	return { bassin = articulation(perso, "Root"), jambes = jambes, poses = poses, taille = taille, cou = cou, quart = quart, ecrits = {} }
end

-- Change ce que l'animation vient d'écrire (une seule fois : si l'animation n'a rien écrit, on repart de la même base)
local function base(t: Tenue, a: Articulation): CFrame
	local actuel: CFrame = a.objet.Transform
	local connu = t.ecrits[a.objet]
	return if connu and connu.ecrit == actuel then connu.base else actuel
end
local function ecrire(t: Tenue, a: Articulation, avant: CFrame, valeur: CFrame)
	a.objet.Transform = valeur
	t.ecrits[a.objet] = { base = avant, ecrit = a.objet.Transform }
end
local function ajouter(t: Tenue, a: Articulation, tour: CFrame)
	local avant = base(t, a)
	ecrire(t, a, avant, tour * avant)
end

-- penche : vers où il vise, en radians (positif : vers le haut)
function Tenue.appliquer(t: Tenue, penche: number?, posture: Posture?)
	for _, p in t.poses do
		p.articulation.objet.Transform = p.valeur
	end
	local incline = penche or 0
	local bassin = t.bassin
	if posture and bassin then
		local g = posture.glisse
		-- le mur : les pieds vers lui, la tête à l'écart ; en vol : le corps penché vers l'avant
		ajouter(t, bassin, CFrame.identity:Lerp(GLISSE, g) * CFrame.Angles(-0.42 * posture.vol, 0, 0.32 * posture.mur))
		for _, p in t.jambes do
			local avant = base(t, p.articulation)
			ecrire(t, p.articulation, avant, avant:Lerp(p.valeur, g))
		end
		incline += -math.rad(24) * g + 0.42 * posture.vol -- (l'arme reste droite)
	end
	if t.taille and t.cou and (t.quart ~= 0 or incline ~= 0) then
		ajouter(t, t.taille, CFrame.Angles(incline, 0, 0) * CFrame.Angles(0, -t.quart, 0))
		ajouter(t, t.cou, CFrame.Angles(0, t.quart, 0))
	end
end

-- On ne la tient plus : l'animation de Roblox reprend tout à l'image suivante, sauf si elle ne joue rien
function Tenue.lacher(t: Tenue)
	for _, p in t.poses do
		p.articulation.objet.Transform = CFrame.identity
	end
	for o, e in t.ecrits do
		o.Transform = e.base
	end
end

return Tenue
