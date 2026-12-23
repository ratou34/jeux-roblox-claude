# Dessine les armes avec un skin, à partir des vrais fichiers .glb exportés (la preuve qu'ils sont complets) :
#   python tests/rendu_skin.py -- Infernal HookshotSkins5 dossier [Pulsar,Eventail…] [largeur]
import bpy, math, os, sys
from mathutils import Vector
skin, fichier, sortie, *reste = sys.argv[sys.argv.index('--') + 1:]
armes = reste[0].split(',') if reste else ['Pulsar', 'Eventail', 'Comete', 'Aiguille']
larg = int(reste[1]) if len(reste) > 1 else 1600
ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender', 'export')
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
for f in ('HookshotArmes', fichier):
    bpy.ops.import_scene.gltf(filepath=f'{ici}/{f}.glb')
obs = {o.name: o for o in bpy.data.objects if o.type == 'MESH'}
def neon(nom, couleur, force):
    m = bpy.data.materials.new(nom); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (*couleur, 1); b.inputs['Emission Strength'].default_value = force
    b.inputs['Base Color'].default_value = (*couleur, 1); return m
import re  # les couleurs du skin (néon, verre) sont lues dans le jeu
fiche = open(os.path.join(ici, '..', '..', 'src', 'shared', 'Armes3D.luau'), encoding='utf-8').read().split(f'id = "{skin}"')[1]
def couleur(cle): return tuple((int(v) / 255) ** 2.2 for v in re.search(cle + r' = Color3.fromRGB\((\d+), (\d+), (\d+)\)', fiche).groups())
rouge = neon('neon', couleur('neon'), 3.2 if skin == 'Infernal' else 1.6)
glace = bpy.data.materials.new('glace'); glace.use_nodes = True
_b = glace.node_tree.nodes['Principled BSDF']; _b.inputs['Base Color'].default_value = (*couleur('verre'), 1); _b.inputs['Alpha'].default_value = 0.6; _b.inputs['Roughness'].default_value = 0.06
sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.render.resolution_x, sc.render.resolution_y = larg, larg // 2
sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.05, 0.055, 0.07, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.2
def lampe(pos, cible, force, taille, couleur):
    l = bpy.data.lights.new('l', 'AREA'); l.energy, l.size, l.color = force, taille, couleur; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o)
    o.location = pos; o.rotation_euler = (Vector(cible) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler(); return o
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 50
for i, a in enumerate(armes):
    porteur = obs.get(f'Skin_{a}_{skin}')
    assert porteur, f'il manque Skin_{a}_{skin}'
    montrer = []
    for n, o in obs.items():
        o.hide_render = True
        if n + 'Large' in obs:
            continue  # la lunette en rectangle prend la place de cette pièce
        if n.startswith(a + '_'):
            montrer.append(o)
            if '_Corps' in n: o.data.materials.clear(); o.data.materials.append(porteur.data.materials[0])
            elif '_Lumieres' in n: o.data.materials.clear(); o.data.materials.append(rouge)
        elif n.endswith(f'_{a}_{skin}') and n.startswith('Orne'):
            montrer.append(o)
            if n.startswith('OrneLum'): o.data.materials.clear(); o.data.materials.append(rouge)
            if n.startswith('OrneVerre'): o.data.materials.clear(); o.data.materials.append(glace)
    for o in montrer: o.hide_render = False; o.location = (0, 0, 0)
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in montrer for c in o.bound_box]
    c = Vector([(max(p[k] for p in pts) + min(p[k] for p in pts)) / 2 for k in range(3)])
    d = max(max(p[k] for p in pts) - min(p[k] for p in pts) for k in range(3))
    ls = [lampe(c + Vector((3, -2, 4)), c, 260, 3, (1, .95, .9)), lampe(c + Vector((4, 3, 0.5)), c, 130, 3, (.75, .85, 1)), lampe(c + Vector((-3, 0, 3)), c, 200, 2, tuple(.4 + .6 * v for v in couleur('neon')))]
    for vue, dirv, recul in (('cote', Vector((1, 0.0, 0.06)), 1.75), ('trois_quarts', Vector((1, -0.62, 0.38)), 1.7)):
        cam.location = c + dirv.normalized() * d * recul; cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f'{sortie}/{skin}_{a}_{vue}.png'; bpy.ops.render.render(write_still=True)
    for l in ls: bpy.data.objects.remove(l)
print('OK')
