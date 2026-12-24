# La vidéo de présentation

`publication/Hookshot_video1.mp4` : 1080×1920, 30 images/s, 11,8 s, avec le son.
C'est une bande-annonce animée avec les vrais modèles du jeu (ville néon, armes, skins), pas une partie filmée.

- `vol.py` : le vol au grappin en vue du joueur (Blender, 126 images, environ 15 minutes avec `FILS=4`).
- `heros.py` : le personnage en format vertical ; `skins.py` : les 7 armes.
- `film.js` : textes, éclairs, enchaînements ; il écrit les images, puis `ffmpeg` les assemble.
- `son.py` : la musique (faite entièrement par le script, 138,5 battements par minute) et les bruits, calés sur les images.
  Les bruits viennent de `sons/sources` et du paquet npm `@fastmotion/sfx` : tous **CC0**, utilisables partout.

Les scripts gardent les chemins du dossier de travail où ils ont tourné : à adapter avant de les relancer.
Il faut d'abord la ville et les couches faites par `blender/affiche/faire.sh`.
