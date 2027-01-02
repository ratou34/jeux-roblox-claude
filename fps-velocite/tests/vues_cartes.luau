-- 🧩 Les vues 3D des maps dans les menus : une vue pour chaque carte, faite de vrais morceaux du décor ; le plan dessiné tant que le décor n'est pas là.
--   [TACTILE=1 ECRAN=667x375] lune run tests/vues_cartes.luau build/Hookshot.rbxlx pieces.json     (pieces.json : python tests/pieces_glb.py)
local process, serde, fs = require("@lune/process"), require("@lune/serde"), require("@lune/fs")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function arriver(pieces)
	local F = Faux.creer(process.args[1])
	F.pieces, F.magasin, F.studio = pieces, {}, false
	F.demarrerServeur() F.connecter() F.avancer(3)
	return F, F.joueur, F.service("ReplicatedStorage")
end
local function vues(J) local l = {} for _, v in J.PlayerGui.MenuHookshot:GetDescendants() do if v.Name == "Vue" then table.insert(l, v) end end return l end
local function plans(F, J) local n = 0 for _, v in J.PlayerGui.MenuHookshot:GetDescendants() do if v.Name == "Plan" and F.visible(v) then n += 1 end end return n end
local function erreurs(F) for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end end

print("Le décor est arrivé")
local F, J, RS = arriver(serde.decode("json", fs.readFile(process.args[2])))
local Vues, Arenes, Decors3D = F.requerirServeur(RS.Shared.VuesCartes), F.requerirServeur(RS.Shared.ArenesDuel), F.requerirServeur(RS.Shared.Decors3D)
local grandes = string.split(RS:GetAttribute("Cartes"), ",")
local toutes = table.move(grandes, 1, #grandes, #Arenes.ORDRE + 1, table.clone(Arenes.ORDRE))
verifier(#vues(J) == 0, "à l'arrivée, aucune vue n'est fabriquée (l'accueil reste léger)")
F.cliquer("AUTRES MODES") F.avancer(0.5) F.cliquer("CHOISIR L'ARÈNE") F.avancer(2)
verifier(#vues(J) == #Arenes.ORDRE + 1 and plans(F, J) == 0, `les {#Arenes.ORDRE} arènes de duel se montrent en 3D, sans plan dessiné`)
F.cliquer("GRANDES ARÈNES") F.avancer(2)
verifier(#vues(J) == #Arenes.ORDRE + 1 + #grandes and plans(F, J) == 0, `les {#grandes} grandes arènes aussi`)
local pire, sansCamera = 0, 0
for _, v in vues(J) do pire = math.max(pire, #v:FindFirstChild("Carte"):GetChildren()) if not v.CurrentCamera then sansCamera += 1 end end
verifier(pire <= 200 and sansCamera == 0, `au plus {pire} morceaux par vue, chacune avec sa caméra`)
local avant = #vues(J)
F.cliquer("ARÈNES DE DUEL") F.avancer(0.5) F.cliquer("GRANDES ARÈNES") F.avancer(0.5)
verifier(#vues(J) == avant, "revenir sur la page ne les refabrique pas")
local faux = {}
for _, id in toutes do
	local vue = Vues.trouver(id)
	if not vue then table.insert(faux, id) continue end
	for _, p in Vues.lire(vue.pieces) do
		local nom, zone = string.match(p.nom, "^D_(.+)_(%w+)$")
		if nom and not (Decors3D[nom] and Decors3D[nom].pieces[zone]) then table.insert(faux, `{id} : {p.nom}`) end
		if p.taille.Magnitude < 0.01 or p.place.Position.Magnitude > 3000 then table.insert(faux, `{id} : {p.nom} mal placé`) end
	end
end
verifier(#faux == 0, `les {#toutes} cartes ont leur vue, et tous leurs morceaux existent {table.concat(faux, ", ")}`)
F.cliquer("RETOUR") F.avancer(0.3)
erreurs(F)

print("Roblox n'a pas donné le décor")
F, J = arriver(nil)
F.cliquer("AUTRES MODES") F.avancer(0.5) F.cliquer("CHOISIR L'ARÈNE") F.avancer(2)
verifier(#vues(J) == 0 and plans(F, J) == #Arenes.ORDRE, "les plans dessinés restent")
erreurs(F)
print(if rate == 0 then "Tout est bon." else `{rate} problème(s)`)
if rate > 0 then process.exit(1) end
