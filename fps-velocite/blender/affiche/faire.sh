#!/bin/bash
# Refait l'icône et l'image du jeu :  PYTHON=<python avec bpy> bash blender/affiche/faire.sh [grande=1920] [icone=1024] [finesse=36]
# logo.js dessine le logo (titre.png) ; ville.py pose la ville néon du jeu, scene.py le personnage et l'arme, monte.py assemble (lumière, tir, titre).
set -e
ICI=$(cd "$(dirname "$0")" && pwd); G=${1:-1920}; I=${2:-1024}; F=${3:-36}; PY=${PYTHON:-python3}
T=$(mktemp -d); mkdir "$T/aff" "$T/sortie"; gunzip -c "$ICI/decor_Neon.json.gz" > "$T/decor_Neon.json"
"$PY" "$ICI/ville.py" -- "$T" "$ICI/../export" > /dev/null
"$PY" "$ICI/scene.py" -- "$T" "$ICI/../export" large hebm "$G" "$F" > /dev/null
"$PY" "$ICI/scene.py" -- "$T" "$ICI/../export" icone hbm "$I" "$F" > /dev/null
convert "$ICI/titre.png" -resize "${G}x" "$T/titre.png"
python3 "$ICI/monte.py" "$T/aff" large "$T/sortie/Hookshot_image.png" "$G" $((G*9/16)) "$T/titre.png"
python3 "$ICI/monte.py" "$T/aff" icone "$T/sortie/Hookshot_icone.png" "$I" "$I"
echo "$T/sortie"
