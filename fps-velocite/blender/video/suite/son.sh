cd /tmp/claude-0/s/815416876526/scratchpad/film2; n=$1
python3 son2.py /home/user/jeux-roblox-claude/fps-velocite/sons/sources ../packs/_fastmotion_sfx/package/sounds son_$n.wav $n 2>&1 | tail -4 > log/son_$n.txt
L() { ffmpeg -hide_banner -nostats -i son_$n.wav -af "$1ebur128=peak=true:framelog=quiet" -f null - 2>&1 | grep -E "^ *(I|LRA|Peak):" | tr -d '\n'; }
echo "$n | $(grep -h 'pic 0\|bandes\|Error' log/son_$n.txt | tr '\n' ' ') | complet $(L) | téléphone $(L highpass=f=300,)"
