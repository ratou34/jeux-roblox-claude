local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
F.demarrerServeur() F.connecter() F.avancer(1)
F.cliquer("JOUER")
local RS = F.service("ReplicatedStorage")
local C = F.requerirServeur(RS.Shared.Combattants)
for k = 1, 6 do
	F.avancer(5)
	print("---", RS:GetAttribute("EtatPartie"), RS:GetAttribute("Carte"))
	for _, b in C.bots() do local p = C.personnage(b) print(C.nom(b), p and p.PrimaryPart.Position, p and p.Humanoid.Health, p and p:FindFirstChildOfClass("ForceField") ~= nil, C.score(b, "Élims"), b:GetAttribute("Arme")) end
end
for _, e in F.erreurs do print(e) end
