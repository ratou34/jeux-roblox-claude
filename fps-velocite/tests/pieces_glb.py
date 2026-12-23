# Liste les pièces des .glb (nom, taille, centre) pour tests/partie_complete.luau :  python3 tests/pieces_glb.py sortie.json
import json, struct, sys, os
ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender', 'export')
r = {}
for ident, nom in {'73733176316301': 'HookshotArmes', '2': 'HookshotSkins2', '3': 'HookshotSkins3', '4': 'HookshotSkins4', '5': 'HookshotSkins5', '6': 'HookshotSkins6', '7': 'HookshotSkins7', '8': 'HookshotSkins8', '101567248128422': 'HookshotDecors', '113820136195327': 'HookshotDecors2'}.items():
    with open(f'{ici}/{nom}.glb', 'rb') as f:
        f.read(12); l, _ = struct.unpack('<II', f.read(8)); d = json.loads(f.read(l))
    r[ident] = []
    for n in d['nodes']:
        if 'mesh' not in n: continue
        a = [d['accessors'][p['attributes']['POSITION']] for p in d['meshes'][n['mesh']]['primitives']]
        mi = [min(x['min'][k] for x in a) for k in range(3)]; ma = [max(x['max'][k] for x in a) for k in range(3)]; t = n.get('translation', [0, 0, 0])
        r[ident].append({'nom': n['name'], 'taille': [ma[k] - mi[k] for k in range(3)], 'centre': [(ma[k] + mi[k]) / 2 + t[k] for k in range(3)]})
json.dump(r, open(sys.argv[1], 'w')); print({k: len(v) for k, v in r.items()})
