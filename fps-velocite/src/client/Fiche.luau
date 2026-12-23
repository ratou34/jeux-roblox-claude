--!strict
-- 📋 LA FICHE D'UN OBJET : nom, rareté, description, et les boutons ACHETER / ÉQUIPER / ESSAYER.
-- Utilisée par l'arsenal, la boutique et l'ouverture des coffres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Saisons = require(ReplicatedStorage.Shared.Saisons)
local Sons = require(ReplicatedStorage.Shared.Sons)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local ProfilLocal = require(script.Parent.ProfilLocal)
local UI = require(script.Parent.UI)
local Vignettes = require(script.Parent.Vignettes)
local Vitrine = require(script.Parent.Vitrine)

export type Fiche = {
	cadre: Frame,
	montrer: (self: Fiche, objet: Economie.Objet?, armeParDefaut: string?) -> (), -- nil : l'équipement de base
	maj: (self: Fiche) -> (),
}

local Fiche = {}

function Fiche.creer(parent: Instance, position: UDim2, taille: UDim2, message: (string, Color3?) -> ()): Fiche
	local objet: Economie.Objet? = nil
	local base: string? = nil -- emplacement affiché quand il n'y a pas d'objet (skin d'usine, cosmétique vide)
	local confirmer = 0
	local enCours = false

	local cadre = UI.boite({ Size = taille, Position = position, AnchorPoint = Vector2.new(0, 1) }, parent)
	-- un fond sombre : le texte reste lisible quelle que soit la couleur derrière
	UI.panneau({ Size = UDim2.new(1, 40, 1, 28), Position = UDim2.fromOffset(-20, -4), BackgroundTransparency = 0.12, ZIndex = 0 }, cadre)
	local genre = UI.texte({ Size = UDim2.new(1, -300, 0, 22), Position = UDim2.fromOffset(0, 16), TextSize = 18 }, cadre)
	local nom = UI.texte({ Size = UDim2.new(1, -290, 0, 50), Position = UDim2.fromOffset(0, 38), Font = UI.TITRE, TextSize = 46, TextTruncate = Enum.TextTruncate.AtEnd }, cadre)
	local description = UI.texte({ Size = UDim2.new(1, -300, 0, 44), Position = UDim2.fromOffset(0, 94), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local avis = UI.texte({ Size = UDim2.new(1, -300, 0, 18), Position = UDim2.fromOffset(0, 140), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.JAUNE }, cadre)

	local principal: UI.Bouton
	local fiche: Fiche

	local function emplacement(): string
		local ob = objet
		return if ob then ProfilLocal.emplacement(ob) else base or "Pulsar"
	end
	local function equipe(): boolean
		local e = emplacement()
		local cle = if objet then objet.cle elseif Armes.liste[e] then Assembleur.skinValide(nil) else ""
		return ProfilLocal.equipe(e) == cle
	end

	principal = UI.bouton("", UDim2.fromOffset(264, 60), UDim2.new(1, -264, 0, 20), cadre, {
		plein = true,
		taille = 24,
		clic = function()
			if enCours or equipe() then
				return
			end
			local ob = objet
			local possede = ob == nil or ProfilLocal.possede(ob.id)
			if ob and ob.saison and not possede then
				return
			elseif ob and not possede then
				local prix = ProfilLocal.prix(ob)
				if ProfilLocal.eclats() < prix then
					Sons.jouer("vide", { groupe = "Interface" })
					message(`Il te manque {UI.nombre(prix - ProfilLocal.eclats())} {Economie.SYMBOLE}. Joue des parties pour en gagner !`, UI.ROUGE)
					return
				end
				if os.clock() > confirmer then -- premier clic : on demande confirmation
					confirmer = os.clock() + 3
					principal:texte(`CONFIRMER  {UI.nombre(prix)} {Economie.SYMBOLE}`)
					principal:couleur(UI.JAUNE)
					task.delay(3.05, function()
						if os.clock() > confirmer then
							fiche:maj()
						end
					end)
					return
				end
				confirmer = 0
				enCours = true
				local r = ProfilLocal.demander("acheter", ob.id)
				enCours = false
				if r.ok then
					Sons.jouer("serie", { groupe = "Interface" })
					message(`{ob.nom} est à toi !`, UI.VERT)
					Vitrine.essayer()
				else
					message(r.message or "Achat impossible.", UI.ROUGE)
				end
				fiche:maj()
				return
			end
			enCours = true
			local r = ProfilLocal.demander("equiper", emplacement(), if ob then ob.cle else "")
			enCours = false
			if r.ok then
				Sons.jouer("changer_arme", { groupe = "Interface" })
			else
				message(r.message or "Impossible d'équiper cet objet.", UI.ROUGE)
			end
			fiche:maj()
		end,
	})
	local essai = UI.bouton("ESSAYER L'EFFET", UDim2.fromOffset(264, 44), UDim2.new(1, -264, 0, 88), cadre, { taille = 18, clic = Vitrine.essayer })
	-- le même objet, tout de suite, en Robux (ou avec un bon : déjà payé)
	local function aBon(ob: Economie.Objet): boolean
		return (ProfilLocal.donnees.bons[ob.rarete] or 0) > 0 and not ob.saison
	end
	local robux = UI.bouton("", UDim2.fromOffset(128, 44), UDim2.new(1, -264, 0, 88), cadre, { taille = 20, clic = function()
		local ob = objet
		if not ob or enCours or ProfilLocal.possede(ob.id) then
			return
		end
		enCours = true
		local bon = aBon(ob)
		local r = ProfilLocal.demander(if bon then "bon" else "robux", ob.id)
		enCours = false
		if not r.ok then
			message(r.message or "Achat impossible.", UI.ROUGE)
		elseif bon then
			Sons.jouer("serie", { groupe = "Interface" })
			message(`{ob.nom} est à toi !`, UI.VERT)
			Vitrine.essayer()
		end
		fiche:maj()
	end })

	-- pas assez large (petit téléphone) : les boutons passent sous le texte
	local avecRobux = false
	local function disposer()
		robux.objet.Visible = avecRobux
		essai:texte(if avecRobux then "ESSAYER" else "ESSAYER L'EFFET")
		local etroite = workspace.CurrentCamera.ViewportSize.X / UI.facteur() * taille.X.Scale + taille.X.Offset < 560
		local marge = if etroite then 0 else 300
		cadre.Size = if etroite then taille + UDim2.fromOffset(0, 40) else taille
		genre.Position, genre.Size = UDim2.fromOffset(0, if etroite then 8 else 16), UDim2.new(1, -marge, 0, 22)
		nom.Position, nom.Size = UDim2.fromOffset(0, if etroite then 28 else 38), UDim2.new(1, -marge, 0, 50)
		description.Position, description.Size = UDim2.fromOffset(0, if etroite then 80 else 94), UDim2.new(1, -marge, 0, 44)
		avis.Visible = not etroite
		principal.objet.Position = if etroite then UDim2.fromOffset(0, 138) else UDim2.new(1, -264, 0, 20)
		principal.objet.Size = if etroite and avecRobux then UDim2.new(1, -268, 0, 60) elseif etroite then UDim2.new(1, -210, 0, 60) else UDim2.fromOffset(264, 60)
		if avecRobux then
			robux.objet.Position = if etroite then UDim2.new(1, -258, 0, 138) else UDim2.new(1, -264, 0, 88)
			robux.objet.Size = UDim2.fromOffset(if etroite then 130 else 128, if etroite then 60 else 44)
			essai.objet.Position = if etroite then UDim2.new(1, -118, 0, 138) else UDim2.new(1, -128, 0, 88)
			essai.objet.Size = UDim2.fromOffset(if etroite then 118 else 128, if etroite then 60 else 44)
		else
			essai.objet.Position = if etroite then UDim2.new(1, -200, 0, 138) else UDim2.new(1, -264, 0, 88)
			essai.objet.Size = if etroite then UDim2.fromOffset(200, 60) else UDim2.fromOffset(264, 44)
		end
	end
	disposer()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(disposer)

	fiche = {
		cadre = cadre,
		montrer = function(self: Fiche, nouvel: Economie.Objet?, armeParDefaut: string?)
			objet, base, confirmer = nouvel, armeParDefaut, 0
			self:maj()
		end,
		maj = function(_: Fiche)
			local ob = objet
			local vente = ob ~= nil and not ProfilLocal.possede(ob.id) and (aBon(ob) or VentesRobux.vendable(ob))
			if vente ~= avecRobux then
				avecRobux = vente
				disposer()
			end
			if ob and vente then
				if aBon(ob) then
					robux:texte("MON BON")
				else
					ProfilLocal.ecrirePrix(ob.rarete, function(t)
						if objet == ob then
							robux:texte(t)
						end
					end)
				end
			end
			local couleur = if ob then Economie.rarete(ob.rarete).couleur else UI.GRIS
			genre.TextColor3 = couleur:Lerp(UI.BLANC, 0.2)
			if ob then
				genre.Text = `{UI.majuscules(ob.rarete)}  ·  {UI.majuscules(Vignettes.genre(ob))}`
				nom.Text = UI.majuscules(ob.nom)
				description.Text = ob.description
				avis.Text = if ob.type == "skin" and ob.arme and not Assembleur.skinCharge(ob.arme, ob.cle) then "Aperçu simple : la vraie sculpture arrive avec les fichiers VelociteSkins." else ""
			else
				genre.Text = "DE BASE"
				nom.Text = if base and Armes.liste[base] then "USINE" else "AUCUN"
				description.Text = if base and Armes.liste[base] then "L'arme telle qu'elle sort de l'usine." else "Rien de spécial : l'effet normal du jeu."
				avis.Text = ""
			end
			if equipe() then
				principal:texte("ÉQUIPÉ")
				principal:actif(false)
			elseif ob == nil or ProfilLocal.possede(ob.id) then
				principal:actif(true)
				principal:couleur(UI.BLANC)
				principal:texte("ÉQUIPER")
			elseif ob.saison then
				local rang = Rangs.liste[ob.saison].nom
				principal:actif(false)
				principal:texte(`RANG {UI.majuscules(rang)}`)
				local actuelle = Saisons.numero(os.time())
				local quand = Saisons.prochaine(ob.collection or 1, actuelle)
				avis.Text = `Ne s'achète pas : finis {if quand == actuelle then "cette saison" else `la saison {quand}`} de duels au rang {rang} ou mieux.`
			else
				local prix, remise = ProfilLocal.prix(ob)
				principal:actif(true)
				principal:couleur(if ProfilLocal.eclats() >= prix then UI.ACCENT else UI.CLAIR)
				principal:texte(`ACHETER  {UI.nombre(prix)} {Economie.SYMBOLE}` .. (if remise > 0 then `  -{remise}%` else ""))
			end
		end,
	}
	return fiche
end

return Fiche
