# Les vues des maps (menus du jeu)

Résultat : `src/shared/VuesCartes/<Carte>.luau`, la liste des morceaux du décor qu'on voit depuis un beau point de vue. Le jeu les montre en 3D.

1. `vues.luau` (à copier dans `tests/` le temps de le lancer) : construit la carte dans le faux Roblox, essaie un millier de points de vue
   et enregistre les quatre meilleurs. `lune run tests/vues.luau jeu.rbxlx <dossier>/ph<Carte>.json pieces.json <Carte> duel|grande <demi-largeur> <hauteur>`
   (`pieces.json` : `python tests/pieces_glb.py`).
2. `pieces_vues.py -- ph<Carte>.json vues/<Carte>.json <Carte> <vue> 1.56|1 [morceaux]` (avec Blender) : ne garde que ce qui se voit.
   1.56 : le rapport largeur / hauteur d'une arène de duel ; 1 : d'une grande arène (200 morceaux au plus).
3. `python3 ecrire_vues.py` : écrit les fichiers du jeu, avec la lumière et le ciel de chaque map.

Les anciennes photos (`publication/photos_maps/`, plus utilisées) : `tests/rendu_scene.py` puis `planche.py <dossier> <sortie>`.

La rue de l'Arène Néon : une vue à hauteur de joueur, prise au hasard dans la carte.
