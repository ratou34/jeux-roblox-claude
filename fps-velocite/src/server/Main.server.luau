--!strict
-- 🚀 SCRIPT PRINCIPAL DU SERVEUR
-- Construit l'arène dessinée dans Blender, puis lance le combat et les parties.

local Arene = require(script.Parent.Arene)
local Combat = require(script.Parent.Combat)
local Partie = require(script.Parent.Partie)
local Profil = require(script.Parent.Profil)

Arene.rangerModelesImportes()
Arene.rangerArmesImportees(Combat.rafraichirTout)
Combat.demarrer()
Profil.demarrer(Combat.rafraichirVisuel)
Partie.demarrer()
