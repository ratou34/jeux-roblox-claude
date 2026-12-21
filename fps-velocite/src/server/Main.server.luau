--!strict
-- 🚀 SCRIPT PRINCIPAL DU SERVEUR
-- Construit l'arène dessinée dans Blender, puis lance le combat et les parties.

local Arene = require(script.Parent.Arene)
local Combat = require(script.Parent.Combat)
local Partie = require(script.Parent.Partie)

Arene.rangerModelesImportes()
local infos = Arene.construire()
Arene.eclairage()
Combat.demarrer()
Partie.demarrer(infos)
