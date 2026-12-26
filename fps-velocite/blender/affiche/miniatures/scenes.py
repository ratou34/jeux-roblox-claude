exec(open('/tmp/claude-0/s/815416876526/scratchpad/minia/studio.py').read())
N = os.environ['N']; K = {}
def cam(p, v, r=0, f=22): K['C'] = camera(p, v, r, f); return K['C']
def E(x, y, d): return K['C'] @ V((x, y, -d))
def Fv(v): return K['C'].to_3x3() @ V(v)
def sol(p, h=60):
    p = V(p); ok, q, *_ = sc.ray_cast(bpy.context.evaluated_depsgraph_get(), p, V((0, 0, -1)), distance=h); return q if ok else None
def cadre(v): return K['C'].to_3x3().inverted() @ V(v)
DEBOUT = dict(pD=(.6, -.15, -2.9), pG=(-.6, .35, -2.9)); COURT = dict(pD=(.55, 1.35, -2.0), pG=(-.55, -1.5, -2.2)); SAUT = dict(pD=(.6, 1.35, -1.55), pG=(-.6, -.7, -2.7)); VOL = dict(pD=(.6, .9, -2.5), pG=(-.6, -1.2, -2.5))
def H(nom, pos, face, haut=(0, 1, 0), mD=(1.35, 1.75, .15), mG=(-1.6, 1.0, -.5), monde=False, vise=None, regard=None, pied=COURT, **k):
    """pos, face et haut dans le repère de la caméra (z vers nous) ; mains dans celui du perso"""
    return perso_(nom, pos if monde else E(*pos), Fv(face), mD, mG, pied['pD'], pied['pG'], regard=V(regard) if regard is not None else None, haut=Fv(haut) if haut != 'debout' else (0, 0, 1), tir=vise, hautA=Fv((0, 1, 0)), **k)
def boum(p, r, n=70, g=3):
    rnd = random.Random(g); k = bpy.data.collections.new('Boum'); sc.collection.children.link(k); ms = [M('b1', (255, 236, 150), em=1.5), M('b2', (255, 186, 36), em=1.1), M('b3', (255, 110, 14), em=1.0), M('b4', (226, 60, 14), em=1.4), M('fum', (96, 74, 78), .9)]
    me = bpy.data.meshes.new('s'); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1); bm.to_mesh(me); bm.free(); V_ = []
    for m in ms:
        q = me.copy(); q.materials.append(m); [setattr(f, 'use_smooth', True) for f in q.polygons]; V_.append(q)
    for i in range(n):
        u = rnd.random()**.35; d = V((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized(); d.z = abs(d.z)*.8 if rnd.random() < .7 else d.z*.4; o = bpy.data.objects.new('s', V_[rnd.choices((0, 1, 2, 3, 4), (4, 6, 6, 2, 1.6) if u < .92 else (2, 4, 6, 3, 3))[0]]); k.objects.link(o); o.location = V(p)+d*r*u; o.scale = (r*(.30-.13*u)*rnd.uniform(.7, 1.2),)*3
    l = bpy.data.lights.new('b', 'POINT'); l.energy = 260*r*r; l.color = (1, .6, .22); l.shadow_soft_size = r*.5; o = bpy.data.objects.new('b', l); sc.collection.objects.link(o); o.location = V(p)+V((0, 0, r*.6)); return list(k.objects)
def eclate(p, u, coul, n=170, force=1): 
    f = eclats(p, coul, n, 5, 1.2, force); f(u); return [o for o in bpy.data.collections['Eclats'].objects if not o.hide_render]
def roquette(p, vers, e=1):
    rq = bpy.data.collections.new('Rq'); sc.collection.children.link(rq); W = T(V(p)) @ (V(vers)-V(p)).to_track_quat('Y', 'Z').to_matrix().to_4x4() @ Matrix.Scale(e, 4); b = lambda m, t, c_, r: boite(rq, W @ m, t, c_, r)
    b(T((0, 0, 0)), (.42, 1.3, .42), M('coque', (60, 66, 90), .35, .5), .18); b(T((0, .78, 0)), (.30, .5, .30), M('og', (120, 170, 255), .3, .1, 3), .14)
    for a in range(4): b(Matrix.Rotation(a*math.pi/2, 4, 'Y') @ T((.32, -.5, 0)), (.36, .42, .06), M('ai', (170, 176, 190), .3, .6), .02)
    b(T((0, -1.0, 0)), (.26, .8, .26), M('feu', (255, 220, 120), em=10), .12); b(T((0, -2.0, 0)), (.16, 1.8, .16), M('feu2', (255, 130, 30), em=7), .07); return list(rq.objects)
JOUR = dict(soleil=(-.55, -.7, .8), force=3.6)
def toits(**k): ouvrir('Toits', **{**dict(soleil=(-.7, -.55, .7), force=3.8, csol=(1, .92, .78)), **k})
def s01():
    toits(); C = cam((-52, -112, 40), (10, 0, 16), -6, 22); en = E(-9.5, -3.6, 19); A = E(8, 13, 17)
    e = H('En', (-9.5, -3.6, 19), (.8, .1, .6), haut=(-.2, 1, 0), mD=(1.9, .6, 1.4), mG=(-1.9, .5, 1.5), pied=SAUT, style='noob', mine='choc', gant=False); eclaire(en, C, 2.2, (1, .3, .3))
    h = H('H', (1.9, -.35, 7.4), (-.62, -.05, .75), haut=(.28, .95, .1), mD=(1.5, 1.6, .1), mG=(-1.15, .5, 2.35), pied=SAUT, arme_=('Pulsar', 'GoldenSun'), vise=en, mine='malin', regard=E(-2.2, -.2, 1)); f = cable(h['main'], A); eclaire(h['bas'], C)
    sortir(N, [('mil', e['o']), ('av', h['o']+f)], bout=h['bout'], en=e['bas'], tete=e['tete'])
def s02():
    ouvrir('Terrasse', **JOUR); C = cam((11, -29, 9), (9, 12, 11), -3, 21); f = mainsFP(C, ('Pulsar', 'Infernal'), (.62, -.46, -1.35), (-.46, .19, -.86)); e = H('En', (-1.5, .5, 10.5), (.1, -.05, 1), haut=(-.16, 1, 0), mD=(1.9, .9, 1.3), mG=(-1.9, .9, 1.2), pied=SAUT, style='noob', mine='choc', gant=False); eclaire(e['bas'], C, 1.5, (1, .35, .3)); sortir(N, [('mil', e['o']), ('av', f['o'])], bout=f['bout'], en=e['bas'], tete=e['tete'])
def s03():
    ouvrir('Glacier', **{**JOUR, 'force': 2.5, 'fciel': .8}); C = cam((74, -76, 42), (34, -9, 9), 0, 22); f = mainsFP(C, ('Aiguille', 'Frostbite'), (.66, -.50, -1.30), (-.34, .20, -.90), ech=.40); p = sol(V((26.8, -14.7, 40))); e = H('En', p+V((0, 0, 3.2)), (.5, 0, 1), haut='debout', monde=True, mD=(1.2, 1.7, .3), pied=DEBOUT, style='noir', mine='colere', arme_=('Pulsar', 'Infernal'), vise=C.translation); eclaire(e['bas'], C, 1.5); print('SOL', p)
    sortir(N, [('mil', e['o']), ('av', f['o'])], bout=f['bout'], en=e['bas'], tete=e['tete']); [setattr(o, 'hide_render', True) for o in f['o']]; cam((74, -76, 42), tuple(e['bas']+V((0, 0, .9))), 0, 215); sortir(N+'_z', [('mil', e['o'])])
def s04():
    toits(); C = cam((20, -90, 49.5), (75, -75, 27), 0, 50); q = V((75, -75, 25.3)); C = cam((40, -84, 38), tuple(q+V((0, 0, 1.3))), 0, 92); e = H('En', q, (.25, 0, 1), haut='debout', monde=True, mD=(1.5, 1.7, 1.0), mG=(-1.6, 1.6, 1.1), pied=DEBOUT, style='noob', mine='choc', gant=False); eclaire(e['bas'], C, 2.6, (1, .35, .3)); sortir(N, [('mil', e['o'])], tete=e['tete'])
def s05():
    ouvrir(None, fciel=.5, force=1.2); C = cam((0, -13, 1.2), (0, 0, 1.2), 0, 30); a = H('A', (-3.1, -1.7, 9.4), (.62, 0, .85), mD=(1.7, 1.5, .4), mG=(-1.3, 1.6, -.3), pied=DEBOUT, mine='colere', regard=E(.8, .4, 5), arme_=('Pulsar', 'Frostbite'), vise=E(-1.6, 5.2, 8.2)); b = H('B', (3.5, -1.7, 9.4), (-.62, 0, .85), mD=(1.5, 1.6, -.4), mG=(-1.6, 1.4, .3), pied=DEBOUT, style='noir', mine='dents', regard=E(-.8, .4, 5), arme_=('Eventail', 'Infernal'), vise=E(1.6, 4.4, 7))
    eclaire(a['bas'], C, 1.1, (.2, .6, 1)); eclaire(b['bas'], C, 1.1, (1, .3, .1)); sortir(N, [('g', a['o']), ('d', b['o'])], fond=False)
def s06():
    ouvrir('Temple', **JOUR); C = cam((3, -62, 24), (3.5, 0, 28), 0, 22); p = sol(V((-1.6, -28, 40))); print('SOL', p); e = H('En', p+V((0, 0, 3.2)), (.12, 0, 1), haut='debout', monde=True, mD=(1.6, 1.4, -.2), pied=DEBOUT, style='noir', mine='colere', arme_=('Eventail', 'Infernal'), vise=C.translation); eclaire(e['bas'], C, 2.4, (1, .3, .2))
    h = H('H', (2.5, -1.9, 6.6), (-.32, .06, -1), mD=(1.95, .9, .75), mG=(-1.75, .5, -1.0), pied=DEBOUT, arme_=('Pulsar', 'GoldenSun'), vise=E(4.0, 3.6, 5.6)); eclaire(h['bas'], C, 1.1); sortir(N, [('mil', e['o']), ('av', h['o'])], en=e['bas'], tete=e['tete'], bout=h['bout'])
def s07():
    toits(); C = cam((-92, -128, 44), (0, -20, 22), 7, 21); b = boum(E(-1.9, -4.1, 11.5), 4.4, 330); h = H('H', (1.1, .75, 7.9), (-.25, -.25, 1), haut=(.25, 1, .1), mD=(1.9, .5, -1.0), mG=(-1.8, .7, 1.5), pied=dict(pD=(.6, 1.4, -1.5), pG=(-.6, .3, -2.9)), mine='dents', arme_=('Comete', 'Phoenix'), vise=E(-2.4, -5.5, 8.4), regard=E(0, .5, 1), ech=1.2); eclaire(h['bas'], C, 1.1, (1, .55, .2)); [setattr(o, 'visible_camera', False) for o in b]; sortir(N, [('av', h['o'])], bout=h['bout'])
def s08():
    ouvrir('Forge', force=1.5, csol=(1, .7, .5), ciel=(.8, .4, .25), fciel=1.4, lampes=25, centres=((0, -60, 15), (0, 0, 15))); C = cam((-6, -98, 30), (0, 0, 20), -5, 24); h = H('H', (1.0, -1.75, 6.0), (-.12, -.05, 1), haut=(.12, 1, 0), mD=(1.35, 1.95, .55), mG=(-1.7, 1.2, .6), pied=DEBOUT, mine='colere', arme_=('Pulsar', 'Phoenix'), vise=E(-2.3, .55, 2.6), regard=E(-.1, .3, 0), ech=1.15); eclaire(h['bas'], C, 1, (1, .45, .1)); sortir(N, [('av', h['o'])], bout=h['bout'])
def s09():
    ouvrir('Temple', **JOUR); C = cam((4, -98, 34), (0, 0, 32), 0, 21); L = []
    for i, (x, y, d, fx, st, mi, ar, dr, vx) in enumerate(((-4.6, -1.1, 8.8, .75, 'bacon', 'malin', ('Pulsar', 'GoldenSun'), 0, 1), (-2.0, -.35, 12.5, .8, 'orange', 'sourire', ('Aiguille', 'Frostbite'), 1, 1), (4.6, -1.1, 8.8, -.75, 'noir', 'colere', ('Eventail', 'Infernal'), 0, -1), (2.0, -.35, 12.5, -.8, 'violet', 'dents', ('Comete', 'ToxicMutation'), 1, -1))): h = H(f'P{i}', (x, y, d), (fx, 0, .65), haut=(.10*vx, 1, 0), mD=((1.3, 1.7, -.35) if not dr else (1.35, 1.6, -.1)), mG=(-1.7, .9, -.4), pied=COURT, style=st, mine=mi, arme_=ar, vise=E(x+vx*1.6, y-.9, d-6) if dr else E(x+vx*6, y-.5, d-1.6), regard=E(x+vx*5, y+1.6, d-5)); L.append(h); dr or eclaire(h['bas'], C, 1.1, (.2, .6, 1) if vx > 0 else (1, .35, .15))
    sortir(N, [('g', L[1]['o']+L[0]['o']), ('d', L[3]['o']+L[2]['o'])], b0=L[0]['bout'], b2=L[2]['bout'])
def s10():
    ouvrir(None, fciel=.7, force=1.6); C = cam((0, -13, 1.2), (0, 0, 1.2), 0, 28); a = H('A', (-4.0, -1.7, 11.4), (.25, 0, 1), mD=(1.35, 1.6, -.6), mG=(-1.6, 1.3, -.3), pied=DEBOUT, style='noob', mine='choc', arme_=('Pulsar', 'Carbone'), vise=E(-1, -1.6, 8), gant=False, regard=E(2, 1.5, 6)); b = H('B', (3.6, -1.5, 9.2), (-.35, 0, 1), haut=(.08, 1, 0), mD=(1.75, 1.35, .9), mG=(-1.75, .6, .9), pied=COURT, mine='malin', arme_=('Pulsar', 'Infernal'), vise=E(-.1, 5, 6.6), regard=E(.5, .5, 1), ech=1.25); eclaire(a['bas'], C, .8, (.7, .8, 1)); eclaire(b['bas'], C, 1.1, (1, .4, .1)); sortir(N, [('g', a['o']), ('d', b['o'])], fond=False)
def s11():
    toits(); C = cam((-52, -112, 31), (10, 0, 36), 0, 20); h = H('H', (1.4, 3.6, 17), (-.3, -.3, 1), haut=(.25, 1, 0), mD=(1.6, 1.4, -.5), mG=(-1.1, .5, 2.35), pied=SAUT, arme_=('Pulsar', 'GoldenSun'), vise=E(-3, -3, 8), mine='malin', regard=E(-1, -3, 4)); f = cable(h['main'], E(9, 19, 24)); eclaire(h['bas'], C, 1.6); o = []
    for i, (x, y, d, st, ar) in enumerate(((-4.7, -2.7, 6.4, 'noob', ('Pulsar', 'Neon')), (-.2, -3.5, 6.0, 'noir', ('Eventail', 'Dragon')), (4.7, -2.8, 6.6, 'violet', ('Aiguille', 'Or')))): e = H(f'E{i}', (x, y, d), ((1.4-x)*.12, .1, -1), mD=(1.5, 1.4, 1.0), mG=(-1.5, 1.2, .6), pied=DEBOUT, style=st, arme_=ar, vise=h['bas'], regard=h['bas']+V((0, 0, 1)), gant=False); o += e['o']; eclaire(e['bas'], C, .7, (1, .6, .4))
    sortir(N, [('mil', h['o']+f), ('av', o)], en=h['bas'], tete=h['tete'])
def s12():
    ouvrir('Neon', force=1.2, csol=(.75, .7, 1), ciel=(.35, .25, .8), fciel=1.1, lampes=26, centres=((-26, -92, 30), (0, -30, 15))); C = cam((-26, -92, 34), (-34, -48, 33.5), 5, 18); f = mainsFP(C, ('Eventail', 'CyberCore'), (.72, -.52, -1.35), (-.30, .16, -.93), gauche=((-.80, -.22, -1.35), (-1.25, -1.4, -.5))); g = C @ V((-.80, -.22, -1.35)); A = V((-48, -48, 41.5)); r = cable(g, A, .07); eclaire(E(0, 0, 2), C, .02); e = H('En', (1.6, -3.2, 17), (-.2, .2, 1), mD=(1.4, 1.7, .7), pied=COURT, style='noob', mine='choc', arme_=('Pulsar', 'Neon'), vise=C.translation, gant=False); eclaire(e['bas'], C, 2, (1, .3, .8)); sortir(N, [('mil', e['o']), ('av', f['o']+r)], bout=f['bout'], en=e['bas'], fin=A)
def s13():
    ouvrir('Orbite', soleil=(-.5, -.8, .6), force=3.4, ciel=(.35, .4, .8), fciel=.9); C = cam((30, -100, 48), (0, 0, 32), 6, 21); p = E(-6.5, -2.4, 17); r = roquette(E(-3.1, -1.1, 12), p, 1.1); e = H('En', (-6.5, -2.4, 17), (.6, 0, .8), haut=(.7, .7, 0), mD=(1.9, .5, 1.2), mG=(-1.9, .7, .9), pied=SAUT, style='noob', mine='choc', gant=False); eclaire(p, C, 2.2, (.4, .5, 1)); h = H('H', (2.5, .1, 8.6), (-.35, -.35, .85), haut=(-.88, .40, .05), mD=(1.5, 1.7, .1), mG=(-1.8, .4, .9), pied=dict(pD=(.6, 1.0, -2.3), pG=(-.6, -.9, -2.6)), mine='dents', arme_=('Comete', 'Stormbreaker'), vise=p, regard=E(-1.5, .4, 1), ech=1.2); eclaire(h['bas'], C, 1.1, (.3, .5, 1)); sortir(N, [('mil', e['o']+r), ('av', h['o'])], bout=h['bout'], en=p)
def s14():
    ouvrir('Terrasse', **JOUR); C = cam((25.5, -23, 13.2), (30, 0, 14.2), 0, 22); h = H('H', V((29.9, -14.6, 14.2)), cadre((-.35, -1, .05)), monde=True, haut=cadre((-.80, 0, .60)), mD=(1.4, 1.7, .4), mG=(-1.7, .3, .8), pied=dict(pD=(.55, 1.6, -2.0), pG=(-.55, -1.5, -2.3)), mine='malin', arme_=('Eventail', 'Or'), vise=E(-5, -.6, 3.4), regard=E(-2, .2, 0)); eclaire(h['bas'], C, 1); sortir(N, [('av', h['o'])], bout=h['bout'])
def s15():
    ouvrir('Glacier', **{**JOUR, 'force': 2.5, 'fciel': .8}); C = cam((74, -76, 40), (-20, 5, 24), 3, 21); f = mainsFP(C, ('Pulsar', 'CandyPop'), (.62, -.46, -1.35), (-.46, .19, -.86)); e = H('En', (-2.4, .6, 13), (.1, 0, 1), haut=(.15, 1, 0), mD=(1.4, 1.6, .6), mG=(-1.3, .4, 2.3), pied=SAUT, style='orange', mine='choc', arme_=('Eventail', 'Givre'), vise=E(0, 0, 0)); r = cable(e['main'], E(-7, 15, 20)); eclaire(e['bas'], C, 1.5, (.5, .8, 1)); sortir(N, [('mil', e['o']+r), ('av', f['o'])], bout=f['bout'], en=e['bas'], tete=e['tete'])
def s16():
    ouvrir('Temple', **JOUR); C = cam((3, -104, 32), (0, 0, 33), 0, 21); f = mainsFP(C, ('Aiguille', 'JadeSerpent'), (.66, -.50, -1.30), (-.34, .20, -.90), ech=.40); o = []; P = []
    for i, (x, y, d, st, mi, hx) in enumerate(((-4.6, 1.3, 13, 'noir', 'colere', .2), (1.1, 2.9, 19, 'violet', 'dents', -.2))): e = H(f'E{i}', (x, y, d), (-.1*x, -.1, 1), haut=(hx, 1, 0), mD=(1.4, 1.7, .4), mG=(-1.15, .4, 2.35), pied=SAUT, style=st, mine=mi, arme_=(('Eventail', 'Dragon'), ('Pulsar', 'Neon'))[i], vise=C.translation); o += e['o']+cable(e['main'], E(x+(-3, 4)[i], y+13, d+6)); eclaire(e['bas'], C, 1.7, (1, .4, .3)); P.append(e['bas'])
    sortir(N, [('mil', o), ('av', f['o'])], bout=f['bout'], en=P[0], en2=P[1])
def s17():
    ouvrir('Neon', force=1.2, csol=(.75, .7, 1), ciel=(.35, .25, .8), fciel=1.1, lampes=26, centres=((-26, -110, 10), (0, -60, 15))); C = cam((-17, -128, 8), (-13, -60, 12), -8, 19); f = mainsFP(C, ('Eventail', 'Geode'), (.60, -.48, -1.25), (-.40, .22, -.88), ech=.44); e = H('En', (-1.5, .1, 6.2), (.15, .1, 1), haut=(-.3, .9, -.45), mD=(2.0, 1.2, .9), mG=(-1.9, 1.3, 1.1), pied=dict(pD=(.6, .9, -2.4), pG=(-.6, -.6, -2.7)), style='noob', mine='choc', gant=False); eclaire(e['bas'], C, .9, (.8, .3, 1)); sortir(N, [('mil', e['o']), ('av', f['o'])], bout=f['bout'], en=e['bas'])
def armes_(L, fr):
    o = []
    for nom, skin, pos, dirr, haut, ech, fac in L: g_, W = fusil(nom, skin, E(*pos), Fv(dirr), Fv(haut), ech); o.append(list(g_.objects))
    return o
def s18():
    ouvrir(None, fciel=.7, force=1.4); C = cam((0, -13, 1.2), (0, 0, 1.2), 0, 30); o = armes_([('Pulsar', 'Frostbite', (-3.0, -1.15, 8.6), (.80, .52, .12), (-.5, .85, .25), 1.32, 0), ('Pulsar', 'Infernal', (3.0, -1.15, 8.6), (-.80, .52, .12), (.5, .85, .25), 1.32, 0)], 0); eclaire(E(-2, 0, 7), C, .55, (.2, .6, 1)); eclaire(E(2, 0, 7), C, .55, (1, .35, .1)); sortir(N, [('g', o[0]), ('d', o[1])], fond=False)
def s19():
    ouvrir(None, fciel=.8, force=1.3); C = cam((0, -13, 1.2), (0, 0, 1.2), 0, 40); L = [('Pulsar', 'Infernal'), ('Aiguille', 'Frostbite'), ('Eventail', 'GoldenSun'), ('Comete', 'ToxicMutation'), ('Pulsar', 'CandyPop')]; o = armes_([(a, s, (-3.12+1.63*i+(.18 if a == 'Comete' else 0), -.80 if a != 'Aiguille' else -1.05, 9), (.167, 1, .1), (-.95, .2, .35), .92 if a != 'Aiguille' else .80, 0) for i, (a, s) in enumerate(L)], 0)
    for x in (-3, 3): eclaire(E(x, 0, 9), C, .5, (.9, .9, 1))
    sortir(N, [(f'a{i}', q) for i, q in enumerate(o)], fond=False)
def s20():
    ouvrir('Glacier', **{**JOUR, 'force': 2.5, 'fciel': .8}); C = cam((110, -92, 46), (-20, 0, 26), 0, 22); n = H('No', (-2.5, -1.25, 6.4), (.12, 0, 1), haut=(.1, 1, .16), mD=(1.9, .9, 1.3), mG=(-1.9, .7, 1.2), pied=COURT, style='noob', mine='choc', gant=False, regard=E(-1.6, .6, 0)); eclaire(n['bas'], C, 1.1); h = H('H', (3.9, 1.1, 12), (-.45, -.1, 1), haut=(.3, 1, 0), mD=(1.5, 1.7, .1), mG=(-1.1, .5, 2.35), pied=SAUT, mine='dents', arme_=('Pulsar', 'Stormbreaker'), vise=n['tete'], regard=E(0, 0, 3)); f = cable(h['main'], E(12, 16, 20)); eclaire(h['bas'], C, 1.5); sortir(N, [('mil', h['o']+f), ('av', n['o'])], bout=h['bout'], en=n['bas'])
def s21():
    ouvrir('Neon', force=1.3, csol=(.8, .75, 1), ciel=(.35, .25, .8), fciel=1.1, lampes=26, centres=((-26, -92, 30), (0, -30, 15))); C = cam((-26, -92, 34), (0, 0, 36), 0, 21); o = []; R = []
    P = [E(-3.9, -.2, 9.2), E(4.0, .2, 9.6)]
    for i, (x, st, mi, ar) in enumerate(((-3.9, 'bacon', 'colere', ('Pulsar', 'GoldenSun')), (4.0, 'noir', 'dents', ('Pulsar', 'Infernal')))): s = 1 if i == 0 else -1; h = H(f'P{i}', (x, (-.2, .2)[i], (9.2, 9.6)[i]), (s*.85, 0, .55), haut=(-s*.28, 1, 0), mD=(1.4, 1.75, .1), mG=(-1.1, .5, 2.35), pied=SAUT, style=st, mine=mi, arme_=ar, vise=P[1-i]+V((0, 0, .7+.4*s)), regard=E(x+s*4, .5, 4)); o.append(h['o']+cable(h['main'], E(x-s*6, 15, 16))); eclaire(h['bas'], C, 1.1, (.2, .7, 1) if s > 0 else (1, .2, .5)); R.append(h['bout'])
    sortir(N, [('g', o[0]), ('d', o[1])], b0=R[0], b2=R[1])
def s22():
    ouvrir('Orbite', soleil=(-.5, -.8, .6), force=3.4, ciel=(.35, .4, .8), fciel=.9); C = cam((20, -128, 40), (0, -10, 30), 0, 22); p = E(-4.4, -.6, 14); e = H('En', (-4.4, -.6, 14), (.6, 0, .9), haut=(-.3, 1, -.1), mD=(1.9, .5, 1.2), mG=(-1.9, .7, 1.4), pied=SAUT, style='noob', mine='choc', gant=False); ec = eclate(e['tete'], .22, ((255, 214, 60), (255, 90, 60), (255, 255, 255), (0, 220, 255)), 150, .8); eclaire(p, C, 1.8, (1, .4, .4)); h = H('H', (2.5, -1.6, 6.0), (-.5, .05, -.85), haut=(.08, 1, 0), mD=(1.5, 1.6, .75), mG=(-1.3, 1.7, .4), pied=DEBOUT, arme_=('Aiguille', 'AbyssGalaxy'), vise=e['tete'], ech=1.15); eclaire(h['bas'], C, 1, (.6, .3, 1)); sortir(N, [('mil', e['o']+ec), ('av', h['o'])], bout=h['bout'], en=p, tete=e['tete'])
def s23():
    ouvrir('Neon', force=1.3, csol=(.8, .75, 1), ciel=(.35, .25, .8), fciel=1.1, lampes=26, centres=((-26, -110, 10), (0, -60, 15))); C = cam((-28, -148, 5.0), (-14, -80, 12), 0, 20); h = H('H', (.6, -1.35, 6.6), (-.75, .1, .7), haut=(.62, .62, .1), mD=(1.4, 1.75, .5), mG=(-1.6, -.9, -.6), pied=dict(pD=(.6, 2.3, -1.6), pG=(-.6, 1.4, -1.5)), mine='dents', arme_=('Eventail', 'CyberCore'), vise=E(-5, .4, 6.6), regard=E(-3, .6, 2), ech=1.2); eclaire(h['bas'], C, 1.1, (.1, .8, 1)); sortir(N, [('av', h['o'])], bout=h['bout'])
def s24():
    toits(soleil=(.8, .35, .35), force=5.5, csol=(1, .70, .45), ciel=(.8, .5, .6), fciel=1.5); C = cam((-92, -128, 48), (0, -20, 20), 0, 24); h = H('H', (2.4, -.9, 6.6), (-.85, 0, .5), mD=(1.0, 1.75, .75), mG=(-.7, 1.95, .5), pied=DEBOUT, mine='colere', arme_=('Aiguille', 'PhantomReaper'), vise=E(-5.2, .1, 5.6), regard=E(-3, .4, 4), ech=1.3); eclaire(h['bas'], C, 1, (1, .5, .25)); sortir(N, [('av', h['o'])], bout=h['bout'])
def s25():
    toits(); C = cam((-122, -150, 52), (0, -30, 26), 0, 21); h = H('H', (3.3, .35, 8.3), (-.45, 0, 1), haut=(.18, 1, .05), mD=(1.6, 1.5, -.1), mG=(-1.1, .5, 2.35), pied=SAUT, mine='malin', arme_=('Pulsar', 'Infernal'), vise=E(-2.6, -.1, 5.4), regard=E(1.0, .3, 0), ech=1.2); f = cable(h['main'], E(11, 14, 14)); eclaire(h['bas'], C, 1.1); sortir(N, [('av', h['o']+f)], bout=h['bout'])
def icone(foc, vz, mD, mG, face=(.25, 0, 1), lum=2.0):
    """icône du jeu : le noob de s04, en gros plan ; on garde le carré du milieu"""
    toits(); q = V((75, -75, 25.3)); C = cam((40, -84, 38), tuple(q+V((0, 0, vz))), 0, foc); e = H('En', q, face, haut='debout', monde=True, mD=mD, mG=mG, pied=DEBOUT, style='noob', mine='choc', gant=False); eclaire(e['bas'], C, lum, (1, .35, .3)); sortir(N, [('mil', e['o'])], tete=e['tete'])
def i01(): icone(196, 1.72, (1.42, .95, 1.5), (-1.42, .95, 1.5), (.06, 0, 1), .9)
globals()[N](); print('FINI')
