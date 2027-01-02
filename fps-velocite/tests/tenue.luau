-- 🪖 Les combattants tiennent leur arme à deux mains : anciens corps (Motor6D) et nouveaux (AnimationConstraint), toutes les armes.
--   lune run tests/tenue.luau build/Hookshot.rbxlx [fichier.json : pour tests/rendu_scene.py]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local corpsR15 = require("./corps_r15")(F)
F.demarrerServeur() F.connecter() F.avancer(1)
local Tenue = F.requerirClient(F.client.Tenue)
local Assembleur = F.requerirServeur(F.service("ReplicatedStorage").Shared.Assembleur)
for _, genre in { "Motor6D", "AnimationConstraint" } do for _, taille in { 1, 0.8, 1.25 } do for _, nom in { "Pulsar", "Eventail", "Comete", "Aiguille" } do
	local c = corpsR15.creer(genre, taille)
	local prise = c.perso.RightHand.RightGripAttachment.CFrame * CF.new(0, 0, -0.15)
	local gauche = Assembleur.point(nom, "MainGauche")
	local t = Tenue.creer(c.perso, nom, prise, gauche)
	if not t then verifier(false, `{genre} {nom} : pas de tenue`) continue end
	for _ = 1, 3 do Tenue.appliquer(t) end -- (sans animation entre deux : le buste ne doit pas tourner de plus en plus)
	c.suivre(CF.new(0, 50, 0))
	local arme = c.perso.RightHand.CFrame * prise
	local devant = arme.LookVector:Dot(V(0, 0, -1))
	local barre = c.perso.LeftHand.Position - arme.Position
	local long = -barre.Z -- la main gauche, le long du canon
	local ecart = V(barre.X, barre.Y - gauche.Y, 0).Magnitude
	local tete = c.perso.Head.CFrame.LookVector:Dot(V(0, 0, -1))
	verifier(devant > 0.999 and tete > 0.999 and ecart < 0.32 * math.max(1, taille) and long > 0.35 and long < -gauche.Z + 0.2,
		string.format("%s, taille %.2f, %s : le canon et la tête devant, la main gauche à %.2f du canon, %.2f en avant", genre, taille, nom, ecart, long))
	Tenue.lacher(t) c.suivre(CF.new(0, 50, 0))
	if (c.perso.UpperTorso.CFrame.LookVector - V(0, 0, -1)).Magnitude > 1e-3 then verifier(false, "lâcher : le buste reste tourné") end
	c.perso:Destroy()
end end end
-- en jeu : un bot en R15, dans un duel. (Le faux Roblox n'anime rien : on pose les bras « à une main » avant chaque image, comme l'animation.)
do
	local RS, J = F.service("ReplicatedStorage"), F.joueur
	local corps = {}
	F.corpsBot = function() local c = corpsR15.creer(if #corps % 2 == 0 then "AnimationConstraint" else "Motor6D", 1) table.insert(corps, c) return c.perso end
	F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Terrasse")
	-- le portrait d'avant le duel : le buste de face, les bras le long du corps, même si le vrai corps tient déjà son arme
	-- (petit portrait : téléphone et 2V2 ; sur ordinateur en 1V1, le combattant entier, arme en main)
	local buste, grand
	for _ = 1, 60 do F.avancer(0.1) if corps[#corps] then corps[#corps].suivre() end for _, v in J.PlayerGui:GetDescendants() do if v:IsA("ViewportFrame") and v:FindFirstChild("RightUpperArm", true) then grand = v end end if grand then break end end
	verifier(grand ~= nil and grand:FindFirstChild("ArmeVisible", true) ~= nil and grand:FindFirstChild("RightLowerArm", true) ~= nil, "la présentation montre le combattant entier, arme en main")
	local cadre = F.nouveau("Frame") cadre.Parent = J.PlayerGui.DuelHookshot
	if F.requerirClient(F.client.Vignettes).buste(cadre, corps[#corps].perso, false, 24) then buste = cadre:FindFirstChildOfClass("ViewportFrame") end
	verifier(buste ~= nil, "le portrait du bot")
	if buste then
		local bras, tete = buste:FindFirstChild("RightUpperArm", true).CFrame, buste:FindFirstChild("Head", true).CFrame
		verifier(bras.UpVector.Y > 0.99 and tete.LookVector.Z < -0.99 and not buste:FindFirstChild("RightLowerArm", true), "il est de face, les bras au repos")
		if process.args[2] then local photo, ecrire = require("./photo")(F, process.args[2]) F.avancer(2) photo("portrait") ecrire() end
	end
	F.avancer(6)
	local c = corps[#corps]
	verifier(c ~= nil and c.perso.Parent ~= nil and c.perso:FindFirstChild("ArmeVisible") ~= nil, `le bot est en R15, armé ({#corps} corps)`)
	local epaule = c.perso.RightUpperArm.RightShoulder
	local unemain = CF.Angles(math.rad(90), 0, 0)
	local function image(n) for _ = 1, n do epaule.Transform = unemain F.avancer(1 / 30) end end
	local cam = F.service("Workspace").CurrentCamera
	image(15) c.suivre()
	local function devant() local o = c.perso.ArmeVisible local arme = c.perso.RightHand.CFrame * c.perso.RightHand.RightGripAttachment.CFrame * o.Grip:Inverse() return arme.LookVector:Dot(c.perso.HumanoidRootPart.CFrame.LookVector) end
	verifier(epaule.Transform ~= unemain and devant() > 0.98, string.format("en duel : à deux mains, le canon devant lui (%.2f)", devant()))
	local buste = c.perso.LowerTorso.CFrame:ToObjectSpace(c.perso.UpperTorso.CFrame).LookVector
	verifier(math.abs(math.deg(math.atan2(buste.X, -buste.Z)) - 38) < 2, string.format("de trois quarts (%.0f degrés), sans tourner sur lui-même", math.deg(math.atan2(buste.X, -buste.Z))))
	-- il tire vers le haut : son buste suit
	local sien = nil for _, b in F.requerirServeur(RS.Shared.Combattants).bots() do if b.Personnage.Value == c.perso then sien = b end end
	local function pente() image(8) c.suivre() return math.deg(math.asin((c.perso.RightHand.CFrame * c.perso.RightHand.RightGripAttachment.CFrame).LookVector.Y)) end
	F.requerirServeur(F.service("ServerScriptService").Serveur.Combat) -- (déjà chargé)
	local oeil = c.perso.Head.Position
	F.signalDe(RS.Remotes.EffetTir, "OnClientEvent"):tirer(sien, "Pulsar", oeil, { oeil + V(0, 30, -52) })
	local haut = pente()
	verifier(haut > 20 and haut < 34, string.format("il tire vers le haut : son arme aussi (%.0f degrés)", haut))
	for _ = 1, 6 do image(10) end
	verifier(math.abs(pente()) < 8, "puis il la redresse")
	local lui for _, b in F.requerirServeur(RS.Shared.Combattants).bots() do if b.Personnage.Value == c.perso then lui = b end end
	local avant, autre = c.perso.ArmeVisible, if c.perso.ArmeVisible:GetAttribute("Arme") == "Comete" then "Pulsar" else "Comete"
	F.requerirServeur(F.service("ServerScriptService").Serveur.Combat).changerArme(lui, autre) image(12) c.suivre()
	verifier(c.perso.ArmeVisible ~= avant and epaule.Transform ~= unemain and devant() > 0.98, `il change d'arme ({c.perso.ArmeVisible:GetAttribute("Arme")}) : il la tient aussi`)
	c.perso.Humanoid.Health = 0 F.avancer(1)
	F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(6)
	verifier(J:GetAttribute("Duel") == nil, "il tombe, le duel se quitte sans erreur")
end
-- un autre vrai joueur, dans la grande arène : il glisse, court sur un mur, vole au bout de son grappin
do
	local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
	local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
	F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(9)
	local B = F.ajouterJoueur("Nova") F.dire(B, RS.Remotes.Rejoindre) F.avancer(6)
	local ancien = B.Character
	local c = corpsR15.creer("AnimationConstraint", 1)
	c.perso.Name = "Nova" c.perso.Humanoid.MaxHealth, c.perso.Humanoid.Health = 1e6, 1e6
	B.Character = c.perso c.perso.Parent = WS ancien:Destroy()
	Combat.changerArme(B, "Aiguille")
	-- on le pose dans un coin vide du ciel, à côté du joueur, pour qu'aucun mur ne gêne ; puis contre un vrai mur
	local cam = WS.CurrentCamera
	local place, vitesse = CF.new(cam.CFrame.Position + V(0, 40, -20)), V(0, 0, -45)
	local function image(n) for _ = 1, n do c.perso.HumanoidRootPart.CFrame = place c.perso.HumanoidRootPart.AssemblyLinearVelocity = vitesse F.avancer(1 / 30) end c.suivre(place) end
	local function dit(nom) F.signalDe(RS.Remotes.MouvementAutre, "OnClientEvent"):tirer(B, nom) end
	local function bassin() return place:ToObjectSpace(c.perso.LowerTorso.CFrame) end
	image(12)
	verifier(math.abs(bassin().Y + 0.8) < 0.05 and math.abs(bassin().LookVector.Z + 1) < 0.01, "un autre joueur : debout")
	dit("glisse") image(14)
	local pied = place:ToObjectSpace(c.perso.RightFoot.CFrame)
	verifier(bassin().Y < -1.7 and pied.Z < -1.3 and c.perso.HumanoidRootPart.Position.Y - c.perso.Head.Position.Y < 0.5, string.format("il glisse : le bassin %.1f plus bas, le pied %.1f devant", -0.8 - bassin().Y, -pied.Z))
	vitesse = V(0, 0, -8) image(14)
	verifier(math.abs(bassin().Y + 0.8) < 0.1, "il ralentit : il se relève")
	vitesse = V(0, 0, -45) image(14)
	verifier(math.abs(bassin().Y + 0.8) < 0.1, "il reprend de la vitesse : il reste debout")
	F.signalDe(RS.Remotes.GrappinAutre, "OnClientEvent"):tirer(B, place.Position + V(0, 20, -40)) image(14)
	local penche = bassin().UpVector.Z
	verifier(penche < -0.3 and (c.perso.RightHand.CFrame * c.perso.RightHand.RightGripAttachment.CFrame).LookVector.Z < -0.97, string.format("au grappin : penché vers l'avant (%.2f), l'arme droite", penche))
	F.signalDe(RS.Remotes.GrappinAutre, "OnClientEvent"):tirer(B, nil) image(14)
	verifier(math.abs(bassin().UpVector.Z) < 0.05, "il lâche : debout")
	-- un dash se voit : deux traits, un court instant
	local function traits() local n, vus = 0, 0 for _, x in c.perso.HumanoidRootPart:GetChildren() do if x.Name == "SillageDash" then n += 1 if x.Enabled then vus += 1 end end end return n, vus end
	dit("dash") image(2)
	local _, vus = traits()
	verifier(vus == 2, "il fait un dash : un sillage")
	image(10) dit("dash") image(10)
	local n, reste = traits()
	verifier(n == 2 and reste == 0, "il s'efface, et le suivant se sert du même")
	dit("double_saut") image(2)
	local mur, filtre = nil, { FilterDescendantsInstances = { WS.Arene }, FilterType = "Include" }
	for h = -24, 40, 4 do for a = 0, 330, 30 do
		local d = V(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
		local t = WS:Raycast(cam.CFrame.Position + V(0, h, 0), d * 400, filtre)
		if t and not mur and math.abs(t.Normal.Y) < 0.05 then mur = t end
	end end
	if mur then
		local le_long = mur.Normal:Cross(V(0, 1, 0))
		place = CF.lookAt(mur.Position + mur.Normal * 2, mur.Position + mur.Normal * 2 + le_long)
		vitesse = le_long * 34 dit("mur") image(14)
		local haut = c.perso.LowerTorso.CFrame.UpVector:Dot(mur.Normal)
		verifier(haut > 0.2, string.format("sur un mur : la tête s'en écarte (%.2f)", haut))
		dit("saut_mural") image(14)
		verifier(math.abs(c.perso.LowerTorso.CFrame.UpVector:Dot(mur.Normal)) < 0.05, "il saute : droit")
	else verifier(false, "pas de mur trouvé") end
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
