# bash tout.sh <dossier> <scènes...> : rendu puis montage
S=/tmp/claude-0/s/815416876526/scratchpad; cd $S/minia; PY=$S/venv-blender/bin/python; D=$1; shift; export NODE_PATH=$(npm root -g)
printf '%s\n' "$@" | xargs -P ${PAR:-3} -I{} sh -c "N={} $PY scenes.py > log/{}.txt 2>&1"; grep -h Error $(printf 'log/%s.txt ' "$@")
printf '%s\n' "$@" | xargs -P 3 -n 9 node monter.js $D 2>&1 | tail -5; montage $(printf "$D/%s.jpg " "$@") -tile 3x -geometry 640x360+4+4 $D/planche.jpg
