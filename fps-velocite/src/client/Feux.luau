--!strict
-- 🎆 LES FEUX D'ARTIFICE DU NOUVEL AN : du 27 décembre au 3 janvier, dans le ciel des arènes de duel et derrière la ville de l'accueil.
-- Jamais sur téléphone. Au-dessus des murs, donc jamais devant un adversaire ; sans bruit, pour ne pas les confondre avec une roquette.

local V = Vector3.new
local rgb = Color3.fromRGB
local POINT = "rbxasset://textures/particles/sparkles_main.dds"

local Feux = {}

Feux.DEBUT = 1_798_329_600 -- le 27 décembre 2026 (UTC)
Feux.FIN = 1_799_020_800 -- le 4 janvier 2027, à minuit

export type Ciel = { avancer: (t: number) -> (), detruire: () -> () }
type Fusee = { part: Part, trainee: ParticleEmitter, gerbe: ParticleEmitter, coeur: ParticleEmitter, pluie: ParticleEmitter, de: Vector3, vers: Vector3, depart: number, monte: number, partie: boolean }

local PALETTES = {
	{ rgb(255, 214, 110), rgb(255, 120, 60) },
	{ rgb(120, 220, 255), rgb(70, 110, 255) },
	{ rgb(255, 130, 210), rgb(190, 70, 255) },
	{ rgb(140, 255, 190), rgb(40, 200, 150) },
	{ rgb(255, 250, 235), rgb(255, 200, 120) },
}

function Feux.saison(temps: number): boolean
	return temps >= Feux.DEBUT and temps < Feux.FIN
end

-- `echelle` : 1 dans une arène, plus petit pour la ville miniature ; `placer` : d'où part une fusée, et où elle éclate
function Feux.creer(parent: Instance, nombre: number, echelle: number, placer: () -> (Vector3, Vector3)): Ciel
	local dossier = Instance.new("Folder")
	dossier.Name = "Feux"
	local e = echelle
	local function jet(part: Part, reglages: { [string]: any }): ParticleEmitter
		local p = Instance.new("ParticleEmitter")
		p.Texture = POINT
		p.LightEmission = 1
		p.LightInfluence = 0
		p.Rate = 0
		p.Enabled = false
		for cle, valeur in reglages do
			(p :: any)[cle] = valeur
		end
		p.Parent = part
		return p
	end
	local fusees: { Fusee } = {}
	for i = 1, nombre do
		local part = Instance.new("Part")
		part.Name = "Fusee"
		part.Size = Vector3.one * 0.2
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.Parent = dossier
		local tout = Vector2.new(180, 180)
		table.insert(fusees, {
			part = part,
			-- la fusée qui monte
			trainee = jet(part, { Rate = 70, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(1 * e, 3 * e), SpreadAngle = tout,
				Size = NumberSequence.new(1.5 * e, 0), Transparency = NumberSequence.new(0.1, 1), Color = ColorSequence.new(rgb(255, 226, 170)) }),
			-- la grande gerbe ronde, qui ralentit puis retombe
			gerbe = jet(part, { Lifetime = NumberRange.new(1.5, 2.1), Speed = NumberRange.new(50 * e, 58 * e), SpreadAngle = tout, Drag = 2.6, Acceleration = V(0, -9 * e, 0),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2 * e), NumberSequenceKeypoint.new(0.6, 1.7 * e), NumberSequenceKeypoint.new(1, 0) }) }),
			-- une plus petite dedans, d'une autre couleur
			coeur = jet(part, { Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(20 * e, 30 * e), SpreadAngle = tout, Drag = 2.4, Acceleration = V(0, -8 * e, 0),
				Size = NumberSequence.new(1.8 * e, 0) }),
			-- et des étincelles dorées qui descendent longtemps
			pluie = jet(part, { Lifetime = NumberRange.new(2, 2.9), Speed = NumberRange.new(14 * e, 46 * e), SpreadAngle = tout, Drag = 2.2, Acceleration = V(0, -15 * e, 0),
				Size = NumberSequence.new(0.9 * e, 0), Color = ColorSequence.new(rgb(255, 220, 150), rgb(255, 120, 40)) }),
			de = Vector3.zero, vers = Vector3.zero, depart = -1, monte = 1, partie = false,
		})
		fusees[i].depart = os.clock() + i * 1.3 + math.random()
	end
	dossier.Parent = parent
	return {
		avancer = function(t: number)
			for _, f in fusees do
				if t < f.depart then
					continue
				end
				if not f.partie then
					f.partie = true
					f.de, f.vers = placer()
					f.monte = 1.1 + math.random() * 0.3
					f.part.CFrame = CFrame.new(f.de)
					f.trainee.Enabled = true
				end
				local q = (t - f.depart) / f.monte
				if q < 1 then
					f.part.CFrame = CFrame.new(f.de:Lerp(f.vers, 1 - (1 - q) * (1 - q))) -- vite au départ, elle ralentit en haut
				else
					f.part.CFrame = CFrame.new(f.vers)
					f.trainee.Enabled = false
					local k = math.random(#PALETTES)
					local a, b = PALETTES[k], PALETTES[k % #PALETTES + 1]
					f.gerbe.Color = ColorSequence.new(a[1], a[2])
					f.coeur.Color = ColorSequence.new(b[1], b[2])
					f.gerbe:Emit(90)
					f.coeur:Emit(34)
					f.pluie:Emit(26)
					-- (jamais avant que ses étincelles soient éteintes ; de temps en temps, plusieurs partent presque ensemble)
					f.depart = t + 3.2 + (if math.random() < 0.35 then math.random() * 0.8 else math.random() * 5)
					f.partie = false
				end
			end
		end,
		detruire = function()
			dossier:Destroy()
		end,
	}
end

-- Autour d'une arène : derrière ses murs, assez haut pour qu'on les voie en levant à peine la tête
function Feux.arene(centre: Vector3): Ciel
	return Feux.creer(workspace, 5, 1, function(): (Vector3, Vector3)
		local angle, loin = math.random() * 2 * math.pi, 105 + math.random() * 55
		local pied = centre + V(math.cos(angle) * loin, 20, math.sin(angle) * loin)
		return pied, pied + V(math.random(-10, 10), 68 + math.random() * 42, math.random(-10, 10))
	end)
end

return Feux
