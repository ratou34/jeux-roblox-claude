-- 🎁 Les codes cadeaux : tapés dans la boutique, une seule fois chacun, gardés dans la sauvegarde.
--   lune run tests/codes.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local J = F.joueur
local serveur = F.service("ServerScriptService").Serveur
local Profil, Codes = F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Codes)
local d = Profil.donnees(J)
F.cliquer("BOUTIQUE") F.avancer(0.6)
verifier(vu("Un code cadeau ?"), "la boutique propose d'entrer un code") photo("code")
local saisie for _, o in J.PlayerGui:GetDescendants() do if o.ClassName == "TextBox" then saisie = o end end
local function taper(t) saisie.Text = t F.avancer(0.05) F.cliquer("VALIDER") F.avancer(0.3) end
local eclats, xp = d.eclats, d.xp
taper("nimporte") verifier(vu("Ce code n'existe pas") and d.eclats == eclats, "un faux code ne donne rien") F.avancer(1.2)
saisie.Text = "hook shot" F.avancer(0.05) verifier(not vu("Un code cadeau ?"), "l'indice s'efface quand on tape") photo("code_tape")
taper("hook shot") verifier(d.eclats == eclats + 500 and d.xp == xp, `HOOKSHOT, même en minuscules : +{d.eclats - eclats} Éclats`)
verifier(vu("Code cadeau : +500") and saisie.Text == "" and J:GetAttribute("Eclats") == d.eclats, "c'est annoncé, et la case se vide") photo("code_bon")
F.avancer(1.2) taper("HOOKSHOT") verifier(vu("Tu as déjà utilisé ce code") and d.eclats == eclats + 500, "une seule fois") F.avancer(1.2)
local coffres = d.coffres.Arene or 0
taper("GRAPPIN") verifier(d.coffres.Arene == coffres + 1, "un code peut donner un coffre")
taper("GRAPPIN") verifier(vu("Doucement") , "pas plus d'un essai par seconde") F.avancer(1.2)
Codes.liste.VIEUX = { eclats = 100, jusqua = { year = 2020, month = 1, day = 1 } }
taper("VIEUX") verifier(vu("Ce code est terminé") and d.eclats == eclats + 500, "un code terminé ne donne rien") F.avancer(1.2)
local demander = F.service("ReplicatedStorage").Remotes.Boutique
for _, x in { 12, {}, string.rep("A", 5000) } do local r = Profil and demander.OnServerInvoke(J, "code", x) F.avancer(1.2) verifier(not r.ok, "un message bizarre est refusé") end
F.retirerJoueur(J) F.avancer(1)
local garde for _, v in F.magasin do local t = v.donnees or v if type(t) == "table" and t.stats and t.stats.code_HOOKSHOT then garde = true end end
verifier(garde == true, "le code utilisé est gardé dans la sauvegarde")
for i, x in F.erreurs do if type(i) == "number" then rate += 1 print("  💥 " .. x) end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
