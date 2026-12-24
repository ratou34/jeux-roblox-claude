# scènes vues par le joueur :  SCENE=duel1 python pov.py
exec(open(__file__.replace('pov.py', 'moteur.py')).read()); M_ = S0+'/film/maps/'; b = lambda *l: [x/30 for x in l]
P_, F_, C_ = ('Pulsar', 'GoldenSun', 'HookshotSkins6', (255, 226, 150), (255, 226, 150)), ('Aiguille', 'Frostbite', 'HookshotSkins6', (60, 190, 255), (150, 220, 255)), ('Eventail', 'Phoenix', 'HookshotSkins8', (255, 176, 40), (255, 214, 120))
SCENES = {
 'duel1': dict(carte='Terrasse', n=156, arme=P_, tirs=b(84, 91, 98, 104), grappin=(26/30, 32/30, 70/30, (7, -6, 23)), vise=2.4, ech=.30,
   en=[((11, 36, 3.1), 104, None)], cl=[(0, (10, -47, 5.2), (9, 0, 8), 0, 17), (.5, (10, -37, 5.4), (9, 0, 9), 1, 17), (.85, (11, -29, 9), (9, 6, 10), -5, 16), (1.4, (15, -20, 17), (10, 20, 9), -11, 16), (2.1, (17, -8, 21), (11, 34, 5), -5, 17), (2.7, (16, 2, 20), (11, 36, 4), 3, 22), (3.4, (14, 9, 17), (11, 36, 4.2), 1, 25), (4.0, (13, 13, 13), (11, 37, 4.5), 0, 24), (5.3, (12, 17, 8), (11, 38, 5.5), -1, 21)]),
 'duel2': dict(carte='Terrasse', n=65, arme=P_, tirs=b(20, 33, 46), grappin=None, vise=.4, ech=.30,
   en=[((0, -5, 18.9), 999, None)], cl=[(0, (-11, -47, 5.2), (-2, -5, 20), 0, 20), (.6, (-15, -43, 5.3), (0, -5, 21), 3, 21), (1.2, (-10, -39, 8), (0, -5, 22), -3, 22), (1.75, (-13, -36, 5.4), (0, -5, 22.5), 2, 23), (1.95, (-13.5, -37, 4.2), (1, -8, 26), 14, 21), (2.3, (-14, -38, 2.6), (2, -12, 30), 24, 20)]),
 'duel3': dict(carte='Terrasse', n=130, arme=F_, tirs=(), grappin=(26/30, 32/30, 65/30, (-7, -8, 23)), vise=2.2, ech=.27, fusil_cache=96,
   en=[((-25, 40, 18.1), 999, None)], cl=[(0, (-10, -47, 5.2), (-8, 0, 10), 0, 17), (.5, (-11, -39, 5.4), (-9, 0, 12), -1, 17), (.85, (-12, -32, 10), (-11, 4, 14), 5, 16), (1.5, (-14, -28, 21), (-18, 20, 16), 10, 16), (2.2, (-14, -29, 30), (-24, 40, 16), 4, 18), (2.9, (-14, -30, 33), (-25, 40, 18.5), -2, 24), (3.25, (-14, -31, 33.5), (-25, 40, 19.0), 0, 62), (3.9, (-14, -32, 33), (-25, 40, 19.3), 0, 80), (4.4, (-14, -32, 32.5), (-25, 40, 19.3), 0, 82)]),
 'fragiles': dict(carte='Crevasse', n=78, arme=F_, tirs=b(39, 65), grappin=None, vise=.5, ech=.27, coup=2.2,
   en=[((-6, 10, 3.1), 39, None), ((5, 26, 3.1), 65, ('Aiguille', 'Dragon', 'HookshotArmes'))], cl=[(0, (4, -44, 6), (-3, 0, 6), 0, 18), (.5, (6, -36, 13), (-5, 8, 5), -4, 21), (1.0, (4, -28, 17), (-6, 10, 4), -2, 27), (1.3, (3, -24, 17.5), (-6, 10, 4.2), 0, 29), (1.75, (1, -18, 16.5), (4, 25, 5), 5, 27), (2.1, (0, -14, 14), (5, 26, 4), 2, 30), (2.7, (0, -8, 9), (5, 26, 5), 0, 26)]),
 'dash': dict(carte='Neon', n=78, arme=C_, tirs=b(26, 52, 74), grappin=None, vise=.2, ech=.30, coup=2.2,
   en=[((-13, -114, 3.1), 26, None), ((-31, -88, 3.1), 52, None), ((-13, -62, 3.1), 74, None)], cl=[(0, (-30, -152, 5.2), (-18, -110, 5), 0, 16), (.45, (-28, -148, 5.4), (-15, -112, 4.5), -3, 17), (.72, (-17, -128, 6.5), (-13, -114, 4), -9, 14.5), (.95, (-16.5, -125, 6.2), (-14, -112, 4), 0, 18), (1.3, (-18, -119, 5.4), (-29, -90, 4.5), 7, 17), (1.55, (-28, -102, 6.5), (-31, -88, 4), 10, 14.5), (1.8, (-27.5, -100, 6), (-29, -86, 4), 0, 18), (2.1, (-25, -95, 5.4), (-15, -64, 4.5), -7, 17), (2.32, (-16, -76, 6.5), (-13, -62, 4), -10, 14.5), (2.65, (-15.5, -73.5, 6), (-13, -60, 4), 0, 18)]),
 'tetes': dict(carte='Sanctuaire', n=78, arme=P_, tirs=b(26, 39, 52), grappin=None, vise=.4, ech=.30, coup=1.6,
   en=[((9, -8, 13.1), 26, None), ((-8, -8, 13.1), 39, None), ((-15, -22, 3.1), 52, None)], cl=[(0, (14, -46, 5.4), (5, -8, 11), 0, 20), (.5, (12, -42, 12), (8, -8, 13.5), -5, 23), (.87, (8, -39, 17), (9, -8, 14.6), -4, 25), (1.3, (3, -38, 18), (-8, -8, 14.6), -2, 24), (1.73, (-2, -39, 16), (-15, -22, 4.8), 3, 23), (2.7, (-6, -40, 9), (-14, -22, 6), 0, 20)]),
}
NOM = os.environ['SCENE']; s_ = SCENES[NOM]; OUT = f'{S0}/film2/{NOM}'; charger(M_+s_['carte']+'.blend'); D, F = int(os.environ.get('D', 0)), int(os.environ.get('F', s_['n'])); a_t = chemin(s_['cl']); EN = [V(e[0]) for e in s_['en']]
if os.environ.get('VERIF'):
    print('SCENE', NOM); g_ = s_['grappin']; dg = bpy.context.evaluated_depsgraph_get()
    for e in EN: ok, h, *_ = sc.ray_cast(dg, e, V((0, 0, -1))); print('SOL sous', tuple(round(x, 1) for x in e), round(e.z-h.z, 1) if ok else 'RIEN')
    libre(a_t, 0, s_['n'], [(f'tir {i}', a_t(min(e[1], s_['n']-5)/30)[:3], tuple(EN[i]+V((0, 0, 1.2)))) for i, e in enumerate(s_['en'])]+([('grappin', a_t(g_[1])[:3], g_[3]), ('grappin fin', a_t(g_[2])[:3], g_[3])] if g_ else [])); sys.exit()
lumieres([s_['cl'][0][1], *EN], 22); jo = Joueur(*s_['arme'], ech=s_['ech']); FZ = .3 if NOM == 'fragiles' else 1; ens = []; pxs = []; COU = ((255, 40, 190), (0, 240, 255), (255, 214, 90), (255, 255, 255))
for i, e in enumerate(s_['en']):
    vers = a_t(min(e[1], s_['n'])/30)[:3]; ens.append(ennemi(EN[i], vers, e[2] or ('Pulsar', 'Neon', 'HookshotArmes'), nom=f'E{i}')); pxs.append(eclats(EN[i], COU, 210 if len(EN) == 1 else 150, 5+i, 1.6)); av = (V(vers)-EN[i]).normalized(); cx = av.cross(V((0, 0, 1))).normalized()
    zone(EN[i]+av*9+cx*5+V((0, 0, 8)), 1500*FZ, 4, (1, .94, .88), EN[i]); zone(EN[i]-av*7-cx*6+V((0, 0, 7)), 2200*FZ, 4, (1, .35, .35), EN[i])
g_ = s_['grappin'] or (99, 99, 99, None)
for k in images(OUT, D, F):
    t = k/IPS; jo.cacher(k >= s_.get('fusil_cache', 9999)); jo.poser(t, a_t(t), s_['tirs'], *g_, vise=s_['vise'], coup=s_.get('coup', 1.0)); pts = dict(canon=jo.canon, rec=jo.rec)
    for i, e in enumerate(s_['en']): cacher(ens[i], k >= e[1] or (i > 0 and k < s_['en'][i-1][1]+4)); pxs[i]((k-e[1])/IPS); pts[f'e{i}'] = EN[i]+V((0, 0, .3)); pts[f't{i}'] = EN[i]+V((0, 0, 1.7)); av = (V(a_t(t)[:3])-EN[i]).normalized(); pts[f'a{i}'] = EN[i]+av*4+av.cross(V((0, 0, 1))).normalized()*-.7
    rendre(OUT, k, **pts)
print('FINI')
