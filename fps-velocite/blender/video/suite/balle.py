# vidéo du 1V1 : 0-51 la balle au ralenti, 52-116 l'élimination
exec(open(__file__.replace('balle.py', 'moteur.py')).read()); charger(S0+'/film/maps/Terrasse.blend'); OUT = S0+'/film2/balle'; D, F = int(os.environ.get('D', 0)), int(os.environ.get('F', 117))
E0 = V((-25, 40, 18.1)); P0 = V((-14, -32, 32.8)); TETE = E0+V((0, 0, 1.6)); CAM = (V((-16.5, 27, 21)), V((-13, 30, 25)))
if os.environ.get('VERIF'): libre(chemin([(0, tuple(P0+(TETE-P0)*.04), tuple(TETE), 0, 20), (1.7, tuple(P0+(TETE-P0)*.93), tuple(TETE), 0, 20)]), 0, 52, [('cam1', CAM[0], E0), ('cam2', CAM[1], E0)]); sys.exit()
lumieres([(-14, -20, 25), E0], 22); en = ennemi(E0, P0, ('Pulsar', 'Neon', 'HookshotArmes')); px = eclats(E0, n=260, pesanteur=1.2)
for p, e, col in ((E0+V((7, -12, 11)), 2200, (1, .93, .85)), (E0+V((8, 6, 7)), 3000, (1, .35, .3)), (E0+V((-6, -4, 6)), 2000, (.3, .7, 1))): zone(p, e, 4, col, E0)
# la balle
ba = bpy.data.collections.new('Balle'); sc.collection.children.link(ba); orb = M('laiton', (255, 190, 90), .2, .9); lue = M('traine', (120, 220, 255), em=9)
def cone(r1, r2, l, y, mat):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=r1, radius2=r2, depth=l); me = bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for f in me.polygons: f.use_smooth = len(f.vertices) == 4
    o = bpy.data.objects.new('b', me); o.matrix_world = T((0, y, 0)) @ Matrix.Rotation(-math.pi/2, 4, 'X'); ba.objects.link(o)
cone(.10, .10, .34, 0, orb); cone(.10, .055, .16, .25, orb); cone(.055, .008, .12, .39, orb); cone(.104, .104, .035, -.05, M('bague', (60, 40, 30), .4, .6)); cone(.002, .02, 1.7, -1.03, lue); balle = attache(ba, 'balle'); bl, _ = zone((0, 0, 0), 60, 1.2, (1, .95, .9)); bl2, _ = zone((0, 0, 0), 60, 1.2, (.3, .7, 1))
dep = P0+(TETE-P0).normalized()*3; LONG = (TETE-dep).length; dirr = (TETE-dep).normalized(); cote = dirr.cross(V((0, 0, 1))).normalized(); hz = cote.cross(dirr)
for k in images(OUT, D, F):
    Bb = k < 52; cacher(ba.objects, not Bb); bl.hide_render = bl2.hide_render = not Bb; cacher(en, not Bb); px((k-52)/IPS*.7); pts = {}
    if Bb:
        u = k/52; s = .04+.90*(u*.55+.45*u**2.2); p = dep+dirr*LONG*s; balle.matrix_world = T(p) @ dirr.to_track_quat('Y', 'Z').to_matrix().to_4x4() @ Matrix.Rotation(k*.55, 4, 'Y') @ Matrix.Scale(1.15, 4)
        an = 1.15-1.05*doux(u*1.15); cam = p+(cote*math.sin(an)*1.5-dirr*(math.cos(an)*1.9+.35))+hz*(.42+.12*u); c.location = cam; c.rotation_mode = 'QUATERNION'; vi = p+dirr*(.25+2.2*u); c.matrix_world = T(cam) @ (vi-cam).to_track_quat('-Z', 'Y').to_matrix().to_4x4() @ Matrix.Rotation(math.radians(8*(1-u)), 4, 'Z'); c.data.lens = 22+6*u
        for o, w in ((bl, cote*1.6+hz*1.2-dirr*.6), (bl2, -cote*1.8-hz*.4)): o.location = p+w; o.rotation_euler = (-w).to_track_quat('-Z', 'Y').to_euler()
        pts = dict(balle=p, ennemi=E0+V((0, 0, .2)), tete=TETE)
    else:
        u = (k-52)/65; cam = CAM[0].lerp(CAM[1], doux(u)); vi = E0+V((0, 0, .8)); c.matrix_world = T(cam) @ (vi-cam).to_track_quat('-Z', 'Y').to_matrix().to_4x4() @ Matrix.Rotation(math.radians(-5+7*u), 4, 'Z'); c.data.lens = 23-2*u; pts = dict(ennemi=E0+V((0, 0, .4)))
    rendre(OUT, k, **pts)
print('FINI')
