S=/tmp/claude-0/s/815416876526/scratchpad; cd $S/film2; PY=$S/venv-blender/bin/python; export FIN=6; mkdir -p log
f() { n=$1; shift; env "$@" > log/$n.txt 2>&1; echo "$(date +%H:%M) $n $(grep -c '^T ' log/$n.txt) $(grep -h 'Error' log/$n.txt | head -2)" >> log/suivi; }
f skins $PY skins2.py -- /home/user/jeux-roblox-claude/fps-velocite/blender/export $S/film2/skins 1000 24
f coffre $PY coffre.py
f portrait $PY portrait.py
for s in duel1 duel2 duel3; do f $s SCENE=$s $PY pov.py; done
f balle $PY balle.py
f folie $PY folie.py
for s in fragiles dash tetes; do f $s SCENE=$s $PY pov.py; done
for m in Orbite Temple Toits Glacier Forge Neon; do f c_$m FIN=5 CARTE=$m $PY cartes.py; done
echo TOUT >> log/suivi
