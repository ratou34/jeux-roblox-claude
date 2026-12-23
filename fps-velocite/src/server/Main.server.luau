--!strict
-- 🚀 SCRIPT PRINCIPAL DU SERVEUR
-- Construit l'arène dessinée dans Blender, puis lance le combat et les parties.

local Arene = require(script.Parent.Arene)
local Classement = require(script.Parent.Classement)
local Combat = require(script.Parent.Combat)
local Decors = require(script.Parent.Decors)
local Partie = require(script.Parent.Partie)
local Profil = require(script.Parent.Profil)
local Signaux = require(script.Parent.Signaux)
local Ventes = require(script.Parent.Ventes)

Arene.rangerModelesImportes()
Arene.rangerArmesImportees(Combat.rafraichirTout)
Decors.charger()
Combat.demarrer()
Profil.demarrer(Combat.rafraichirVisuel)
Ventes.demarrer()
Partie.demarrer()
Classement.demarrer()
Signaux.demarrer()
