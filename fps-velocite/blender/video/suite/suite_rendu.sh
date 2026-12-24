S=/tmp/claude-0/s/815416876526/scratchpad; cd $S/film2; PY=$S/venv-blender/bin/python
while pgrep -f "film2/lance.sh" >/dev/null || pgrep -f "bin/python (pov|balle|folie|cartes).py" >/dev/null; do sleep 3; done
echo "$(date +%H:%M) relais" >> log/suivi
f() { n=$1; dos=$2; tot=$3; shift 3; c=$(ls $dos/*.png 2>/dev/null | wc -l); [ $c -ge $tot ] && return; d=$((c>0?c-1:0)); env "$@" D=$d > log/$n.txt 2>&1 $PY $SCR; echo "$(date +%H:%M) $n $(ls $dos/*.png | wc -l)/$tot $(grep -h Error log/$n.txt | head -2)" >> log/suivi; }
SCR=balle.py; f balle balle 117 FIN=6
SCR=folie.py; f folie folie 130 FIN=6
SCR=pov.py; for s in fragiles dash tetes; do f $s $s 78 FIN=6 SCENE=$s; done
SCR=cartes.py; for m in Orbite Temple Toits Glacier Forge Neon; do f c_$m cartes/$m 78 FIN=5 CARTE=$m; done
echo TOUT >> log/suivi
