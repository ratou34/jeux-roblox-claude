# 🗺️ Dessine le plan (vu du dessus) de chaque carte à partir de sa vraie géométrie.
#   lune run tests/cartes.luau build/Hookshot.rbxlx dossier   et   lune run tests/arenes_duel.luau build/Hookshot.rbxlx dossier
#   puis   python3 tests/plans_cartes.py dossier
import json, math, sys
MAX, DEMI = 120, 262
DUELS = ('Ruelle', 'Terrasse', 'Fournaise', 'Sas', 'Sanctuaire', 'Crevasse', 'Anneau', 'Atrium', 'Rebond', 'Dedale', 'Fonderie', 'Arche')
sortie = ['--!strict', '-- 🗺️ LES PLANS DES CARTES, vus du dessus. Fichier généré par tests/plans_cartes.py : ne pas modifier à la main.',
          '-- Chaque forme : { x, z, largeur, longueur, rotation, ombre (0 = sol, 1 = le plus haut), rond }', '',
          'local Plans: { [string]: { { number } } } = {}', '']
for nom in ('Neon', 'Toits', 'Forge', 'Orbite', 'Temple', 'Glacier') + DUELS:
    duel = nom in DUELS; demi, petit, mini = (59, 6, 1) if duel else (DEMI, 50, 3)
    formes = []; rond_ = (lambda v: round(v * 2) / 2) if duel else round
    for p in json.load(open(f'{sys.argv[1]}/carte_{nom}.json')):
        if not p.get('k') or p['a'] > 0.6: continue
        x, y, z, *r = p['c']; sx, sy, sz = p['s']; rond = p['t'] in ('Cylinder', 'Ball')
        if p['t'] == 'Cylinder':
            if abs(r[3]) < .9: continue                      # couché
            h, l, L, rot = sx, sy, sz, 0
        elif abs(r[4]) > .9: h, l, L, rot = sy, sx, sz, math.degrees(math.atan2(r[2], r[0]))
        else: continue                                       # penché
        if max(abs(x), abs(z)) > demi or l * L < petit or max(l, L) > 505: continue
        if duel and (h > 26 or l * L > 20000): continue       # l'enceinte et les bords invisibles
        formes.append([y + h / 2, x, z, l, L, rot, rond])
    formes.sort(key=lambda f: -f[3] * f[4]); formes = sorted(formes[:MAX], key=lambda f: f[0])
    bas, haut = formes[0][0], sorted(f[0] for f in formes)[int(len(formes) * .96)]
    sortie.append(f'Plans.{nom} = {{')
    for f in formes:
        o = max(0, min(1, (f[0] - bas) / max(1, haut - bas)))
        sortie.append('\t{ %s },' % ', '.join('%g' % v for v in (rond_(f[1]), rond_(f[2]), max(mini, rond_(f[3])), max(mini, rond_(f[4])), round(f[5] % 180), round(o, 2), int(f[6]))))
    sortie += ['}', '']
open('src/shared/PlansCartes.luau', 'w').write('\n'.join(sortie + ['return Plans', '']))
print({n.split(' ')[0]: 1 for n in sortie if n.startswith('Plans.')}, len(sortie))
