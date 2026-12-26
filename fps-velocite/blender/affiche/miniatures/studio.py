# studio des miniatures : cartes, armes et persos du jeu, 16:9
import os, sys
exec(open('/home/user/jeux-roblox-claude/fps-velocite/blender/video/suite/moteur.py').read())
R_ = S0+'/minia/r'; Q = os.environ.get('Q', 'essai'); LF, LS, FI = dict(essai=(480, 480, 6), final=(1600 if os.environ.get('N') in ('s03', 's04') else 1280, 1920, 16))[Q]
_src = open(DEPOT+'/blender/affiche/scene.py').read(); _b = 'def bacon(' + _src.split('def bacon(')[1].split('# ---- les armes')[0]
def rempl(a, b):
    global _b; assert _b.count(a) == 1, (a, _b.count(a)); _b = _b.replace(a, b)
rempl('def bacon(nom, bas, av, haut, mD, mG, pD, pG, regard, pli):', 'def bacon(nom, bas, av, haut, mD, mG, pD, pG, regard, pli, style="bacon", mine="sourire", gant=True):')
rempl('(2.02, .84, 2.0), veste', '(2.02, .84, 1.98), veste')  # sinon deux faces se touchent : taches noires aux épaules
# couleurs selon le style
rempl("    sombre, deco, lum, noir = M('gant'", """    if style == 'noob': peau, veste, vesteF, blanc, jean, basket, semelle = M('peauN', (250, 208, 40), .45), M('v', (18, 104, 196), .6), M('v2', (12, 74, 150), .6), M('v3', (18, 104, 196), .6), M('j', (122, 176, 56), .6), M('b', (122, 176, 56), .6), M('s', (92, 140, 40), .6)
    if style == 'noir': peau, veste, vesteF, blanc, jean, basket, semelle = M('peauO', (232, 184, 140), .5), M('v', (34, 34, 42), .6), M('v2', (16, 16, 22), .6), M('v3', (170, 26, 36), .6), M('j', (22, 22, 28), .6), M('b', (190, 28, 38), .5), M('s', (240, 240, 244), .5)
    if style == 'orange': peau, veste, vesteF, blanc, jean, basket, semelle = M('peauO', (246, 206, 160), .5), M('v', (240, 116, 26), .6), M('v2', (184, 78, 12), .6), M('v3', (250, 250, 250), .6), M('j', (46, 50, 66), .6), M('b', (250, 250, 250), .5), M('s', (240, 116, 26), .5)
    if style == 'violet': peau, veste, vesteF, blanc, jean, basket, semelle = M('peauO', (150, 98, 62), .5), M('v', (124, 62, 214), .6), M('v2', (84, 36, 160), .6), M('v3', (250, 250, 250), .6), M('j', (30, 28, 44), .6), M('b', (250, 250, 250), .5), M('s', (124, 62, 214), .5)
    sombre, deco, lum, noir = M('gant'""")
rempl("(158, 88, 46), .42)]", "(158, 88, 46), .42)]\n    if style in ('noir', 'violet'): ch = [M('ch1', (30, 26, 34), .4), M('ch2', (18, 16, 22), .45), M('ch3', (58, 50, 66), .4)]\n    if style == 'orange': ch = [M('ch1', (244, 196, 84), .42), M('ch2', (206, 150, 52), .45), M('ch3', (255, 222, 130), .42)]")
# expressions
rempl("trait([face(s*(.10+.24*k/8), .275+.055*k/8+.02*math.sin(math.pi*k/8), .012) for k in range(9)], .026, ch[1])", "trait([face(s*(.09+.26*k/8), SO[0]+SO[1]*k/8+.02*math.sin(math.pi*k/8), .012) for k in range(9)], .030, noir if style == 'noob' else ch[1])")
rempl("    for s in (-1, 1):  # yeux", "    SO = dict(sourire=(.275, .055), colere=(.20, .16), choc=(.42, -.03), malin=(.24, .11), dents=(.21, .14))[mine]; YE = 1.25 if mine == 'choc' else 1\n    for s in (-1, 1):  # yeux")
rempl("Matrix.Diagonal((.078, .03, .135, 1)); col.objects.link(o)", "Matrix.Diagonal((.078*YE, .03, .135*(YE if mine == 'choc' else .80 if mine in ('colere', 'dents') else 1), 1)); col.objects.link(o)")
rempl("    trait([face(-.27+.54*k/24, -.20-.13*math.sin(math.pi*k/24)+.03*(k/24), .004) for k in range(25)], .024, noir, 0)", """    def bouche(pts, mat, ep=.0):
        bm = bmesh.new(); vs = [bm.verts.new(face(x, z, .012+ep)) for x, z in pts]; ce = bm.verts.new(face(sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts), .016+ep))
        for i in range(len(vs)): bm.faces.new((ce, vs[i], vs[(i+1) % len(vs)]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('bo'); bm.to_mesh(me); bm.free(); me.materials.append(mat); o = bpy.data.objects.new('bo', me); o.matrix_world = H; col.objects.link(o)
    ova = lambda rx, rz, z0, n=28: [(rx*math.cos(2*math.pi*i/n), z0+rz*math.sin(2*math.pi*i/n)) for i in range(n)]
    dm = M('dents', (255, 255, 255), .3, em=.25)
    if mine == 'sourire': trait([face(-.27+.54*k/24, -.20-.13*math.sin(math.pi*k/24)+.03*(k/24), .004) for k in range(25)], .024, noir, 0)
    elif mine == 'malin':
        g_ = [(-.26+.54*k/16, -.15+.05*k/16) for k in range(17)]; b_ = [(.28-.54*k/16, -.10-.05*k/16-.20*math.sin(math.pi*k/16)) for k in range(1, 16)]; bouche(g_+b_, noir); g2 = [(-.21+.44*k/16, -.172+.04*k/16) for k in range(17)]; b2 = [(.23-.44*k/16, -.132-.04*k/16-.075*math.sin(math.pi*k/16)) for k in range(1, 16)]; bouche(g2+b2, dm, .008)
    elif mine in ('colere', 'dents'):
        q_ = lambda l, h: [(-l, -.27-h*.7), (-l*.9, -.27+h*.6), (-l*.5, -.27+h), (l*.5, -.27+h), (l*.9, -.27+h*.6), (l, -.27-h*.7), (l*.6, -.27-h), (-l*.6, -.27-h)]
        bouche(q_(.27, .125), noir); bouche(q_(.235, .09), dm, .008); trait([face(-.23+.46*k/8, -.272, .022) for k in range(9)], .008, noir)
        for x in (-.12, 0, .12): trait([face(x, -.19, .022), face(x, -.35, .022)], .008, noir)
    elif mine == 'choc': bouche(ova(.17, .20, -.27), noir); bouche(ova(.10, .075, -.375), M('langue', (220, 70, 80), .5), .008)""")
rempl("    # cheveux : une calotte", "    if style == 'noob': CHEV = False\n    else: CHEV = True\n    # cheveux : une calotte")
rempl("o.modifiers.new('s', 'SOLIDIFY').thickness = -.06; col.objects.link(o)", "o.modifiers.new('s', 'SOLIDIFY').thickness = -.06; CHEV and col.objects.link(o)")
rempl("        meche(d, fi, l, ch[m], ph, .13 if abs(fi[0]) < 60 else .12)", "        CHEV and meche(d, fi, l, ch[m], ph, .13 if abs(fi[0]) < 60 else .12)")
rempl("        if s < 0:  # le lance", "        if s < 0 and gant:  # le lance")
_t, _q = _b.split('    # bras (manches)'); _l, _j = _q.split('    for s, p in ((1, pD), (-1, pG)):'); _l = _l.replace('vesteF', 'MF').replace('veste', 'MV').replace('MF', 'mF').replace('MV', 'mV'); _b = _t+"    mV, mF = (peau, peau) if style == 'noob' else (veste, vesteF)\n    # bras (manches)"+_l+'    for s, p in ((1, pD), (-1, pG)):'+_j
ARM = {'Infernal': 5, 'Dragon': 0, 'Or': 0, 'Neon': 0, 'Carbone': 0, 'Demon': 0, **{k: 2 for k in ('Givre', 'Circuit', 'Toxique', 'Graffiti')}, **{k: 3 for k in ('Abysses', 'Celeste', 'Cosmos', 'Sakura', 'Vapeur')}, **{k: 6 for k in ('AbyssGalaxy', 'CyberCore', 'Frostbite', 'GoldenSun', 'ToxicMutation')}, **{k: 7 for k in ('CandyPop', 'JadeSerpent', 'PhantomReaper', 'Steampunk', 'Stormbreaker')}, **{k: 8 for k in ('Fenrir', 'Geode', 'Phoenix', 'PixelArcade', 'Shogun')}}
import re
_fi = open(DEPOT+'/src/shared/Armes3D.luau', encoding='utf-8').read()
def teinte(s, k): return tuple(int(v) for v in re.search(k+r' = Color3.fromRGB\((\d+), (\d+), (\d+)\)', _fi.split(f'id = "{s}"')[1]).groups())
def fusil(nom, skin, main, avant, haut=(0, 0, 1), ech=1.0):
    f = ARM[skin]; return arme(nom, skin, 'HookshotArmes' if f == 0 else f'HookshotSkins{f}', teinte(skin, 'neon') if skin != 'Demon' else (255, 40, 20), teinte(skin, 'verre') if skin != 'Demon' else (255, 60, 30), V(main), V(avant), V(haut), ech)
def ouvrir(carte, soleil=(-.5, -.75, .8), force=4.2, csol=(1, .95, .86), ciel=(.55, .72, 1), fciel=1.0, lampes=0, centres=()):
    g = globals(); charger(f'{S0}/film/maps/{carte}.blend' if carte else S0+'/film2/vide.blend'); g['bacon'] = None; exec(_b, g)
    c.data.sensor_fit = 'HORIZONTAL'; sc.cycles.max_bounces = 3; sc.cycles.samples = FI
    l = bpy.data.lights.new('soleil', 'SUN'); l.energy = force; l.color = csol; l.angle = .03; o = bpy.data.objects.new('soleil', l); sc.collection.objects.link(o); o.rotation_euler = V(soleil).to_track_quat('Z', 'Y').to_euler()
    w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; f = w.node_tree.nodes['Background']; f.inputs[0].default_value = (*ciel, 1); f.inputs[1].default_value = fciel
    if lampes: lumieres(centres, lampes)
    for ob in ville.objects:
        if max(ob.dimensions) > 1000: ob.hide_render = True
def camera(p, vise, roulis=0, focale=22):
    p = V(p); c.matrix_world = T(p) @ (V(vise)-p).to_track_quat('-Z', 'Y').to_matrix().to_4x4() @ Matrix.Rotation(math.radians(roulis), 4, 'Z'); c.data.lens = focale; bpy.context.view_layer.update(); return c.matrix_world.copy()
def perso_(nom, bas, face, mD, mG, pD, pG, regard=None, haut=(0, 0, 1), style='bacon', mine='sourire', cD=(.5, -.2, -1), cG=(-.5, -.2, -1), arme_=None, tir=None, ech=1.12, hautA=(0, 0, 1), gant=True):
    """mains et pieds dans le repère du perso : (droite, avant, haut), torse au centre"""
    bas, h = V(bas), V(haut).normalized(); a = V(face); a = (a-h*a.dot(h)).normalized(); d = a.cross(h).normalized(); L = lambda p: bas+d*p[0]+a*p[1]+h*p[2]; D = lambda p: d*p[0]+a*p[1]+h*p[2]
    r = (V(regard)-(bas+h*1.6)).normalized() if regard is not None else a; r = (r+a*.35).normalized()
    k = bacon(nom, bas, a, h, L(mD), L(mG), L(pD), L(pG), r, (D(cD), D(cG)), style, mine, gant); objs = list(k.objects); bout = None
    if arme_:
        t = (V(tir)-L(mD)).normalized() if tir is not None else a; g2, W = fusil(*arme_, L(mD)+t*.08, t, hautA, ech); bpy.context.view_layer.update(); y = max((W.inverted() @ (o.matrix_world @ V(b))).y for o in g2.objects for b in o.bound_box); bout = W @ V((0, y, .45)); objs += list(g2.objects)
    return dict(o=objs, main=L(mG), tete=bas+h*1.65, bas=bas, bout=bout)
def cable(p, q, r=.075, mou=0, tors=True):
    p, q = V(p), V(q); u = (q-p).normalized(); k = bpy.data.collections.new('Cable'); sc.collection.children.link(k); co = M('corde', (255, 190, 70), em=6); g_ = M('gaine', (236, 160, 40), .3, .6); dark = M('croc', (22, 23, 30), .4, .3)
    corde(k, [p+u*.45, p+u*.7, p.lerp(q, .5)+V((0, 0, -mou)), q], r, co); u1 = u.cross(V((.3, 1, .1))).normalized(); u2 = u.cross(u1)
    if tors:
        for ph in (0, math.pi): corde(k, [p+u*(.7+i*.09)+(u1*math.cos(i*.5+ph)+u2*math.sin(i*.5+ph))*r*1.75 for i in range(min(260, int((q-p).length/.09)))], r*.6, g_)
    boite(k, repere(p+u*.35, u, u1), (.42, .42, .8), dark, .1); boite(k, repere(p+u*.7, u, u1), (.5, .5, .14), g_, .04); return list(k.objects)
def mainsFP(C, arm, k, dirr, haut=(0, 1, 0), ech=.42, gauche=None, style='bacon', manche=True, appui=(0, 1.35, -.12)):
    """vue du joueur : arme tenue à deux mains ; k et dirr dans le repère de la caméra (x droite, y haut, -z devant)"""
    peau, veste, vf = (M('peau', (246, 206, 160), .5), M('veste', (40, 92, 176), .7), M('vf', (26, 62, 128), .7)) if style == 'bacon' else (M('pN', (250, 208, 40), .5),)*3
    R3 = C.to_3x3(); g_, W = fusil(*arm, C @ V(k), R3 @ V(dirr), R3 @ V(haut), ech); o = list(g_.objects); bpy.context.view_layer.update(); y = max((W.inverted() @ (q.matrix_world @ V(b))).y for q in o for b in q.bound_box)
    def bras(m, coude, t=.92):
        col = bpy.data.collections.new('bras'); sc.collection.children.link(col); d = (V(coude)-V(m)).normalized(); av_ = V((0, 1, 0)); e = ech*t*.95
        def b(p, q, l, mat, bev): p, q = C @ V(p), C @ V(q); boite(col, repere((p+q)/2, p-q, R3 @ av_), (l, l, (p-q).length), mat, bev)
        m = V(m); b(m-d*.30*e, m+d*.62*e, e, peau, .1*ech); b(m+d*.55*e, m+d*7*e, e*1.10, veste if manche else peau, .06*ech); manche and b(m+d*.55*e, m+d*.75*e, e*1.17, vf, .03*ech); return list(col.objects)
    Ci = C.inverted(); mD = Ci @ (W @ V((0, -.02, -.42))); o += bras(mD, mD+V((.55, -1.0, .75)))
    if gauche is None: mG = Ci @ (W @ V(appui)); o += bras(mG, mG+V((-.75, -1.0, .75)))
    elif gauche: mG = V(gauche[0]); o += bras(mG, V(gauche[1]))
    for p, e, co in (((-1.4, 1.6, .5), 34, (1, .96, .9)), ((2.0, 1.2, -2.4), 40, (.7, .85, 1)), ((-1.8, -.4, -2.6), 16, (1, .8, .9))): l, _ = zone((0, 0, 0), e, 1.1, co); l.matrix_world = C @ T(V(p)) @ ((V(k)+V(dirr)*.5-V(p)).to_track_quat('-Z', 'Y').to_matrix().to_4x4())
    return dict(o=o, bout=W @ V((0, y, .45)), W=W)
def eclaire(cible, C, f=1.0, contre=(.35, .7, 1), face=(1, .96, .9)):
    """trois lampes autour d'un perso, placées selon la caméra"""
    R3 = C.to_3x3(); cible = V(cible)
    for p, e, t, co in (((-5, 5, 7), 620, 4, face), ((6, 4, -6), 2400, 3, contre), ((-7, 3, -5), 1500, 3, contre)): zone(cible+R3 @ V(p), e*f, t, co, cible)
def sortir(nom, couches, fond=True, **pts):
    """couches : [(nom, objets)] ; chacune sur fond transparent, puis la carte (avec les ombres)"""
    bpy.context.view_layer.update(); tous = [o for _, l in couches for o in l]; sc.render.resolution_x, sc.render.resolution_y = 1920, 1080; bpy.context.view_layer.update(); json.dump({n: ecran(p) for n, p in pts.items() if p is not None}, open(f'{R_}/{nom}.json', 'w'))
    def rend(n, larg, ech): sc.render.resolution_x = larg; sc.render.resolution_y = larg*9//16; sc.cycles.samples = ech; sc.render.filepath = f'{R_}/{nom}_{n}.png'; t = time.time(); bpy.ops.render.render(write_still=True); print('T', nom, n, round(time.time()-t, 1), flush=True)
    seul = os.environ.get('COUCHES'); vm = [o for o in ville.objects if not o.hide_render]
    for o in vm: o.visible_camera = False
    for n, l in couches:
        for o in tous: o.visible_camera = o in set(l) if False else False
        for o in l: o.visible_camera = True
        if not seul or n in seul.split(','): rend(n, LS, FI)
    for o in tous: o.visible_camera = False
    for o in vm: o.visible_camera = True
    if fond and (not seul or 'fond' in seul.split(',')): rend('fond', LF, max(6, FI*2//3))
