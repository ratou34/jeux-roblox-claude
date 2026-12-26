--!strict
-- 🚀 SCRIPT PRINCIPAL DU SERVEUR
-- Construit l'arène dessinée dans Blender, puis lance le combat et les parties.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Amis = require(script.Parent.Amis)
local Arene = require(script.Parent.Arene)
local Classement = require(script.Parent.Classement)
local Codes = require(script.Parent.Codes)
local Combat = require(script.Parent.Combat)
local Decors = require(script.Parent.Decors)
local Live = require(script.Parent.Live)
local Parrains = require(script.Parent.Parrains)
local Partie = require(script.Parent.Partie)
local PhotosCartes = require(script.Parent.PhotosCartes)
local Profil = require(script.Parent.Profil)
local Rappels = require(script.Parent.Rappels)
local RecordsMonde = require(script.Parent.RecordsMonde)
local Signaux = require(script.Parent.Signaux)
local Ventes = require(script.Parent.Ventes)

Arene.rangerModelesImportes()
Arene.rangerArmesImportees(Combat.rafraichirTout)
Decors.charger()
Combat.demarrer()
Profil.demarrer(Combat.rafraichirVisuel)
Rappels.demarrer()
Ventes.demarrer()
Codes.demarrer()
Parrains.demarrer()
Live.demarrer()
Amis.demarrer()
PhotosCartes.demarrer()
Partie.demarrer()
RecordsMonde.demarrer()
Classement.demarrer()
Signaux.demarrer()
ReplicatedStorage:SetAttribute("ServeurPret", true) -- attendu par l'écran de chargement
