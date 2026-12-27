-- ⏳ L'ÉCRAN DE CHARGEMENT
-- Ce script est dans ReplicatedFirst : il démarre avant tout le reste,
-- et remplace l'écran de chargement gris de Roblox par le nôtre.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "Chargement"
ecran.IgnoreGuiInset = true
ecran.DisplayOrder = 100
ecran.ResetOnSpawn = false

local fond = Instance.new("Frame")
fond.Size = UDim2.fromScale(1, 1)
fond.BackgroundColor3 = Color3.fromRGB(28, 18, 48)
fond.Parent = ecran

local degrade = Instance.new("UIGradient")
degrade.Color = ColorSequence.new(Color3.fromRGB(70, 30, 120), Color3.fromRGB(20, 12, 36))
degrade.Rotation = 90
degrade.Parent = fond

local function texte(contenu: string, positionY: number, hauteur: number, couleur: Color3): TextLabel
	local etiquette = Instance.new("TextLabel")
	etiquette.AnchorPoint = Vector2.new(0.5, 0.5)
	etiquette.Position = UDim2.fromScale(0.5, positionY)
	etiquette.Size = UDim2.fromScale(0.8, hauteur)
	etiquette.BackgroundTransparency = 1
	etiquette.Text = contenu
	etiquette.TextScaled = true
	etiquette.Font = Enum.Font.FredokaOne
	etiquette.TextColor3 = couleur
	etiquette.Parent = fond
	return etiquette
end

local note = texte("🎵", 0.36, 0.16, Color3.new(1, 1, 1))
local titre = texte("LABEL TYCOON", 0.52, 0.1, Color3.fromRGB(255, 205, 50))
local sousTitre = texte("Chargement de ton label…", 0.63, 0.05, Color3.fromRGB(210, 200, 235))

-- 💡 Une astuce au hasard, pour patienter.
-- (Les chiffres sont écrits ici à la main : si tu changes ces réglages dans Config, pense à les changer ici aussi.)
local ASTUCES = {
	"💡 5 exemplaires du même artiste = 1 artiste doré qui rapporte x6 !",
	"💡 Chaque nouvel artiste découvert donne +2 % de revenus pour toujours.",
	"💡 Joue avec tes amis : +10 % de revenus par ami présent !",
	"💡 Le week-end, tous les revenus sont doublés.",
	"💡 Chaque jour, un artiste du jour rapporte x2.",
	"💡 Complète un casting pour gagner une prime 🏆.",
	"💡 Cliquez tous sur Promouvoir : le concert du serveur récompense tout le monde !",
	"💡 Le rebirth te fait tout recommencer, mais avec des revenus plus forts pour toujours.",
	"💡 La roue de la chance 🎡 est gratuite toutes les 4 heures !",
	"💡 Pendant une frénésie 🔥, chaque clic sur Promouvoir vaut x3.",
	"💡 1 million de dollars gagnés au total = ton premier Disque d'or 💿 !",
	"💡 Après 3 rebirths, la Statue ouvre le Casting du Panthéon 🏛️ !",
	"💡 Les membres Roblox Premium 💎 gagnent +10 % de revenus.",
	"💡 Reste connecté : des cadeaux 🎁 t'attendent après 5, 10, 15… minutes de jeu !",
	"💡 Dans ⚙️ Options, la vente auto des doublons fait le tri pour toi.",
	"💡 Sur ordinateur, la touche H cache l'interface pour faire de belles photos 📸.",
}
local astuce = texte(ASTUCES[math.random(#ASTUCES)], 0.8, 0.045, Color3.fromRGB(170, 230, 255))

ecran.Parent = joueur:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- La note de musique se balance pendant le chargement.
local enCours = true
task.spawn(function()
	while enCours do
		note.Rotation = math.sin(os.clock() * 4) * 15
		task.wait()
	end
end)

-- On attend que le jeu et le personnage soient chargés (20 secondes maximum).
local debut = os.clock()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
while not joueur.Character and os.clock() - debut < 20 do
	task.wait(0.2)
end
task.wait(0.5)

-- Fondu, puis on retire l'écran.
enCours = false
local infos = TweenInfo.new(0.6)
TweenService:Create(fond, infos, { BackgroundTransparency = 1 }):Play()
for _, etiquette in { note, titre, sousTitre, astuce } do
	TweenService:Create(etiquette, infos, { TextTransparency = 1 }):Play()
end
task.wait(0.7)
ecran:Destroy()
