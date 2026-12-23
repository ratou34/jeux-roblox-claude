# construit la ville néon du jeu (vraies pièces, vraies positions) et l'enregistre
import bpy, json, math, sys
from mathutils import Matrix, Vector
S, X = sys.argv[-2], sys.argv[-1]
D = json.load(open(f'{S}/decor_Neon.json'))
P = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1))); PI = P.inverted()
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
MESH = {}
for f in ('HookshotDecors', 'HookshotDecors2'):
    av = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{X}/{f}.glb')
    for o in set(bpy.data.objects) - av:
        if o.type == 'MESH' and o.name not in MESH:
            v = [PI @ x.co for x in o.data.vertices]
            mi = Vector([min(x[k] for x in v) for k in range(3)]); ma = Vector([max(x[k] for x in v) for k in range(3)])
            MESH[o.name] = (o.data, (mi+ma)/2, ma-mi)
        bpy.data.objects.remove(o)
mats = {}
def mat(c, a, m):
    k = (tuple(round(x,2) for x in c), round(a,1), m)
    if k in mats: return mats[k]
    M = bpy.data.materials.new('m'); M.use_nodes = True; p = M.node_tree.nodes['Principled BSDF']; lin = (*[x**2.2 for x in c], 1)
    p.inputs['Base Color'].default_value = lin; p.inputs['Roughness'].default_value = .25 if m in ('Glass','SmoothPlastic') else .5
    if m == 'Neon': p.inputs['Emission Color'].default_value = lin; p.inputs['Emission Strength'].default_value = 2.6
    p.inputs['Alpha'].default_value = 1-a; mats[k] = M; return M
import bmesh
def mesh(n, f):
    m = bpy.data.meshes.new(n); bm = bmesh.new(); f(bm); bm.to_mesh(m); bm.free(); return m
cube = mesh('c', lambda b: bmesh.ops.create_cube(b, size=1)); sph = mesh('s', lambda b: bmesh.ops.create_uvsphere(b, u_segments=24, v_segments=16, radius=.5))
def cyl(b): bmesh.ops.create_cone(b, cap_ends=True, segments=28, radius1=.5, radius2=.5, depth=1); bmesh.ops.rotate(b, verts=b.verts, matrix=Matrix.Rotation(math.pi/2,3,'Y'))
cy = mesh('y', cyl); par = {}; n = 0
col = bpy.data.collections.new('Ville'); sc.collection.children.link(col); inconnus = set()
for q in D['parts']:
    if q['a'] >= .98: continue
    x, y, z, *r = q['c']; M = Matrix(((r[0],r[1],r[2],x),(r[3],r[4],r[5],y),(r[6],r[7],r[8],z),(0,0,0,1)))
    if q['n'] in MESH:
        me, ce, ta = MESH[q['n']]; corps = q['n'].endswith('Corps')
        k = (q['n'], None if corps else mat(q['r'], q['a'], q['m']).name)
        if k not in par:
            m2 = me.copy()
            if not corps: m2.materials.clear(); m2.materials.append(mat(q['r'], q['a'], q['m']))
            par[k] = m2
        o = bpy.data.objects.new('p', par[k]); o.matrix_world = P @ M @ Matrix.Diagonal((*[q['s'][i]/max(ta[i],1e-5) for i in range(3)],1)) @ Matrix.Translation(-ce) @ PI
    else:
        if q['t'] == 'M': inconnus.add(q['n']); 
        b = sph if q['t']=='Ball' else cy if q['t']=='Cylinder' else cube
        m = mat(q['r'], q['a'], q['m']); k = (b.name, m.name)
        if k not in par: c2 = b.copy(); c2.materials.clear(); c2.materials.append(m); par[k] = c2
        o = bpy.data.objects.new('p', par[k]); o.matrix_world = P @ M @ Matrix.Diagonal((*q['s'],1))
    o['nom_piece'] = q['n']; col.objects.link(o); n += 1
sc['lums'] = json.dumps(D['lumieres'])
print('pieces', n, 'inconnus', inconnus)
b = [P @ Vector(q['c'][:3]) for q in D['parts']]; print('etendue', [(round(min(v[i] for v in b)), round(max(v[i] for v in b))) for i in range(3)])
bpy.ops.wm.save_as_mainfile(filepath=f'{S}/aff/ville.blend')
