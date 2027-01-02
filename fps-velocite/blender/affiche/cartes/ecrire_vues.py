# ✍️ Écrit src/shared/VuesCartes/<Carte>.luau à partir de vues/<Carte>.json (faits par pieces_vues.py) :  python3 ecrire_vues.py
# La caméra est à l'origine : tout est placé par rapport à elle. Une ligne par pièce, les plus visibles d'abord.
import json, math, os
ici = os.path.dirname(os.path.abspath(__file__)); but = os.path.join(ici, '..', '..', '..', 'src', 'shared', 'VuesCartes')
# carte : lumière partout, lumière du soleil, ciel en haut, ciel en bas
AMBIANCES = {
    'Ruelle': ((92, 88, 122), (120, 112, 150), (20, 14, 44), (70, 34, 96)), 'Terrasse': ((128, 118, 112), (140, 122, 98), (64, 70, 120), (226, 150, 110)),
    'Fournaise': ((108, 84, 78), (150, 112, 86), (30, 12, 12), (110, 40, 20)), 'Sas': ((108, 116, 132), (130, 130, 135), (10, 14, 32), (34, 48, 84)),
    'Sanctuaire': ((100, 118, 98), (135, 135, 98), (40, 70, 66), (120, 150, 110)), 'Crevasse': ((108, 124, 148), (115, 118, 112), (60, 100, 160), (170, 205, 235)),
    'Anneau': ((102, 110, 128), (125, 125, 138), (10, 14, 32), (34, 48, 84)), 'Atrium': ((100, 82, 118), (130, 105, 140), (20, 14, 44), (70, 34, 96)),
    'Rebond': ((130, 116, 112), (135, 115, 95), (64, 70, 120), (226, 150, 110)), 'Dedale': ((112, 112, 90), (135, 128, 92), (40, 70, 66), (120, 150, 110)),
    'Fonderie': ((110, 86, 80), (150, 114, 88), (30, 12, 12), (110, 40, 20)), 'Arche': ((108, 124, 148), (115, 118, 112), (60, 100, 160), (170, 205, 235)),
    'Neon': ((92, 88, 122), (120, 112, 150), (20, 14, 44), (84, 40, 110)), 'Forge': ((108, 84, 78), (150, 112, 86), (30, 12, 12), (110, 40, 20)),
    'Temple': ((112, 114, 92), (135, 130, 95), (70, 120, 130), (170, 200, 160)), 'Orbite': ((108, 116, 132), (130, 130, 135), (8, 10, 26), (30, 40, 78)),
    'Glacier': ((112, 126, 148), (115, 116, 112), (70, 110, 165), (180, 210, 235)), 'Toits': ((120, 104, 122), (140, 118, 112), (46, 44, 92), (206, 120, 110)),
}
def n(x, k=2):
    t = f'{x:.{k}f}'.rstrip('0').rstrip('.') if k else str(round(x)); return '0' if t in ('-0', '') else t
def quaternion(r):
    t = r[0][0] + r[1][1] + r[2][2]
    if t > 0: s = math.sqrt(t + 1) * 2; q = ((r[2][1] - r[1][2]) / s, (r[0][2] - r[2][0]) / s, (r[1][0] - r[0][1]) / s, s / 4)
    else:
        i = max(range(3), key=lambda a: r[a][a]); j, k = (i + 1) % 3, (i + 2) % 3; s = math.sqrt(max(1e-9, 1 + r[i][i] - r[j][j] - r[k][k])) * 2
        v = [0, 0, 0]; v[i] = s / 4; v[j] = (r[j][i] + r[i][j]) / s; v[k] = (r[k][i] + r[i][k]) / s; q = (*v, (r[k][j] - r[j][k]) / s)
    return q
FORMES = {'B': 'Block', 'W': 'Wedge'}
for carte, a in AMBIANCES.items():
    d = json.load(open(os.path.join(ici, 'vues', carte + '.json'))); l = []
    for p in d['pieces']:
        nom = p['mesh'] or FORMES.get(p['t'], p['t'])
        l.append(','.join([nom, p['m'], *(n(x) for x in p['s']), *(n(x) for x in p['p']), *(n(x, 4) for x in quaternion(p['r'])), *(n(x * 255, 0) for x in p['c']), n(p['a'])]))
    c = lambda t: 'Color3.fromRGB(%d, %d, %d)' % t
    open(os.path.join(but, carte + '.luau'), 'w').write(f'''--!strict
-- 🧩 La vue 3D de la carte « {carte} » dans les menus. Fichier généré par blender/affiche/cartes/ecrire_vues.py : ne pas modifier à la main.
return {{
	champ = {n(d['fov'])}, ambiante = {c(a[0])}, soleil = {c(a[1])}, haut = {c(a[2])}, bas = {c(a[3])},
	pieces = [[
{chr(10).join(l)}]],
}}
''')
