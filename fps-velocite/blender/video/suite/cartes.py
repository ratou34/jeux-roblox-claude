# vidéo 4, les six grandes maps : 78 images chacune.  CARTE=Temple python cartes.py
exec(open(__file__.replace('cartes.py', 'moteur.py')).read()); NOM = os.environ['CARTE']; charger(f'{S0}/film/maps/{NOM}.blend'); OUT = f'{S0}/film2/cartes/{NOM}'; D, F = int(os.environ.get('D', 0)), int(os.environ.get('F', 78))
VUES = {'Orbite': [((14, -158, 30), (0, -20, 26), -6), ((20, -128, 40), (0, -10, 26), 0), ((30, -100, 48), (0, 0, 27), 6)],
 'Temple': [((-3, -172, 11), (0, -20, 24), 5), ((0, -135, 18), (0, -10, 27), 0), ((4, -98, 34), (0, 0, 32), -5)],
 'Toits': [((-122, -150, 58), (0, -30, 14), 7), ((-92, -128, 48), (0, -20, 12), 0), ((-52, -112, 40), (10, 0, 14), -6)],
 'Glacier': [((120, -96, 58), (-20, 0, 22), -7), ((98, -84, 50), (-20, 0, 20), 0), ((74, -76, 42), (-20, 5, 18), 6)],
 'Forge': [((0, -158, 40), (0, 0, 16), 5), ((-2, -128, 34), (0, 0, 16), 0), ((-6, -98, 30), (0, 0, 17), -5)],
 'Neon': [((-60, -166, 22), (0, -30, 24), -7), ((-38, -128, 20), (0, -10, 26), 0), ((-26, -92, 30), (0, 0, 30), 6)]}[NOM]
a_t = chemin([(i*1.32, p, v, r, 16) for i, (p, v, r) in enumerate(VUES)])
if os.environ.get('VERIF'): print('CARTE', NOM); libre(a_t, 0, 79); sys.exit()
NOM == 'Orbite' and ciel_ouvert(); lumieres([VUES[1][0], (0, -60, 15), (0, 0, 15)], 30, 1.5 if NOM == 'Forge' else .55)
for k in images(OUT, D, F):
    q = a_t(k/IPS); c.matrix_world = T(V(q[:3])) @ (V(q[3:6])-V(q[:3])).to_track_quat('-Z', 'Y').to_matrix().to_4x4() @ Matrix.Rotation(math.radians(q[6]), 4, 'Z'); c.data.lens = q[7]; rendre(OUT, k)
print('FINI')
