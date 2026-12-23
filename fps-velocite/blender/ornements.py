# ===========================================================================
#  LES SCULPTURES DES SKINS : chaque skin a ses propres reliefs 3D sur l'arme
#  (chargé par generer_armes.py, qui lui prête ses outils).
#
#  Repère d'une arme : celui de Roblox (x = côté, y = haut, -z = vers le canon).
#  Un emblème est sculpté face à +X, dans un cube d'environ 1 : y en haut, z = largeur.
#  Chaque skin fabrique deux objets : la sculpture (texturée) et ses lueurs (néon).
# ===========================================================================
import random as _rd


class Sculpture:
    def __init__(self):
        self.corps, self.lueurs, self.glaces = [], [], []
        self.mobile = False  # vrai pendant qu'on décore le chargeur (il bouge à la recharge)

    def _marquer(self, ob):
        att = ob.data.attributes.get("mob") or ob.data.attributes.new("mob", "INT", "FACE")
        for d in att.data:
            d.value = 1 if self.mobile else 0
        return ob

    def c(self, ob):
        self.corps.append(self._marquer(ob))
        return ob

    def l(self, ob):
        self.lueurs.append(self._marquer(ob))
        return ob

    def g(self, ob):
        self.glaces.append(self._marquer(ob))
        return ob


def zones(s, anc, lesquelles=None):
    """Parcourt les surfaces à décorer : boîtier, garde-main, crosse, poignée, chargeur."""
    for i, f in enumerate(anc["flancs"]):
        if f and (lesquelles is None or i in lesquelles):
            s.mobile = i == 4
            yield i, f
    s.mobile = False


# --- formes de base ---------------------------------------------------------
def griffe(p0, direction, normale, longueur_, largeur, epaisseur, courbe=0.0, releve=0.0, n=7, ventre=0.35, pointe=0.0):
    """Lame ou griffe à arête vive : section en losange aplati, qui se courbe (courbe, en radians, dans son
    plan) et se décolle de la surface (releve)."""
    p, d, nn = v3(p0), v3(direction).normalized(), v3(normale).normalized()
    d = (d - nn * d.dot(nn)).normalized()
    bm = bmesh.new()
    anneaux = []
    pas = longueur_ / n
    for i in range(n + 1):
        t = i / n
        ang = courbe * t
        dt = (Matrix.Rotation(ang, 3, nn) @ d).normalized()
        cote = nn.cross(dt).normalized()
        w = largeur * ((1 - t) ** 0.75) * (1 + ventre * math.sin(math.pi * min(1, t * 1.6))) / 2 + pointe * t
        e = epaisseur * (1 - t) ** 0.8
        q = p + nn * (releve * t * t)
        if i == n:
            anneaux.append([bm.verts.new(q)])
        else:
            anneaux.append([bm.verts.new(q + cote * w), bm.verts.new(q + nn * e), bm.verts.new(q - cote * w), bm.verts.new(q - nn * e * 0.35)])
        p = p + dt * pas
    for a0, a1 in zip(anneaux, anneaux[1:]):
        for k in range(4):
            j = (k + 1) % 4
            if len(a1) == 1:
                bm.faces.new((a0[k], a0[j], a1[0]))
            else:
                bm.faces.new((a0[k], a0[j], a1[j], a1[k]))
    bm.faces.new(list(reversed(anneaux[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("griffe", bm)


def corne(points, r0, r1=0.004, anneaux_=9, creux=0.12, cotes=9):
    """Corne annelée qui suit une courbe et s'affine."""
    chemin = spline(points, max(5, anneaux_ * 2 // max(1, len(points) - 1) + 2))
    n = len(chemin)
    rayons = []
    for i in range(n):
        t = i / (n - 1)
        onde = 1 - creux * (0.5 + 0.5 * math.cos(t * anneaux_ * 2 * math.pi)) * (1 - t)
        rayons.append(max(r1, (r0 + (r1 - r0) * t ** 0.85) * onde))
    return tube_chemin(chemin, r0, cotes, rayons=rayons, nom="corne")


def ellipsoide(centre, rayons, rot=(0, 0, 0), u=16, v=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1.0)
    bmesh.ops.scale(bm, vec=v3(rayons), verts=bm.verts)
    return placer(objet_depuis_bmesh("ell", bm), centre, rot)


def capsule(a, b, r, r2=None, cotes=10):
    r2 = r if r2 is None else r2
    a, b = v3(a), v3(b)
    d = (b - a).normalized()
    ch, ry = [], []
    for k in range(4):
        u = k / 3 * math.pi / 2
        ch.append(a - d * r * math.cos(u)); ry.append(max(0.002, r * math.sin(u)))
    for k in range(4):
        u = math.pi / 2 * (1 - k / 3)
        ch.append(b + d * r2 * math.cos(u)); ry.append(max(0.002, r2 * math.sin(u)))
    return tube_chemin(ch, r, cotes, rayons=ry)


def cristal(p0, direction, longueur_, r, cotes=6, facette=0.72):
    d = v3(direction).normalized()
    return tube_chemin([v3(p0), v3(p0) + d * longueur_ * facette, v3(p0) + d * longueur_], r, cotes, rayons=[r * 0.72, r, 0.003], nom="cristal")


def sculpter(ajouts, retraits=(), voxel=0.03, triangles=2600, lisse_=2):
    """Fond des volumes ensemble comme de l'argile, creuse les retraits, lisse et allège."""
    ob = joindre(ajouts, "argile")
    m = ob.modifiers.new("remesh", "REMESH")
    m.mode, m.voxel_size = "VOXEL", voxel
    if lisse_:
        m2 = ob.modifiers.new("lisse", "SMOOTH")
        m2.factor, m2.iterations = 0.5, lisse_
    appliquer(ob)
    if retraits:
        soustraire(ob, *retraits)
    nb = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if nb > triangles:
        d = ob.modifiers.new("allege", "DECIMATE")
        d.ratio = triangles / nb
        d.use_collapse_triangulate = True
        appliquer(ob)
    return ob


def plaque_forme(points_zy, x, epaisseur, b=0.004, bombe=0.0):
    """Silhouette découpée (liste de (z, y)) posée sur le flanc +X."""
    return profil(points_zy, epaisseur, x=x + epaisseur / 2, b=b, seg=1)


def transformer(ob, m):
    ob.data.transform(m)
    if m.determinant() < 0:
        ob.data.flip_normals()
    return ob


# --- les emblèmes (face à +X, taille ~1) --------------------------------------
def tete(s, museau=0.2, large=1.0, yeux="fache", crocs=True, machoire=True, os=True, oreilles=None, tri=3000):
    """Tête de créature : crâne, arcades, pommettes, museau, mâchoire ouverte pleine de dents."""
    aj = [ellipsoide((0.08, 0.26, 0), (0.34, 0.4, 0.37 * large)), ellipsoide((0.2, -0.05, 0), (0.24, 0.3, 0.27 * large))]
    for c in (1, -1):
        aj += [capsule((0.44, 0.1, 0.05 * c), (0.33, 0.27, 0.36 * c * large), 0.085, 0.055),
               capsule((0.4, -0.06, 0.13 * c), (0.2, 0.0, 0.38 * c * large), 0.07, 0.05),
               capsule((0.3, -0.12, 0.2 * c), (0.36, -0.3, 0.13 * c), 0.07, 0.06)]
        if machoire:
            aj += [capsule((0.12, -0.12, 0.33 * c * large), (0.2, -0.5, 0.24 * c), 0.07, 0.06), capsule((0.2, -0.5, 0.24 * c), (0.42, -0.68, 0.07 * c), 0.065, 0.075)]
    aj += [capsule((0.42, 0.14, 0), (0.42 + museau, -0.1, 0), 0.06, 0.07), ellipsoide((0.3 + museau * 0.6, -0.24, 0), (0.17 + museau * 0.5, 0.12, 0.2))]
    if machoire:
        aj += [ellipsoide((0.4, -0.7, 0), (0.12, 0.08, 0.13))]
    re = []
    for c in (1, -1):
        re += [ellipsoide((0.5, 0.08, 0.2 * c * large), (0.2, 0.085, 0.13), (28 * c, 0, 0)), ellipsoide((0.5 + museau, -0.12, 0.045 * c), (0.08, 0.06, 0.028), (18 * c, 0, 0))]
    if machoire:
        re += [ellipsoide((0.5, -0.45, 0), (0.34, 0.115, 0.19))]
    s.c(sculpter(aj, re, 0.032, tri))
    for c in (1, -1):
        s.l(ellipsoide((0.32, 0.075, 0.205 * c * large), (0.09, 0.052, 0.1), (28 * c, 0, 0), 10, 7))
    if crocs:
        avance = 0.3 + museau
        for i in range(-3, 4):
            z = i * 0.052
            lg = 0.13 if abs(i) == 2 else 0.075
            x = avance + 0.1 - abs(i) * 0.03
            s.c(corne([(x, -0.32, z), (x + 0.015, -0.32 - lg * 0.6, z), (x, -0.32 - lg, z)], 0.024, 0.003, 1, 0, 5))
            if machoire:
                s.c(corne([(0.44 - abs(i) * 0.03, -0.63, z), (0.45 - abs(i) * 0.03, -0.63 + lg * 0.55, z), (0.44 - abs(i) * 0.03, -0.63 + lg * 0.9, z)], 0.022, 0.003, 1, 0, 5))


def criniere(s, n, r0, longueur_, largeur, graine, angles=(20, 340), courbe=0.7, recul=0.05, ep=0.05):
    """Couronne de griffes autour d'une tête."""
    al = _rd.Random(graine)
    for rang in range(2):
        for i in range(n):
            t = (i + 0.5 * rang) / n
            a_ = math.radians(angles[0] + (angles[1] - angles[0]) * t) + math.pi / 2
            dy, dz = math.sin(a_), math.cos(a_)
            lg = longueur_ * al.uniform(0.7, 1.25) * (1.0 if rang == 0 else 0.72)
            s.c(griffe((recul + rang * 0.07, dy * r0, dz * r0 * 0.9), (0, dy, dz), (1, 0, 0), lg, largeur * al.uniform(0.8, 1.2), ep, courbe * (1 if dz > 0 else -1) * al.uniform(0.5, 1.2), 0.1 + 0.08 * rang))


def pentacle(s, r, x, y=0.0, z=0.0, ep=0.03):
    """Médaillon : cercle et étoile, en lueur."""
    for f in (1.0,):
        pts = [(x, y + r * math.sin(a_ * math.pi / 14), z + r * math.cos(a_ * math.pi / 14)) for a_ in range(29)]
        s.l(tube_chemin(pts, ep, 4, bouts=False))
    som = [(x, y + r * math.sin(math.radians(-90 + 72 * k)), z + r * math.cos(math.radians(-90 + 72 * k))) for k in range(5)]
    for k in range(5):
        s.l(tube_chemin([som[k], som[(k + 2) % 5]], ep * 0.8, 4))


def embleme_dragon(s):
    tete(s, 0.34, 0.92, tri=3200)
    for c in (1, -1):
        s.c(corne([(0.02, 0.45, 0.2 * c), (-0.02, 0.78, 0.34 * c), (0.06, 1.12, 0.3 * c), (0.2, 1.34, 0.18 * c)], 0.1, 0.006, 9, 0.18))
        s.c(corne([(0.05, 0.2, 0.36 * c), (0.02, 0.32, 0.66 * c), (0.1, 0.56, 0.84 * c)], 0.065, 0.005, 6, 0.16))
        for i in range(4):  # nageoires derrière les joues
            s.c(griffe((0.02, 0.05 - i * 0.14, 0.34 * c), (0, 0.35 - i * 0.28, c), (1, 0, 0), 0.52 - i * 0.05, 0.16, 0.035, 0.35 * c, 0.12))
    for i in range(5):  # crête du front
        s.c(griffe((0.44 - i * 0.07, 0.12 + i * 0.13, 0), (0.55, 1, 0), (0, 0, 1), 0.2, 0.1, 0.04, -0.4))


def ailes(s, plumes=7, envergure=1.25, haut=0.1, lueur=True):
    """Deux ailes déployées, plumes en éventail sur trois rangs."""
    for c in (1, -1):
        for rang, (f, lg) in enumerate(((1.0, 1.0), (0.72, 0.7), (0.46, 0.45))):
            for i in range(plumes):
                t = i / (plumes - 1)
                ang = math.radians(78 - 118 * t)
                d = (0, math.sin(ang), c * math.cos(ang))
                base = (0.02 + 0.05 * rang, haut + 0.16 - 0.3 * t, c * (0.2 + 0.12 * (1 - t)))
                s.c(griffe(base, d, (1, 0, 0), envergure * lg * (0.75 + 0.35 * math.sin(math.pi * (0.25 + 0.6 * t))), 0.17 * f + 0.05, 0.03, -0.25 * c, 0.05, 6, 0.9))
        s.c(corne([(0.1, haut + 0.3, 0.12 * c), (0.13, haut + 0.42, 0.4 * c), (0.1, haut + 0.36, 0.66 * c)], 0.055, 0.012, 1, 0, 8))


def embleme_celeste(s):
    ailes(s, 8, 1.3)
    # visage de soleil : disque bombé, rayons, auréole
    s.c(tour([(0.0, 0.33), (0.05, 0.33), (0.09, 0.29), (0.11, 0.1), (0.115, 0.02)], (0, 0), 28))
    s.corps[-1].data.transform(rot_roblox(0, 90, 0).to_4x4())
    for i in range(16):
        a_ = i * math.pi / 8
        s.c(griffe((0.05, math.sin(a_) * 0.31, math.cos(a_) * 0.31), (0, math.sin(a_), math.cos(a_)), (1, 0, 0), 0.34 if i % 2 == 0 else 0.2, 0.11, 0.045, 0.0 if i % 2 == 0 else 0.5, 0.0, 5, 0.2))
    s.l(tube_chemin([(0.13, 0.22 * math.sin(k * math.pi / 14), 0.22 * math.cos(k * math.pi / 14)) for k in range(29)], 0.018, 5, bouts=False))
    s.l(ellipsoide((0.1, 0, 0), (0.07, 0.12, 0.12)))
    s.l(tube_chemin([(0.06, 0.78 + 0.1 * math.sin(k * math.pi / 14), 0.42 * math.cos(k * math.pi / 14)) for k in range(29)], 0.028, 6, bouts=False))


def embleme_or(s):
    # lion couronné
    tete(s, 0.2, 1.05, machoire=True, tri=2800)
    criniere(s, 15, 0.36, 0.42, 0.2, 5, (25, 335), 1.1)
    for i in range(-2, 3):
        s.c(griffe((0.18, 0.56, i * 0.13), (0.1, 1, i * 0.12), (1, 0, 0), 0.42 - abs(i) * 0.07, 0.14, 0.06, 0, 0.03, 5, 0.1))
        s.l(ellipsoide((0.24, 0.62, i * 0.13), (0.035, 0.035, 0.035), u=8, v=6))
    s.c(capsule((0.2, 0.55, -0.34), (0.2, 0.55, 0.34), 0.06))


def embleme_givre(s):
    al = _rd.Random(11)
    for i in range(30):
        a_ = al.uniform(0, 2 * math.pi)
        r = al.uniform(0, 0.34)
        incl = 0.25 + r * 2.4
        d = (1.1 - r, math.sin(a_) * incl, math.cos(a_) * incl)
        ob = cristal((-0.03, math.sin(a_) * r, math.cos(a_) * r), d, al.uniform(0.4, 0.95) * (1.15 - r), al.uniform(0.05, 0.12))
        (s.l if i % 5 == 0 else s.c)(ob)
    for i in range(6):  # flocon derrière
        a_ = i * math.pi / 3
        s.c(griffe((0.02, 0, 0), (0, math.sin(a_), math.cos(a_)), (1, 0, 0), 0.95, 0.1, 0.05, 0, 0, 5, 0))
        for k in (0.45, 0.68):
            for q in (1, -1):
                s.c(griffe((0.03, math.sin(a_) * k, math.cos(a_) * k), (0, math.sin(a_ + q * 0.9), math.cos(a_ + q * 0.9)), (1, 0, 0), 0.24, 0.06, 0.035, 0, 0, 3, 0))


def embleme_abysses(s):
    # poulpe : tête bulbeuse, yeux, tentacules à ventouses
    s.c(sculpter([ellipsoide((0.1, 0.42, 0), (0.3, 0.46, 0.34)), ellipsoide((0.2, 0.08, 0), (0.26, 0.22, 0.34)), capsule((0.38, 0.2, 0.05), (0.3, 0.26, 0.3), 0.07), capsule((0.38, 0.2, -0.05), (0.3, 0.26, -0.3), 0.07)],
                 [ellipsoide((0.45, 0.1, 0.18), (0.14, 0.08, 0.1)), ellipsoide((0.45, 0.1, -0.18), (0.14, 0.08, 0.1))], 0.035, 2000))
    for c in (1, -1):
        s.l(ellipsoide((0.34, 0.1, 0.18 * c), (0.08, 0.055, 0.075), u=10, v=7))
    al = _rd.Random(4)
    for i in range(8):
        c = 1 if i % 2 else -1
        k = i // 2
        z0 = c * (0.06 + 0.08 * k)
        pts = [(0.22, -0.06, z0), (0.3, -0.36 + k * 0.07, z0 + c * 0.12), (0.2, -0.52 + k * 0.2, c * (0.45 + 0.16 * k)), (0.28, -0.3 + k * 0.24, c * (0.75 + 0.15 * k)), (0.2, -0.08 + k * 0.26, c * (0.66 + 0.16 * k))]
        s.c(corne(pts, 0.085, 0.012, 1, 0, 8))
        chemin = spline(pts, 5)
        for q in range(3, len(chemin) - 3, 2):
            s.l(ellipsoide(chemin[q] + Vector((0.055 * (1 - q / len(chemin)) + 0.01, 0, 0)), (0.018, 0.026, 0.026), u=5, v=4))


def engrenage(s, r, x, y, z, dents=12, ep=0.08, rayons_=5):
    pts = []
    for i in range(dents):
        for da, rr in ((0.0, 0.84), (0.18, 0.84), (0.27, 1.0), (0.5, 1.0), (0.59, 0.84)):
            a_ = (i + da) / dents * 2 * math.pi
            pts.append((z + math.cos(a_) * r * rr, y + math.sin(a_) * r * rr))
    ob = plaque_forme(pts, x, ep, 0.006)
    trous = [cylindre_x(r * 0.17, x - 0.2, x + 0.4, y + math.sin(k * 2 * math.pi / rayons_) * r * 0.48, z + math.cos(k * 2 * math.pi / rayons_) * r * 0.48, 12) for k in range(rayons_)]
    s.c(soustraire(ob, *trous))
    s.c(cylindre_x(r * 0.2, x, x + ep * 1.7, y, z, 14, 0.008))


def embleme_vapeur(s):
    engrenage(s, 0.62, 0.0, 0.05, 0, 16, 0.09, 6)
    engrenage(s, 0.34, 0.1, 0.5, 0.42, 11, 0.07)
    engrenage(s, 0.26, 0.12, -0.42, -0.44, 9, 0.07, 4)
    engrenage(s, 0.2, 0.2, -0.36, 0.42, 8, 0.06, 4)
    # cadran d'horloge
    s.c(tour([(0.09, 0.36), (0.2, 0.36), (0.22, 0.33), (0.2, 0.3), (0.17, 0.3)], (0, 0), 28)); s.corps[-1].data.transform(Matrix.Translation(Vector((0, 0.05, 0))) @ rot_roblox(0, 90, 0).to_4x4())
    for k in range(12):
        a_ = k * math.pi / 6
        s.l(boite((0.03, 0.06 if k % 3 == 0 else 0.03, 0.016), (0.185, 0.05 + math.sin(a_) * 0.25, math.cos(a_) * 0.25), (math.degrees(-a_) + 90, 0, 0)))
    s.l(griffe((0.21, 0.05, 0), (0, 1, 0.3), (1, 0, 0), 0.22, 0.03, 0.012, 0, 0, 2, 0)); s.l(griffe((0.21, 0.05, 0), (0, -0.2, 1), (1, 0, 0), 0.15, 0.03, 0.012, 0, 0, 2, 0))
    for c in (1, -1):  # tuyaux
        s.c(tube_chemin(spline([(0.05, 0.5 * c, -0.5), (0.2, 0.3 * c, -0.8), (0.1, 0.0, -0.95), (0.05, -0.3 * c, -0.8)], 6), 0.05, 9))


def embleme_sakura(s):
    # masque de renard, entouré de fleurs et de branches
    s.c(sculpter([ellipsoide((0.08, 0.1, 0), (0.24, 0.4, 0.36)), capsule((0.2, 0.0, 0), (0.5, -0.3, 0), 0.17, 0.06), capsule((0.24, 0.2, 0.08), (0.2, 0.3, 0.3), 0.07), capsule((0.24, 0.2, -0.08), (0.2, 0.3, -0.3), 0.07),
                  capsule((0.05, 0.4, 0.2), (0.02, 0.82, 0.32), 0.12, 0.03), capsule((0.05, 0.4, -0.2), (0.02, 0.82, -0.32), 0.12, 0.03)],
                 [ellipsoide((0.36, 0.08, 0.19), (0.16, 0.035, 0.11), (24, 0, 0)), ellipsoide((0.36, 0.08, -0.19), (0.16, 0.035, 0.11), (-24, 0, 0))], 0.032, 2200))
    for c in (1, -1):
        s.l(ellipsoide((0.24, 0.075, 0.19 * c), (0.06, 0.025, 0.09), (24 * c, 0, 0), 8, 6))
        s.l(griffe((0.28, 0.26, 0.05 * c), (0, 1, 0.25 * c), (1, 0, 0), 0.2, 0.05, 0.02, 0.3 * c, 0, 4, 0.3))
        for q in range(3):
            s.l(griffe((0.26, -0.1 + q * 0.055, 0.2 * c), (0.0, 0.3 - q * 0.1, c), (1, 0, 0), 0.2, 0.03, 0.012, 0, 0, 3, 0))
    al = _rd.Random(8)
    for i in range(11):
        a_ = i / 11 * 2 * math.pi + 0.2
        fleur(s, (0.06 + al.uniform(0, 0.08), 0.02 + math.sin(a_) * 0.72, math.cos(a_) * 0.72), al.uniform(0.15, 0.24), al.uniform(0, 1))


def petale(p, d, n, lg, larg, ep):
    """Pétale de cerisier : large au bout, échancré, un peu relevé."""
    p, d, n = v3(p), v3(d).normalized(), v3(n).normalized()
    c = n.cross(d).normalized()
    bm = bmesh.new()
    contour = [(0.0, 0.0, 0), (0.3, 0.3, 0.05), (0.68, 0.52, 0.22), (0.95, 0.3, 0.38), (0.86, 0.0, 0.3), (0.95, -0.3, 0.38), (0.68, -0.52, 0.22), (0.3, -0.3, 0.05)]
    bas = [bm.verts.new(p + d * lg * t + c * larg * w + n * lg * h) for t, w, h in contour]
    haut = bm.verts.new(p + d * lg * 0.55 + n * (lg * 0.1 + ep))
    for i in range(8):
        bm.faces.new((bas[i], bas[(i + 1) % 8], haut))
    bm.faces.new(list(reversed(bas)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("petale", bm)


def fleur(s, p, r, tour_=0.0, petales=5, normale=(1, 0, 0)):
    n = v3(normale).normalized()
    u = n.cross(Vector((0, 1, 0)) if abs(n.y) < 0.9 else Vector((0, 0, 1))).normalized()
    w = n.cross(u)
    for k in range(petales):
        a_ = (k / petales + tour_) * 2 * math.pi
        d = u * math.cos(a_) + w * math.sin(a_)
        s.c(petale(v3(p) + d * r * 0.08, d, n, r, r * 0.95, r * 0.1))
    s.l(ellipsoide(v3(p) + n * r * 0.12, (r * 0.13,) * 3, u=5, v=4))


def embleme_cosmos(s):
    # trou noir : sphère sombre, disques d'accrétion, planètes
    s.c(ellipsoide((0.12, 0, 0), (0.3, 0.32, 0.32), u=22, v=14))
    for r, ep, inc, ro in ((0.52, 0.035, 18, 12), (0.68, 0.022, 26, 14), (0.86, 0.03, 20, 9)):
        pts = [Vector((0, r * math.sin(k * math.pi / 20), r * math.cos(k * math.pi / 20))) for k in range(41)]
        m = Matrix.Translation(Vector((0.14, 0, 0))) @ (rot_roblox(ro, 0, 0) @ rot_roblox(0, 0, 52 + inc * 0.4)).to_4x4()
        ob = tube_chemin(pts, ep, 6, bouts=False)
        ob.data.transform(m)
        (s.l if r < 0.8 else s.c)(ob)
    al = _rd.Random(6)
    for i in range(16):
        a_ = al.uniform(0, 2 * math.pi)
        r = al.uniform(0.5, 1.0)
        s.c(cristal((0.02, math.sin(a_) * r * 0.75, math.cos(a_) * r * 0.75), (al.uniform(0.2, 0.7), math.sin(a_), math.cos(a_)), al.uniform(0.25, 0.5), al.uniform(0.04, 0.08), 5, 0.4))
    for p, r in (((0.32, 0.5, 0.42), 0.11), ((0.3, -0.5, -0.36), 0.08), ((0.3, -0.34, 0.62), 0.06)):
        s.c(ellipsoide(p, (r, r, r), u=14, v=9))


def embleme_toxique(s):
    # masque à gaz fondu
    s.c(sculpter([ellipsoide((0.06, 0.2, 0), (0.3, 0.42, 0.38)), ellipsoide((0.24, -0.16, 0), (0.24, 0.24, 0.24)), capsule((0.3, -0.2, 0.1), (0.36, -0.42, 0.34), 0.14, 0.15), capsule((0.3, -0.2, -0.1), (0.36, -0.42, -0.34), 0.14, 0.15)],
                 [ellipsoide((0.42, 0.18, 0.2), (0.2, 0.13, 0.14)), ellipsoide((0.42, 0.18, -0.2), (0.2, 0.13, 0.14))], 0.035, 2200))
    for c in (1, -1):
        s.l(ellipsoide((0.24, 0.18, 0.2 * c), (0.09, 0.11, 0.12), u=12, v=8))
        s.c(tube_chemin([(0.33 + 0.02 * math.cos(k), 0.18 + 0.145 * math.sin(k * math.pi / 10), 0.2 * c + 0.155 * math.cos(k * math.pi / 10)) for k in range(21)], 0.025, 6, bouts=False))
        s.c(tube_chemin(spline([(0.38, -0.46, 0.4 * c), (0.4, -0.72, 0.62 * c), (0.2, -0.7, 0.95 * c), (0.05, -0.4, 1.1 * c)], 9), 0.09, 9, gaine=0.2))
        s.c(axe_tour([(0, 0.15), (0.05, 0.16), (0.1, 0.13)], (0.42, -0.45, 0.36 * c), (1, -0.4, 0.35 * c), 12))
    al = _rd.Random(9)
    for i in range(12):  # coulures
        z = al.uniform(-0.45, 0.45)
        y = al.uniform(-0.5, 0.0)
        lg = al.uniform(0.16, 0.4)
        s.l(goutte((0.31 - abs(z) * 0.3, y, z), lg, 0.045, 1))


def embleme_graffiti(s):
    # monstre rieur en éclaboussure
    pts = []
    al = _rd.Random(12)
    for i in range(26):
        a_ = i / 26 * 2 * math.pi
        r = (0.62 + (0.24 if i % 2 else 0.0)) * al.uniform(0.86, 1.12)
        pts.append((math.cos(a_) * r * 1.15, math.sin(a_) * r))
    s.c(plaque_forme(pts, 0.0, 0.09, 0.012))
    for c, r in ((1, 0.2), (-1, 0.15)):
        s.c(ellipsoide((0.1, 0.2, 0.24 * c), (0.07, r, r), u=14, v=9))
        s.l(ellipsoide((0.17, 0.18, 0.22 * c), (0.025, r * 0.42, r * 0.42), u=8, v=6))
    bouche = [(0.5 * math.cos(math.pi + k * math.pi / 10), -0.1 + 0.36 * math.sin(math.pi + k * math.pi / 10)) for k in range(11)]
    s.l(plaque_forme(bouche, 0.09, 0.03, 0))
    for i in range(-3, 4):
        s.c(griffe((0.125, -0.1, i * 0.12), (0, -1, 0), (1, 0, 0), 0.15, 0.11, 0.03, 0, 0, 2, 0))
    for i in range(9):
        a_ = al.uniform(0, 6.28)
        r = al.uniform(0.85, 1.1)
        s.c(ellipsoide((0.03, math.sin(a_) * r, math.cos(a_) * r), (0.035, al.uniform(0.04, 0.09), al.uniform(0.04, 0.09)), u=9, v=6))


def embleme_circuit(s):
    # réacteur : anneaux, bobines, cœur
    for r, x, ep in ((0.62, 0.0, 0.07), (0.42, 0.08, 0.05)):
        s.c(tube_chemin([(x, r * math.sin(k * math.pi / 16), r * math.cos(k * math.pi / 16)) for k in range(33)], ep, 4, bouts=False))
    for k in range(8):
        a_ = k * math.pi / 4
        s.c(boite((0.14, 0.2, 0.14), (0.05, math.sin(a_) * 0.6, math.cos(a_) * 0.6), (math.degrees(-a_) + 90, 0, 0), b=0.015))
        s.l(boite((0.03, 0.1, 0.05), (0.13, math.sin(a_) * 0.6, math.cos(a_) * 0.6), (math.degrees(-a_) + 90, 0, 0)))
        s.c(tube_chemin([(0.02, math.sin(a_) * 0.66, math.cos(a_) * 0.66), (0.02, math.sin(a_) * 0.95, math.cos(a_) * 0.95), (0.02, math.sin(a_ + 0.35) * 1.12, math.cos(a_ + 0.35) * 1.12)], 0.022, 4))
        s.l(ellipsoide((0.03, math.sin(a_ + 0.35) * 1.12, math.cos(a_ + 0.35) * 1.12), (0.03, 0.045, 0.045), u=7, v=5))
    s.l(ellipsoide((0.08, 0, 0), (0.13, 0.24, 0.24)))
    for k in range(3):
        a_ = k * 2 * math.pi / 3
        s.c(griffe((0.12, math.sin(a_) * 0.4, math.cos(a_) * 0.4), (0.2, -math.sin(a_), -math.cos(a_)), (1, 0, 0), 0.34, 0.16, 0.06, 0, 0.1, 4, 0.1))


def embleme_neon(s):
    # cube qui bugue : morceaux décalés
    al = _rd.Random(21)
    for i in range(46):
        r = al.uniform(0.0, 0.85) ** 0.8
        a_ = al.uniform(0, 6.28)
        t = al.uniform(0.07, 0.2) * (1.15 - r * 0.7)
        p = (al.uniform(0, 0.16) * (1 - r), round(math.sin(a_) * r / 0.07) * 0.07, round(math.cos(a_) * r * 1.2 / 0.07) * 0.07)
        (s.l if i % 3 == 0 else s.c)(boite((t * al.uniform(0.7, 1.5), t, t * al.uniform(0.7, 2.2)), p, b=0.008, seg=1))


def embleme_carbone(s):
    # blindage de course : lames d'aileron superposées et vis
    for i in range(6):
        s.c(griffe((0.01 + i * 0.018, 0.42 - i * 0.16, -0.62 + i * 0.03), (0, -0.12, 1), (1, 0, 0), 1.35 - i * 0.07, 0.2, 0.05, 0.12, 0.06, 6, 0.1))
        s.l(griffe((0.02 + i * 0.018, 0.34 - i * 0.16, -0.55 + i * 0.03), (0, -0.12, 1), (1, 0, 0), 1.1 - i * 0.07, 0.035, 0.03, 0.12, 0.05, 5, 0))
    for y in (0.42, -0.42):
        s.c(vis_hex((0.05, y, -0.62), (1, 0, 0), 0.06))


def embleme_desert(s):
    # scarabée ailé
    s.c(sculpter([ellipsoide((0.08, -0.05, 0), (0.2, 0.4, 0.3)), ellipsoide((0.1, 0.36, 0), (0.16, 0.16, 0.2)), ellipsoide((0.1, 0.54, 0), (0.1, 0.09, 0.13))], [boite((0.3, 0.7, 0.02), (0.3, -0.1, 0))], 0.035, 1400))
    ailes(s, 6, 1.05, 0.0)
    for c in (1, -1):
        s.c(griffe((0.1, 0.58, 0.08 * c), (0, 1, 0.6 * c), (1, 0, 0), 0.26, 0.07, 0.05, -1.1 * c, 0.05))
        for k in range(3):
            s.c(corne([(0.08, 0.2 - k * 0.22, 0.24 * c), (0.16, 0.22 - k * 0.26, 0.42 * c), (0.06, 0.02 - k * 0.28, 0.56 * c)], 0.035, 0.008, 1, 0, 6))
    s.l(ellipsoide((0.12, 0.84, 0), (0.07, 0.12, 0.12)))


def embleme_foret(s):
    # tigre
    tete(s, 0.2, 1.08, tri=2800)
    for c in (1, -1):
        s.c(corne([(0.02, 0.5, 0.26 * c), (0.04, 0.7, 0.34 * c), (0.03, 0.8, 0.36 * c)], 0.12, 0.03, 1, 0, 8))
        for k in range(3):
            s.l(griffe((0.36, 0.34 + k * 0.08, 0.06 * c), (0, 0.5, c), (1, 0, 0), 0.2, 0.05, 0.02, 0.3 * c, 0, 3, 0.2))
            s.c(griffe((0.14, -0.05 - k * 0.12, 0.34 * c), (0, -0.3, c), (1, 0, 0), 0.36, 0.13, 0.04, 0.5 * c, 0.08))
    for i in range(12):  # feuilles
        a_ = i / 12 * 2 * math.pi
        s.c(griffe((0.0, math.sin(a_) * 0.45, math.cos(a_) * 0.45), (0, math.sin(a_ + 0.3), math.cos(a_ + 0.3)), (1, 0, 0), 0.5, 0.2, 0.03, 0.5, 0.06, 5, 1.1))


# --- où poser les choses sur chaque arme (repère Roblox, avant agrandissement) ------
#  flancs : (z arrière, z avant, y bas, y haut, x)   embleme : (z, y, x, taille)
#  crete / ventre : lignes de points (z, y, x) où dressent des pointes   bouche : (z, y, rayon)
ANCRAGES = {
    "Pulsar": {"flancs": [(0.0, -0.7, 0.06, 0.48, 0.137), (-0.78, -1.76, 0.22, 0.47, 0.142), (0.5, 1.08, 0.2, 0.44, 0.103), (0.1, -0.05, -0.3, 0.0, 0.088), (-0.36, -0.53, -0.42, -0.04, 0.096)], "embleme": (-0.5, 0.28, 0.142, 0.31), "medaillon": (0.55, 0.36, 0.105, 0.075),
               "crete": [(z, 0.5, 0.115) for z in (0.05, -0.62, -0.8, -0.98, -1.16, -1.34, -1.52, -1.7)], "crete_crosse": [(z, 0.47, 0.06) for z in (0.52, 1.0, 1.08)],
               "ventre": [(-0.76, 0.18, 0.07), (-0.92, 0.18, 0.07), (-1.2, 0.18, 0.07), (-1.8, 0.2, 0.07)], "ventre_crosse": [(0.68, 0.16, 0.05), (0.8, 0.06, 0.05), (0.92, -0.03, 0.05), (1.04, -0.1, 0.05)],
               "bouche": (-2.1, 0.34, 0.088), "chargeur": (-0.46, -0.2, 0.096, 0.12)},
    "Eventail": {"flancs": [(0.18, -0.8, 0.1, 0.5, 0.172), (-0.9, -1.88, 0.32, 0.52, 0.132), (0.28, 1.05, 0.2, 0.46, 0.112), (0.1, -0.05, -0.3, 0.02, 0.093), None], "embleme": (-0.6, 0.31, 0.2, 0.31), "medaillon": (0.4, 0.4, 0.112, 0.08),
                 "crete": [(z, 0.52, 0.12) for z in (0.12, -0.3, -0.72)] + [(z, 0.53, 0.1) for z in (-0.95, -1.15, -1.35, -1.55, -1.75)], "crete_crosse": [(z, 0.48, 0.07) for z in (0.36, 1.0, 1.1)],
                 "ventre": [(-0.78, 0.08, 0.08), (-0.6, 0.05, 0.08), (-0.3, 0.05, 0.08), (-1.86, 0.15, 0.05)], "ventre_crosse": [(0.45, 0.13, 0.05), (0.62, 0.1, 0.05), (0.85, 0.05, 0.05), (1.02, -0.07, 0.05)],
                 "bouche": (-2.02, 0.4, 0.142), "chargeur": None},
    "Comete": {"flancs": [(0.85, 0.2, 0.36, 0.66, 0.272), (-0.1, -0.85, 0.24, 0.36, 0.25), (-1.05, -1.65, 0.34, 0.6, 0.272), (0.1, -0.05, -0.2, 0.14, 0.093), None], "embleme": (-1.38, 0.47, 0.3, 0.34), "medaillon": (0.55, 0.47, 0.3, 0.1),
               "crete": [(z, 0.8, 0.15) for z in (0.25, -0.05, -0.75, -1.0)] + [(z, 0.72, 0.06) for z in (-1.3, -1.5, 0.6, 0.8)], "crete_crosse": [],
               "ventre": [(z, 0.2, 0.05) for z in (-0.75, -0.6, -1.4, -1.6, 0.55, 0.8)], "ventre_crosse": [], "bouche": (-2.02, 0.46, 0.345), "chargeur": None},
    "Aiguille": {"flancs": [(0.0, -1.05, 0.1, 0.48, 0.132), (-1.42, -2.5, 0.2, 0.42, 0.062), (0.36, 1.18, 0.12, 0.42, 0.102), (0.1, -0.05, -0.32, 0.0, 0.088), (-0.33, -0.61, -0.18, 0.06, 0.088)], "embleme": (-0.72, 0.29, 0.19, 0.29), "medaillon": (0.42, 0.33, 0.125, 0.07),
                 "crete": [(z, 0.48, 0.12) for z in (0.22, -0.95, -1.08)] + [(z, 0.45, 0.045) for z in (-1.55, -1.95, -2.35, -2.75)], "crete_crosse": [(z, 0.43, 0.07) for z in (0.45, 1.1, 1.2)],
                 "ventre": [(-1.05, 0.12, 0.08), (-0.85, 0.1, 0.08)] + [(z, 0.15, 0.04) for z in (-1.5, -1.9, -2.3, -2.7)], "ventre_crosse": [(0.62, 0.08, 0.05), (0.78, 0.04, 0.05), (0.96, -0.02, 0.05), (1.14, -0.14, 0.05)],
                 "bouche": (-2.84, 0.3, 0.12), "chargeur": (-0.47, -0.05, 0.088, 0.1)},
}


def recouvrir(s, anc, forme, densite, graine, lesquelles=None, lueurs=0.3):
    """Recouvre les flancs de formes qui se chevauchent, couchées vers l'arrière comme dans le vent.
    forme(p, direction, normale, taille, alea) → objet"""
    al = _rd.Random(graine)
    ez, ey, _, er = anc["embleme"]
    for zi, (z0, z1, y0, y1, x) in zones(s, anc, lesquelles):
        n = max(3, int(abs(z1 - z0) * (y1 - y0) * densite * (0.9 if zi < 3 else 1.3)))
        for i in range(n):
            t = (i + al.random()) / n  # d'avant en arrière, pour bien se chevaucher
            z = z1 + (z0 - z1) * t
            y = y0 + (y1 - y0) * ((i * 0.618) % 1.0)
            if math.hypot(z - ez, y - ey) < er * 0.62:
                continue
            taille = al.uniform(0.75, 1.3) * (1.0, 0.62, 1.0, 0.5, 0.6)[zi]
            vers = (0, al.uniform(-0.35, 0.35) + (y - (y0 + y1) / 2) * 2.2, 1) if zi < 3 else (0, -1, al.uniform(-0.45, 0.45) + 0.2)
            for cote in (1, -1):
                etat = al.getstate()
                ob = forme((x * cote - 0.004 * cote, y, z), vers, (cote, 0, 0), taille, al)
                (s.l if (i % 100) / 100 < 0 else s.c)(ob)
                if cote == 1:
                    al.setstate(etat)
        # lueur qui déborde sous les plaques
        for q in range(int(lueurs * (10 if zi < 3 else 4))):
            z = z1 + (z0 - z1) * (q + 0.5) / max(1, int(lueurs * 10))
            y = y0 + (y1 - y0) * (0.2 + 0.6 * ((q * 0.38) % 1.0))
            if math.hypot(z - ez, y - ey) < er * 0.8:
                continue
            for cote in (1, -1):
                s.l(griffe((x * cote, y, z), (0, 0.25 * (-1) ** q, 1) if zi < 3 else (0, -1, 0.2 * (-1) ** q), (cote, 0, 0), 0.24 if zi < 3 else 0.12, 0.06 if zi < 3 else 0.035, 0.012, 0.3, 0.0, 5, 0.8))


def cretes(s, anc, f, crosse=True, ventre=True):
    """f(p, haut, taille, i) : pose une pointe sur le dessus (haut=1) ou le dessous (haut=-1)."""
    for i, (z, y, x) in enumerate(anc["crete"]):
        for c in (1, -1):
            f((x * c, y, z), 1, 1.0, i, c)
    if crosse:
        for i, (z, y, x) in enumerate(anc["crete_crosse"]):
            for c in (1, -1):
                f((x * c, y, z), 1, 0.8, i, c)
    if ventre:
        for i, (z, y, x) in enumerate(anc["ventre"] + anc["ventre_crosse"]):
            for c in (1, -1):
                f((x * c, y, z), -1, 0.9, i, c)


def poser_embleme(s, anc, fabrique, profondeur=0.55, tourner_=0.0, taille=1.0):
    z, y, x, t = anc["embleme"]
    t *= taille
    for cote in (1, -1):
        e = Sculpture()
        fabrique(e)
        m = Matrix.Translation(Vector((x * cote * 0.97, y, z))) @ Matrix.Diagonal((t * profondeur * cote, t, t, 1)) @ rot_roblox(tourner_, 0, 0).to_4x4()
        for ob in e.corps:
            s.c(transformer(ob, m))
        for ob in e.lueurs:
            s.l(transformer(ob, m))


def poser_medaillon(s, anc, fabrique):
    z, y, x, t = anc["medaillon"]
    for cote in (1, -1):
        e = Sculpture()
        fabrique(e)
        m = Matrix.Translation(Vector((x * cote, y, z))) @ Matrix.Diagonal((t * cote, t, t, 1))
        for ob in e.corps:
            s.c(transformer(ob, m))
        for ob in e.lueurs:
            s.l(transformer(ob, m))


def couronne_bouche(s, anc, n, f):
    """f(p, direction radiale, i) autour du bout du canon."""
    z, y, r = anc["bouche"]
    for i in range(n):
        a_ = i / n * 2 * math.pi + math.pi / n
        d = (math.cos(a_), math.sin(a_), 0)
        f((d[0] * r, y + d[1] * r, z), d, i)


# --- les thèmes -------------------------------------------------------------
def _epine(courbe, lg, larg, vers_arriere=0.5):
    def f(s):
        def pose(p, h, t, i, c):
            taille = t * (1.0 + 0.35 * ((i * 7) % 3) / 2)
            s.c(griffe(p, (0.12 * c, h, vers_arriere), (c, 0, 0), lg * taille, larg * taille, 0.022, courbe * h * c, 0.02))
        return pose
    return f


def orne_dragon(s, anc):
    recouvrir(s, anc, lambda p, d, n, t, al: griffe(p, d, n, 0.12 * t, 0.12 * t, 0.024, 0, 0.022 * t, 4, 1.0), 210, 2, lueurs=0.5)
    poser_embleme(s, anc, embleme_dragon, 0.58, taille=1.12)
    cretes(s, anc, lambda p, h, t, i, c: s.c(griffe(p, (0.1 * c, h, 0.9), (c, 0, 0), 0.15 * t, 0.1 * t, 0.018, -0.7 * h * c, 0.01, 5, 0.6)))
    couronne_bouche(s, anc, 8, lambda p, d, i: s.c(griffe(p, (d[0] * 0.5, d[1] * 0.5, -1 if i % 2 else 1), d, 0.2, 0.08, 0.03, 0, 0.08)))


def orne_celeste(s, anc):
    recouvrir(s, anc, lambda p, d, n, t, al: griffe(p, d, n, 0.26 * t, 0.07 * t, 0.014, al.uniform(-0.25, 0.25), 0.03 * t, 5, 1.0), 95, 3, lueurs=0.25)
    poser_embleme(s, anc, embleme_celeste, 0.6, taille=1.08)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(griffe(p, (0.25 * c, h * (1.0 - 0.28 * q), 0.55 + 0.35 * q), (c, 0, 0), (0.19 - 0.03 * q) * t, 0.05 * t, 0.012, -0.25 * h * c, 0.02, 5, 0.9)) for q in range(3)], ventre=False)
    couronne_bouche(s, anc, 10, lambda p, d, i: s.c(griffe(p, (d[0] * 0.3, d[1] * 0.3, -1), d, 0.2 if i % 2 else 0.13, 0.05, 0.02, 0, 0.05)))
    z, y, r = anc["bouche"]
    s.l(tore(r + 0.07, 0.009, (0, y, z - 0.12), 30, 6))


def orne_or(s, anc):
    def volute(p, d, n, t, al):
        dd = v3(d).normalized(); nn = v3(n)
        cote = nn.cross(dd).normalized()
        sens = 1 if al.random() < 0.5 else -1
        pts = []
        for k in range(13):
            a_ = k * 0.52
            r = 0.055 * t * (1 - k / 14)
            pts.append(v3(p) + nn * 0.008 + dd * (0.09 * t * (1 - k / 12) + math.cos(a_) * r) + cote * sens * math.sin(a_) * r)
        return tube_chemin(pts, 0.009 * t, 6, rayons=[max(0.003, 0.011 * t * (1 - k / 16)) for k in range(13)])
    recouvrir(s, anc, volute, 120, 5, lueurs=0.0)
    poser_embleme(s, anc, embleme_or, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(griffe(p, (0.1 * c, h, 0.1 + 0.7 * q), (c, 0, 0), (0.1 + 0.03 * (q == 0)) * t, 0.045 * t, 0.018, -1.3 * h * c * (1 if q else 0.2), 0.0, 6, 0.7)) for q in (0, 1, -1)])
    couronne_bouche(s, anc, 8, lambda p, d, i: s.c(griffe(p, (d[0] * 0.6, d[1] * 0.6, -1), d, 0.14, 0.07, 0.03, 0, 0.07, 5, 0.6)))


def orne_givre(s, anc):
    recouvrir(s, anc, lambda p, d, n, t, al: cristal(p, (n[0] * al.uniform(0.35, 0.9), v3(d).y + al.uniform(-0.5, 0.5), 1), 0.17 * t, 0.024 * t), 110, 6, lueurs=0.35)
    poser_embleme(s, anc, embleme_givre, 0.6)
    al = _rd.Random(2)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(cristal(p, (al.uniform(0, 0.5) * c, h, al.uniform(-0.3, 0.7)), al.uniform(0.09, 0.19) * t, al.uniform(0.014, 0.026))) for _ in range(3)])
    couronne_bouche(s, anc, 9, lambda p, d, i: s.c(cristal(p, (d[0], d[1], -1.3), 0.12 + 0.07 * (i % 3), 0.022)))


def orne_abysses(s, anc):
    al = _rd.Random(3)
    for zi, (z0, z1, y0, y1, x) in zones(s, anc):
        for c in (1, -1):
            for k in range(3 if zi < 3 else 1):
                pts = []
                n = 7
                ph = al.uniform(0, 6)
                for q in range(n):
                    t = q / (n - 1)
                    pts.append((x * c + 0.018 * c, y0 + (y1 - y0) * (0.2 + 0.3 * k) + 0.05 * math.sin(ph + t * 7), z1 + (z0 - z1) * t))
                s.c(corne(pts, 0.03, 0.01, 1, 0, 7))
                ch = spline(pts, 4)
                for q in range(1, len(ch) - 1, 3):
                    s.l(ellipsoide(ch[q] + Vector((0.026 * c * (1 - 0.6 * q / len(ch)), 0, 0)), (0.006, 0.011, 0.011), u=5, v=3))
    poser_embleme(s, anc, embleme_abysses, 0.6, taille=1.12)
    cretes(s, anc, lambda p, h, t, i, c: s.c(corne([p, (p[0] + 0.03 * c, p[1] + 0.07 * h * t, p[2] + 0.03), (p[0] + 0.02 * c, p[1] + 0.13 * h * t, p[2] + 0.1), (p[0], p[1] + 0.1 * h * t, p[2] + 0.15)], 0.022 * t, 0.004, 1, 0, 6)))
    couronne_bouche(s, anc, 8, lambda p, d, i: s.c(corne([p, (p[0] + d[0] * 0.05, p[1] + d[1] * 0.05, p[2] - 0.1), (p[0] + d[0] * 0.12, p[1] + d[1] * 0.12, p[2] - 0.17), (p[0] + d[0] * 0.14, p[1] + d[1] * 0.14, p[2] - 0.1)], 0.026, 0.005, 1, 0, 7)))


def orne_vapeur(s, anc):
    al = _rd.Random(4)
    for zi, (z0, z1, y0, y1, x) in zones(s, anc):
        for c in (1, -1):
            for k in range((3, 4, 3, 1, 2)[zi]):
                e = Sculpture()
                engrenage(e, 1.0, 0, 0, 0, 10 + k, 0.35, 5)
                r = al.uniform(0.06, 0.1) * (1, 0.8, 1, 0.6, 0.65)[zi]
                z = z1 + (z0 - z1) * (k + 0.5) / (3, 4, 3, 1, 2)[zi]
                if math.hypot(z - anc["embleme"][0], 0) < anc["embleme"][3]:
                    r *= 0.6
                m = Matrix.Translation(Vector((x * c, y0 + (y1 - y0) * (0.25 + 0.5 * (k % 2)), z))) @ Matrix.Diagonal((r * 0.35 * c, r, r, 1))
                for ob in e.corps:
                    s.c(transformer(ob, m))
            y = y1 - 0.03
            s.c(tube_chemin(spline([(x * c + 0.02 * c, y, z1), (x * c + 0.03 * c, y - 0.03, (z0 + z1) / 2), (x * c + 0.02 * c, y, z0)], 6), 0.013, 8))
            for q in range(5):
                s.c(vis_hex((x * c, y0 + 0.02, z1 + (z0 - z1) * (q + 0.5) / 5), (c, 0, 0), 0.009))
    poser_embleme(s, anc, embleme_vapeur, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: s.c(axe_tour([(0, 0.02 * t), (0.05 * t, 0.02 * t), (0.055 * t, 0.028 * t), (0.075 * t, 0.028 * t), (0.08 * t, 0.018 * t)], p, (0.25 * c, h, 0.15), 10)))
    z, y, r = anc["bouche"]
    for q in range(3):
        s.c(tore(r + 0.012, 0.014, (0, y, z - 0.06 * q), 24, 7))


def orne_sakura(s, anc):
    al = _rd.Random(13)
    for zi, (z0, z1, y0, y1, x) in zones(s, anc):
        for c in (1, -1):
            etat = al.getstate()
            pts = [(x * c + 0.012 * c, y0 + (y1 - y0) * (0.3 + 0.4 * ((k * 0.62) % 1)), z1 + (z0 - z1) * k / 5) for k in range(6)]
            s.c(corne(pts, 0.017, 0.006, 1, 0, 6))
            for k in range(1, 6):
                p = v3(pts[k])
                s.c(corne([p, p + Vector((0.01 * c, 0.05 * (-1) ** k, 0.05)), p + Vector((0.015 * c, 0.09 * (-1) ** k, 0.12))], 0.01, 0.003, 1, 0, 5))
                for q in range(2 if zi < 3 else 1):
                    fleur(s, p + Vector((0.012 * c, al.uniform(-0.09, 0.09), al.uniform(-0.09, 0.09))), al.uniform(0.045, 0.075), al.random(), normale=(c, 0, 0))
            if c == 1:
                al.setstate(etat)
    poser_embleme(s, anc, embleme_sakura, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: fleur(s, p, 0.055 * t, i * 0.13, normale=(c, h * 0.8, 0)))
    couronne_bouche(s, anc, 7, lambda p, d, i: fleur(s, p, 0.06, i * 0.1, normale=d))


def orne_cosmos(s, anc):
    recouvrir(s, anc, lambda p, d, n, t, al: cristal(p, (n[0] * al.uniform(0.2, 0.6), v3(d).y, 1), 0.15 * t, 0.022 * t, 5, 0.35), 75, 9, lueurs=0.4)
    poser_embleme(s, anc, embleme_cosmos, 0.62)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(griffe(p, (0.1 * c, h, 0.75), (c, 0, 0), 0.16 * t, 0.055 * t, 0.02, -1.5 * h * c, 0.02, 7, 0.4)), s.l(ellipsoide((p[0], p[1] + 0.06 * h, p[2] + 0.12), (0.011, 0.011, 0.011), u=6, v=5))])
    z, y, r = anc["bouche"]
    for q, inc in enumerate((14, -18)):
        ob = tore(r + 0.06 + 0.03 * q, 0.009, (0, 0, 0), 28, 6)
        s.l(placer(ob, (0, y, z - 0.05), (inc, inc * 0.6, 0)))


def goutte(p, lg, r, cote):
    """Coulure : mince en haut, une perle ronde en bas."""
    x, y, z = p
    ch = [(x, y, z), (x + 0.004 * cote, y - lg * 0.4, z), (x + 0.007 * cote, y - lg * 0.75, z), (x + 0.008 * cote, y - lg * 0.9, z), (x + 0.007 * cote, y - lg, z)]
    return tube_chemin(ch, r, 7, rayons=[r * 0.9, r * 0.42, r * 0.6, r * 1.15, r * 0.35])


def orne_toxique(s, anc):
    al = _rd.Random(17)
    for zi, (z0, z1, y0, y1, x) in zones(s, anc):
        for c in (1, -1):
            for k in range(9 if zi < 3 else 3):
                z = z1 + (z0 - z1) * (k + al.random()) / (9 if zi < 3 else 3)
                lg = al.uniform(0.08, 0.2)
                y = y1 - al.uniform(0, 0.08)
                s.l(goutte((x * c, y, z), lg, 0.017, c))
            for k in range(8 if zi < 3 else 3):
                r = al.uniform(0.012, 0.034)
                (s.l if k % 2 else s.c)(ellipsoide((x * c, y0 + (y1 - y0) * al.random(), z1 + (z0 - z1) * al.random()), (r, r, r), u=9, v=6))
            s.c(tube_chemin(spline([(x * c, y0 + 0.02, z1), (x * c + 0.05 * c, y0 - 0.02, z1 + (z0 - z1) * 0.35), (x * c + 0.03 * c, y0 + 0.05, z1 + (z0 - z1) * 0.7), (x * c, y0 + 0.04, z0)], 12), 0.02, 8, gaine=0.2))
    poser_embleme(s, anc, embleme_toxique, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: s.c(axe_tour([(0, 0.012), (0.04 * t, 0.012), (0.045 * t, 0.02), (0.06 * t, 0.02), (0.065 * t, 0.01)], p, (0.3 * c, h, 0), 8)) if h > 0 else s.l(goutte(p, 0.1 * t, 0.014, c)))


def orne_graffiti(s, anc):
    def eclat(p, d, n, t, al):
        return griffe(p, d, n, 0.15 * t, 0.1 * t, 0.02, al.uniform(-0.6, 0.6), 0.02, 4, 0.9)
    recouvrir(s, anc, eclat, 80, 19, lueurs=0.4)
    poser_embleme(s, anc, embleme_graffiti, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: s.c(griffe(p, (0.1 * c, h, 0.2 * (-1) ** i), (c, 0, 0), 0.12 * t, 0.08 * t, 0.018, 0.3 * (-1) ** i, 0.0, 4, 0.7)))


def orne_circuit(s, anc):
    al = _rd.Random(23)
    for zi, (z0, z1, y0, y1, x) in zones(s, anc):
        for c in (1, -1):
            etat = al.getstate()
            for k in range(12 if zi < 3 else 4):
                z, y = z1 + (z0 - z1) * al.random(), y0 + (y1 - y0) * al.random()
                l_, h_ = al.uniform(0.04, 0.1), al.uniform(0.025, 0.06)
                if math.hypot(z - anc["embleme"][0], y - anc["embleme"][1]) < anc["embleme"][3] * 0.7:
                    continue
                s.c(boite((0.03, h_, l_), (x * c + 0.008 * c, y, z), b=0.004, seg=1))
                s.l(boite((0.006, h_ * 0.35, l_ * 0.6), (x * c + 0.024 * c, y, z)))
            for k in range(4):
                y = y0 + (y1 - y0) * (0.15 + 0.23 * k)
                s.l(tube_chemin([(x * c + 0.006 * c, y, z1), (x * c + 0.006 * c, y, z1 + (z0 - z1) * 0.4), (x * c + 0.006 * c, y + 0.04, z1 + (z0 - z1) * 0.45), (x * c + 0.006 * c, y + 0.04, z0)], 0.0045, 4))
            if c == 1:
                al.setstate(etat)
    poser_embleme(s, anc, embleme_circuit, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(boite((0.018, 0.09 * t, 0.05), (p[0], p[1] + 0.03 * h * t, p[2]), (0, 0, -14 * c * h), b=0.004)), s.l(boite((0.021, 0.012, 0.052), (p[0] + 0.012 * c, p[1] + 0.06 * h * t, p[2]), (0, 0, -14 * c * h)))])


def orne_neon(s, anc):
    def pixel(p, d, n, t, al):
        c = 0.035 * al.choice((1, 1, 1.5, 2))
        return boite((c * al.uniform(0.6, 1.4), c, c * al.choice((1, 2, 3))), (p[0], round(p[1] / 0.035) * 0.035, round(p[2] / 0.035) * 0.035), b=0.004, seg=1)
    recouvrir(s, anc, pixel, 100, 25, lueurs=0.0)
    al = _rd.Random(26)
    for zi, (z0, z1, y0, y1, x) in zones(s, anc):
        for k in range(9):
            z, y = z1 + (z0 - z1) * al.random(), y0 + (y1 - y0) * al.random()
            for c in (1, -1):
                s.l(boite((0.03, 0.02, al.choice((0.04, 0.08, 0.14))), (x * c + 0.01 * c, round(y / 0.035) * 0.035, z)))
    poser_embleme(s, anc, embleme_neon, 0.6)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(boite((0.035, 0.035, 0.05), (p[0], p[1] + h * (0.02 + 0.045 * q), p[2] + 0.02 * q * (-1) ** i), b=0.004, seg=1)) for q in range(1 + i % 3)])


def orne_carbone(s, anc):
    def aileron(p, d, n, t, al):
        return griffe(p, (0, 0.12, 1), n, 0.32 * t, 0.075 * t, 0.018, 0.1, 0.045 * t, 5, 0.1)
    recouvrir(s, anc, aileron, 55, 27, lueurs=0.35)
    poser_embleme(s, anc, embleme_carbone, 0.5)
    cretes(s, anc, lambda p, h, t, i, c: s.c(griffe(p, (0.15 * c, h * 0.55, 1), (c, 0, 0), 0.2 * t, 0.07 * t, 0.014, 0.1 * h * c, 0.02, 5, 0.1)))


def orne_desert(s, anc):
    # bandes de tissu enroulées, dents d'os, plumes et scarabée
    for zi, (z0, z1, y0, y1, x) in zones(s, anc, (0, 1)):
        for k in range(4):
            z = z1 + (z0 - z1) * (0.12 + 0.05 * k)
            for c in (1, -1):
                s.c(griffe((x * c, y0 - 0.01, z), (0, 1, 0.12), (c, 0, 0), (y1 - y0) * 1.15, 0.05, 0.012, 0.0, 0.0, 5, 0.0, 0.02))
    poser_embleme(s, anc, embleme_desert, 0.5)
    cretes(s, anc, lambda p, h, t, i, c: s.c(corne([p, (p[0] + 0.02 * c, p[1] + 0.05 * h * t, p[2] + 0.02), (p[0] + 0.02 * c, p[1] + 0.09 * h * t, p[2] + 0.06)], 0.016 * t, 0.003, 1, 0, 6)) if i % 2 == 0 else None)


def orne_foret(s, anc):
    recouvrir(s, anc, lambda p, d, n, t, al: griffe(p, d, n, 0.13 * t, 0.065 * t, 0.012, al.uniform(-0.5, 0.5), 0.03 * t, 5, 1.2), 90, 31, lueurs=0.0)
    poser_embleme(s, anc, embleme_foret, 0.56, taille=1.08)
    cretes(s, anc, lambda p, h, t, i, c: [s.c(griffe(p, (0.3 * c, h, 0.5 * q), (c, 0, 0), 0.11 * t, 0.055 * t, 0.012, 0.4 * q * c, 0.02, 5, 1.1)) for q in (-1, 1)])


#  sculpture, puis matière : fond, arête (usée, claire), creux (couleur qui brille au fond), métal, rugosité
ORNEMENTS = {
    "Desert": (orne_desert, ((0.42, 0.3, 0.17), (0.85, 0.72, 0.5), (0.12, 0.06, 0.02), 0.1, 0.7)),
    "Foret": (orne_foret, ((0.05, 0.085, 0.03), (0.3, 0.4, 0.14), (0.008, 0.02, 0.005), 0.0, 0.6)),
    "Carbone": (orne_carbone, ((0.025, 0.025, 0.028), (0.35, 0.35, 0.37), (0.5, 0.12, 0.0), 0.6, 0.3)),
    "Toxique": (orne_toxique, ((0.12, 0.1, 0.06), (0.4, 0.36, 0.24), (0.14, 0.4, 0.01), 0.6, 0.5)),
    "Graffiti": (orne_graffiti, ((0.8, 0.06, 0.3), (1.0, 0.85, 0.2), (0.02, 0.25, 0.6), 0.0, 0.35)),
    "Neon": (orne_neon, ((0.02, 0.02, 0.026), (0.3, 0.3, 0.36), (0.5, 0.0, 0.3), 0.2, 0.35)),
    "Givre": (orne_givre, ((0.16, 0.45, 0.68), (0.9, 0.97, 1.0), (0.01, 0.12, 0.32), 0.05, 0.12)),
    "Circuit": (orne_circuit, ((0.015, 0.03, 0.032), (0.7, 0.5, 0.2), (0.0, 0.3, 0.18), 0.7, 0.3)),
    "Or": (orne_or, ((1.0, 0.55, 0.12), (1.0, 0.86, 0.5), (0.2, 0.07, 0.01), 1.0, 0.18)),
    "Sakura": (orne_sakura, ((0.9, 0.3, 0.45), (1.0, 0.82, 0.86), (0.4, 0.02, 0.1), 0.0, 0.3)),
    "Vapeur": (orne_vapeur, ((0.7, 0.4, 0.12), (1.0, 0.78, 0.4), (0.06, 0.16, 0.12), 1.0, 0.28)),
    "Dragon": (orne_dragon, ((0.2, 0.008, 0.006), (0.95, 0.42, 0.1), (0.5, 0.04, 0.0), 0.6, 0.3)),
    "Cosmos": (orne_cosmos, ((0.03, 0.015, 0.11), (0.62, 0.45, 1.0), (0.3, 0.02, 0.4), 0.7, 0.16)),
    "Abysses": (orne_abysses, ((0.006, 0.07, 0.09), (0.2, 0.6, 0.55), (0.25, 0.03, 0.1), 0.1, 0.18)),
    "Celeste": (orne_celeste, ((0.84, 0.83, 0.8), (1.0, 0.72, 0.28), (0.6, 0.34, 0.08), 0.3, 0.22)),
}


def materiau_ornement(nom, matiere, masques):
    """Pierre ou métal sculpté : fond sombre, arêtes claires comme polies par l'usage, couleur vive au fond
    des creux (c'est ce qui donne l'impression que l'arme brûle de l'intérieur)."""
    fond, arete_c, creux_c, met, rug = matiere
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    g = Graphe(m)
    p = g.objet()
    img = g.image(masques)
    sep = g.n("ShaderNodeSeparateColor")
    g.brancher(sep.inputs[0], img.outputs["Color"])
    ao, arete = sep.outputs[0], sep.outputs[1]
    grain, gros = g.bruit(p, 55, 5, 0.65), g.bruit(p, 11, 4, 0.6)
    fissure, _ = g.voronoi(g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 9, 3), g.bruit(p, 10, 3), 0.0), 0.06)), 16, "DISTANCE_TO_EDGE")
    fente = g.fois(g.m("SUBTRACT", 1.0, g.lisse(fissure, 0.0, 0.03)), g.lisse(gros, 0.45, 0.6))
    c = g.melange_couleur(gros, tuple(x * 0.65 for x in fond), tuple(min(1, x * 1.35) for x in fond))
    c = g.melange_couleur(g.fois(grain, 0.3), c, (0, 0, 0))
    c = g.melange_couleur(g.fois(fente, 0.6), c, tuple(x * 0.25 for x in fond))
    u = g.lisse(g.plus(arete, g.fois(g.m("SUBTRACT", grain, 0.5), 0.5)), 0.25, 0.85)
    c = g.melange_couleur(g.fois(u, 0.8), c, arete_c)
    creux = g.lisse(g.plus(ao, g.fois(g.m("SUBTRACT", gros, 0.5), 0.3)), 0.25, 0.62)
    c = g.melange_couleur(g.fois(g.m("SUBTRACT", 1.0, creux), 0.95), c, creux_c)
    bump = g.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.5
    bump.inputs["Distance"].default_value = 0.004
    g.brancher(bump.inputs["Height"], g.plus(g.fois(grain, 0.5), g.fois(fente, -0.8)))
    return m, g, {"couleur": c, "metal": g.fois(met, creux), "rugosite": g.borne(g.plus(g.fois(grain, 0.2), g.m("MULTIPLY_ADD", u, -0.12, rug)), 0.05, 1.0),
                  "normale": bump.outputs["Normal"]}


def masques_objet(ob, nom, taille):
    m = bpy.data.materials.new(f"Masques_{nom}")
    m.use_nodes = True
    g = Graphe(m)
    ao = g.n("ShaderNodeAmbientOcclusion", samples=12, only_local=True)
    ao.inputs["Distance"].default_value = 0.09
    ar = g.n("ShaderNodeAmbientOcclusion", samples=12, only_local=True, inside=True)
    ar.inputs["Distance"].default_value = 0.012
    comb = g.n("ShaderNodeCombineColor")
    g.brancher(comb.inputs[0], ao.outputs["AO"])
    g.brancher(comb.inputs[1], g.lisse(g.m("SUBTRACT", 1.0, ar.outputs["AO"]), 0.1, 0.75))
    img = bpy.data.images.new(f"{nom}_masques", taille, taille, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    preparer_cuisson(24)
    cuire(ob, m, g, comb.outputs[0], img)
    sauver(img, img.name)
    return img


MAX_TRI_ORNEMENT = 17000
MAX_TRI_LUEUR = 5000


def fabriquer_ornement(arme_nom, skin_id):
    """Construit la sculpture d'un skin pour une arme. Renvoie {"Orne": objet, "OrneLum": objet}, en repère Blender."""
    s = Sculpture()
    ORNEMENTS[skin_id][0](s, ANCRAGES[arme_nom])
    res = {}
    for nom, liste in (("Orne", s.corps), ("OrneLum", s.lueurs), ("OrneVerre", s.glaces)):
        liste = [o for o in liste if o]
        if not liste:
            continue
        ob = joindre(liste, f"{nom}_{arme_nom}_{skin_id}")
        ob.name = ob.data.name = f"{nom}_{arme_nom}_{skin_id}"
        ob.data.transform(P4 @ Matrix.Scale(ECHELLE, 4))
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0002)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(38)
        bm.to_mesh(ob.data)
        bm.free()
        nb = len(ob.data.polygons)
        if nb > 13500:
            print(f"  {arme_nom} {skin_id} {nom} : {nb} triangles avant allègement")
        limite = MAX_TRI_ORNEMENT if nom == "Orne" else MAX_TRI_LUEUR
        if nb > limite:
            d = ob.modifiers.new("allege", "DECIMATE")
            d.ratio = limite / nb * 0.99
            appliquer(ob)
        res[nom] = ob
    return res


def rattraper_miettes(ob, taille):
    """Les triangles trop petits pour avoir un pixel à eux restent noirs : on leur prête la couleur
    d'un grand triangle proche, fait de la même matière."""
    att = ob.data.attributes.get("mat")
    if not att:
        return
    uv = ob.data.uv_layers.active.data
    grands, petits = {}, []
    for p in ob.data.polygons:
        t = [Vector(uv[i].uv) * taille for i in p.loop_indices]
        aire = (t[1] - t[0]).cross(t[2] - t[0])
        k = att.data[p.index].value
        if abs(aire) > 24:
            grands.setdefault(k, []).append((p.center.copy(), t))
            continue
        x0, x1 = min(q.x for q in t), max(q.x for q in t)
        y0, y1 = min(q.y for q in t), max(q.y for q in t)
        vu = False
        for x in range(int(x0), int(x1) + 1):
            for y in range(int(y0), int(y1) + 1):
                c = Vector((x + 0.5, y + 0.5))
                w = [(t[(i + 1) % 3] - t[i]).cross(c - t[i]) for i in range(3)]
                vu = vu or min(w) >= 0 or max(w) <= 0
        if not vu:
            petits.append((p, k))
    from mathutils import kdtree
    arbres = {}
    for k, liste in grands.items():
        arbres[k] = kdtree.KDTree(len(liste))
        for i, (c, _) in enumerate(liste):
            arbres[k].insert(c, i)
        arbres[k].balance()
    for p, k in petits:
        if k in arbres:
            t = grands[k][arbres[k].find(p.center)[1]][1]
            m = (t[0] + t[1] + t[2]) / 3
            for i, q in zip(p.loop_indices, t):
                uv[i].uv = (m + (q - m) * 0.25) / taille
    print(f"  {len(petits)} miettes rattrapées")


def cuire_ornement(objets, arme_nom, skin_id, taille):
    ob = objets["Orne"]
    deplier_uv(ob, 0.006 if skin_id not in COULEURS_COLLECTION else 0.0022)  # beaucoup de petites pièces : on serre
    nom = f"Orne_{arme_nom}_{skin_id}"
    mat, g, sorties = MATERIAUX_ORNEMENTS.get(skin_id, materiau_ornement)(nom + "_proc", ORNEMENTS[skin_id][1], masques_objet(ob, nom, taille))
    global TEX
    avant, TEX = TEX, taille
    images = {}
    for canal, nc in (("couleur", False), ("metal", True), ("rugosite", True), ("normale", True)):
        img = nouvelle_image(f"{nom}_{canal}", nc)
        preparer_cuisson(6)
        cuire(ob, mat, g, sorties[canal], img, "NORMAL" if canal == "normale" else "EMIT")
        sauver(img, img.name)
        images[canal] = img

    class _A:  # combiner_metal_rugosite et materiau_final attendent une « arme »
        pass
    a_ = _A()
    a_.nom = f"Orne_{arme_nom}"
    images["metal_rugosite"] = combiner_metal_rugosite(a_, {"id": skin_id}, images)
    TEX = avant
    rattraper_miettes(ob, taille)
    m = materiau_final(a_, {"id": skin_id}, images)
    ob.data.materials.clear()
    ob.data.materials.append(m)
    return m


DOSSIER_ORNEMENTS = os.path.join(DOSSIER_EXPORT, "ornements")
FICHIER_ORNEMENTS = os.path.join(RACINE, "src", "shared", "Ornements3D.luau")
TEX_ORNEMENT = next((int(a.split("=")[1]) for a in ARGS if a.startswith("--relief=")), 512)
SEULE_ARME = next((a.split("=")[1] for a in ARGS if a.startswith("--arme=")), None)


def materiau_glace(skin):
    """La glace, le verre et la gelée des sculptures, comme Roblox les montre (Glass, à moitié transparent)."""
    m = materiau_simple(f"Glace_{skin['id']}", tuple((c / 255) ** 2.2 for c in skin["verre"]))
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Alpha"].default_value = 0.6
    b.inputs["Roughness"].default_value = 0.06
    return m


def materiau_du_cache(arme, skin):
    """Refait le matériau final d'un skin à partir de ses textures déjà cuites."""
    images = {}
    for canal, nc in (("couleur", False), ("metal_rugosite", True), ("normale", True)):
        img = bpy.data.images.load(os.path.join(DOSSIER_TEXTURES, f"{arme.nom}_{skin['id']}_{canal}.png"))
        img.colorspace_settings.name = "Non-Color" if nc else "sRGB"
        images[canal] = img
    return materiau_final(arme, skin, images)


def cuire_ornements(demandes):
    """« --cuire-ornements=Demon,Dragon » : sculpte, cuit et range les reliefs, avec un aperçu de l'arme finie."""
    recharger_cuisson()
    os.makedirs(DOSSIER_ORNEMENTS, exist_ok=True)
    mv = materiau_simple("Verre", (0.6, 0.85, 1.0), transmission=0.8)
    for sid in demandes:
        skin = next(s for s in TOUS_LES_SKINS if s["id"] == sid)
        neon = materiau_simple(f"Lum_{sid}", tuple((c / 255) ** 2.2 for c in skin["neon"]), emission=2.2)
        for arme in ARMES.values():
            if SEULE_ARME and arme.nom != SEULE_ARME:
                continue
            obs = fabriquer_ornement(arme.nom, sid)
            cuire_ornement(obs, arme.nom, sid, TEX_ORNEMENT)
            bpy.data.libraries.write(os.path.join(DOSSIER_ORNEMENTS, f"{arme.nom}_{sid}.blend"), set(obs.values()), fake_user=True)
            print(f"  {arme.nom} {sid} : " + ", ".join(f"{k} {len(o.data.polygons)}" for k, o in obs.items()), flush=True)
            if not SANS_RENDU:
                for piece, m in (("Corps", materiau_du_cache(arme, skin)), ("Lumieres", neon), ("Verre", mv)):
                    if arme.objets.get(piece):
                        arme.objets[piece].data.materials.clear()
                        arme.objets[piece].data.materials.append(m)
                if "OrneLum" in obs:
                    obs["OrneLum"].data.materials.clear()
                    obs["OrneLum"].data.materials.append(neon)
                if "OrneVerre" in obs:
                    obs["OrneVerre"].data.materials.clear()
                    obs["OrneVerre"].data.materials.append(materiau_glace(skin))
                avant = dict(arme.objets)
                arme.objets.update(obs)
                preparer_rendu(24)
                vue_arme(arme, os.path.join(DOSSIER_APERCUS, f"{arme.nom}_{sid}_relief.png"), 1200, 560, "cote")
                arme.objets = avant
            for o in obs.values():
                supprimer(o)


def separer_mobile(ob, nom, suffixe):
    """Coupe un relief en deux : ce qui est fixe, et ce qui suit le chargeur."""
    att = ob.data.attributes.get("mob")
    vals = [d.value for d in att.data] if att else [0] * len(ob.data.polygons)
    ob.name = ob.data.name = "_" + ob.name  # libère le nom : les morceaux s'appellent exactement « Orne_Pulsar_Infernal »
    res = []
    for valeur, ajout in ((0, ""), (1, "Chargeur")):
        if valeur not in vals:
            continue
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        couche_ = bm.faces.layers.int.get("mob")
        if couche_ is not None:
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[couche_] != valeur], context="FACES")
        me = bpy.data.meshes.new(f"{nom}{ajout}_{suffixe}")
        bm.to_mesh(me)
        bm.free()
        for m in ob.data.materials:
            me.materials.append(m)
        res.append((nom + ajout, lier(bpy.data.objects.new(f"{nom}{ajout}_{suffixe}", me))))
    return res


DERNIER_PAQUET = 8
PAQUET_RELIEFS = 4  # les reliefs des skins du premier fichier (HookshotArmes.glb, déjà importé)


FICHIER_VISEURS = os.path.join(RACINE, "src", "shared", "Viseurs3D.luau")
ELARGIR = 0.07  # de chaque côté : la fenêtre passe de 13 × 13 à 27 × 13


def lunettes_larges(objets):
    """Les lunettes du Pulsar et de l'Éventail en rectangle : on écarte leurs deux montants. Les UV ne bougent pas,
    donc tous les skins déjà cuits vont dessus. Renvoie {arme: {pièce: (nom, centre, taille)}}."""
    res = {}
    for i, nom_arme in enumerate(("Pulsar", "Eventail")):
        arme = ARMES[nom_arme]
        for piece in ("Corps", "Lumieres", "Verre"):
            for nom, ob in decouper(arme.objets[piece], nom_arme, piece, arme.groupe_des_blocs):
                me, par_bloc = ob.data, {}
                for p, d in zip(me.polygons, me.attributes["bloc"].data):
                    par_bloc.setdefault(d.value, set()).update(p.vertices)
                bouge = 0
                for sommets in par_bloc.values():
                    pts = [me.vertices[k].co for k in sommets]
                    if min(p.z for p in pts) > 0.595 * ECHELLE and min(p.y for p in pts) > 0.1 * ECHELLE and max(p.y for p in pts) < 0.45 * ECHELLE:
                        for p in pts:
                            if abs(p.x) > 0.04 * ECHELLE:
                                p.x += math.copysign(ELARGIR * ECHELLE, p.x)
                                bouge += 1
                if not bouge:
                    supprimer(ob)
                    continue
                me.materials.clear()
                ob.name = me.name = f"{nom_arme}_{nom}Large"
                centre, taille = boite_roblox(ob)
                res.setdefault(nom_arme, {})[nom] = (ob.name, centre, taille)
                ob.location = (i * 4.0, 6.0, 0)
                objets.append(ob)
    L = ["--!strict", "-- ⚠️ FICHIER GÉNÉRÉ par blender/generer_armes.py (--exporter-paquets) — ne pas modifier à la main.",
         "-- Les lunettes en rectangle (dans HookshotSkins5.glb) : elles remplacent les pièces d'origine du même nom.",
         "export type Piece = { nom: string, taille: Vector3, centre: Vector3 }", "local viseurs: { [string]: { [string]: Piece } } = {"]
    for arme, pieces in res.items():
        L.append(f"\t{arme} = {{")
        L += [f'\t\t{p} = {{ nom = "{n}", taille = {vec_luau(t)}, centre = {vec_luau(c)} }},' for p, (n, c, t) in pieces.items()]
        L.append("\t},")
    with open(FICHIER_VISEURS, "w", encoding="utf-8") as fh:
        fh.write("\n".join(L + ["}", "", "return viseurs", ""]))
    print("  lunettes larges : " + ", ".join(n for p in res.values() for n, _, _ in p.values()))


def exporter_paquets(numeros):
    """Assemble les HookshotSkins<n>.glb depuis ce qui est déjà cuit, et écrit src/shared/Ornements3D.luau."""
    recharger_cuisson()
    ml = materiau_simple("Lumiere", (1.0, 1.0, 1.0), emission=4)
    boites = {}
    for paquet in range(2, DERNIER_PAQUET + 1):
        skins = [s for s in TOUS_LES_SKINS if s["id"] in ORNEMENTS and s.get("paquet", PAQUET_RELIEFS) == paquet]
        objets = []
        for i, arme in enumerate(ARMES.values()):
            for k, skin in enumerate(skins):
                suffixe = f"{arme.nom}_{skin['id']}"
                fichier = os.path.join(DOSSIER_ORNEMENTS, f"{suffixe}.blend")
                if paquet in numeros and paquet != PAQUET_RELIEFS:
                    arme.materiaux[skin["id"]] = materiau_du_cache(arme, skin)
                    objets.append(porteur_skin(arme, skin, i * 4.0 + k * 0.4))
                if not os.path.exists(fichier):
                    print(f"  ⚠️ relief manquant : {suffixe}")
                    continue
                with bpy.data.libraries.load(fichier) as (source, cible):
                    cible.objects = list(source.objects)
                for ob in cible.objects:
                    nom = ob.name.split("_")[0]
                    lier(ob)
                    if nom != "Orne":
                        ob.data.materials.clear()
                        ob.data.materials.append(ml)
                    for piece, morceau in separer_mobile(ob, nom, suffixe):
                        boites.setdefault(arme.nom, {}).setdefault(skin["id"], {})[piece] = boite_roblox(morceau)
                        assert len(morceau.data.polygons) < 20000
                        morceau.location = (i * 4.0, k * 3.0, 0)
                        objets.append(morceau)
                    supprimer(ob)
        if paquet == 5 and paquet in numeros:
            lunettes_larges(objets)
        if paquet in numeros and objets:
            bpy.ops.object.select_all(action="DESELECT")
            for ob in objets:
                ob.select_set(True)
            bpy.context.view_layer.objects.active = objets[0]
            chemin = os.path.join(DOSSIER_EXPORT, f"HookshotSkins{paquet}.glb")
            bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                                      export_image_format="JPEG", export_jpeg_quality=90)
            print(f"  {chemin} : {os.path.getsize(chemin) / 1e6:.1f} Mo")
        for ob in objets:
            supprimer(ob)
    L = ["--!strict", "-- ⚠️ FICHIER GÉNÉRÉ par blender/generer_armes.py (--exporter-paquets) — ne pas modifier à la main.",
         "-- Les sculptures 3D de chaque skin : taille et centre de chaque morceau, dans le repère de l'arme.",
         "export type Morceau = { taille: Vector3, centre: Vector3 }", "local ornements: { [string]: { [string]: { [string]: Morceau } } } = {"]
    for arme, skins in boites.items():
        L.append(f"\t{arme} = {{")
        for sid, pieces in skins.items():
            corps = ", ".join(f"{p} = {{ taille = {vec_luau(t)}, centre = {vec_luau(c)} }}" for p, (c, t) in pieces.items())
            L.append(f"\t\t{sid} = {{ {corps} }},")
        L.append("\t},")
    L += ["}", "", "return ornements", ""]
    with open(FICHIER_ORNEMENTS, "w", encoding="utf-8") as fh:
        fh.write("\n".join(L))
