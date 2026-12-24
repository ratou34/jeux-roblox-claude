# vidéo du coffre : 0-207 le coffre du rituel tremble puis s'ouvre, 208-363 le skin tourne
exec(open(__file__.replace('coffre.py', 'moteur.py')).read()); import bpy
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.collection.children.link(bpy.data.collections.new('Ville')); bpy.data.collections['Ville'].objects.link(bpy.data.objects.new('rien', None)); bpy.ops.wm.save_as_mainfile(filepath=S0+'/film2/vide.blend'); charger(S0+'/film2/vide.blend'); OUT = S0+'/film2/coffre'; D, F = int(os.environ.get('D', 0)), int(os.environ.get('F', 364))
PP = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))); cu, cw = bpy.data.collections.new('Cuve'), bpy.data.collections.new('Couvercle'); sc.collection.children.link(cu); sc.collection.children.link(cw); ms = {}; NEO = []
def forme(t):
    m = bpy.data.meshes.new(t); bm = bmesh.new()
    if t == 'Ball': bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=.5)
    elif t == 'Cylinder': bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=.5, radius2=.5, depth=1); bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi/2, 3, 'Y'))
    elif t == 'W':
        v = [bm.verts.new(p) for p in ((-.5, -.5, -.5), (.5, -.5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5))]
        for f in ((0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)): bm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    else: bmesh.ops.create_cube(bm, size=1)
    bm.to_mesh(m); bm.free(); return m
FO = {t: forme(t) for t in ('Ball', 'Cylinder', 'W', 'Block')}
for q in json.load(open(S0+'/film2/coffre.json')):
    kk = (*[round(x, 3) for x in q['r']], q['m'])
    if kk not in ms:
        ms[kk] = M('p', [x*255 for x in q['r']], .35 if q['m'] == 'Metal' else .6, .6 if q['m'] == 'Metal' else 0, 4 if q['m'] == 'Neon' else 0)
        if q['m'] == 'Neon': NEO.append(ms[kk])
    x, y, z, *r = q['c']; me = FO.get(q['t'], FO['Block']).copy(); me.materials.append(ms[kk]); o = bpy.data.objects.new('p', me); (cw if q['n'] == 'Couvercle' else cu).objects.link(o); o.matrix_world = PP @ Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1))) @ Matrix.Diagonal((*q['s'], 1))
    if q['t'] in ('Ball', 'Cylinder'): o.modifiers.new('n', 'EDGE_SPLIT'); [setattr(f, 'use_smooth', True) for f in me.polygons]
CO = attache(cu, 'coffre'); CV = attache(cw, 'couvercle'); H_ = T((0, 1.05, 1.35))
sol = bpy.data.collections.new('Sol'); sc.collection.children.link(sol); boite(sol, T((0, 0, -.5)), (60, 60, 1), M('dalle', (34, 18, 30), .32, .2), .02); rune = M('rune', (255, 26, 30), em=5)
def anneau(r, e, z=.02):
    bm = bmesh.new(); n = 96; v = [[bm.verts.new((math.cos(a*2*math.pi/n)*q, math.sin(a*2*math.pi/n)*q, z)) for q in (r-e, r+e)] for a in range(n)]
    for a in range(n): bm.faces.new((v[a][0], v[a][1], v[(a+1) % n][1], v[(a+1) % n][0]))
    me = bpy.data.meshes.new('a'); bm.to_mesh(me); bm.free(); me.materials.append(rune); o = bpy.data.objects.new('a', me); sol.objects.link(o)
for r, e in ((2.7, .035), (3.05, .02), (4.3, .05), (4.6, .02)): anneau(r, e)
for a in range(5): p, q = [V((math.cos(w), math.sin(w), .02))*4.28 for w in (math.pi/2+a*2*math.pi/5, math.pi/2+(a+2)*2*math.pi/5)]; boite(sol, repere((p+q)/2, p-q, V((0, 0, 1))), (.05, .01, (p-q).length), rune, .003)
for a in range(20): boite(sol, Matrix.Rotation(a*math.pi/10, 4, 'Z') @ T((3.66, 0, .01)) @ Matrix.Rotation(a*2.1, 4, 'Z'), (.42 if a % 2 else .16, .05, .02), rune, .003); boite(sol, Matrix.Rotation(a*math.pi/10, 4, 'Z') @ T((3.66, .1, .01)) @ Matrix.Rotation(a*3.7, 4, 'Z'), (.34, .05, .02), rune, .003)
for a in range(6):  # bougies
    w = a*math.pi/3+.5; p = V((math.cos(w), math.sin(w), 0))*5.2; boite(sol, T(p+V((0, 0, .45))), (.3, .3, .9), M('cire', (216, 200, 180), .6), .12); boite(sol, T(p+V((0, 0, 1.07))), (.11, .11, .26), M('flamme', (255, 150, 50), em=16), .05); l = bpy.data.lights.new('l', 'POINT'); l.energy = 45; l.color = (1, .5, .2); l.shadow_soft_size = .2; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.location = p+V((0, 0, 1.4))
gu, _ = arme('Pulsar', 'Infernal', 'HookshotSkins5', (255, 34, 4), (255, 50, 30), V((0, 0, 0)), V((1, 0, 0)), V((0, 0, 1)), 1.0); gun = attache(gu, 'gun')
zone((-5, -9, 8), 700, 4, (1, .86, .8), (0, 0, 1)); zone((7, 3, 6), 1300, 3, (1, .2, .25), (0, 0, 1)); zone((-7, 5, 5), 900, 3, (.5, .25, 1), (0, 0, 1)); hal, _ = zone((-3, -7, 7), 0, 3, (1, .95, .9), (0, 0, 4)); inte = bpy.data.lights.new('i', 'POINT'); inte.color = (1, .22, .12); inn = bpy.data.objects.new('i', inte); sc.collection.objects.link(inn); inn.location = (0, 0, 1.3)
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; f = w.node_tree.nodes['Background']; f.inputs[0].default_value = (.10, .03, .07, 1); f.inputs[1].default_value = .8
br = eclats((0, 0, 1.8), ((255, 60, 30), (255, 190, 80), (255, 30, 90), (255, 255, 230)), 240, 9, .8, .62, (0, 0, 5)); coups = [13*i for i in range(0, 13)]
for k in images(OUT, D, F):
    # quatre temps calmes, quatre temps nerveux, le coffre s'ouvre à 156
    fo = .35+.65*min(k/150, 1); d = max([math.exp(-(k-q)/4)*(k >= q) for q in coups]) if k < 156 else 0; u = min(max((k-156)/20, 0), 1); ou = 1-(1-u)**3*math.cos(u*4) if u else .05*d*fo
    sec = Matrix.Rotation(math.radians(3.2*fo*d*math.sin(k*2.4)), 4, 'Y') @ Matrix.Rotation(math.radians(2.0*fo*d*math.cos(k*1.9)), 4, 'X'); C0 = T((0, 0, .22*fo*d*abs(math.sin(k*.9)))) @ sec @ Matrix.Scale(1.18, 4); CO.matrix_world = C0; CV.matrix_world = C0 @ H_ @ Matrix.Rotation(math.radians(-112*ou), 4, 'X') @ H_.inverted()
    for m in NEO: m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 3+7*d*fo+6*(k >= 156)
    rune.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 2+5*d*fo+5*(k >= 156); inte.energy = 60*d*fo+(900*math.exp(-(k-156)/40)+260 if k >= 156 else 0); br((k-158)/IPS)
    mo = doux((k-164)/40); cacher(gu.objects, k < 160); tour = (k-208)/156; an = math.radians(-35+80*tour) if k >= 208 else math.radians(-35-420*(1-doux((k-160)/48))); po = V((0, -.2, 1.0+3.9*mo+.08*math.sin(k*.09))); gun.matrix_world = T(po) @ Matrix.Rotation(an, 4, 'Z') @ Matrix.Rotation(math.radians(-14), 4, 'Y') @ Matrix.Scale(.35+.80*mo, 4) @ T((.6, 0, 0)); hal.data.energy = 1500*mo
    if k < 156: g = k/156; a = math.radians(-24+30*g); di = 11.4-2.6*g; cam = V((math.sin(a)*di, -math.cos(a)*di, 4.0-.5*g)); vi = V((0, 0, 2.3-.4*g)); fl = 26
    elif k < 208: g = doux((k-156)/46); a = math.radians(6-10*g); di = 8.8+1.4*g; cam = V((math.sin(a)*di, -math.cos(a)*di, 3.5+.2*g)); vi = V((0, 0, 1.9+2.0*g)); fl = 26-2*g
    else: a = math.radians(-4-26*tour); di = 10.2-1.7*tour; cam = V((math.sin(a)*di, -math.cos(a)*di, 3.7+1.0*tour)); vi = V((0, 0, 3.9+.95*tour)); fl = 24+1.5*tour
    c.matrix_world = T(cam) @ (vi-cam).to_track_quat('-Z', 'Y').to_matrix().to_4x4() @ Matrix.Rotation(math.radians(d*fo*.8*math.sin(k*1.7)), 4, 'Z'); c.data.lens = fl; rendre(OUT, k, coffre=V((0, 0, 1.6)), arme=po, d=d*fo)
print('FINI')
