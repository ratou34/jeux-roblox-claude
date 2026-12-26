-- 🔔 Le bandeau « 2 nouvelles arènes » : une fois par visite, pour ceux qui ont déjà joué et n'y ont pas encore gagné.
--   [LANGUE=en] lune run tests/nouvelles_arenes.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local TITRE = { fr = "2 NOUVELLES ARÈNES", en = "2 NEW ARENAS", es = "2 ARENAS NUEVAS", pt = "2 ARENAS NOVAS" }
local titre = TITRE[process.env.LANGUE or "fr"]
local function visite(stats, fichier)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = {}, false
	F.demarrerServeur() F.connecter() F.avancer(3)
	local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
	local ArenesDuel = F.requerirServeur(F.service("ReplicatedStorage").Shared.ArenesDuel)
	ArenesDuel.FIN_NOUVELLES = math.huge F.requerirClient(F.service("ReplicatedStorage").Shared.ArenesDuel).FIN_NOUVELLES = math.huge
	for nom, v in stats do Profil.donnees(F.joueur).stats[nom] = v end
	Profil.donnees(F.joueur).cadeau = 1e9
	Profil.envoyer(F.joueur) F.avancer(0.5)
	F.joueur:SetAttribute("Charge", true)
	local fois, avant = 0, false
	for i = 1, 60 do
		F.avancer(0.25)
		local vu = false
		for _, o in F.joueur.PlayerGui.NouveautesHookshot:GetDescendants() do if o:IsA("TextLabel") and o.Text == titre and o.Parent.Visible then vu = true end end
		if vu and not avant then
			fois += 1
			if fichier then F.avancer(0.5) local photo, ecrire = require("./photo")(F, fichier) photo("nouvelles_arenes") ecrire() end
		end
		avant = vu
	end
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
	return fois
end
verifier(visite({ duels = 12 }, process.args[2]) == 1, "il a déjà joué : le bandeau passe une fois")
verifier(visite({}) == 0, "nouveau joueur : rien, on ne le dérange pas")
verifier(visite({ duels = 12, arene_Arche = 1 }) == 0, "il a déjà gagné dans une des deux : rien")
print(if rate == 0 then "OK" else `{rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
