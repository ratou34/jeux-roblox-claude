# 🎬 Dessine avec Blender les scènes 3D enregistrées par tests/partie_complete.luau (armes, coffres, arène)
#   python tests/rendu_scene.py -- ecrans.json dossier scenes|vignettes nom1,nom2…|* [i/n]
# Ce n'est pas le rendu de Roblox (pas de particules ni de halo) : c'est pour vérifier les formes et le cadrage.
import bpy, json, math, sys, os, bmesh
from mathutils import Matrix, Vector
A = sys.argv[sys.argv.index('--') + 1:]
D = json.load(open(A[0]))[A[2]]; sortie = os.path.join(A[1], '3d'); os.makedirs(sortie, exist_ok=True)
noms = sorted(D) if A[3] == '*' else A[3].split(',')
if len(A) > 4: i, n = map(int, A[4].split('/')); noms = noms[i::n]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender', 'export')
P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))); PI = P.inverted()
FICH = {'131997475455045': 'HookshotSkins8', '113820136195327': 'HookshotDecors2', '130301752526858': 'HookshotSkins6', '107990179184664': 'HookshotSkins7', '73733176316301': 'HookshotArmes', '76772061929357': 'HookshotSkins2', '89293941951365': 'HookshotSkins3', '125704890052906': 'HookshotSkins4', '2': 'HookshotSkins2', '3': 'HookshotSkins3', '4': 'HookshotSkins4', '5': 'HookshotSkins5', '6': 'HookshotSkins6', '7': 'HookshotSkins7', '78193664100579': 'HookshotSkins5', '101567248128422': 'HookshotDecors'}
besoin = {str(int(q['asset'])) for k in noms for q in (D[k]['parts'] or []) if q.get('asset')}
besoin |= {f for f in FICH if len(f) > 1 and any(q.get('sa', '') and q['sa'].startswith('Skin_') for k in noms for q in (D[k]['parts'] or []))}
MESH, MATS = {}, {}
for f in besoin:
    av = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ici}/{FICH[f]}.glb')
    for o in set(bpy.data.objects) - av:
        if o.type == 'MESH':
            me = o.data; v = [PI @ x.co for x in me.vertices]
            mi = Vector([min(x[k] for x in v) for k in range(3)]); ma = Vector([max(x[k] for x in v) for k in range(3)])
            MESH[o.name] = (me, (mi + ma) / 2, ma - mi); MATS[o.name] = me.materials[0] if me.materials else None
        bpy.data.objects.remove(o)
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get('RENDU_FINESSE', 10)); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.cycles.transparent_max_bounces = 40
sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; fond = w.node_tree.nodes['Background']
def mesh(n, f):
    m = bpy.data.meshes.new(n); bm = bmesh.new(); f(bm); bm.to_mesh(m); bm.free(); return m
cube = mesh('c', lambda bm: bmesh.ops.create_cube(bm, size=1)); sph = mesh('s', lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=.5))
def cyl(bm): bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=.5, radius2=.5, depth=1); bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, 'Y'))
cy = mesh('y', cyl)
def wed(bm):
    v = [bm.verts.new(p) for p in ((-.5, -.5, -.5), (.5, -.5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5))]
    for f in ((0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)): bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
we = mesh('w', wed); mats = {}
def mat(c, a, m):
    k = (tuple(round(x, 2) for x in c), round(a, 1), m)
    if k in mats: return mats[k]
    M = bpy.data.materials.new('m'); M.use_nodes = True; p = M.node_tree.nodes['Principled BSDF']; lin = (*[x ** 2.2 for x in c], 1)
    p.inputs['Base Color'].default_value = lin; p.inputs['Roughness'].default_value = {'Metal': .35, 'DiamondPlate': .4, 'Glass': .1, 'SmoothPlastic': .5, 'Foil': .25}.get(m, .8)
    if m in ('Metal', 'DiamondPlate', 'CorrodedMetal', 'Foil'): p.inputs['Metallic'].default_value = .6
    if m == 'Neon': p.inputs['Emission Color'].default_value = lin; p.inputs['Emission Strength'].default_value = 2
    p.inputs['Alpha'].default_value = .3 if m == 'ForceField' else 1 - a; mats[k] = M; return M
def portee(l, R): # comme Roblox : la lumière baisse doucement jusqu'à la portée, sans exploser de près
    l.use_nodes = True; t = l.node_tree; e = t.nodes['Emission']; f = t.nodes.new('ShaderNodeLightFalloff'); f.inputs[0].default_value = 1; r = t.nodes.new('ShaderNodeLightPath')
    a = t.nodes.new('ShaderNodeMath'); a.operation = 'DIVIDE'; a.inputs[1].default_value = R; b = t.nodes.new('ShaderNodeMath'); b.operation = 'SUBTRACT'; b.use_clamp = True; b.inputs[0].default_value = 1
    c = t.nodes.new('ShaderNodeMath'); c.operation = 'POWER'; c.inputs[1].default_value = 1.6; m = t.nodes.new('ShaderNodeMath'); m.operation = 'MULTIPLY'; k = t.links.new
    k(r.outputs['Ray Length'], a.inputs[0]); k(a.outputs[0], b.inputs[1]); k(b.outputs[0], c.inputs[0]); k(c.outputs[0], m.inputs[0]); k(f.outputs['Constant'], m.inputs[1]); k(m.outputs[0], e.inputs['Strength'])
def cadre(c): x, y, z, *r = c; return Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1)))
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); cam.data.clip_start = .05; cam.data.clip_end = 5000; cam.data.sensor_fit = 'VERTICAL'
par = {}
for nom in noms:
    d = D[nom]; vig = A[2] == 'vignettes'
    for o in list(sc.objects): 
        if o is not cam: bpy.data.objects.remove(o)
    if cam.name not in sc.objects: sc.collection.objects.link(cam)
    sc.camera = cam; C = cadre(d['cam']['cf']); cam.matrix_world = P @ C; cam.data.angle_y = math.radians(d['cam']['fov']); cam.data.angle = math.radians(d['cam']['fov'])
    # les lumières les plus proches seulement : une carte en a 200, le rendu prendrait dix minutes
    lums = sorted((q for q in d['parts'] or [] if q['t'] == 'L'), key=lambda q: sum((q['c'][i] - d['cam']['cf'][i]) ** 2 for i in range(3)))[int(os.environ.get('RENDU_LUMIERES', 12)):]
    loin = {id(q) for q in lums}
    for q in d['parts'] or []:
        if id(q) in loin: continue
        if q['t'] == 'L':
            if q['s'][1] <= 0 or vig: continue
            l = bpy.data.lights.new('l', 'POINT'); l.color = q['r']; l.energy = q['s'][1] * 11; portee(l, q['s'][0]); l.shadow_soft_size = .4
            o = bpy.data.objects.new('l', l); o.visible_camera = False; o.visible_glossy = False; sc.collection.objects.link(o); o.location = P @ Vector(q['c']); continue
        if q['t'] == 'S': # une ombre au sol (Beam) : un dégradé noir, du mur vers le vide
            if 'S' not in mats:
                m = bpy.data.materials.new('S'); m.use_nodes = True; n = m.node_tree; p = n.nodes['Principled BSDF']; p.inputs['Base Color'].default_value = (0, 0, 0, 1); p.inputs['Specular IOR Level'].default_value = 0; p.inputs['Roughness'].default_value = 1
                u = n.nodes.new('ShaderNodeUVMap'); s = n.nodes.new('ShaderNodeSeparateXYZ'); g = n.nodes.new('ShaderNodeValToRGB'); e = g.color_ramp.elements; e[0].color = (.58,) * 3 + (1,); e[1].color = (0, 0, 0, 1); z = e.new(.35); z.color = (.28,) * 3 + (1,)
                n.links.new(u.outputs[0], s.inputs[0]); n.links.new(s.outputs[0], g.inputs[0]); n.links.new(g.outputs[0], p.inputs['Alpha']); mats['S'] = m
            me = bpy.data.meshes.new('S'); me.from_pydata([P @ Vector(v) for v in q['q']], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new(name='UVMap')
            for i, v in enumerate(((0, 0), (0, 1), (1, 1), (1, 0))): uv.data[i].uv = v
            me.materials.append(mats['S']); o = bpy.data.objects.new('S', me); o.visible_shadow = False; sc.collection.objects.link(o); continue
        if q['t'] == 'F': # un faisceau du ciel : il s'ajoute à ce qu'il y a derrière, sans rien cacher
            m = bpy.data.materials.new('F'); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); N = n.nodes.new
            u = N('ShaderNodeUVMap'); s = N('ShaderNodeSeparateXYZ'); g = N('ShaderNodeValToRGB'); g2 = N('ShaderNodeValToRGB'); em = N('ShaderNodeEmission'); tr = N('ShaderNodeBsdfTransparent'); ad = N('ShaderNodeAddShader'); so = N('ShaderNodeOutputMaterial')
            e = g.color_ramp.elements
            for i, (x, v) in enumerate(q['deg']): z = e[i] if i < 2 else e.new(x); z.position = x; z.color = (v, v, v, 1)
            e = g2.color_ramp.elements; e[0].color = (*[x ** 2.2 for x in q['r']], 1); e[1].color = (*[x ** 2.2 for x in q['r2']], 1)
            k = n.links.new; k(u.outputs[0], s.inputs[0]); k(s.outputs[0], g.inputs[0]); k(s.outputs[0], g2.inputs[0]); k(g2.outputs[0], em.inputs['Color']); k(g.outputs[0], em.inputs['Strength'])
            k(em.outputs[0], ad.inputs[0]); k(tr.outputs[0], ad.inputs[1]); k(ad.outputs[0], so.inputs['Surface'])
            me = bpy.data.meshes.new('F'); me.from_pydata([P @ Vector(v) for v in q['q']], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new(name='UVMap')
            for i, v in enumerate(((0, 0), (0, 1), (1, 1), (1, 0))): uv.data[i].uv = v
            me.materials.append(m); o = bpy.data.objects.new('F', me); o.visible_shadow = False; o.visible_diffuse = False; o.visible_glossy = False; sc.collection.objects.link(o); continue
        M = cadre(q['c'])
        if q.get('mesh') in MESH or (q.get('mesh') and q['mesh'].replace('.', '_') in MESH):
            me, ce, ta = MESH[q['mesh']]
            m = MATS.get(q.get('sa')) or mat(q['r'], q['a'], q['m'])
            k = (q['mesh'], m.name)
            if k not in par: x = me.copy(); x.materials.clear(); x.materials.append(m); par[k] = x
            o = bpy.data.objects.new('p', par[k]); e = [q['s'][i] / max(ta[i], 1e-5) for i in range(3)]
            o.matrix_world = P @ M @ Matrix.Diagonal((*e, 1)) @ Matrix.Translation(-ce) @ PI
        else:
            b = sph if q['t'] == 'Ball' else cy if q['t'] == 'Cylinder' else we if q['t'] == 'W' else cube
            m = mat(q['r'], q['a'], q['m']); k = (b.name, m.name)
            if k not in par: x = b.copy(); x.materials.clear(); x.materials.append(m); par[k] = x
            o = bpy.data.objects.new('p', par[k]); o.matrix_world = P @ M @ Matrix.Diagonal((*q['s'], 1))
        sc.collection.objects.link(o)
    fond.inputs[0].default_value = (.5, .55, .7, 1) if vig else (.05, .06, .11, 1); fond.inputs[1].default_value = .9 * float(os.environ.get('RENDU_CIEL', 1))
    l = bpy.data.lights.new('soleil', 'SUN'); l.energy = 2.5 if vig else 1.2 * float(os.environ.get('RENDU_SOLEIL', 1)); o = bpy.data.objects.new('soleil', l); sc.collection.objects.link(o)
    o.matrix_world = cam.matrix_world @ Matrix.Rotation(math.radians(-35), 4, 'X') @ Matrix.Rotation(math.radians(25), 4, 'Y')
    sc.render.film_transparent = vig
    sc.render.resolution_x, sc.render.resolution_y = ((300, 150) if nom.startswith('Icone') else (680, 290) if nom.startswith(('Heros', 'Testeur')) else (900, 570) if os.environ.get('RENDU_GRAND') else (300, 190)) if vig else ((640, 360) if os.environ.get('RENDU_PETIT') else (1200, 675))
    if vig: cam.data.angle = 2 * math.atan(math.tan(math.radians(d['cam']['fov']) / 2))
    if os.environ.get('RENDU_TAILLE'): sc.render.resolution_x, sc.render.resolution_y = map(int, os.environ['RENDU_TAILLE'].split('x')) # « 1000x640 »
    sc.render.filepath = f"{sortie}/{'v' if vig else 's'}_{nom}.png"; bpy.ops.render.render(write_still=True)
print('OK', len(noms))
