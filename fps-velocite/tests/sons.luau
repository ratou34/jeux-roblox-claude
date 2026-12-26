-- 🔊 Les sons : chaque son demandé par le jeu existe, reste naturel (pas accéléré), et le secours marche.
--   lune run tests/sons.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local fs = require("@lune/fs")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local F = Faux.creer(process.args[1])
F.demarrerServeur() F.connecter() F.avancer(3)
local Shared = F.service("ReplicatedStorage").Shared
local Sons, Pro, Config = F.requerirClient(Shared.Sons), F.requerirClient(Shared.SonsPro), F.requerirClient(Shared.Config)
verifier(Sons.etat() == "ok", "les sons sont chargés")

-- 1) tous les noms écrits dans le code du jeu existent dans la bibliothèque
local demandes, manque = {}, {}
local function lire(dossier)
	for _, n in fs.readDir(dossier) do
		local c = dossier .. "/" .. n
		if fs.isDir(c) then lire(c) else
			local t = fs.readFile(c)
			for l in t:gmatch("[^\n]+") do
				if l:find("Sons.jouer(", 1, true) or l:find("Sons.boucle(", 1, true) then
					local appel = l:match("Sons%.%a+%((.*)")
					for nom in (appel:match("^(.-),%s*{") or appel):gsub('== "[%a_]+"', ""):gmatch('"([%a_]+)"') do if nom ~= "_tir" and not nom:find("^victoire") then demandes[nom] = true end end
				end
				for nom in l:gmatch('%f[%a]son = "([%a_]+)"') do demandes[nom] = true end
			end
		end
	end
end
lire("src")
for _, a in { "pulsar", "eventail", "aiguille", "comete" } do demandes[a .. "_tir"] = true end
local nb = 0
for nom in demandes do nb += 1 if not Pro[nom] then table.insert(manque, nom) end end
verifier(nb >= 35 and #manque == 0, `{nb} sons demandés, tous dans la bibliothèque {table.concat(manque, ", ")}`)
for nom, l in Pro do for _, v in l do if not (v.duree > 0.03 and v.debut >= 0 and v.volume > 0 and v.volume <= 6) then verifier(false, "réglage bizarre : " .. nom) end end end

-- 2) jamais un son qui sonne « dessin animé », même si le jeu demande une hauteur bizarre
local mini, maxi = 9, 0
for _, v in { 0.5, 0.7, 0.84, 1, 1.2, 1.5, 3 } do
	for _ = 1, 20 do
		local s = Sons.jouer("pulsar_tir", { vitesse = v, variation = 0.15 })
		mini, maxi = math.min(mini, s.PlaybackSpeed), math.max(maxi, s.PlaybackSpeed)
	end
end
verifier(mini >= 0.86 and maxi <= 1.14, `vitesse de lecture entre {math.floor(mini * 100)} et {math.floor(maxi * 100)} %`)

-- 3) jamais deux fois de suite la même variante
local avant, repete = nil, 0
for _ = 1, 60 do local s = Sons.jouer("pulsar_tir") if s.SoundId == avant then repete += 1 end avant = s.SoundId end
verifier(repete == 0, "jamais deux fois de suite le même tir")

-- 4) un son coupé s'éteint en douceur, puis disparaît
local s = Sons.jouer("dash") local volume = s.Volume
F.avancer(1.5) verifier(volume > 0 and s.Parent == nil, "le son est rangé une fois fini")
local b = Sons.boucle("vent") b:volume(1) b:vitesse(2) verifier(b.son.Looped and b.son.PlaybackSpeed <= 1.1, "le vent tourne en boucle sans devenir aigu") b:arreter()

-- 4 bis) une balle ennemie qui me frôle siffle, du bon côté ; celle qui me touche ou s'arrête avant, non
do
	local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
	F.dire(F.joueur, RS.Remotes.Duel, "chercher", "1V1", "Terrasse") F.avancer(12)
	F.joueur.Character.Humanoid.MaxHealth, F.joueur.Character.Humanoid.Health = 1e6, 1e6
	local bot = F.requerirServeur(RS.Shared.Combattants).bots()[1]
	local roblox = require("@lune/roblox")
	local V, original, entendus = roblox.Vector3, Sons.jouer, {}
	local cote, oeil = V.new(1, 0, 0), nil
	Sons.jouer = function(nom, o) if nom == "sifflement" then table.insert(entendus, o) end return original(nom, o) end
	-- le bot tire vers -Z, l'œil est 30 studs devant son arme ; la balle finit à `fin` de l'œil
	local function balle(fin)
		F.avancer(0.2) table.clear(entendus)
		local arme = bot.Personnage.Value.ArmeVisible.Handle.Position
		oeil = arme + V.new(0, 0, -30)
		WS.CurrentCamera.CFrame = roblox.CFrame.new(oeil)
		F.signalDe(RS.Remotes.EffetTir, "OnClientEvent"):tirer(bot, "Pulsar", arme, { oeil + fin })
		return entendus[1]
	end
	local s = balle(V.new(6, 0, -30))
	verifier(s ~= nil and (s.position - oeil):Dot(cote) > 1, "elle passe à droite : un sifflement à droite")
	s = balle(V.new(-6, 0, -30))
	verifier(s ~= nil and (s.position - oeil):Dot(cote) < -1, "à gauche : à gauche")
	verifier(balle(V.new(40, 0, -30)) == nil, "loin de moi : rien")
	verifier(balle(V.new(0, 0, 0)) == nil and balle(V.new(0, 0, 8)) == nil, "elle me touche, ou s'arrête avant : rien")
	F.joueur.Character.Humanoid.Health = 0
	verifier(balle(V.new(6, 0, -30)) == nil, "éliminé : rien")
	Sons.jouer = original
	F.dire(F.joueur, RS.Remotes.Duel, "quitter") F.avancer(6)
end

-- 4 ter) le fond sonore de chaque arène : un seul à la fois, plus faible que les pas, rien au menu
do
	local RS, SS = F.service("ReplicatedStorage"), F.service("SoundService")
	local function fonds() local l = {} for _, x in SS:GetDescendants() do if x.ClassName == "Sound" and x.Name:find("^ambiance_") and x.Volume > 0 then table.insert(l, x.Name) end end return table.concat(l, ",") end
	verifier(fonds() == "", "au menu : aucun fond")
	for arene, attendu in { Ruelle = "ambiance_ville", Sanctuaire = "ambiance_jungle", Crevasse = "ambiance_glace", Fournaise = "ambiance_lave", Sas = "ambiance_station", Terrasse = "ambiance_toits" } do
		F.dire(F.joueur, RS.Remotes.Duel, "chercher", "1V1", arene) F.avancer(8)
		local en = fonds()
		F.dire(F.joueur, RS.Remotes.Duel, "quitter") F.avancer(9)
		verifier(en == (if process.env.TACTILE == "1" then "" else attendu) and fonds() == "", `{arene} : {en}, puis plus rien`)
	end
	for nom in Pro do if nom:find("^ambiance_") then verifier(#Pro[nom] == 1 and Pro[nom][1].duree > 15, `{nom} : une boucle longue`) end end
end

-- 5) ton propre son passe avant tout ; sans la bibliothèque, l'ancien audio prend le relais
Config.SONS.SEPARES.saut = 987654321 verifier(Sons.jouer("saut").SoundId == "rbxassetid://987654321", "SEPARES passe avant tout") Config.SONS.SEPARES.saut = nil
Config.SONS.BIBLIOTHEQUE = false
local ancien = Sons.jouer("saut") verifier(ancien.SoundId == "rbxassetid://" .. tostring(Sons.idAudio()), "secours : l'ancien audio " .. ancien.SoundId)
Config.SONS.BIBLIOTHEQUE = true

-- 6) si Roblox refuse un son, on prend une autre variante ; s'il les refuse tous, l'ancien audio
local CP = F.service("ContentProvider")
local refuse = Pro.pulsar_tir[1].id
F.refuserAudio = function(id) return id:find(tostring(refuse), 1, true) ~= nil or id:find(tostring(Pro.serie[1].id), 1, true) ~= nil end
Sons.precharger() F.avancer(1)
local vu = false
for _ = 1, 40 do if Sons.jouer("pulsar_tir").SoundId:find(tostring(refuse), 1, true) then vu = true end end
verifier(not vu and Sons.etat() == "ok", "une variante refusée n'est plus jouée")
verifier(Sons.jouer("serie").SoundId == "rbxassetid://" .. tostring(Sons.idAudio()), "son entièrement refusé : ancien audio")
for _, e in F.erreurs do verifier(false, tostring(e)) end
print(if rate == 0 then "🔊 Sons : tout est bon" else `💥 {rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
