-- 🔴 Le mode live : le créateur l'allume, les joueurs des autres serveurs le voient et vont chez lui.
--   [TACTILE=1 ECRAN=667x375] lune run tests/live.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local memoire = {}
local function serveur(id, createur, o)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio, F.memoire, F.serveurId = {}, if o and o.studio then true else false, memoire, id
	F.donnees[F.service("Players").Parent].extra.JobId = id
	F.changerCreateur(createur)
	F.demarrerServeur() F.connecter() F.avancer(3)
	F.joueur:SetAttribute("Charge", true) F.avancer(1.5) F.cliquer("VOIR LE MENU") F.avancer(1)
	return F
end
local function ensemble(liste, duree) for _ = 1, math.ceil(duree / 0.25) do for _, F in liste do F.avancer(0.25) end end end
local function vu(F, t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function dire(F, j, ...) F.dire(j, F.service("ReplicatedStorage").Remotes.Live, ...) F.avancer(0.4) end
local function fin(liste) for _, F in liste do for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end end end

local A, B = serveur("A", 1), serveur("B", 999)
local photoA, ecrireA = require("./photo")(A, process.args[2] or "-")
ensemble({ A, B }, 1)
if not vu(A, "MODE LIVE") then A.cliquer("JOUER ENTRE AMIS") A.avancer(0.5) end
verifier(vu(A, "MODE LIVE") and vu(A, "ALLUMER"), "le créateur voit son interrupteur, éteint") photoA("live_eteint")
if not vu(B, "Personne d'autre ici") then B.cliquer("JOUER ENTRE AMIS") B.avancer(0.5) end
verifier(not vu(B, "MODE LIVE") and not vu(B, "REJOINDRE"), "un joueur normal ne voit rien")
dire(B, B.joueur, "mode", true) ensemble({ A, B }, 30)
verifier(next(memoire.Live or {}) == nil and B.joueur:GetAttribute("Live") == nil, "et ne peut pas l'allumer, même en trichant")
A.cliquer("ALLUMER") ensemble({ A, B }, 1)
verifier(A.joueur:GetAttribute("Live") == true and vu(A, "ÉTEINDRE") and next(memoire.Live or {}) ~= nil, "le créateur l'allume") photoA("live_allume")
ensemble({ A, B }, 27)
verifier(vu(B, "REJOINDRE") and vu(B, "Le créateur du jeu est en live"), "sur l'autre serveur, la carte apparaît")
verifier(not vu(A, "REJOINDRE"), "pas sur le sien")
B.cliquer("REJOINDRE") B.avancer(0.5)
local v = B.voyages and B.voyages[1]
verifier(v and v.serveur == "A" and #v.joueurs == 1 and v.donnees.live == true, "REJOINDRE l'emmène sur le bon serveur")
verifier(vu(B, "En route vers le serveur de"), "et le lui dit")
B.cliquer("REJOINDRE") B.avancer(2) B.cliquer("REJOINDRE") B.avancer(0.5)
verifier(#B.voyages == 1, "cliquer plusieurs fois ne change rien")
B.signalDe(B.service("TeleportService"), "TeleportInitFailed"):tirer(B.joueur) B.avancer(0.5)
verifier(vu(B, "Impossible d'aller sur son serveur"), "si Roblox refuse, il le sait et peut réessayer")
-- son serveur se remplit
for i = 1, A.service("Players").MaxPlayers - 1 do A.ajouterJoueur("Fan" .. i) end ensemble({ A, B }, 45)
verifier(vu(B, "SERVEUR PLEIN"), "serveur plein : la carte le dit")
B.cliquer("SERVEUR PLEIN") B.avancer(0.5) verifier(#B.voyages == 1 and vu(B, "Son serveur est plein"), "et on n'y part pas")
-- il cherche un duel : c'est aux autres de venir
verifier(A.service("ReplicatedStorage"):GetAttribute("ServeurLive") == true, "le créateur n'est jamais emmené ailleurs")
A.cliquer("ÉTEINDRE") ensemble({ A, B }, 28)
verifier(A.joueur:GetAttribute("Live") == nil and next(memoire.Live) == nil and not vu(B, "Le créateur du jeu est en live"), "éteint : tout disparaît")
-- il part sans l'éteindre
A.cliquer("ALLUMER") A.avancer(0.5)
verifier(next(memoire.Live) ~= nil, "rallumé")
A.retirerJoueur(A.joueur) A.avancer(1)
verifier(next(memoire.Live) == nil, "il quitte le jeu : le live s'éteint tout seul")
B.memoirePanne = true B.avancer(60)
fin({ A, B })
-- dans Studio, il est prévenu
local St = serveur("", 1, { studio = true })
if not vu(St, "MODE LIVE") then St.cliquer("JOUER ENTRE AMIS") St.avancer(0.5) end
dire(St, St.joueur, "mode", true)
verifier(vu(St, "Le mode live ne marche que dans le vrai jeu") and St.requetes == nil, "dans Studio : un message, aucune requête") fin({ St })
ecrireA()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
