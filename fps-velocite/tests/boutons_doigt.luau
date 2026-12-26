-- 👆 Au téléphone, les boutons des menus sont assez hauts pour un doigt (à lancer avec TACTILE=1 ECRAN=844x390).
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local P = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
local d = P.donnees(F.joueur) d.stats.duels = 12 d.coffres.Arene = 1 P.envoyer(F.joueur) F.avancer(2) pcall(F.cliquer, "ANNULER") F.avancer(1)
local facteur, mauvais, vus = F.requerirClient(F.client.UI).facteur(), {}, 0
local MINIMUM = 19 -- en vrais points de l'écran
for _, page in { "Accueil", "Arsenal", "Boutique", "Coffres", "Pass", "Profil", "Reglages" } do
	F.onglet(page) F.avancer(1)
	for _, o in F.joueur.PlayerGui:GetDescendants() do
		if o:IsA("TextButton") and o.Size.Y.Scale == 0 then -- (les autres remplissent leur cadre)
			local p, visible = o, true
			while p and not p:IsA("ScreenGui") do visible = visible and p.Visible p = p.Parent end
			if visible and p and p.Enabled and p:FindFirstChild("Racine") and o.Name ~= "LibereSouris" then
				vus += 1
				local h = o.Size.Y.Offset * facteur
				if h < MINIMUM then table.insert(mauvais, `{page} : « {o.Text} » dans {o.Parent.Name}, {math.floor(h)} points`) end
			end
		end
	end
end
for _, m in mauvais do print("  ❌", m) end
assert(vus > 40 and #mauvais == 0 and #F.erreurs == 0, `{vus} boutons, {#mauvais} trop petits, {#F.erreurs} erreurs`)
print(`  ✅ {vus} boutons, tous assez grands pour un doigt`)
print("OK")
