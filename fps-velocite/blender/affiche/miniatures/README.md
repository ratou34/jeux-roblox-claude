# Les 25 miniatures (1920 × 1080)

Images finies : `publication/miniatures/`.

- `studio.py` : cartes, armes et personnages du jeu (visages, tenues, éclairage, couches transparentes).
- `scenes.py` : les 25 scènes, `s01` à `s25`.
- `compo.js` et `recettes.js` : ciel, contours, éclairs, textes et logo.
- `tout.sh <dossier> s01 s02 …` : calcule puis assemble. `Q=final` pour la haute qualité.
- `i01` : l'icône « noob dans la lunette » (`publication/Hookshot_icone_sniper.png`). Même décor que `s04` : copier `r/s04_fond.png` en `r/i01_fond.png`, calculer avec `COUCHES=mil`, monter, puis garder le carré du milieu.

Les scripts gardent les chemins du dossier de travail où ils ont tourné : à adapter avant de les relancer.
