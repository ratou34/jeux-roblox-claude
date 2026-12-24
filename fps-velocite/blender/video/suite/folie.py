# vidéo 5, la Folie du jour : roquettes en gravité lunaire, 130 images
exec(open(__file__.replace('folie.py', 'moteur.py')).read()); charger(S0+'/film/maps/Orbite.blend'); OUT = S0+'/film2/folie'; D, F = int(os.environ.get('D', 0)), int(os.environ.get('F', 130))
E1, E2, H0 = V((-5, -73, 19.1)), V((7, -76, 19.1)), V((27, -58, 41)); T1, B1, T2, B2 = 52/30, 65/30, 91/30, 104/30
CL = [(0, (1, -164, 9.2), (0, -80, 17), 0, 17), (.35, (0, -157, 9.0), (0, -80, 20), 0, 17), (.7, (-1, -149, 21), (0, -78, 20), -3, 16), (1.25, (-3, -134, 38), (0, -76, 19), -6, 17), (1.75, (-4, -122, 45), (0, -75, 19), -3, 20), (2.2, (-3, -113, 48), (2, -74, 21), 2, 21), (2.7, (0, -104, 47), (18, -64, 34), 7, 20), (3.05, (2, -98, 45), (26, -58, 39.5), 4, 22), (3.5, (4, -92, 41), tuple(H0), 1, 22), (4.4, (6, -84, 34), (22, -58, 38), -2, 19)]
a_t = chemin(CL); mont = lambda t: V((0, 0, 3.2*math.sin(min(max((t-1.6)/1.9, 0), 1)*math.pi/2)-3.2)); E2v = lambda t: H0+mont(t)
if os.environ.get('VERIF'): libre(a_t, 0, 131, [('roquette 1', a_t(T1)[:3], tuple(E1.lerp(E2, .5)+V((0, 0, -1)))), ('roquette 2', a_t(T2)[:3], tuple(E2v(B2))), ('E2 monte', E2v(1.6), E2v(3.4))]); sys.exit()
ciel_ouvert(); lumieres([(0, -150, 12), (0, -76, 20), (20, -60, 35)], 24)
jo = Joueur('Comete', 'ToxicMutation', 'HookshotSkins6', (140, 255, 20), (170, 255, 70), .27)
e1, e2 = ennemi(E1, a_t(1.5)[:3], nom='E1'), ennemi(E2, a_t(1.5)[:3], ('Eventail', 'Or', 'HookshotArmes'), nom='E2'); e3 = ennemi(H0, a_t(3)[:3], ('Pulsar', 'Dragon', 'HookshotArmes'), nom='E3', saut=True); vide = bpy.data.objects.new('e3', None); sc.collection.objects.link(vide); vide.location = H0; bpy.context.view_layer.update()
for o in e3: m = o.matrix_world.copy(); o.parent = vide; o.matrix_world = m
VERT = ((140, 255, 40), (255, 240, 120), (0, 240, 255), (255, 255, 255)); mi = V(E1); p1 = eclats(E1, VERT, 170, 5, .4, 1.7, (-3, 2, 4)); p2 = eclats(E2, VERT, 170, 6, .4, 1.7, (3, 2, 4)); p3 = eclats(E2v(B2), ((255, 90, 60), (255, 220, 110), (140, 255, 40), (255, 255, 255)), 260, 7, .3, 1.7)
for cen in (mi, H0): zone(cen+V((-8, -14, 12)), 3000, 4, (1, .97, .92), cen); zone(cen+V((9, 8, 6)), 3000, 4, (.3, .7, 1), cen)
rq = bpy.data.collections.new('Roquette'); sc.collection.children.link(rq); boite(rq, T((0, 0, 0)), (.42, 1.3, .42), M('coque', (40, 48, 44), .35, .5), .18); boite(rq, T((0, .78, 0)), (.30, .5, .30), M('ogive', (140, 255, 30), .3, .1, 3), .14)
for a in range(4): boite(rq, Matrix.Rotation(a*math.pi/2, 4, 'Y') @ T((.32, -.5, 0)), (.36, .42, .06), M('ailette', (150, 160, 150), .3, .6), .02)
boite(rq, T((0, -1.0, 0)), (.26, .8, .26), M('feu', (255, 220, 120), em=14), .12); boite(rq, T((0, -1.8, 0)), (.16, 1.4, .16), M('feu2', (255, 130, 30), em=9), .07); ro = attache(rq, 'roquette'); feu = bpy.data.lights.new('b', 'POINT'); feu.color = (1, .62, .25); fe = bpy.data.objects.new('b', feu); sc.collection.objects.link(fe)
dep = {}
for k in images(OUT, D, F):
    t = k/IPS; q = a_t(t); jo.poser(t, q, (T1, T2), vise=1.25, coup=2.0, bas=(.36, -.52, -1.15), bas2=(.37, -.56, -1.25)); vide.location = E2v(t); vide.rotation_euler = (0, 0, .25*math.sin(t*1.3)); cacher(e1, t >= B1-1e-6); cacher(e2, True); cacher(e3, t >= B2-1e-6 or t < B1+.12); p1(t-B1); p2(-1); p3(t-B2); vol = None
    for td, tb, but in ((T1, B1, mi+V((0, 0, -1))), (T2, B2, E2v(B2))):
        if td-1e-6 <= t < tb-1e-6:
            if td not in dep: jo.poser(td, a_t(td), (T1, T2), vise=1.25, coup=2.0, bas=(.36, -.52, -1.15), bas2=(.37, -.56, -1.25)); dep[td] = jo.canon.copy(); jo.poser(t, q, (T1, T2), vise=1.25, coup=2.0, bas=(.36, -.52, -1.15), bas2=(.37, -.56, -1.25))
            u = (t-td)/(tb-td); vol = dep[td].lerp(but, .06+.94*u**1.15); ro.matrix_world = T(vol) @ (but-dep[td]).to_track_quat('Y', 'Z').to_matrix().to_4x4() @ Matrix.Rotation(t*9, 4, 'Y') @ Matrix.Scale(.75, 4)
    cacher(rq.objects, vol is None); fe.location = vol or V((0, 0, -500)); feu.energy = 900 if vol else 0
    for tb, ce in ((B1, mi), (B2, E2v(B2))):
        if 0 <= t-tb < .5: fe.location = ce+V((0, -2, 3)); feu.energy = 60000*math.exp(-(t-tb)/.12)
    rendre(OUT, k, canon=jo.canon, boum1=mi, boum2=E2v(B2), e3=E2v(t), **({'vol': vol} if vol else {}))
print('FINI')
