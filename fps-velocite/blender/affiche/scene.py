# vue (large|icone)  couches (h,b,m,e)  largeur  finesse
import bpy, bmesh, json, math, sys
from mathutils import Matrix, Vector, Quaternion
S, X, VUE, COUCHES, LARG, FIN = sys.argv[-6:]; LARG, FIN = int(LARG), int(FIN); V = Vector
bpy.ops.wm.open_mainfile(filepath=f'{S}/aff/ville.blend'); sc = bpy.context.scene; ville = bpy.data.collections['Ville']
def lin(c): return (*[(v/255)**2.2 for v in c], 1)
def M(nom, c, rug=.45, met=0, em=0):
    m = bpy.data.materials.new(nom); m.use_nodes = True; p = m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value = lin(c)
    p.inputs['Roughness'].default_value = rug; p.inputs['Metallic'].default_value = met
    if em: p.inputs['Emission Color'].default_value = lin(c); p.inputs['Emission Strength'].default_value = em
    return m
def boite(col, mw, t, mat, b=.08, effile=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = (effile if effile and v.co.z < 0 else 1); v.co = V((v.co.x*t[0]*k, v.co.y*t[1]*k, v.co.z*t[2]))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(b, min(t)*.45), segments=4, profile=.6, affect='EDGES')
    me = bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for f in me.polygons: f.use_smooth = True
    o = bpy.data.objects.new('b', me); mod = o.modifiers.new('n', 'WEIGHTED_NORMAL'); o.matrix_world = mw; col.objects.link(o); return o
def repere(o, z, avant):  # z = l'axe du membre, avant = -y
    z = z.normalized(); y = -(avant - z*avant.dot(z)).normalized(); x = y.cross(z)
    m = Matrix((x, y, z)).transposed().to_4x4(); m.translation = o; return m
T = Matrix.Translation
def membre(col, a, b, av, l, p, mat, plaque=None, deco=None, accent=None, eff=.9):
    d = b-a; R = repere((a+b)/2, a-b, av); L = d.length
    boite(col, R, (l, p, L*.96), mat, .09, eff)
    if plaque: boite(col, R @ T((0, -p*.40, L*.04)), (l*.86, p*.42, L*.62), plaque, .05, .80); 
    if plaque: boite(col, R @ T((0, 0, -L*.36)), (l*1.03, p*1.03, L*.07), deco, .03)
    if plaque:
        for q in (-1, 1): boite(col, R @ T((q*l*.30, -p*.615, L*.24)), (.07, .04, .07), deco, .02)
        boite(col, R @ T((0, -p*.615, -L*.17)), (l*.52, .03, .035), col_noir, .01)
    if accent: boite(col, R @ T((0, -p*.62, L*.05)), (l*.16, .05, L*.36), accent, .02)
    return R
col_noir = M('trait', (12, 12, 16), .6)
def genou(hanche, pied, l1, l2, vers):
    d = pied-hanche; L = min(d.length, (l1+l2)*.995); u = d.normalized(); a = (l1*l1-l2*l2+L*L)/(2*L); h = math.sqrt(max(l1*l1-a*a, 0))
    n = (vers-u*vers.dot(u)).normalized(); return hanche+u*a+n*h, hanche+u*L
def perso(nom, bas, av, haut, mD, mG, pD, pG, regard, C, pli=(None, None)):
    """bas=centre du torse ; av/haut = orientation ; mD mG mains ; pD pG pieds"""
    col = bpy.data.collections.new(nom); sc.collection.children.link(col)
    combi, plaq, sombre, deco, lum = C
    R = repere(bas, haut, av); dr = R.to_3x3() @ V((-1, 0, 0)); hz = haut.normalized(); a = -(R.to_3x3() @ V((0, 1, 0)))
    B = lambda p, t, m, b=.08, e=None, r=None: boite(col, R @ T(p) @ (r or Matrix()), t, m, b, e)
    Ry = lambda d: Matrix.Rotation(math.radians(d), 4, 'Y'); Rx = lambda d: Matrix.Rotation(math.radians(d), 4, 'X')
    B((0, 0, .1), (1.9, 1.0, 1.5), combi, .2, .86); B((0, 0, -.85), (1.5, .9, .5), combi, .14)       # torse, bassin
    for s in (-1, 1):
        B((s*.47, -.5, .38), (.86, .34, .78), plaq, .06, .82, Ry(s*5) @ Rx(-6))                     # pectoraux
        B((s*.36, -.5, -.28), (.62, .24, .36), sombre, .07); B((s*.6, -.52, .72), (.3, .4, .16), deco, .04)
        B((s*.62, .1, -.92), (.42, 1.02, .34), sombre, .08); B((s*.62, .5, .3), (.44, .5, 1.0), sombre, .14)
        B((s*.47, -.675, .22), (.50, .03, .035), col_noir, .01); B((s*.70, -.665, .52), (.10, .04, .10), deco, .02)
        B((s*.62, .74, -.25), (.22, .12, .3), lum, .04)
    B((0, -.66, .42), (.22, .12, .5), lum, .05); B((0, 0, -.62), (1.62, 1.0, .16), sombre, .05); B((0, -.52, -.62), (.4, .14, .26), deco, .05)
    # tête casquée
    ct = bas + hz*1.52; H = repere(ct, hz*.8 + regard.normalized()*.0 + V((0, 0, .2)), regard)
    K = lambda p, t, m, b=.08, e=None, r=None: boite(col, H @ T(p) @ (r or Matrix()), t, m, b, e)
    boite(col, repere(bas+hz*.92, hz, av), (.6, .6, .4), sombre, .1)
    K((0, .06, .06), (1.16, 1.2, 1.06), plaq, .24); K((0, -.30, -.04), (1.06, .74, .66), sombre, .12)   # coque, creux
    Rz = lambda d: Matrix.Rotation(math.radians(d), 4, 'Z')
    for s in (-1, 1):
        K((s*.27, -.655, .07), (.56, .12, .15), lum, .035, None, Rz(s*9) @ Ry(s*-15))                 # regard en V
        K((s*.31, -.60, .27), (.70, .34, .20), plaq, .05, None, Rz(s*8) @ Ry(s*-15))                  # arcades
        K((s*.42, -.44, -.30), (.30, .56, .52), plaq, .07, .7, Rz(s*16) @ Ry(s*10))                   # joues
        K((s*.60, .02, -.02), (.16, .50, .52), sombre, .06); K((s*.68, .02, .0), (.07, .30, .10), lum, .03, None, Rx(-14))
        K((s*.60, .40, .34), (.10, .92, .20), deco, .04, None, Rx(-24) @ Rz(s*8))                     # ailerons vers l'arrière
    K((0, -.56, -.40), (.36, .36, .34), sombre, .06, .7)
    for k in range(3): K((0, -.745, -.32-.09*k), (.24-.04*k, .03, .035), deco, .01)
    K((0, -.18, .58), (.20, 1.0, .20), deco, .05, None, Rx(8)); K((0, -.66, .30), (.16, .16, .26), deco, .04)
    # bras
    for s, m, pl in ((1, mD, pli[0]), (-1, mG, pli[1])):
        ep = bas + dr*s*1.2 + hz*.55; vers = pl or (V((0, 0, -1)) + dr*s*.6); c, m2 = genou(ep, m, 1.08, 1.12, vers); d = (c-ep)
        fr = (dr*s + a*.2)
        membre(col, ep, c, fr, .8, .82, combi, None); boite(col, repere(ep + d*.08, -d, fr) @ T((0, -.14, .05)), (1.02, .92, .72), plaq, .09, .85); boite(col, repere(ep + d*.08, -d, fr) @ T((0, -.16, -.3)), (1.0, .94, .1), deco, .04)
        membre(col, c, m2, fr, .78, .8, combi, plaq, deco, lum); boite(col, repere(m2 + (m2-c).normalized()*.12, c-m2, fr), (.66, .7, .5), sombre, .16)
    # jambes
    for s, p, in ((1, pD), (-1, pG)):
        h = bas + dr*s*.48 - hz*1.0; g, p2 = genou(h, p, 1.2, 1.25, a)
        membre(col, h, g, a, .88, .92, combi, plaq, sombre); membre(col, g, p2, a, .84, .88, combi, plaq, deco, lum)
        boite(col, repere(g, h-p2, a) @ T((0, -.36, 0)), (.74, .4, .52), plaq, .07)
        q = repere(p2, (g-p2), a); boite(col, q @ T((0, -.16, -.1)), (.86, 1.24, .42), sombre, .14); boite(col, q @ T((0, -.16, -.32)), (.9, 1.3, .12), deco, .04)
    return col
def bacon(nom, bas, av, haut, mD, mG, pD, pG, regard, pli):
    """le personnage classique : corps en blocs, cheveux bruns en mèches, sourire"""
    col = bpy.data.collections.new(nom); sc.collection.children.link(col)
    peau, veste, vesteF, blanc, jean, basket, semelle = M('peau', (246, 206, 160), .5), M('veste', (40, 92, 176), .7), M('vesteF', (26, 62, 128), .7), M('tee', (240, 240, 244), .7), M('jean', (34, 36, 50), .75), M('basket', (238, 238, 242), .45), M('semelle', (206, 40, 46), .5)
    sombre, deco, lum, noir = M('gant', (22, 23, 30), .45, .2), M('or', (236, 160, 40), .28, .7), M('lum', (255, 176, 50), em=5), M('noir', (14, 12, 14), .35)
    ch = [M('ch1', (108, 54, 28), .42), M('ch2', (78, 36, 18), .45), M('ch3', (158, 88, 46), .42)]
    R = repere(bas, haut, av); dr = R.to_3x3() @ V((-1, 0, 0)); hz = haut.normalized(); a = -(R.to_3x3() @ V((0, 1, 0)))
    B = lambda p, t, m, b=.05, e=None, r=None: boite(col, R @ T(p) @ (r or Matrix()), t, m, b, e)
    Ry = lambda d: Matrix.Rotation(math.radians(d), 4, 'Y')
    # torse : tee-shirt blanc, veste ouverte
    B((0, 0, -.1), (1.90, .94, 1.96), blanc, .07); B((0, .10, -.1), (2.02, .84, 2.0), veste, .07)
    for s in (-1, 1):
        B((s*.72, -.06, -.1), (.60, 1.02, 2.0), veste, .07); B((s*.40, -.50, -.1), (.07, .07, 1.96), vesteF, .02); B((s*.72, -.575, .16), (.36, .05, .30), vesteF, .02); B((s*.72, -.60, .27), (.36, .05, .07), veste, .02)
        B((s*.50, -.46, .74), (.44, .24, .40), vesteF, .05, None, Ry(s*28)); B((s*.72, -.575, -.62), (.40, .05, .05), vesteF, .015)
    B((0, .40, .80), (1.25, .52, .44), blanc, .16); B((0, -.02, -1.02), (1.94, 1.0, .20), sombre, .04); B((0, -.53, -1.02), (.36, .08, .22), deco, .03)
    # tête
    f = 1.12; H = repere(bas + hz*(.92+.60*f), (hz + V((0, 0, .35))).normalized(), regard) @ Matrix.Scale(f, 4)
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=64, radius1=.62, radius2=.62, depth=1.2); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z) < .01], offset=.2, segments=8, profile=.5, affect='EDGES')
    me = bpy.data.meshes.new('t'); bm.to_mesh(me); bm.free(); me.materials.append(peau); o = bpy.data.objects.new('tete', me); o.matrix_world = H; col.objects.link(o)
    for q in me.polygons: q.use_smooth = True
    o.modifiers.new('n', 'WEIGHTED_NORMAL'); boite(col, repere(bas+hz*.95, hz, av), (.7, .7, .3), peau, .08)
    face = lambda x, z, d=.0: V((math.sin(x/.62)*(.62+d), -math.cos(x/.62)*(.62+d), z))
    def trait(pts, r, mat, plat=1):
        c = bpy.data.curves.new('v', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 5; c.use_fill_caps = True; sp = c.splines.new('POLY'); sp.points.add(len(pts)-1)
        for k, (p, q) in enumerate(zip(sp.points, pts)): p.co = (*q, 1); u = k/(len(pts)-1); p.radius = 1 if plat else .35 + .65*math.sin(math.pi*u)**.5
        o = bpy.data.objects.new('v', c); c.materials.append(mat); o.matrix_world = H; col.objects.link(o)
    for s in (-1, 1):  # yeux ovales, avec un reflet
        me = bpy.data.meshes.new('o'); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=1); bm.to_mesh(me); bm.free(); me.materials.append(noir)
        for q in me.polygons: q.use_smooth = True
        o = bpy.data.objects.new('oeil', me); an = s*.215/.62; o.matrix_world = H @ T(face(s*.215, .08)) @ Matrix.Rotation(an, 4, 'Z') @ Matrix.Diagonal((.078, .03, .135, 1)); col.objects.link(o)
        o2 = bpy.data.objects.new('reflet', me.copy()); o2.data.materials.clear(); o2.data.materials.append(M('reflet', (255, 255, 255), em=1.5)); o2.matrix_world = H @ T(face(s*.215+.026, .135, .026)) @ Matrix.Diagonal((.022, .012, .032, 1)); col.objects.link(o2)
        trait([face(s*(.10+.24*k/8), .275+.055*k/8+.02*math.sin(math.pi*k/8), .012) for k in range(9)], .026, ch[1])  # sourcils décidés
    trait([face(-.27+.54*k/24, -.20-.13*math.sin(math.pi*k/24)+.03*(k/24), .004) for k in range(25)], .024, noir, 0)
    # cheveux : une calotte, puis des mèches ondulées
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=32, radius=1)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < (-.55 if v.co.y > .0 else .30)], context='VERTS')
    me = bpy.data.meshes.new('cal'); bm.to_mesh(me); bm.free(); me.materials.append(ch[1])
    for q in me.polygons: q.use_smooth = True
    o = bpy.data.objects.new('calotte', me); o.matrix_world = H @ T((0, .05, .22)) @ Matrix.Diagonal((.71, .71, .58, 1)); o.modifiers.new('s', 'SOLIDIFY').thickness = -.06; col.objects.link(o)
    def meche(dep, fin, larg, mat, ph, gonfle=.10):
        """du sommet (dep) vers le bas (fin) en suivant la tête ; angles en degrés (tour, hauteur)"""
        bm = bmesh.new(); n = 36; prec = None; C0 = V((0, .05, .16))
        def surf(az, el, e): az, el = math.radians(az), math.radians(el); return C0 + V((math.sin(az)*math.cos(el)*(.70+e), -math.cos(az)*math.cos(el)*(.70+e), math.sin(el)*(.62+e)))
        P = []
        for k in range(n+1): t = k/n; P.append((dep[0]+(fin[0]-dep[0])*t + 7*math.sin(t*10+ph)*t, dep[1]+(fin[1]-dep[1])*t, gonfle*(.5+math.sin(math.pi*t)*.7) + .05*math.sin(t*14+ph)))
        for k in range(n+1):
            t = k/n; p = surf(*P[k]); q = surf(*P[min(k+1, n)]) - surf(*P[max(k-1, 0)]); no = (p-C0).normalized(); cote = q.cross(no).normalized()
            w = larg*(.72+.28*math.sin(math.pi*min(t*1.25, 1)))*(1 if t < .80 else max(.06, 1-((t-.80)/.20)**1.6)); w2 = .012*math.sin(t*22+ph)
            an = [p + cote*(w+w2) - no*.03, p + cote*(w*.72+w2) + no*.055, p + no*.085, p - cote*(w*.72-w2) + no*.055, p - cote*(w-w2) - no*.03, p - no*.05]
            an = [bm.verts.new(x) for x in an]
            if prec:
                for i in range(6): bm.faces.new((prec[i], prec[(i+1) % 6], an[(i+1) % 6], an[i]))
            else: bm.faces.new(an)
            prec = an
        bm.faces.new(prec[::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free(); me.materials.append(mat)
        for q in me.polygons: q.use_smooth = True
        o = bpy.data.objects.new('meche', me); o.matrix_world = H; o.modifiers.new('s', 'SUBSURF').render_levels = 1; col.objects.link(o)
    # frange balayée, côtés, arrière
    for d, fi, l, m, ph in (((70, 82), (-62, 4), .165, 0, 0), ((52, 80), (-38, 12), .165, 2, 1.3), ((40, 78), (-12, 17), .155, 0, 2.2), ((48, 74), (14, 14), .150, 2, 3.4), ((66, 72), (40, 4), .165, 0, .8),
        ((-50, 86), (-80, -30), .19, 2, 1.9), ((-95, 82), (-103, -40), .20, 0, .4), ((84, 78), (66, -24), .175, 2, 2.7), ((96, 76), (90, -38), .20, 0, .2), ((122, 76), (118, -44), .20, 2, 1.1), ((-132, 80), (-128, -46), .20, 2, 2.0), ((150, 76), (148, -48), .21, 0, 0), ((180, 78), (178, -50), .21, 2, 1), ((-158, 78), (-154, -48), .21, 0, 2)):
        meche(d, fi, l, ch[m], ph, .13 if abs(fi[0]) < 60 else .12)
    # bras (manches), mains, gantelet du grappin
    for s, m, pl in ((1, mD, pli[0]), (-1, mG, pli[1])):
        ep = bas + dr*s*1.46 + hz*.50; c, m2 = genou(ep, m, 1.02, 1.08, pl); d = c-ep; fr = dr*s + a*.2
        boite(col, repere(ep, -d, fr), (.98, .98, .98), veste, .10); membre(col, ep, c, fr, .97, .97, veste, eff=1); boite(col, repere(c, c-m2, fr), (.96, .96, .7), veste, .12)
        membre(col, c, c.lerp(m2, .82), fr, .96, .96, veste, eff=1); boite(col, repere(c.lerp(m2, .74), c-m2, fr), (1.01, 1.01, .16), vesteF, .04)
        boite(col, repere(m2 + (m2-c).normalized()*.10, c-m2, fr), (.90, .92, .56), peau, .10)
        if s < 0:  # le lance-grappin, sur l'avant-bras
            Q = repere(c.lerp(m2, .62), c-m2, fr); boite(col, Q, (1.12, 1.12, .46), sombre, .06); boite(col, Q @ T((0, -.58, .02)), (.56, .24, .62), sombre, .05); boite(col, Q @ T((0, -.71, .02)), (.20, .06, .44), lum, .02)
            for q in (-1, 1): boite(col, Q @ T((0, 0, q*.25)), (1.16, 1.16, .07), deco, .02)
    for s, p in ((1, pD), (-1, pG)):
        h = bas + dr*s*.5 - hz*1.12; g, p2 = genou(h, p, 1.02, 1.08, a); d = g-h
        membre(col, h, g, a, .97, .97, jean, eff=1); boite(col, repere(g, h-p2, a), (.96, .96, .74), jean, .14); membre(col, g, p2, a, .96, .96, jean, eff=1)
        q = repere(p2, g-p2, a); boite(col, q @ T((0, -.10, .02)), (1.02, 1.20, .46), basket, .10); boite(col, q @ T((0, -.10, -.24)), (1.06, 1.26, .14), semelle, .04); boite(col, q @ T((0, -.62, .10)), (.60, .20, .16), semelle, .04)
    return col
# ---- les armes, avec le vrai skin du jeu
ARMES = {}
def arme(nom, skin, fichier, neon, verre, main, avant, haut, ech=1):
    av0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{X}/HookshotArmes.glb'); base = set(bpy.data.objects)-av0
    av1 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{X}/{fichier}.glb'); plus = set(bpy.data.objects)-av1
    n = lambda o: o.name.split('.')[0]; peau = next(o for o in plus if n(o) == f'Skin_{nom}_{skin}').data.materials[0]; noms = {n(o) for o in base}
    y = avant.normalized(); z = (haut-y*haut.dot(y)).normalized(); x = y.cross(z); W = Matrix((x, y, z)).transposed().to_4x4()*1; W = T(main) @ W @ Matrix.Scale(ech, 4) @ T((0, 0, .22))
    col = bpy.data.collections.new('Arme'); sc.collection.children.link(col); L = M('neon', neon, em=2.2); G = M('verre', verre, .06, em=.25)
    for o in base | plus:
        k = n(o); ok = o.type == 'MESH' and ((o in base and k.startswith(nom+'_') and k+'Large' not in noms) or (o in plus and k.startswith('Orne') and k.endswith(f'_{nom}_{skin}')))
        if not ok: bpy.data.objects.remove(o); continue
        if '_Corps' in k: o.data.materials.clear(); o.data.materials.append(peau)
        elif '_Lumieres' in k or k.startswith('OrneLum'): o.data.materials.clear(); o.data.materials.append(L)
        elif '_Verre' in k or k.startswith('OrneVerre'): o.data.materials.clear(); o.data.materials.append(G)
        rot = o.matrix_world.to_3x3().to_4x4(); o.parent = None; o.matrix_world = W @ rot
        for c in list(o.users_collection): c.objects.unlink(o)
        col.objects.link(o)
    return col, W
def corde(col, pts, r, mat):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 4; s = c.splines.new('NURBS'); s.points.add(len(pts)-1); s.use_endpoint_u = True; s.order_u = 3
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    o = bpy.data.objects.new('corde', c); c.materials.append(mat); col.objects.link(o); return o
OR, BLANC, NOIR = (255, 176, 40), (232, 234, 240), (20, 21, 28)
CH = (M('combi', (30, 32, 44), .7), M('plaque', (214, 217, 226), .30, .15), M('sombre', NOIR, .45, .2), M('deco', (236, 160, 40), .28, .7), M('lum', (255, 168, 40), em=5))
CE = (M('combi2', (30, 26, 32), .7), M('plaque2', (58, 24, 34), .3, .2), M('sombre2', (14, 13, 18), .45, .2), M('deco2', (200, 30, 40), .3, .4), M('lum2', (255, 30, 40), em=6))
ICONE = VUE == 'icone'; CACHER = ('Oni', 'ArtDragon')
B = V((0, -70, 52))   # le héros, au-dessus de l'arène
av = V((-.62, -.78, -.1)); haut = V((.20, -.12, .96)); 
if ICONE: av = V((-.42, -.9, -.05)); haut = V((-.06, -.16, .97))
R = repere(B, haut, av).to_3x3(); dr = R @ V((-1, 0, 0)); hz = haut.normalized(); a = -(R @ V((0, 1, 0)))
mD = B + dr*1.55 + a*1.55 + hz*(-.15); mG = B - dr*1.95 + hz*2.45 + a*.25
if ICONE: mG = B - dr*1.55 + hz*2.75 + a*.9; mD = B + V((-1.95, -1.25, .05))
tir = V((-.90, -.43, -.10)) if not ICONE else V((-.40, -.42, .80))
her = bacon('Heros', B, av, haut, mD, mG, B - hz*2.7 + V((1.9, .6, 0)) + a*.1, (B - hz*1.9 + V((.7, -.2, 0)) + a*1.5) if not ICONE else B - hz*2.9 + V((.5, 0, 0)) + a*.9, (tir*.55 + V((0, -1.1, 0))) if not ICONE else V((-.22, -1, .02)), (V((.1, .2, -1)) if not ICONE else V((-.6, .3, -1)), V((1, .3, -.3))))
ar, W = arme('Pulsar', 'GoldenSun', 'HookshotSkins6', (255, 226, 150), (255, 226, 150), mD + (tir.normalized()*.08), tir, V((.0, -.12, 1)) if not ICONE else V((.85, -.1, .4)), 1.12 if not ICONE else 1.2)
rope = M('corde', (255, 190, 70), em=7); loin = mG + V((16, 26, 34)) if not ICONE else mG + V((9, 6, 22))
corde(her, [mG + (loin-mG).normalized()*.45, mG + (loin-mG).normalized()*.6, mG.lerp(loin, .5) + V((0, 0, -.5)), loin], .075, rope); corde(her, [mG + (loin-mG).normalized()*.45, mG + (loin-mG).normalized()*.6, mG.lerp(loin, .5) + V((0, 0, -.5)), loin], .01, M('gaine', (236, 160, 40), .3, .6))
ax = (loin-mG).normalized(); u1 = ax.cross(V((0, 1, 0))).normalized(); u2 = ax.cross(u1)
for ph in (0, math.pi): corde(her, [mG + ax*(.7+k*.09) + (u1*math.cos(k*.5+ph) + u2*math.sin(k*.5+ph))*.13 for k in range(220)], .045, bpy.data.materials['gaine'])
boite(her, repere(mG + (loin-mG).normalized()*.35, loin-mG, a), (.42, .42, .8), CH[2], .1); boite(her, repere(mG + (loin-mG).normalized()*.7, loin-mG, a), (.5, .5, .14), CH[3], .04)
# écharpe : elle donne la vitesse
def echarpe(col, dep, dirs, l, mat):
    bm = bmesh.new(); prec = None; n = 40
    for i in range(n+1):
        t = i/n; p = dep + dirs*t*4.6 + V((0, 0, .5*math.sin(t*7+.6)*t)) + V((0, .5*math.sin(t*5)*t, 0)); w = l*(1-.25*t)
        u = V((0, .35*math.cos(t*5), 1)).normalized()*w; q = (bm.verts.new(p+u), bm.verts.new(p-u*(1 if i < n else -.2)))
        if prec: bm.faces.new((prec[0], q[0], q[1], prec[1]))
        prec = q
    me = bpy.data.meshes.new('e'); bm.to_mesh(me); bm.free(); me.materials.append(mat); o = bpy.data.objects.new('e', me); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = .05
    for f in me.polygons: f.use_smooth = True
    col.objects.link(o)
# caméra
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.clip_end = 3000
if ICONE: c.data.lens = 52; c.location = B + V((-1.6, -8.4, .9)); vise = B + V((-.50, 0, 1.46))
else: c.data.lens = 28; c.location = B + V((-3.0, -10.2, -2.2)); vise = B + V((-2.55, 0, .35))
c.rotation_euler = (vise - c.location).to_track_quat('-Z', 'Y').to_euler()
bout = W @ V((0, 2.66, .45))
if not ICONE: # l'adversaire, sur un toit en contrebas
    E0 = B + V((-11.6, 9.6, 4.0)); va = (B-E0).normalized(); av2 = V((va.x, va.y, 0)); dd = av2.cross(V((0, 0, 1))).normalized()
    ene = perso('Ennemi', E0, av2, V((-.18, .1, 1)), E0 + dd*.8 + av2.normalized()*1.5 + V((0, 0, -.45)), E0 - dd*.1 + av2.normalized()*2.1 + V((0, 0, -.35)), E0 + dd*.7 + V((0, 0, -2.6)) - av2.normalized()*1.5, E0 - dd*.6 + V((0, 0, -1.9)) + av2.normalized()*1.3, va*.75 + V((.1, -.8, 0)), CE)
    ar2, W2 = arme('Aiguille', 'Dragon', 'HookshotArmes', (255, 90, 40), (255, 60, 40), E0 + dd*.8 + av2.normalized()*1.5 + V((0, 0, -.45)), va, V((0, 0, 1)), 1.1)
# lumières
def spot(p, cible, e, t, col): 
    l = bpy.data.lights.new('l', 'AREA'); l.energy, l.size, l.color = e, t, col; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.location = p; o.rotation_euler = (V(cible)-V(p)).to_track_quat('-Z', 'Y').to_euler(); o.visible_camera = False
spot(B + V((-6, -9, 7)), B, 900, 4, (1, .93, .84)); spot(B + V((8, 5, 5)), B, 3600, 3, (.08, .60, 1)); spot(B + V((-7, 7, -1)), B + V((-1, 0, 0)), 3000, 3, (1, .08, .60)); spot(B + V((2, -8, -6)), B, 260, 5, (.5, .4, 1))
if not ICONE: spot(E0 + V((6, -8, 6)), E0, 1500, 4, (1, .8, .8)); spot(E0 + V((-5, 6, 5)), E0, 2600, 3, (1, .08, .2))
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; f = w.node_tree.nodes['Background']; f.inputs[0].default_value = (.10, .06, .24, 1); f.inputs[1].default_value = .9
sc.render.engine = 'CYCLES'; sc.cycles.samples = FIN; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True
sc.render.threads_mode = 'FIXED'; sc.render.threads = 4; sc.render.resolution_x = LARG; sc.render.resolution_y = LARG if ICONE else LARG*9//16; sc.render.image_settings.color_mode = 'RGBA'; sc.render.image_settings.color_depth = '16'
avant_plan = [x for x in bpy.data.collections if x.name.startswith(('Heros', 'Arme'))]; heros = [her, ar]; reste = [x for x in ([] if ICONE else [ene, ar2])]
for o in ville.objects:
    if any(k in o['nom_piece'] for k in CACHER) or (o['nom_piece'] == 'Part' and o.location.z > 55): o.hide_render = True
def voir(cols, cam):
    for k in cols:
        for o in k.objects: o.visible_camera = cam
def rendu(n): sc.render.filepath = f'{S}/aff/{VUE}_{n}.png'; bpy.ops.render.render(write_still=True)
from bpy_extras.object_utils import world_to_camera_view as wv
pt = lambda p: [round(v, 4) for v in wv(sc, c, p)][:2]; bpy.context.view_layer.update()
json.dump({'bout': pt(bout), 'main': pt(mG), 'loin': pt(loin), 'ennemi': None if ICONE else pt(E0), 'bout2': None if ICONE else pt(W2 @ V((0, 3.4, .45)))}, open(f'{S}/aff/{VUE}.json', 'w'))
if 'h' in COUCHES: voir([ville]+reste, False); voir(heros, True); rendu('heros')
if 'e' in COUCHES and reste: voir([ville]+heros, False); voir(reste, True); rendu('ennemi')
if 'b' in COUCHES or 'm' in COUCHES:
    for k in heros+reste: k.hide_render = True
    voir([ville], True)
    if 'b' in COUCHES: rendu('fond')
    if 'm' in COUCHES:
        m = bpy.data.materials.new('mist'); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); cd = t.nodes.new('ShaderNodeCameraData'); mr = t.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value = 20; mr.inputs[2].default_value = 480
        em = t.nodes.new('ShaderNodeEmission'); out = t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(cd.outputs['View Distance'], mr.inputs[0]); t.links.new(mr.outputs[0], em.inputs[0]); t.links.new(em.outputs[0], out.inputs[0])
        sc.view_layers[0].material_override = m; sc.cycles.samples = 4; sc.cycles.use_denoising = False; sc.view_settings.view_transform = 'Raw'; rendu('brume')
print('FINI')
