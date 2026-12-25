--!strict
-- 🌍 LA LANGUE DU JEU
-- Le jeu est écrit en français. Si le joueur n'est pas francophone (langue de son compte Roblox, ou choix dans les
-- réglages), chaque texte affiché est remplacé par sa traduction (shared/Anglais, Espagnol, Portugais). Le reste du code ne s'en occupe pas.

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anglais = require(ReplicatedStorage.Shared.Anglais)
local Espagnol = require(ReplicatedStorage.Shared.Espagnol)
local Portugais = require(ReplicatedStorage.Shared.Portugais)
local Reglages = require(script.Parent.Reglages)
local UI = require(script.Parent.UI)

local Langue = {}

local CHOIX: { [string]: string } = { ["Français"] = "fr", English = "en", ["Español"] = "es", ["Português"] = "pt" }
local DICTIONNAIRES: { [string]: { [string]: string } } = { en = Anglais, es = Espagnol, pt = Portugais }

-- « fr », « en », « es » ou « pt ». Les autres pays voient l'anglais.
function Langue.code(): string
	local choisi = CHOIX[Reglages.valeurs.langue]
	if choisi then
		return choisi
	end
	local pays = string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2)
	return if pays == "fr" or DICTIONNAIRES[pays] then pays else "en"
end

--------------------------------------------------------------------------------
-- Traduire un texte
--------------------------------------------------------------------------------

type Modele = { motif: string, ordre: { number }, traduit: string, poids: number }
local exact: { [string]: string } = {}
local modeles: { [string]: { Modele } } = {} -- rangés par premier caractère ; « » = ceux qui commencent par un morceau variable
local memoire: { [string]: string } = {}
local combien = 0
local pret = "" -- la langue déjà préparée

local function preparer(code: string)
	pret = code
	table.clear(exact)
	table.clear(modeles)
	table.clear(memoire)
	combien = 0
	local dictionnaire = DICTIONNAIRES[code] or Anglais
	for fr, anglais in Anglais do
		local en = dictionnaire[fr] or anglais -- (un oubli : l'anglais plutôt que le français)
		if not string.find(fr, "{%d}") then
			exact[fr] = en
			continue
		end
		-- « Niveau {1} : {2} » devient le motif « ^Niveau (.-) : (.-)$ »
		local ordre: { number } = {}
		local motif = string.gsub(fr, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
		motif = string.gsub(motif, "{(%d)}", function(n: string): string
			table.insert(ordre, tonumber(n) :: number)
			return "(.-)"
		end)
		local premier = if string.sub(fr, 1, 1) == "{" then "" else string.sub(fr, 1, 1)
		modeles[premier] = modeles[premier] or {}
		table.insert(modeles[premier], { motif = "^" .. motif .. "$", ordre = ordre, traduit = en, poids = #string.gsub(fr, "{%d}", "") })
	end
	for _, l in modeles do -- les plus précis d'abord
		table.sort(l, function(a: Modele, b: Modele)
			return if a.poids ~= b.poids then a.poids > b.poids else a.motif < b.motif
		end)
	end
	-- les mêmes, tout en majuscules
	for fr, en in table.clone(exact) do
		local grand = UI.majuscules(fr)
		if not exact[grand] then
			exact[grand] = UI.majuscules(en)
		end
	end
end

local traduire: (string, number) -> string?

-- Découpe le texte et traduit chaque morceau. Rien si aucun morceau n'est connu.
local function parMorceaux(t: string, separateur: string, remplace: string, niveau: number): string?
	if not string.find(t, separateur, 1, true) then
		return nil
	end
	local trouve = false
	local morceaux = string.split(t, separateur)
	for i, m in morceaux do
		local r = traduire(m, niveau + 1)
		if r then
			morceaux[i] = r
			trouve = true
		end
	end
	return if trouve then table.concat(morceaux, remplace) else nil
end

function traduire(t: string, niveau: number): string?
	if niveau > 6 or not string.find(t, "[%a\128-\255][%a\128-\255]") then
		return nil
	end
	local direct = exact[t]
	if direct then
		return direct
	end
	local avant, coeur, apres = string.match(t, "^(%s*)(.-)(%s*)$")
	if avant and coeur and apres and (avant ~= "" or apres ~= "") then
		local r = traduire(coeur, niveau + 1)
		return if r then avant .. r .. apres else nil
	end
	-- « or », « demi-finale » : la version sans majuscule d'un mot connu
	local premier = string.sub(t, 1, 1)
	if string.find(premier, "%l") then
		local r = exact[string.upper(premier) .. string.sub(t, 2)]
		if r then
			return string.lower(string.sub(r, 1, 1)) .. string.sub(r, 2)
		end
	end
	-- du texte enrichi : on ne touche pas aux balises
	if string.find(t, "<", 1, true) and string.find(t, "</", 1, true) then
		local trouve = false
		local r = string.gsub(t, "[^<>]+", function(m: string): string
			if string.find(m, "^/?font") or string.find(m, "^/?[bi]$") then
				return m
			end
			local x = traduire(m, niveau + 1)
			trouve = trouve or x ~= nil
			return x or m
		end)
		return if trouve then r else nil
	end
	local lignes = parMorceaux(t, "\n", "\n", niveau)
	if lignes then
		return lignes
	end
	for _, famille in { premier, "" } do
		local liste: { Modele } = modeles[famille] or {}
		for _, m in liste do
			local valeurs = { string.match(t, m.motif) }
			if valeurs[1] then
				local parNumero: { [string]: string } = {}
				for i, n in m.ordre do
					local v = tostring(valeurs[i])
					parNumero[tostring(n)] = traduire(v, niveau + 1) or v
				end
				local r = string.gsub(m.traduit, "{(%d)}", parNumero)
				-- « Médaille or » : « Gold medal », avec sa majuscule
				return if string.find(premier, "%u") then string.upper(string.sub(r, 1, 1)) .. string.sub(r, 2) else r
			end
		end
	end
	-- « Nom : description » et « Nom. Conseil », quand la suite est une phrase connue
	local coupures: { string } = { " : ", ". " }
	for _, separateur in coupures do
		local ici = string.find(t, separateur, 1, true)
		local suite = if ici then exact[string.sub(t, ici + #separateur)] else nil
		if ici and suite then
			local debut = string.sub(t, 1, ici - 1)
			return (traduire(debut, niveau + 1) or debut) .. (if separateur == " : " then ": " else ". ") .. suite
		end
	end
	return parMorceaux(t, "   ", "   ", niveau)
		or parMorceaux(t, "  ·  ", "  ·  ", niveau)
		or parMorceaux(t, "  –  ", "  –  ", niveau)
		or parMorceaux(t, "  ", "  ", niveau)
		or parMorceaux(t, " + ", " + ", niveau)
		or parMorceaux(t, " / ", " / ", niveau)
		or parMorceaux(t, ". ", ". ", niveau)
		or parMorceaux(t, " : ", ": ", niveau)
		or parMorceaux(t, ", ", ", ", niveau)
end

-- Le texte dans la langue du joueur (en anglais pour un Français), ou le même s'il n'est pas dans le dictionnaire
function Langue.traduire(t: string): string
	local code = Langue.code()
	if code == "fr" then
		code = "en"
	end
	if code ~= pret then
		preparer(code)
	end
	local connu = memoire[t]
	if connu then
		return connu
	end
	if combien > 3000 then -- (les textes avec des nombres qui changent finiraient par remplir la mémoire)
		table.clear(memoire)
		combien = 0
	end
	local r = traduire(t, 0) or t
	if string.find(t, "%d,%d") or string.find(t, "%d %%") then -- « 0,45 % » : « 0.45% » (« 0,45% » en espagnol)
		r = string.gsub(r, "(%d) %%", "%1%%")
		if code == "en" then
			r = string.gsub(r, "(%d),(%d)", "%1.%2")
		end
	end
	memoire[t] = r
	combien += 1
	return r
end

--------------------------------------------------------------------------------
-- Suivre tous les textes à l'écran
--------------------------------------------------------------------------------

type Etiquette = any -- TextLabel ou TextButton
type Suivi = { francais: string, affiche: string }
local suivis: { [Etiquette]: Suivi } = setmetatable({}, { __mode = "k" }) :: any
local langue = "fr" -- celle qui est à l'écran
local actif, branche = false, false -- actif : on traduit

local function traiter(o: Etiquette)
	local t = o.Text
	local s = suivis[o]
	if s and t == s.affiche then
		return -- c'est notre traduction
	end
	if not actif then
		suivis[o] = nil
		return
	end
	local r = Langue.traduire(t)
	if r == t then
		suivis[o] = nil
		return
	end
	if s then
		s.francais, s.affiche = t, r
	else
		suivis[o] = { francais = t, affiche = r }
	end
	o.Text = r
end

local connus: { [Etiquette]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function suivre(d: Instance)
	if d:IsA("ScreenGui") then
		-- La traduction automatique de Roblox part de l'anglais : inutile sur un texte déjà dans la langue du joueur
		d.AutoLocalize = langue == "en"
	elseif (d:IsA("TextLabel") or d:IsA("TextButton")) and not connus[d] then
		connus[d] = true
		d:GetPropertyChangedSignal("Text"):Connect(function()
			traiter(d)
		end)
		traiter(d)
	end
end

local function changer()
	local voulu = Langue.code()
	if voulu == langue then
		return
	end
	langue, actif = voulu, voulu ~= "fr"
	if not branche then -- (en français, rien n'est surveillé : ça ne coûte rien)
		branche = true
		for _, lieu in { Players.LocalPlayer:WaitForChild("PlayerGui"), workspace } :: { Instance } do
			lieu.DescendantAdded:Connect(suivre)
			for _, d in lieu:GetDescendants() do
				suivre(d)
			end
		end
		return
	end
	for o in connus do
		local s = suivis[o]
		if s and o.Text == s.affiche then -- (on repart toujours du français)
			suivis[o] = nil
			o.Text = s.francais
		end
		traiter(o)
	end
	for _, d in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
		suivre(d)
	end
end

function Langue.demarrer()
	Reglages.surChangement(changer)
	changer()
end

return Langue
