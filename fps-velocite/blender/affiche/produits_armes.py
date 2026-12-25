# rend une arme par rareté, fond transparent :  python armes.py -- <export> <dossier> <taille> <finesse>
import bpy, math, re, sys, os, glob
from mathutils import Matrix, Vector as V
X, OUT, T, F = sys.argv[-4:]; T, F = int(T), int(F)
LISTE = [('Commun','Eventail','Desert'),('Rare','Pulsar','Carbone'),('Epique','Pulsar','Circuit'),('Legendaire','Pulsar','Or'),('Mythique','Eventail','Dragon'),('Ultime','Pulsar','Frostbite'),
  ('Pass','Pulsar','Givre'),('Depart','Pulsar','Neon'),('Sakura1','Pulsar','Sakura'),('Sakura2','Aiguille','Sakura'),('Phoenix1','Pulsar','Phoenix'),('Phoenix2','Aiguille','Phoenix')]
if os.environ.get('SEULS'): LISTE = [l for l in LISTE if l[0] in os.environ['SEULS'].split(',')]  # SEULS=Pass,Depart : seulement celles-là
FICHE = open(os.path.join(X, '..', '..', 'src', 'shared', 'Armes3D.luau'), encoding='utf-8').read()
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; gar = {}
for f in ['HookshotArmes']+[f'HookshotSkins{i}' for i in range(2, 9)]:
    av = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{X}/{f}.glb')
    for o in set(bpy.data.objects)-av:
        n = o.name.split('.')[0]
        bon = o.type == 'MESH' and ((f == 'HookshotArmes' and re.match('(%s)_' % '|'.join({a for _, a, _ in LISTE}), n)) or any(n.endswith(f'_{a}_{s}') for _, a, s in LISTE))
        if bon and n not in gar:
            o.matrix_world = o.matrix_world.to_3x3().to_4x4(); m = o.matrix_world.copy(); o.parent = None; o.matrix_world = m; gar[n] = o; o.hide_render = True
        else: bpy.data.objects.remove(o)
def lum(nom, c, e, a=1):
    m = bpy.data.materials.new(nom); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; c = (*[(v/255)**2.2 for v in c], 1); b.inputs['Base Color'].default_value = c; b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = e; b.inputs['Alpha'].default_value = a; return m
def coul(s, k): return [int(v) for v in re.search(k+r' = Color3.fromRGB\((\d+), (\d+), (\d+)\)', FICHE.split(f'id = "{s}"')[1]).groups()]
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 102
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; w.node_tree.nodes['Background'].inputs[0].default_value = (.35, .37, .5, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
sc.render.engine = 'CYCLES'; sc.cycles.samples = F; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = sc.render.resolution_y = T; sc.render.image_settings.color_mode = 'RGBA'
def lampe(p, c, e, t, col):
    l = bpy.data.lights.new('l', 'AREA'); l.energy, l.size, l.color = e, t, col; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.location = p; o.rotation_euler = (V(c)-V(p)).to_track_quat('-Z', 'Y').to_euler(); o.visible_camera = False; return o
for rar, a, s in LISTE:
    peau = gar[f'Skin_{a}_{s}'].data.materials[0]; L, G = lum('n', coul(s, 'neon'), 2), lum('v', coul(s, 'verre'), .3, .75); vus = []
    for n, o in gar.items():
        o.hide_render = True
        if n+'Large' in gar: continue
        if n.startswith(a+'_'): m = peau if '_Corps' in n else L if '_Lumieres' in n else G
        elif n.startswith('Orne') and n.endswith(f'_{a}_{s}'): m = L if n.startswith('OrneLum') else G if n.startswith('OrneVerre') else None
        else: continue
        if m: o.data.materials.clear(); o.data.materials.append(m)
        o.location = (0, 0, 0); o.hide_render = False; vus.append(o)
    bpy.context.view_layer.update(); pts = [o.matrix_world @ V(k) for o in vus for k in o.bound_box]; c = V([(max(p[k] for p in pts)+min(p[k] for p in pts))/2 for k in range(3)])
    print(rar, len(vus))
    d = V((1, .38, .16)).normalized(); cam.location = c+d*(14.6 if a == 'Aiguille' else 11.2); q = (c-cam.location).to_track_quat('-Z', 'Y').to_matrix().to_4x4(); cam.matrix_world = Matrix.Translation(cam.location) @ q @ Matrix.Rotation(math.radians(-30), 4, 'Z')
    n = [v/255 for v in coul(s, 'neon')]; ls = [lampe(c+V((5, 2, 4)), c, 700, 3, (1, .95, .9)), lampe(c+V((3, 5, -1)), c, 260, 3, (.7, .8, 1)), lampe(c+V((-3, -3, 4)), c, 800, 2, tuple(.35+.65*v for v in n)), lampe(c+V((-2, 4, -4)), c, 500, 2, (.8, .4, 1))]
    sc.render.filepath = f'{OUT}/a_{rar}.png'; bpy.ops.render.render(write_still=True)
    for l in ls: bpy.data.objects.remove(l)
