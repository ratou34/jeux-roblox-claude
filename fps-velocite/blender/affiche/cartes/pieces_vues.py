# 🧩 Les vues 3D des maps dans les menus : pour chaque carte, les pièces du décor qu'on voit vraiment depuis le point de vue choisi.
#   python pieces_vues.py -- vues.json sortie.json Carte nom_de_la_vue rapport(1.56 ou 1) [pièces au maximum]
# `vues.json` vient de vues.luau. Un rayon par pixel (dans Blender, sur les vrais modèles) : une pièce cachée ou minuscule n'est pas gardée.
import bpy, bmesh, json, math, sys, os
from mathutils import Matrix, Vector
A = sys.argv[sys.argv.index('--') + 1:]
vue = json.load(open(A[0]))['scenes'][A[3]]; rapport = float(A[4]); MAX = int(A[5]) if len(A) > 5 else 150
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'export')
P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))); PI = P.inverted()
MESH = {}
for f in ('HookshotDecors', 'HookshotDecors2'):
    av = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ici}/{f}.glb')
    for o in set(bpy.data.objects) - av:
        if o.type == 'MESH':
            v = [PI @ x.co for x in o.data.vertices]
            mi = Vector([min(x[k] for x in v) for k in range(3)]); ma = Vector([max(x[k] for x in v) for k in range(3)]); MESH[o.name] = (o.data, (mi + ma) / 2, ma - mi)
        bpy.data.objects.remove(o)
def forme(nom):
    m = bpy.data.meshes.new(nom); b = bmesh.new()
    if nom == 'Ball': bmesh.ops.create_uvsphere(b, u_segments=20, v_segments=12, radius=.5)
    elif nom == 'Cylinder': bmesh.ops.create_cone(b, cap_ends=True, segments=24, radius1=.5, radius2=.5, depth=1); bmesh.ops.rotate(b, verts=b.verts, matrix=Matrix.Rotation(math.pi / 2, 3, 'Y'))
    elif nom == 'Wedge':
        v = [b.verts.new(p) for p in ((-.5, -.5, -.5), (.5, -.5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5))]
        for f in ((0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)): b.faces.new([v[i] for i in f])
    else: bmesh.ops.create_cube(b, size=1)
    b.to_mesh(m); b.free(); return m
F = {n: forme(n) for n in ('Block', 'Ball', 'Cylinder', 'Wedge')}
def cadre(c): x, y, z, *r = c; return Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1)))
C = cadre(vue['cam']['cf']); CI = C.inverted(); objets = {}
for i, q in enumerate(vue['parts']):
    if q['t'] in 'LSF' or q.get('a', 0) > .8 or (q.get('mesh') and q['mesh'] not in MESH): continue
    M = CI @ cadre(q['c'])
    if q.get('mesh'):
        me, ce, ta = MESH[q['mesh']]; e = [q['s'][k] / max(ta[k], 1e-5) for k in range(3)]
        W = M @ Matrix.Diagonal((*e, 1)) @ Matrix.Translation(-ce) @ PI
    else:
        me = F[{'W': 'Wedge'}.get(q['t'], q['t'] if q['t'] in F else 'Block')]; W = M @ Matrix.Diagonal((*q['s'], 1))
    o = bpy.data.objects.new(f'p{i}', me); o.matrix_world = W; sc.collection.objects.link(o); objets[i] = M
bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
H = 130; L = round(H * rapport); th = math.tan(math.radians(vue['cam']['fov'] / 2)); vus = {}; ciel = 0
for y in range(H):
    for x in range(L):
        d = Vector((((x + .5) / L * 2 - 1) * th * rapport, (1 - (y + .5) / H * 2) * th, -1)).normalized(); p = Vector((0, 0, 0))
        for _ in range(3): # (à travers les vitres)
            ok, loc, _, _, o, _ = sc.ray_cast(dg, p, d)
            if not ok: ciel += 1; break
            i = int(o.name[1:]); vus[i] = vus.get(i, 0) + (3 if vue['parts'][i].get('m') == 'Neon' else 1) # (un néon fin compte plus)
            if vue['parts'][i].get('a', 0) < .2: break
            p = loc + d * .01
ordre = sorted(vus, key=lambda i: -vus[i])[:MAX]; sortie = []
for i in ordre:
    if vus[i] < 4: continue
    q = vue['parts'][i]; M = objets[i]; r = [[M[a][b] for b in range(3)] for a in range(3)]
    sortie.append({'mesh': q.get('mesh'), 't': q['t'], 's': q['s'], 'p': [M[a][3] for a in range(3)], 'r': r, 'c': q['r'], 'm': q['m'], 'a': q.get('a', 0), 'vu': vus[i]})
json.dump({'carte': A[2], 'fov': vue['cam']['fov'], 'pieces': sortie, 'ciel': ciel / H / L, 'haut': [C[1][0], C[1][1], C[1][2]]}, open(A[1], 'w'))
print('OK', A[2], len(vue['parts']), 'pièces,', len(vus), 'visibles,', len(sortie), 'gardées ; couvert :', round(sum(vus[i] for i in ordre) / max(1, sum(vus.values())), 3), 'ciel', round(ciel / H / L, 2))
