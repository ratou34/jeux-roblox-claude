# 🖼️ Planche des décors 3D d'une carte :  python tests/rendu_decors.py -- Neon sortie.png [modele1,modele2…] [colonnes]
import bpy, json, math, os, sys
from mathutils import Matrix, Vector
A = sys.argv[sys.argv.index('--') + 1:]; D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender', 'export', 'decors')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{D}/{A[0]}.glb'); man = json.load(open(f'{D}/{A[0]}.json'))
noms = [n for n in man if len(A) < 3 or A[2] == '*' or n in A[2].split(',')]; col = int(A[3]) if len(A) > 3 else math.ceil(math.sqrt(len(noms) * 1.6))
COUL = {'NeonA': (1, .1, .55), 'NeonB': (.02, .75, 1), 'NeonC': (.42, .34, .55), 'Verre': (.3, .5, .7)}
if A[0] == 'Forge': COUL.update(NeonA=(1, .22, .02), NeonB=(1, .06, .02), NeonC=(1, .55, .12))
if A[0] == 'Temple': COUL.update(NeonA=(.05, .9, .5), NeonB=(1, .6, .15), NeonC=(.9, .3, .5))
if A[0] == 'Orbite': COUL.update(NeonA=(.08, .5, 1), NeonB=(1, .35, .05), NeonC=(.8, .9, 1))
if A[0] in ('Navire', 'Glacier'): COUL.update(NeonA=(1, .3, .04), NeonB=(.1, .7, 1), NeonC=(1, .8, .5))
if A[0] == 'Toits': COUL.update(NeonA=(1, .3, .08), NeonB=(.05, .8, .75), NeonC=(1, .72, .4))
sc = bpy.context.scene; objs = {o.name: o for o in sc.objects}; C = 10.0
for o in list(sc.objects): o.hide_render = True
for i, n in enumerate(noms):
    d = man[n]; e = 7.6 / max(d['taille']); cx, cy = (i % col) * C, -(i // col) * C; ce = Vector(d['centre'])
    R = Matrix.Rotation(math.radians(24), 4, 'X') @ Matrix.Rotation(math.radians(-32), 4, 'Y')  # vue de trois quarts, dans le repère Roblox
    for z in d['pieces']:
        o = objs[f'D_{n}_{z}']; o.hide_render = False
        P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        o.matrix_world = Matrix.Translation((cx, 0, cy)) @ P @ R @ Matrix.Scale(e, 4) @ Matrix.Translation(-ce) @ P.inverted()
        if z in COUL:
            m = o.data.materials[0]; m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*COUL[z], 1)
            if z == 'Verre': b.inputs['Alpha'].default_value = .4; b.inputs['Roughness'].default_value = .1
            else: b.inputs['Emission Color'].default_value = (*COUL[z], 1); b.inputs['Emission Strength'].default_value = 1.2
lig = math.ceil(len(noms) / col); L, H = col * C, lig * C
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(L, H); cam.location = (L / 2 - C / 2, -60, -H / 2 + C / 2); cam.rotation_euler = (math.pi / 2, 0, 0); sc.camera = cam
def soleil(e, r, c): l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in r]; sc.collection.objects.link(o)
soleil(3.2, (52, 0, 35), (1, .96, .9)); soleil(1.2, (70, 0, -60), (.7, .8, 1))
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; w.node_tree.nodes['Background'].inputs[0].default_value = (.16, .17, .2, 1)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = 1800; sc.render.resolution_y = round(1800 * H / L); sc.render.filepath = A[1]; bpy.ops.render.render(write_still=True); print(noms)
