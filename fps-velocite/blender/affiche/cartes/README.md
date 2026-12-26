# Les photos des maps (menus du jeu)

Résultat : `publication/photos_maps/photos_duels.png` et `photos_grandes.png` (1024 × 1024 ; la disposition est dans `src/shared/PhotosCartes.luau`).

1. `vues.luau` (à copier dans `tests/` le temps de le lancer) : construit la carte dans le faux Roblox, essaie un millier de points de vue
   et enregistre les quatre meilleurs. `lune run tests/vues.luau jeu.rbxlx <dossier>/ph<Carte>.json pieces.json <Carte> duel|grande <demi-largeur> <hauteur>`
   (`pieces.json` : `python tests/pieces_glb.py`).
2. `tests/rendu_scene.py` les calcule avec Blender. Réglages : `RENDU_TAILLE=680x436`, `RENDU_FINESSE=32`, `RENDU_LUMIERES`, `RENDU_CIEL`, `RENDU_SOLEIL`.
3. `planche.py <dossier> <sortie>` : range les photos choisies sur les deux grandes images.

Rue de l'Arène Néon et toit de Néo-Cité : vues à hauteur de joueur, prises au hasard dans la carte.
