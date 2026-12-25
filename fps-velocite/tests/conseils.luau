-- 💡 Les conseils des premiers duels : seulement les gestes jamais faits, un par manche, et plus rien ensuite.
--   [TACTILE=1] lune run tests/conseils.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end

local function partie(dejaJoues, photos)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = {}, false
	F.demarrerServeur() F.connecter() F.avancer(3)
	local J, RS = F.joueur, F.service("ReplicatedStorage")
	local serveur = F.service("ServerScriptService").Serveur
	local Profil, Combat, Combattants = F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
	local Conseils = F.requerirClient(F.client.Conseils)
	Profil.donnees(J).stats.duels = dejaJoues Profil.envoyer(J) F.avancer(0.5)
	local photo, ecrire = require("./photo")(F, photos)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
	local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 20 do F.avancer(0.2) end
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel"))
	-- la manche n : renvoie le conseil affiché après quelques secondes
	local function manche(n, ensuite, perdre)
		t = F.horloge
		while not (c:GetAttribute("Etat") == "EnCours" and c:GetAttribute("Manche") == n) and F.horloge - t < 60 do F.avancer(0.1) end
		for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then b:SetAttribute("Force", 0) end end
		F.avancer(3.2)
		local ecran = F.service("Players").LocalPlayer.PlayerGui:FindFirstChild("ConseilsHookshot")
		local function lire()
			for _, o in ecran:GetDescendants() do if o:IsA("TextLabel") and #o.Text > 14 and o.Parent.Visible then return o.Text end end
			return ""
		end
		local texte = lire()
		if ensuite then ensuite(lire, photo) end
		-- (perdre : le premier duel se gagne en 2 manches, il en faut une troisième)
		for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then if perdre then J.Character.Humanoid.Health = 0 else Combat.infliger(b, 500, J, "Pulsar") end end end
		F.avancer(1)
		return texte, lire()
	end
	return F, manche, Conseils, ecrire
end

local F, manche, Conseils, ecrire = partie(0, process.args[2])
local a, apres = manche(1, function(_, photo) photo("conseil") end)
verifier(a:find("ton grappin", 1, true) ~= nil, `manche 1 : « {a} »`)
verifier(apres == "", "il disparaît à la fin de la manche")
local doigt = process.env.TACTILE == "1"
local b = manche(2, function(_, photo) photo("conseil2") Conseils.fait(if doigt then "auto" else "glisse") F.avancer(0.3) photo("reussi") verifier(table.concat(F.textes(), "|"):find("Bien joué", 1, true) ~= nil, "il le fait : « Bien joué ! »") F.avancer(1.5) end, true)
verifier(b:find(if doigt then "AUTO" else "Cours puis glisse", 1, true) ~= nil, `manche 2 : un autre conseil (« {b} »)`)
Conseils.fait("glisse")
local d = manche(3)
verifier(d:find("deuxième fois", 1, true) ~= nil, `manche 3 : la glissade est déjà faite, on ne la montre pas (« {d} »)`)
ecrire()
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
F, manche = partie(3)
verifier(manche(1) == "", "après trois duels : plus de conseils")
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
