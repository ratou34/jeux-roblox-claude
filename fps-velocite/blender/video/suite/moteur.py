# moteur commun des vidéos : carte du jeu, vue du joueur, grappin, ennemis, éclats
import sys, os, json, math, random, time
S0 = '/tmp/claude-0/s/815416876526/scratchpad'; DEPOT = '/home/user/jeux-roblox-claude/fps-velocite'; X0 = DEPOT+'/blender/export'; IPS = 30
ESSAI = os.environ.get('ESSAI', ''); LARG_ = int(os.environ.get('LARG', 540)); FIN_ = int(os.environ.get('FIN', 7))
def charger(carte):
    g = globals(); sys.argv = ['x', S0, X0, 'large', 'x', str(LARG_), '8']; src = open(DEPOT+'/blender/affiche/scene.py').read().split('OR, BLANC, NOIR =')[0]
    a = "f'{S}/aff/ville.blend'"; assert a in src; exec(src.replace(a, repr(carte)), g)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.clip_end = 6000; c.data.clip_start = .05; c.data.sensor_fit = 'VERTICAL'; g['c'] = c
    sc.render.engine = 'CYCLES'; sc.cycles.samples = FIN_; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True; sc.render.use_persistent_data = True
    sc.render.threads_mode = 'FIXED'; sc.render.threads = 4; sc.render.resolution_x = LARG_; sc.render.resolution_y = LARG_*16//9; sc.render.image_settings.color_mode = 'RGBA'; sc.render.image_settings.color_depth = '8'
def ciel_ouvert():  # l'espace : on enlève la coque noire, le ciel est dessiné au montage
    for o in ville.objects:
        if max(o.dimensions) > 1000: o.hide_render = True
def lumieres(centres, n=26, force=.55):
    L = json.loads(sc['lums']); L = sorted(L, key=lambda l: min((V((l['p'][0], -l['p'][2], l['p'][1]))-V(q)).length for q in centres))[:n]
    for l in L:
        d = bpy.data.lights.new('l', 'POINT'); d.energy = l['f']*l['r']**2*force; d.color = [x**2.2 for x in l['c']]; d.shadow_soft_size = .6; d.use_shadow = False; o = bpy.data.objects.new('l', d); sc.collection.objects.link(o); o.location = (l['p'][0], -l['p'][2], l['p'][1])
def chemin(CLES):
    """clés (t, position, visée, roulis, focale) → courbe douce"""
    def a_t(t):
        t = min(max(t, CLES[0][0]), CLES[-1][0]-1e-6); i = max(j for j in range(len(CLES)-1) if CLES[j][0] <= t); n = len(CLES); f = lambda k: [*k[1], *k[2], k[3], k[4]]
        p = lambda j: f(CLES[min(max(j, 0), n-1)]); tt = lambda j: CLES[min(max(j, 0), n-1)][0]; h = tt(i+1)-tt(i); u = (t-tt(i))/h; r = []
        for a0, a, b, b1 in zip(p(i-1), p(i), p(i+1), p(i+2)):
            m0 = (b-a0)/max(tt(i+1)-tt(i-1), 1e-6)*h; m1 = (b1-a)/max(tt(i+2)-tt(i), 1e-6)*h; r.append((2*u**3-3*u*u+1)*a+(u**3-2*u*u+u)*m0+(-2*u**3+3*u*u)*b+(u**3-u*u)*m1)
        return r
    return a_t
def libre(a_t, d, f, vues=()):
    """la caméra ne traverse rien (à appeler avant de poser les personnages)"""
    dg = bpy.context.evaluated_depsgraph_get(); prec = None; mal = []
    for k in range(d, f):
        q = a_t(k/IPS); p = V(q[:3])
        for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            ok, h, n, i, o, m = sc.ray_cast(dg, p, V(v), distance=1.3)
            if ok: mal.append((k, 'près', o['nom_piece'] if 'nom_piece' in o else o.name)); break
        if prec: 
            w = p-prec; ok, h, n, i, o, m = sc.ray_cast(dg, prec, w.normalized(), distance=max(w.length, 1e-4))
            if ok: mal.append((k, 'TRAVERSE', o.get('nom_piece')))
        prec = p
    for nom, a, b in vues:
        a, b = V(a), V(b); w = b-a; ok, h, n, i, o, m = sc.ray_cast(dg, a, w.normalized(), distance=w.length-1.5); print('VUE', nom, 'BOUCHEE par '+o.get('nom_piece', '?')+f' a {(h-a).length:.0f}/{w.length:.0f}' if ok else 'libre', flush=True)
    print('LIBRE', mal[:12] if mal else 'oui', flush=True)
doux = lambda x: (lambda u: u*u*(3-2*u))(min(max(x, 0), 1))
def attache(col, nom):
    e = bpy.data.objects.new(nom, None); sc.collection.objects.link(e); bpy.context.view_layer.update()
    for o in col.objects: m = o.matrix_world.copy(); o.parent = e; o.matrix_world = m
    return e
def zone(p, e, t, col, cible=None):
    l = bpy.data.lights.new('l', 'AREA'); l.energy, l.size, l.color = e, t, col; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.visible_camera = False
    if cible is not None: o.location = p; o.rotation_euler = (V(cible)-V(p)).to_track_quat('-Z', 'Y').to_euler()
    return o, V(p)
FLASH = {'Pulsar': (2.72, .45), 'Aiguille': (3.6, .45), 'Comete': (2.6, .6)}
class Joueur:
    """les mains, l'arme et le grappin, vus par le joueur"""
    def __init__(s, nom, skin, fichier, neon, verre, ech=.30, lum=1.0):
        s.nom, s.ech = nom, ech; g = globals(); s.col, _ = arme(nom, skin, fichier, neon, verre, V((0, 0, 0)), V((0, 1, 0)), V((0, 0, 1)), 1); s.arme = attache(s.col, 'arme')
        bpy.context.view_layer.update(); s.bout = max((o.matrix_world @ V(b)).y for o in s.col.objects for b in o.bound_box); print('BOUT', nom, round(s.bout, 2))
        peau, veste, vf, noir, orr, lu = M('peau', (246, 206, 160), .5), M('veste', (40, 92, 176), .7), M('vf', (26, 62, 128), .7), M('gant', (22, 23, 30), .45, .2), M('or', (236, 160, 40), .28, .7), M('lum', (255, 176, 50), em=5)
        def main_(n, gant):
            k = bpy.data.collections.new(n); sc.collection.children.link(k); boite(k, T((0, .05, 0)), (.92, .62, .92), peau, .10); boite(k, T((0, -1.6, 0)), (1.0, 2.6, 1.0), veste, .07); boite(k, T((0, -.36, 0)), (1.06, .18, 1.06), vf, .04)
            if gant:
                boite(k, T((0, -.95, 0)), (1.16, .52, 1.16), noir, .06); boite(k, T((0, -.95, .60)), (.56, .62, .2), noir, .05); boite(k, T((0, -.95, .72)), (.2, .44, .06), lu, .02); boite(k, T((0, .42, 0)), (.34, .5, .34), noir, .08); boite(k, T((0, .66, 0)), (.42, .1, .42), orr, .03)
                for q in (-1, 1): boite(k, T((0, -.95+q*.29, 0)), (1.2, .08, 1.2), orr, .02)
            s.cols = getattr(s, 'cols', [])+[k]; return attache(k, n)
        s.mg, s.md = main_('gauche', True), main_('droite', False)
        cu = bpy.data.curves.new('corde', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = 1; cu.bevel_resolution = 3; s.sp = cu.splines.new('POLY'); s.sp.points.add(1); cu.materials.append(M('fil', (255, 190, 70), em=6)); s.fil = bpy.data.objects.new('corde', cu); sc.collection.objects.link(s.fil)
        s.suivi = [zone((-1.2, 1.6, .4), 26*lum, 1.2, (1, .94, .85)), zone((2.2, .6, -2.6), 45*lum, 1.0, (.3, .65, 1)), zone((-2.2, -.4, -2.6), 34*lum, 1.0, (1, .4, .7))]
        fl = bpy.data.lights.new('f', 'POINT'); fl.color = (1, .66, .25); s.fl = bpy.data.objects.new('f', fl); sc.collection.objects.link(s.fl); s.cacher(False)
    def cacher(s, v):
        for k in [s.col]+s.cols:
            for o in k.objects: o.hide_render = v
        for o, _ in s.suivi: o.hide_render = v
    def poser(s, t, q, tirs, lance=99, tendu=99, lache=99, ancre=None, vise=99, coup=1.0, bas=(.36, -.60, -1.05), bas2=(.17, -.47, -1.25), visible=True):
        p, but = V(q[:3]), V(q[3:6]); rec = sum(math.exp(-(t-u)/.09)*(t >= u-1e-6) for u in tirs); tr = V((math.sin(t*61), math.cos(t*47), 0))*.004*rec
        C = T(p) @ ((but-p).to_track_quat('-Z', 'Y').to_matrix().to_4x4()) @ Matrix.Rotation(math.radians(q[6]), 4, 'Z') @ Matrix.Rotation(math.radians(rec*.8*coup), 4, 'X') @ T(tr); c.matrix_world = C; c.data.lens = q[7]
        z = min(q[7], 40)/17; v = doux((t-vise)/.3); bal = V((math.sin(t*2.6)*.03, math.sin(t*5.2)*.018, 0))*(1-v); k = V((bas[0], bas[1], bas[2]*z)).lerp(V((bas2[0], bas2[1], bas2[2]*z)), v)+bal+V((0, .02, .10))*rec*coup
        G = C @ T(k) @ Matrix.Rotation(-math.pi/2, 4, 'X') @ Matrix.Rotation(math.radians(6*(1-v)+rec*3.5*coup), 4, 'X') @ Matrix.Rotation(math.radians(11*(1-v)+4*v), 4, 'Z') @ Matrix.Scale(s.ech, 4); s.arme.matrix_world = G
        s.md.matrix_world = G @ T((0, -.12, -.42)) @ Matrix.Rotation(math.radians(24), 4, 'X') @ Matrix.Scale(.62*.30/s.ech, 4)
        so = doux((t-lance+.18)/.16)*(1-doux((t-lache)/.22)); ep = C @ V((-.34, -1.25+.73*so, -1.02*z)); an = V(ancre) if ancre else ep+V((0, 0, 9)); d = (an-ep).normalized(); d = (C.to_3x3() @ V((-.02, .62, -.8))).lerp(d, .35).normalized(); s.mg.matrix_world = T(ep) @ d.to_track_quat('Y', 'Z').to_matrix().to_4x4(); s.mg.scale = (.2, .2, .2); bpy.context.view_layer.update()
        b = s.mg.matrix_world @ V((0, .7, 0)); lon = doux((t-lance)/max(tendu-lance, .01)); s.fil.hide_render = not lance < t < lache+.02; fin = b.lerp(an, max(lon, .02))
        for pt_, (P1, r) in zip(s.sp.points, ((b, .013), (fin, .16))): pt_.co = (*P1, 1); pt_.radius = r
        for o, pp in s.suivi: o.matrix_world = C @ T(pp) @ ((V((.1, -.4, -1.2))-pp).to_track_quat('-Z', 'Y').to_matrix().to_4x4())
        s.canon = G @ V((0, s.bout, .45)); s.fl.location = s.canon; s.fl.data.energy = 60*rec*(rec > .3)*visible; s.C = C; s.rec = rec; return C
def ennemi(E0, vers, arme_=('Pulsar', 'Neon', 'HookshotArmes'), nom='Ennemi', saut=False):
    E0 = V(E0); av = V(vers)-E0; av = V((av.x, av.y, 0)).normalized(); dd = av.cross(V((0, 0, 1))).normalized(); va = (V(vers)-E0).normalized()
    CE = (M('combi2', (52, 40, 54), .7), M('plaque2', (150, 26, 40), .3, .2), M('sombre2', (24, 20, 30), .45, .2), M('deco2', (240, 60, 60), .3, .4), M('lum2', (255, 50, 50), em=7))
    e = perso(nom, E0, av, V((.06, 0, 1)), E0+dd*.7+av*1.5+V((0, 0, -.35)), E0-dd*.2+av*2.1+V((0, 0, -.25)), E0+dd*.8+V((0, 0, -2.5 if not saut else -2.0))-av*(.9 if not saut else 1.5), E0-dd*.7+V((0, 0, -2.3 if not saut else -1.7))+av*(.9 if not saut else 1.4), va, CE)
    a2, _ = arme(*arme_, (255, 90, 40), (255, 60, 40), E0+dd*.7+av*1.5+V((0, 0, -.35)), va, V((0, 0, 1)), 1.0); return [*e.objects, *a2.objects]
def eclats(E0, coul=((255, 40, 190), (0, 240, 255), (255, 214, 90), (255, 255, 255)), n=230, graine=5, pesanteur=2.2, force=1.0, pousse=(0, 0, 0)):
    rnd = random.Random(graine); ms = [M('px', q, em=5) for q in coul]; col = bpy.data.collections.new('Eclats'); sc.collection.children.link(col); me = bpy.data.meshes.new('px'); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.to_mesh(me); bm.free(); L = []
    v = []
    for m in ms: q = me.copy(); q.materials.append(m); v.append(q)
    for i in range(n):
        o = bpy.data.objects.new('px', rnd.choice(v)); col.objects.link(o); o.hide_render = True; d0 = V((rnd.uniform(-1.3, 1.3), rnd.uniform(-.8, .8), rnd.uniform(-2.7, 2.2)))
        L.append((o, d0, V((d0.x*4+rnd.gauss(0, 4), d0.y*3+rnd.gauss(0, 4), rnd.uniform(1, 12)))*force+V(pousse), rnd.uniform(.14, .46), rnd.uniform(.5, 1.25), V((rnd.random(), rnd.random(), rnd.random())).normalized()))
    def poser(u):
        for o, d0, vit, ta, vie, axe in L:
            o.hide_render = not 0 <= u < vie
            if 0 <= u < vie: fr = (1-math.exp(-2.6*u))/2.6; o.matrix_world = T(V(E0)+d0+vit*fr+V((0, 0, -pesanteur*u*u))) @ Matrix.Rotation(u*7, 4, axe) @ Matrix.Scale(ta*(1-(u/vie)**2), 4)
    return poser
def cacher(objs, v):
    for o in objs: o.hide_render = v
def ecran(P1):
    from bpy_extras.object_utils import world_to_camera_view as wv
    v = wv(sc, c, V(P1)); return [round(v.x, 4), round(1-v.y, 4), round(v.z, 3)]
def images(sortie, d, f):
    """les numéros à calculer ; ESSAI=1,5,9 : seulement celles-là"""
    os.makedirs(sortie, exist_ok=True); return [int(x) for x in ESSAI.split(',')] if ESSAI else range(d, f)
def rendre(sortie, k, **pts):
    bpy.context.view_layer.update(); json.dump({n: (ecran(p) if isinstance(p, (V, tuple)) else p) for n, p in pts.items()}, open(f'{sortie}/v{k:03d}.json', 'w')); sc.render.filepath = f'{sortie}/v{k:03d}.png'; t = time.time(); bpy.ops.render.render(write_still=True); print('T', k, round(time.time()-t, 1), flush=True)
