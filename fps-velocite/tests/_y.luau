local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
F.demarrerServeur() F.connecter() F.avancer(1)
F.cliquer("JOUER")
local RS, SS = F.service("ReplicatedStorage"), F.service("ServerScriptService")
local function cherche(n) for _, x in SS:GetDescendants() do if x.Name == n then return x end end end
local Combat = F.requerirServeur(cherche("Combat"))
local t, tb = {}, Combat.tirBot
local R = F.donnees[F.service("Workspace")].extra
local vrai = R.Raycast
local dedans, corps, mur = false, 0, 0
R.Raycast = function(w, o, d, p) local r = vrai(w, o, d, p) if dedans and r then if r.Instance:FindFirstAncestor("Arene") then mur += 1 else corps += 1 if corps < 4 then print("touche", r.Instance:GetFullName(), r.Distance) end end end return r end
Combat.tirBot = function(...) dedans = true local r = tb(...) dedans = false t[tostring(r)] = (t[tostring(r)] or 0) + 1 return r end
F.avancer(12) for _, b in F.requerirServeur(RS.Shared.Combattants).bots() do print(F.requerirServeur(RS.Shared.Combattants).personnage(b).Humanoid.Health) end
print(t["true"], t["false"], Combat.actif)
local C = F.requerirServeur(RS.Shared.Combattants)
local a, b = C.bots()[1], C.bots()[2]
local pa, pb = C.personnage(a), C.personnage(b)
for _, x in pb:GetChildren() do if x:IsA("BasePart") then print(x.Name, x.Size, x.CanQuery, x.CFrame.Position) end end
print(corps, mur) for _, e in F.erreurs do print(e) end
