--!strict
-- 🌍 CE QUI EST LOIN NE COÛTE RIEN : la grande arène et les arènes de duel sont dans le même monde, à des
-- milliers de studs. Pendant un duel, on range la grande arène chez soi (seulement sur cet écran) ; les duels
-- des autres sont toujours rangés, sauf celui qu'on regarde (« Regarde », Regarder.client.luau). L'ordinateur n'a donc qu'une seule arène à dessiner.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local joueur = Players.LocalPlayer

local reserve = Instance.new("Folder")
reserve.Name = "HorsDeVue"
reserve.Parent = ReplicatedStorage

local function placer(objet: Instance, chez: Instance, visible: boolean)
	local parent: Instance = if visible then chez else reserve
	if objet.Parent ~= parent then
		objet.Parent = parent
	end
end

local function trier()
	local id = joueur:GetAttribute("Duel") or joueur:GetAttribute("Regarde")
	local duels = workspace:FindFirstChild("Duels")
	local objets: { Instance } = reserve:GetChildren()
	local arene = workspace:FindFirstChild("Arene")
	if arene then
		table.insert(objets, arene)
	end
	if duels then
		for _, a in duels:GetChildren() do
			table.insert(objets, a)
		end
	end
	for _, objet in objets do
		local duel = objet:GetAttribute("Duel")
		if objet.Name == "Arene" then
			placer(objet, workspace, id == nil)
		elseif duel and duels then
			placer(objet, duels, duel == id)
		end
	end
end

-- (un objet qui vient d'arriver ne peut pas changer de place pendant qu'on nous l'annonce)
local prevu = false
local function bientot()
	if not prevu then
		prevu = true
		task.defer(function()
			prevu = false
			trier()
		end)
	end
end

joueur:GetAttributeChangedSignal("Duel"):Connect(trier)
joueur:GetAttributeChangedSignal("Regarde"):Connect(trier)
workspace.ChildAdded:Connect(function(objet)
	if objet.Name == "Arene" then
		bientot()
	end
end)
task.spawn(function()
	local duels = workspace:WaitForChild("Duels", 60)
	if duels then
		duels.ChildAdded:Connect(bientot)
	end
	trier()
end)
