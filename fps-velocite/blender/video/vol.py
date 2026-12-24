# le vol au grappin, vu par le joueur : python vol.py -- <travail> <export> <sortie> <largeur> <finesse> <debut> <fin> <pas>
import sys, json, math, random, time
A = sys.argv[sys.argv.index('--')+1:]; S0, X0, OUT, LARG0, FIN0, D0, F0, PAS = A; IPS = 30
import os; ICI = '/home/user/jeux-roblox-claude/fps-velocite/blender/affiche'
sys.argv = ['x', S0, X0, 'large', 'x', LARG0, FIN0]; exec(open(f'{ICI}/scene.py').read().split('OR, BLANC, NOIR =')[0])
for o in ville.objects:
    if o['nom_piece'] == 'Part' and o.location.z > 150: o.hide_render = True
CLES = [(0, (34, -186, 54), (20, -95, 4), -4, 17), (.7, (31, -152, 33), (15, -62, 10), -10, 16), (1.35, (27, -114, 13), (6, -30, 22), -13, 15), (1.9, (21, -84, 14), (1, 0, 33), -3, 16), (2.45, (12, -52, 32), (0, 0, 28), 9, 24), (3.0, (6, -31, 35.5), (0, 0, 27.3), 3, 33), (3.5, (4.8, -27, 36.5), (0, 0, 28.3), 1, 33), (4.2, (3.4, -23, 37), (0, 0, 31), -1, 30)]
def plat(k): return [*k[1], *k[2], k[3], k[4]]
def a_t(t):
    t = min(max(t, 0), CLES[-1][0]-1e-6); i = max(j for j in range(len(CLES)-1) if CLES[j][0] <= t); n = len(CLES)
    p = lambda j: plat(CLES[min(max(j, 0), n-1)]); tt = lambda j: CLES[min(max(j, 0), n-1)][0]
    h = tt(i+1)-tt(i); u = (t-tt(i))/h; r = []
    for a0, a, b, b1 in zip(p(i-1), p(i), p(i+1), p(i+2)):
        m0 = (b-a0)/max(tt(i+1)-tt(i-1), 1e-6)*h; m1 = (b1-a)/max(tt(i+2)-tt(i), 1e-6)*h
        r.append((2*u**3-3*u*u+1)*a+(u**3-2*u*u+u)*m0+(-2*u**3+3*u*u)*b+(u**3-u*u)*m1)
    return r
TIRS = (2.5, 2.75, 3.0); KO = 3.03; LANCE, TENDU, LACHE = .20, .34, 1.98; ANCRE = V((8, -66, 92))
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.clip_end = 3000; c.data.clip_start = .05; c.data.sensor_fit = 'VERTICAL'
def attache(col, nom):
    e = bpy.data.objects.new(nom, None); sc.collection.objects.link(e); bpy.context.view_layer.update()
    for o in col.objects: m = o.matrix_world.copy(); o.parent = e; o.matrix_world = m
    return e
ar, _ = arme('Pulsar', 'GoldenSun', 'HookshotSkins6', (255, 226, 150), (255, 226, 150), V((0, 0, 0)), V((0, 1, 0)), V((0, 0, 1)), 1); arm = attache(ar, 'arme')
peau, veste, vf, noir, orr, lum = M('peau', (246, 206, 160), .5), M('veste', (40, 92, 176), .7), M('vf', (26, 62, 128), .7), M('gant', (22, 23, 30), .45, .2), M('or', (236, 160, 40), .28, .7), M('lum', (255, 176, 50), em=5)
def main_(nom, gant):
    k = bpy.data.collections.new(nom); sc.collection.children.link(k)
    boite(k, T((0, .05, 0)), (.92, .62, .92), peau, .10); boite(k, T((0, -1.6, 0)), (1.0, 2.6, 1.0), veste, .07); boite(k, T((0, -.36, 0)), (1.06, .18, 1.06), vf, .04)
    if gant: boite(k, T((0, -.95, 0)), (1.16, .52, 1.16), noir, .06); boite(k, T((0, -.95, .60)), (.56, .62, .2), noir, .05); boite(k, T((0, -.95, .72)), (.2, .44, .06), lum, .02); [boite(k, T((0, -.95+q*.29, 0)), (1.2, .08, 1.2), orr, .02) for q in (-1, 1)]; boite(k, T((0, .42, 0)), (.34, .5, .34), noir, .08); boite(k, T((0, .66, 0)), (.42, .1, .42), orr, .03)
    return attache(k, nom)
mg, md = main_('gauche', True), main_('droite', False)
cu = bpy.data.curves.new('corde', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = 1; cu.bevel_resolution = 3; sp = cu.splines.new('POLY'); sp.points.add(1); cu.materials.append(M('fil', (255, 190, 70), em=6)); fil = bpy.data.objects.new('corde', cu); sc.collection.objects.link(fil)
E0 = V((0, 0, 27.1)); va = V((.12, -1, .12)); av2 = V((0, -1, 0)); dd = V((-1, 0, 0))
ene = perso('Ennemi', E0, av2, V((.06, 0, 1)), E0 + dd*.7 + av2*1.5 + V((0, 0, -.35)), E0 - dd*.2 + av2*2.1 + V((0, 0, -.25)), E0 + dd*.8 + V((0, 0, -2.5)) - av2*.9, E0 - dd*.7 + V((0, 0, -2.3)) + av2*.9, va, CE := (M('combi2', (52, 40, 54), .7), M('plaque2', (150, 26, 40), .3, .2), M('sombre2', (24, 20, 30), .45, .2), M('deco2', (240, 60, 60), .3, .4), M('lum2', (255, 50, 50), em=7)))
ar2, _ = arme('Aiguille', 'Dragon', 'HookshotArmes', (255, 90, 40), (255, 60, 40), E0 + dd*.7 + av2*1.5 + V((0, 0, -.35)), va, V((0, 0, 1)), 1.0)
rnd = random.Random(5); cubes = []; mats = [M('px'+str(i), q, em=5) for i, q in enumerate([(255, 40, 190), (0, 240, 255), (255, 214, 90), (255, 255, 255)])]; eclats = bpy.data.collections.new('Eclats'); sc.collection.children.link(eclats)
me = bpy.data.meshes.new('px'); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.to_mesh(me); bm.free()
for i in range(230):
    m2 = me.copy(); m2.materials.append(mats[rnd.choice((0, 0, 1, 1, 2, 3))]); o = bpy.data.objects.new('px', m2); eclats.objects.link(o)
    d0 = V((rnd.uniform(-1.3, 1.3), rnd.uniform(-.7, .7), rnd.uniform(-2.7, 2.2))); vit = V((d0.x*4+rnd.gauss(0, 4), d0.y*3+rnd.gauss(0, 4)-2, rnd.uniform(1, 12))); cubes.append((o, d0, vit, rnd.uniform(.14, .46), rnd.uniform(.5, 1.15), V((rnd.random(), rnd.random(), rnd.random())).normalized()))
def spot(p, e, t, col):
    l = bpy.data.lights.new('l', 'AREA'); l.energy, l.size, l.color = e, t, col; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.visible_camera = False; return o, V(p)
suivi = [spot((-1.2, 1.6, .4), 26, 1.2, (1, .94, .85)), spot((2.2, .6, -2.6), 45, 1.0, (.1, .6, 1)), spot((-2.2, -.4, -2.6), 34, 1.0, (1, .1, .6))]
for p, e, col in (((9, -12, 38), 2600, (1, .9, .85)), ((-10, 7, 36), 3600, (1, .1, .5)), ((10, 8, 32), 3200, (.1, .6, 1))): o, q = spot(p, e, 4, col); o.location = q; o.rotation_euler = (E0-q).to_track_quat('-Z', 'Y').to_euler()
flash = bpy.data.lights.new('f', 'POINT'); flash.color = (1, .66, .25); fl = bpy.data.objects.new('f', flash); sc.collection.objects.link(fl)
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; f = w.node_tree.nodes['Background']; f.inputs[0].default_value = (.12, .055, .27, 1); f.inputs[1].default_value = 1
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(FIN0); sc.cycles.use_denoising = os.environ.get('BRUIT') != '1'; sc.cycles.max_bounces = 2; sc.cycles.use_light_tree = os.environ.get('ARBRE') == '1'; sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True; sc.render.use_persistent_data = True
sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('FILS', 1)); sc.render.resolution_x = int(LARG0); sc.render.resolution_y = int(LARG0)*16//9; sc.render.image_settings.color_mode = 'RGBA'
from bpy_extras.object_utils import world_to_camera_view as wv
doux = lambda x: (lambda u: u*u*(3-2*u))(min(max(x, 0), 1)); RX = Matrix.Rotation(-math.pi/2, 4, 'X')
for k in range(int(D0), int(F0), int(PAS)):
    t = k/IPS; q = a_t(t); p, vise = V(q[:3]), V(q[3:6]); rec = sum(math.exp(-(t-s)/.07)*(t >= s) for s in TIRS); tremble = V((math.sin(t*61), math.cos(t*47), 0))*.004*(rec+.4*(t < 2))
    C = T(p) @ ((vise-p).to_track_quat('-Z', 'Y').to_matrix().to_4x4()) @ Matrix.Rotation(math.radians(q[6]), 4, 'Z') @ Matrix.Rotation(math.radians(rec*.8), 4, 'X') @ T(tremble); c.matrix_world = C; c.data.lens = q[7]
    z = q[7]/17; vis = doux((t-2.15)/.3); balance = V((math.sin(t*2.6)*.03, math.sin(t*5.2)*.018, 0))*(1-vis)
    bas = V((.36, -.60, -1.05*z)).lerp(V((.17, -.47, -1.25*z)), vis) + balance + V((0, .02, .10))*rec
    G = C @ T(bas) @ RX @ Matrix.Rotation(math.radians(6*(1-vis)+rec*3.5), 4, 'X') @ Matrix.Rotation(math.radians(11*(1-vis)+4*vis), 4, 'Z') @ Matrix.Scale(.30, 4); arm.matrix_world = G
    md.matrix_world = G @ T((.0, -.12, -.42)) @ Matrix.Rotation(math.radians(24), 4, 'X') @ Matrix.Scale(.62, 4)
    sort = doux((t-.02)/.16)*(1-doux((t-LACHE)/.22)); ep = C @ V((-.34, -.98+.46*sort, -1.02*z)); dirr = (ANCRE-ep).normalized(); dirr = (C.to_3x3() @ V((-.02, .62, -.8))).lerp(dirr, .35).normalized(); mg.matrix_world = T(ep) @ dirr.to_track_quat('Y', 'Z').to_matrix().to_4x4() @ Matrix.Scale(.20, 4); mg.scale = (.2, .2, .2)
    bout = mg.matrix_world @ V((0, .7, 0)); lon = doux((t-LANCE)/(TENDU-LANCE)); fil.hide_render = not LANCE < t < LACHE+.02; fin = bout.lerp(ANCRE, max(lon, .02)); 
    for s, (P1, r) in zip(sp.points, ((bout, .013), (fin, .16))): s.co = (*P1, 1); s.radius = r
    mort = t >= KO
    for kk in (ene, ar2):
        for o in kk.objects: o.hide_render = mort
    u = t-KO
    for o, d0, vit, ta, vie, axe in cubes:
        o.hide_render = not 0 <= u < vie
        if 0 <= u < vie: fr = (1-math.exp(-2.6*u))/2.6; o.matrix_world = T(E0 + d0 + vit*fr + V((0, 0, 2.2*u*u))) @ Matrix.Rotation(u*7, 4, axe) @ Matrix.Scale(ta*(1-(u/vie)**2), 4)
    for o, pp in suivi: o.matrix_world = C @ T(pp) @ ((V((.1, -.4, -1.2))-pp).to_track_quat('-Z', 'Y').to_matrix().to_4x4())
    canon = G @ V((0, 2.72, .45)); fl.location = canon; flash.energy = 60*rec*(rec > .3)
    bpy.context.view_layer.update(); pt = lambda P1: (lambda v: [round(v.x, 4), round(1-v.y, 4), round(v.z, 3)])(wv(sc, c, P1))
    json.dump({'t': t, 'canon': pt(canon), 'ennemi': pt(E0+V((0, 0, .2))), 'ancre': pt(ANCRE), 'main': pt(bout), 'rec': rec}, open(f'{OUT}/v{k:03d}.json', 'w'))
    sc.render.filepath = f'{OUT}/v{k:03d}.png'; _t = time.time(); bpy.ops.render.render(write_still=True); print('T', k, round(time.time()-_t, 1), flush=True)
print('FINI')
