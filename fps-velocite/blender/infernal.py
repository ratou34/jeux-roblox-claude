# ===========================================================================
#  INFERNAL WRATH : crâne de démon cornu, plaques d'obsidienne superposées, pointes
#  gothiques, fissures de lave et symboles occultes. (chargé par generer_armes.py)
#
#  Tout est sculpté sur le flanc +X puis recopié en miroir. Peu de pièces, mais grandes et
#  nettes : la silhouette de l'arme reste lisible et le modèle reste léger pour les mobiles.
#  Matières (attribut de face « mat ») : 0 obsidienne, 1 os calciné du crâne, 2 cornes, 3 acier forgé.
# ===========================================================================
OBSIDIENNE, OS, CORNE, ACIER = range(4)


class Forge:
    """Range les pièces sculptées d'un côté de l'arme, avec leur matière."""

    def __init__(self, s, miroir=True):
        self.s, self.miroir, self.mobile = s, miroir, False

    def _poser(self, ob, mat, lueur):
        if not ob.data.attributes.get("mat"):  # (les plaques ont déjà leurs matières : panneau et bordure)
            for d in ob.data.attributes.new("mat", "INT", "FACE").data:
                d.value = mat
        self.s.mobile = self.mobile
        ranger = (self.s.c, self.s.l, self.s.g)[int(lueur)]
        if self.miroir:
            autre = lier(ob.copy())
            autre.data = ob.data.copy()
            ranger(transformer(autre, Matrix.Diagonal((-1, 1, 1, 1))))
        ranger(ob)
        self.s.mobile = False
        return ob

    def c(self, ob, mat=OBSIDIENNE):
        return self._poser(ob, mat, 0)

    def l(self, ob):
        return self._poser(ob, 0, 1)

    def g(self, ob):  # transparent : glace, verre, gelée
        return self._poser(ob, 0, 2)


def armure(points_zy, x, epaisseur=0.03, bord=0.016, creux=0.45, centre=None):
    """Plaque d'armure taillée : bord biseauté, liseré en relief, panneau creusé au milieu.
    `centre` = (z, y) : le panneau remonte en arête vers ce point, comme une pierre taillée."""
    bm = bmesh.new()
    matiere = bm.faces.layers.int.new("mat")  # (avant les faces : une couche ajoutée après les invalide)
    vs = [bm.verts.new((x, y, z)) for z, y in points_zy]
    f = bm.faces.new(vs)
    bm.normal_update()
    if f.normal.x < 0:
        bmesh.ops.reverse_faces(bm, faces=[f])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    haut = next(g for g in r["geom"] if isinstance(g, bmesh.types.BMFace))
    if f.is_valid:
        bm.faces.remove(f)
    bmesh.ops.translate(bm, vec=(epaisseur * 0.55, 0, 0), verts=haut.verts)
    bm.normal_update()
    for ep, h in ((bord * 0.55, epaisseur * 0.45), (bord * 0.8, 0.0), (bord * 0.35, -epaisseur * creux)):
        for q in bmesh.ops.inset_region(bm, faces=[haut], thickness=ep, depth=h, use_even_offset=True)["faces"]:
            q[matiere] = ACIER if h >= 0 else OBSIDIENNE
        bm.normal_update()
    if centre:
        bmesh.ops.poke(bm, faces=[haut])
        milieu = max((v for v in bm.verts if len(v.link_faces) == len(points_zy) and all(len(q.verts) == 3 for q in v.link_faces)),
                     key=lambda v: v.co.x)
        milieu.co = Vector((x + epaisseur * 0.95, centre[1], centre[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("armure", bm)


def plaque_lave(f, points, x, epaisseur=0.03, lueur=(0.014, -0.009), **options):
    """La plaque, et la lave qui déborde dessous, seulement vers l'arrière et le bas (pas un contour de néon)."""
    f.c(armure(points, x, epaisseur, **options), OBSIDIENNE)
    if lueur:
        f.l(profil([(z + lueur[0], y + lueur[1]) for z, y in points], epaisseur * 0.35, x=x + epaisseur * 0.05))


def pointe(p0, direction, normale, lg, larg, ep, courbe=0.0):
    """Pointe gothique : large épaule, taille pincée, longue pointe effilée."""
    p, d, nn = v3(p0), v3(direction).normalized(), v3(normale).normalized()
    nn = (nn - d * nn.dot(d)).normalized()
    bm, anneaux = bmesh.new(), []
    for t, w, e in ((0, 0.62, 1.0), (0.16, 1.0, 1.15), (0.34, 0.52, 0.8), (0.62, 0.34, 0.5), (1, 0, 0)):
        c = Matrix.Rotation(courbe * t, 3, nn) @ d
        cote = nn.cross(c)
        q = p + (Matrix.Rotation(courbe * t * 0.5, 3, nn) @ d) * lg * t
        if w == 0:
            anneaux.append([bm.verts.new(q)])
        else:
            anneaux.append([bm.verts.new(q + v_) for v_ in (cote * larg * w / 2, nn * ep * e / 2, -cote * larg * w / 2, -nn * ep * e / 2)])
    for a, b in zip(anneaux, anneaux[1:]):
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((a[k], a[j], b[0]) if len(b) == 1 else (a[k], a[j], b[j], b[k]))
    bm.faces.new(anneaux[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("pointe", bm)


def fissure(f, x, depart, angle, lg, graine, largeur=0.011, branches=2):
    """Fissure de lave : une ligne brisée qui s'affine, avec des branches."""
    al = _rd.Random(graine)
    n = max(3, int(lg / 0.05))
    z, y = depart
    points = [(z, y)]
    for i in range(n):
        a = angle + al.uniform(-0.75, 0.75)
        z, y = z + math.cos(a) * lg / n, y + math.sin(a) * lg / n
        points.append((z, y))
    bm, paires = bmesh.new(), []
    for i, (pz, py) in enumerate(points):
        w = largeur * (1 - i / n) ** 0.7 * (1.25 if i % 2 else 0.8) / 2 + 0.0004
        a = math.atan2(points[min(i + 1, n)][1] - points[max(i - 1, 0)][1], points[min(i + 1, n)][0] - points[max(i - 1, 0)][0])
        dz, dy = -math.sin(a) * w, math.cos(a) * w
        paires.append([bm.verts.new(c) for c in ((x - 0.006, py + dy, pz + dz), (x + 0.004, py, pz), (x - 0.006, py - dy, pz - dz))])
    for a, b in zip(paires, paires[1:]):
        for k in range(2):
            bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    bm.normal_update()
    if sum(q.normal.x for q in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    f.l(objet_depuis_bmesh("fissure", bm))
    for k in range(branches):
        i = 1 + (k * 2 + 1) % max(1, n - 1)
        fissure(f, x, points[i], angle + (0.9 if k % 2 else -0.9), lg * 0.4, graine * 7 + k, largeur * 0.7, 0)


# des signes inventés, tracés avec quelques traits : [((u, v), (u, v)), …]
SIGNES = (
    (((0.5, 0), (0.5, 1)), ((0.1, 0.65), (0.5, 1)), ((0.9, 0.65), (0.5, 1)), ((0.2, 0.25), (0.8, 0.25))),
    (((0.1, 0), (0.5, 1)), ((0.5, 1), (0.9, 0)), ((0.25, 0.4), (0.75, 0.4)), ((0.5, 0.4), (0.5, 0))),
    (((0.2, 0), (0.2, 1)), ((0.2, 1), (0.85, 0.6)), ((0.85, 0.6), (0.2, 0.35)), ((0.2, 0.35), (0.85, 0))),
    (((0.5, 0), (0.1, 0.5)), ((0.1, 0.5), (0.5, 1)), ((0.5, 1), (0.9, 0.5)), ((0.9, 0.5), (0.5, 0)), ((0.5, 0.25), (0.5, 0.75))),
    (((0.1, 0), (0.9, 1)), ((0.9, 0), (0.1, 1)), ((0.1, 1), (0.9, 1))),
    (((0.5, 0), (0.5, 0.75)), ((0.1, 1), (0.5, 0.6)), ((0.9, 1), (0.5, 0.6)), ((0.25, 0.2), (0.75, 0.2))),
)


def signe(f, k, x, z, y, h, trait=0.009):
    """Un symbole occulte en relief lumineux, haut de h, centré en (z, y)."""
    l_ = h * 0.62
    for (u0, v0), (u1, v1) in SIGNES[k % len(SIGNES)]:
        a = Vector((x, y + (v0 - 0.5) * h, z + (u0 - 0.5) * l_))
        b = Vector((x, y + (v1 - 0.5) * h, z + (u1 - 0.5) * l_))
        d = b - a
        ob = boite((0.008, d.length + trait * 0.6, trait))
        ob.data.transform(Matrix.Translation((a + b) / 2) @ Matrix.Rotation(math.atan2(d.z, d.y), 4, "X"))
        f.l(ob)


def crane(f, z, y, x, t, penche=0.0):
    """Le crâne : face à +X, haut d'environ 2 t. Os calciné, orbites et gueule en feu, grandes cornes."""
    m = Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((t * 0.62, t, t, 1)) @ rot_roblox(penche, 0, 0).to_4x4()

    def c(ob, mat):
        f.c(transformer(ob, m), mat)

    def l(ob):
        f.l(transformer(ob, m))

    aj = [ellipsoide((0.0, 0.4, 0), (0.42, 0.4, 0.42)), ellipsoide((0.2, 0.04, 0), (0.26, 0.36, 0.26)),
          capsule((0.47, 0.3, 0), (0.5, 0.13, 0), 0.075, 0.05),  # racine du nez
          ellipsoide((0.34, -0.27, 0), (0.2, 0.12, 0.2))]  # mâchoire du haut
    re = [ellipsoide((0.5, -0.5, 0), (0.34, 0.13, 0.19)), ellipsoide((0.52, 0.62, 0), (0.2, 0.2, 0.02))]
    for q in (1, -1):
        aj += [capsule((0.53, 0.17, 0.05 * q), (0.4, 0.4, 0.34 * q), 0.085, 0.07), capsule((0.4, 0.4, 0.34 * q), (0.22, 0.56, 0.52 * q), 0.07, 0.03),  # arcades en V
               capsule((0.4, -0.12, 0.2 * q), (0.16, 0.08, 0.5 * q), 0.08, 0.045),  # pommettes qui dépassent
               capsule((0.12, 0.02, 0.4 * q), (0.1, -0.44, 0.3 * q), 0.07, 0.065),  # branches de la mâchoire
               capsule((0.1, -0.44, 0.3 * q), (0.36, -0.8, 0.06 * q), 0.07, 0.075)]
        re += [ellipsoide((0.54, 0.09, 0.215 * q), (0.3, 0.085, 0.16), (36 * q, 0, 0)),  # orbites en amande
               ellipsoide((0.56, -0.08, 0.05 * q), (0.26, 0.12, 0.045), (16 * q, 0, 0)),  # trou du nez
               ellipsoide((0.4, -0.23, 0.33 * q), (0.24, 0.1, 0.09)),  # joues creuses
               ellipsoide((0.2, 0.33, 0.52 * q), (0.2, 0.12, 0.1))]  # tempes
    c(sculpter(aj, re, 0.026, 2600, 1), OS)
    for q in (1, -1):
        l(ellipsoide((0.3, 0.1, 0.215 * q), (0.09, 0.05, 0.115), (36 * q, 0, 0), 10, 6))
        # deux paires de cornes : les grandes longent l'arme puis se redressent, les petites encadrent les joues
        c(corne([(0.1, 0.56, 0.24 * q), (0.22, 0.78, 0.6 * q), (0.26, 0.7, 1.06 * q), (0.26, 0.82, 1.44 * q), (0.24, 1.1, 1.62 * q)], 0.2, 0.006, 10, 0.2, 8), CORNE)
        c(corne([(0.06, 0.2, 0.4 * q), (0.14, 0.18, 0.66 * q), (0.16, 0.34, 0.92 * q)], 0.08, 0.005, 5, 0.16, 6), CORNE)
        # couronne de lames derrière le crâne
        for k, (a, lg) in enumerate(((2, 0.6), (-24, 0.85), (-50, 0.72))):
            a = math.radians(a)
            c(pointe((0.0, math.sin(a) * 0.32 - 0.12, math.cos(a) * 0.32 * q), (0.1, math.sin(a), math.cos(a) * q), (1, 0, 0), lg, 0.3, 0.16, 0.25 * q), ACIER)
    l(ellipsoide((0.2, -0.46, 0), (0.12, 0.15, 0.2), (0, 0, 0), 10, 6))  # le feu dans la gueule
    for i in range(-3, 4):
        zz, lg = i * 0.06, (0.24 if abs(i) == 2 else 0.13)
        xx = 0.52 - abs(i) * 0.035
        c(pointe((xx, -0.33, zz), (0, -1, 0), (1, 0, 0), lg, 0.07, 0.07), OS)
        if abs(i) < 3:
            c(pointe((xx - 0.06, -0.72, zz), (0, 1, 0), (1, 0, 0), 0.2 if abs(i) == 2 else 0.12, 0.06, 0.06), OS)
    c(pointe((0.34, -0.8, 0), (0.1, -1, 0), (1, 0, 0), 0.4, 0.17, 0.12), ACIER)  # pointe du menton
    # sceau sur le front
    for a, b in (((0.42, 0.72), (0.5, 0.42)), ((0.45, 0.62), None)):
        if b:
            l(tube_chemin([(a[0], a[1], 0), (b[0], b[1], 0)], 0.022, 4))
        else:
            for q in (1, -1):
                l(tube_chemin([(0.47, 0.55, 0), (0.42, 0.68, 0.11 * q)], 0.018, 4))


def orne_infernal(s, anc):
    f = Forge(s)
    fl = anc["flancs"]
    ez, ey, ex, et = anc["embleme"]
    t = et * 1.02
    crane(f, ez, ey - 0.01, ex - 0.02, t)

    # --- les grandes plaques qui se chevauchent sur le garde-main, pointées vers l'arrière
    comete = anc is ANCRAGES["Comete"]
    longs = [] if comete else [(fl[1], 3)]
    for (z0, z1, y0, y1, x), n in longs:
        L, h, m = abs(z1 - z0), (y1 - y0) / 2, (y0 + y1) / 2
        e = L / n
        for i in range(n):  # de l'arrière vers l'avant : chaque plaque recouvre la suivante
            z = z1 + e * i  # bord avant
            if abs(z + e / 2 - ez) < t * 0.75:
                continue
            u = lambda a, b: (z + e * a, m + h * b)
            ep = 0.034 + 0.005 * i
            plaque_lave(f, [u(-0.02, 0.2), u(0.14, 0.95), u(0.7, 1.12), u(1.42, 1.3), u(1.02, 0.42), u(1.24, -0.12), u(0.92, -0.42), u(1.08, -1.25), u(0.55, -1.0), u(0.16, -0.8)], x - 0.004, ep,
                        bord=min(0.02, h * 0.17))
            if h > 0.08:
                if i % 2 == 0:
                    for k in range(3):
                        signe(f, i * 3 + k + n, x + ep * 0.62, z + e * (0.3 + 0.19 * k), m + h * 0.1, h * 0.72)
                else:
                    fissure(f, x + ep * 0.66, (z + e * 0.22, m + h * 0.2), -0.12, e * 0.62, 11 + i, 0.02, 3)

    # --- le boîtier : une épaulière derrière le crâne
    z0, z1, y0, y1, x = fl[0]
    if comete:  # le tube arrière porte deux épaulières
        L, h, m = z0 - z1, (y1 - y0) / 2, (y0 + y1) / 2
        for i in range(2):
            z, e = z1 + L * (0.02 + 0.48 * i), L / 2
            u = lambda a, b: (z + e * a, m + h * b)
            plaque_lave(f, [u(0, 0.2), u(0.14, 0.95), u(0.7, 1.05), u(1.3, 1.3), u(1.0, 0.35), u(1.2, -0.2), u(0.9, -0.5), u(1.05, -1.25), u(0.5, -1.0), u(0.12, -0.8)], x - 0.004, 0.036 + 0.006 * i)
            fissure(f, x + 0.026 + 0.004 * i, (z + e * 0.25, m + h * 0.25), -0.25, e * 0.6, 23 + i, 0.02, 3)
        for k in range(4):  # les symboles le long du tube, entre le boîtier et le crâne
            signe(f, k, 0.262, -0.93 - 0.07 * k, 0.6, 0.07)
    else:
        h, m = (y1 - y0) / 2, (y0 + y1) / 2
        debut, fin = ez + t * 0.62, z0 + 0.02
        u = lambda a, b: (debut + (fin - debut) * a, m + h * b)
        plaque_lave(f, [u(-0.05, 0.1), u(0.2, 0.7), u(0.7, 0.62), u(1.12, 0.92), u(0.94, 0.2), u(1.14, -0.2), u(0.9, -0.5), u(1.05, -1.12), u(0.5, -0.92), u(0.12, -0.8)], x - 0.004, 0.036)
        fissure(f, x + 0.026, (debut + 0.06, m + h * 0.15), -0.4, (fin - debut) * 0.75, 5, 0.017, 2)
        # et une lame devant le crâne, qui file vers le garde-main
        a, b = ez - t * 0.6, fl[1][0]
        if a - b > 0.04:
            plaque_lave(f, [(b - 0.02, m + h * 0.55), (a, m + h * 0.7), (a + 0.05, m - h * 0.2), (a, m - h * 0.85), (b, m - h * 0.4)], x - 0.004, 0.03, bord=0.012)
            if a - b > 0.2:
                fissure(f, x + 0.02, (b + 0.04, m + h * 0.15), -0.1, (a - b) * 0.8, 17, 0.02, 3)

    # --- la crosse : plaque à médaillon, prolongée par deux lames d'aile
    if not comete:
        z0, z1, y0, y1, x = fl[2]
        z0, z1 = min(z0, z1), max(z0, z1)
        L, h, m = z1 - z0, (y1 - y0) / 2, (y0 + y1) / 2
        u = lambda a, b: (z0 + L * a, m + h * b)
        plaque_lave(f, [u(-0.04, 0.3), u(0.08, 0.98), u(0.5, 0.95), u(0.66, 0.35), u(0.52, -0.55), u(0.3, -1.0), u(0.05, -0.55)], x - 0.004, 0.03)
        plaque_lave(f, [u(0.62, 0.92), u(0.98, 0.9), u(1.08, 0.5), u(0.8, 0.28), u(0.7, 0.36)], x - 0.004, 0.026, bord=0.012)
        plaque_lave(f, [u(0.68, 0.16), u(1.05, 0.3), u(1.02, -0.35), u(0.82, -0.75), u(0.58, -0.6)], x - 0.004, 0.026, bord=0.012)
        mz, my, mx, mt = anc["medaillon"]
        mz, my, mr = z0 + L * 0.29, m + h * 0.08, min(h * 0.6, L * 0.2)
    else:
        mz, my, mx, mr = 0.0, 0, 0, 0
    if mr:
        bague = tour([(0, 1.18), (0.3, 1.12), (0.3, 0.92), (0, 0.86)], (0, 0), 16)
        bague.data.transform(Matrix.Translation(Vector((x + 0.012, my, mz))) @ Matrix.Diagonal((mr * 0.35, mr, mr, 1)) @ rot_roblox(0, 90, 0).to_4x4())
        bm = bmesh.new(); bm.from_mesh(bague.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(bague.data); bm.free()
        f.c(bague, ACIER)
        som = [(x + 0.022, my + mr * 0.86 * math.sin(math.radians(-90 + 72 * k)), mz + mr * 0.86 * math.cos(math.radians(-90 + 72 * k))) for k in range(5)]
        for k in range(5):
            f.l(tube_chemin([som[k], som[(k + 2) % 5]], mr * 0.065, 4))

    # --- le chargeur : une cage thoracique autour du feu
    if fl[4]:
        z0, z1, y0, y1, x = fl[4]
        f.mobile = True
        mzc, n = (z0 + z1) / 2, 4
        pente = 0.14  # le chargeur penche vers l'avant
        f.l(profil([(mzc - 0.02 + pente * 0.5 * (y1 - y0) * -1, y1 - 0.02), (mzc + 0.03, y1 - 0.02), (mzc + 0.0, y0 + 0.05), (mzc - 0.05, y0 + 0.05)], 0.008, x=x + 0.002))
        for i in range(n):
            y = y1 - 0.05 - (y1 - y0 - 0.1) * i / (n - 1)
            dz = -0.12 * (y1 - y)
            f.c(corne([(x + 0.012, y + 0.025, z0 + dz + 0.005), (x + 0.03, y, mzc + dz), (x + 0.018, y - 0.045, z1 + dz + 0.01)], 0.017, 0.006, 1, 0, 6), OS)
        f.mobile = False

    # --- la poignée : trois griffes qui la serrent
    z0, z1, y0, y1, x = fl[3]
    for i in range(3):
        y = y1 - 0.05 - (y1 - y0 - 0.08) * i / 3
        dz = 0.21 * (y1 - y)
        f.c(griffe((x - 0.004, y, z0 + dz - 0.01), (0, -0.35, -1), (1, 0, 0), 0.13, 0.05, 0.02, 0.35, 0.0, 5, 0.3), ACIER)

    # --- pointes gothiques : grandes au milieu, petites aux bouts, penchées vers l'extérieur (jamais dans la lunette)
    dessus = sorted(anc["crete"])
    for i, (z, y, x) in enumerate(dessus):
        g = 0.75 + 0.45 * math.sin(math.pi * (i + 0.5) / len(dessus))
        f.c(pointe((x, y - 0.015, z), (0.75, 1, 0.7), (1, -0.5, 0), 0.15 * g, 0.11 * g, 0.045, 0.1), ACIER)
    for i, (z, y, x) in enumerate(sorted(anc["crete_crosse"])):
        f.c(pointe((x, y - 0.015, z), (0.2, 1, 0.8), (1, 0, 0), 0.12 + 0.03 * i, 0.09, 0.04, 0.3), ACIER)
    for i, (z, y, x) in enumerate(anc["ventre"]):
        f.c(pointe((x, y + 0.012, z), (0.12, -1, 0.5), (1, 0, 0), 0.15, 0.1, 0.04, -0.3), ACIER)
    for i, (z, y, x) in enumerate(anc["ventre_crosse"]):
        f.c(pointe((x, y + 0.02, z), (0.1, -1, 0.75), (1, 0, 0), 0.11 + 0.025 * i, 0.09, 0.04, -0.3), ACIER)

    # --- la bouche du canon : une couronne de crocs qui s'ouvre vers l'avant
    f.miroir = False
    z, y, r = anc["bouche"]
    for i in range(6):
        a = i / 6 * 2 * math.pi + math.pi / 6
        d = Vector((math.cos(a), math.sin(a), 0))
        f.c(pointe((d.x * r * 0.96, y + d.y * r * 0.96, z + 0.03), (d.x * 0.32, d.y * 0.32, -1), d, 0.2 + r * 0.25, 0.085 + r * 0.12, 0.04), ACIER)
    f.c(tore(r * 1.04, 0.02, (0, y, z + 0.03), 16, 6), ACIER)


# ---------------------------------------------------------------------------
#  Les matières
# ---------------------------------------------------------------------------
def materiau_infernal(nom, _matiere, masques):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    g = Graphe(m)
    p = g.objet()
    img = g.image(masques)
    sep = g.n("ShaderNodeSeparateColor")
    g.brancher(sep.inputs[0], img.outputs["Color"])
    ao, arete = sep.outputs[0], sep.outputs[1]
    att = g.n("ShaderNodeAttribute", attribute_name="mat")
    mats = [g.m("COMPARE", att.outputs["Fac"], float(k), 0.5) for k in range(4)]
    grain, gros = g.bruit(p, 60, 5, 0.65), g.bruit(p, 9, 4, 0.6)

    def choisir(valeurs, couleur=False):
        acc = valeurs[0]
        for k in range(1, 4):
            acc = (g.melange_couleur if couleur else g.melange)(mats[k], acc, valeurs[k])
        return acc

    # l'obsidienne : du verre noir, cassé en grandes facettes, avec des veines rouges au fond
    _, facette = g.voronoi(p, 13, "F1")
    f1, f2, _ = g.separer(facette)
    veine, _ = g.voronoi(g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 7, 3), g.bruit(p, 8, 3), 0.0), 0.09)), 8, "DISTANCE_TO_EDGE")
    veine = g.fois(g.m("SUBTRACT", 1.0, g.lisse(veine, 0.0, 0.028)), g.lisse(gros, 0.42, 0.58))
    noir = g.melange_couleur(f1, (0.008, 0.006, 0.008), (0.03, 0.012, 0.016))
    noir = g.melange_couleur(g.fois(veine, 0.95), noir, (0.75, 0.035, 0.0))
    os_ = g.melange_couleur(gros, (0.13, 0.08, 0.062), (0.33, 0.235, 0.175))
    corne_ = g.melange_couleur(gros, (0.018, 0.01, 0.01), (0.075, 0.03, 0.022))
    acier_ = g.melange_couleur(gros, (0.11, 0.085, 0.088), (0.27, 0.22, 0.22))
    c = choisir([noir, os_, corne_, acier_], True)
    c = g.melange_couleur(g.fois(grain, 0.25), c, (0, 0, 0))
    use = g.lisse(g.plus(arete, g.fois(g.m("SUBTRACT", grain, 0.5), 0.45)), 0.28, 0.85)
    clair = choisir([(0.4, 0.1, 0.075), (0.72, 0.58, 0.44), (0.36, 0.2, 0.14), (0.72, 0.62, 0.6)], True)
    c = g.melange_couleur(g.fois(use, 0.85), c, clair)
    # les creux rougeoient comme si l'arme brûlait de l'intérieur
    creux = g.m("SUBTRACT", 1.0, g.lisse(g.plus(ao, g.fois(g.m("SUBTRACT", gros, 0.5), 0.25)), 0.16, 0.55))
    c = g.melange_couleur(g.fois(creux, 0.9), c, (0.6, 0.022, 0.0))
    met = g.fois(choisir([0.55, 0.0, 0.15, 0.92]), g.m("SUBTRACT", 1.0, g.borne(g.plus(creux, g.fois(veine, mats[0])))))
    rug = g.plus(choisir([g.m("MULTIPLY_ADD", f2, 0.16, 0.12), 0.55, 0.34, 0.3]), g.fois(grain, 0.12))
    bump = g.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.55
    bump.inputs["Distance"].default_value = 0.004
    g.brancher(bump.inputs["Height"], g.plus(g.fois(grain, choisir([0.12, 0.6, 0.55, 0.35])), g.fois(g.fois(veine, mats[0]), -0.8)))
    return m, g, {"couleur": c, "metal": met, "rugosite": g.borne(rug, 0.06, 1.0), "normale": bump.outputs["Normal"]}


def obsidienne(g):
    """La carrosserie : verre volcanique noir, taillé en facettes, fendu de quelques longues veines de lave."""
    p = g.objet()

    def motif(v):
        d = g.vec("ADD", v, g.echelle(g.combiner(g.bruit(v, 5, 4), g.bruit(g.vec("ADD", v, (3.1, 1.7, 0)), 5, 4), 0.0), 0.12))
        bord, _ = g.voronoi(d, 3.6, "DISTANCE_TO_EDGE", 1.0)
        eclat, _ = g.voronoi(v, 11, "F1", 1.0)
        return [bord, eclat]
    bord, eclat = g.triplanaire(motif, 1.0)
    garde = g.lisse(g.bruit(p, 2.2, 2), 0.44, 0.56)  # les veines s'interrompent
    lave = g.fois(g.m("SUBTRACT", 1.0, g.lisse(bord, 0.0, 0.014)), garde)
    halo = g.fois(g.m("SUBTRACT", 1.0, g.lisse(bord, 0.0, 0.07)), garde)
    c = g.melange_couleur(eclat, (0.007, 0.005, 0.007), (0.034, 0.016, 0.021))
    c = g.melange_couleur(g.fois(halo, 0.7), c, (0.2, 0.008, 0.0))
    c = g.melange_couleur(lave, c, g.rampe(g.bruit(p, 26, 2), [(0.3, (1.0, 0.05, 0.0)), (0.72, (1.0, 0.33, 0.03))]))
    return couche(c, g.m("MULTIPLY_ADD", lave, -0.6, 0.6), g.m("MULTIPLY_ADD", eclat, 0.18, g.m("MULTIPLY_ADD", lave, 0.4, 0.14)),
                  g.plus(g.fois(lave, -0.8), g.fois(eclat, 0.25)))


SKINS_PLUS.append({
    "id": "Infernal", "nom": "Infernal Wrath", "rarete": "Ultime", "couleur_rarete": (255, 20, 60), "paquet": 5, "panneaux": 0.0,
    "marquage": (0.9, 0.06, 0.02), "neon": (255, 34, 4), "verre": (255, 50, 30), "usure": 0.12, "salete": 0.35,
    "zones": lambda g: [obsidienne(g), martele(g, (0.03, 0.024, 0.027)), cuir(g, (0.035, 0.008, 0.008)), martele(g, (0.16, 0.012, 0.008))],
    "surcouche": surcouche_demon,
    "secours": [((22, 14, 16), "CrackedLava"), ((40, 34, 38), "Metal"), ((46, 14, 14), "Fabric"), ((210, 30, 10), "Neon")],
    "description": "Obsidienne taillée fendue de lave, crâne de démon cornu et symboles occultes qui brûlent.",
})
MATERIAUX_ORNEMENTS = {"Infernal": materiau_infernal}
ORNEMENTS["Infernal"] = (orne_infernal, ((0.022, 0.017, 0.018), (0.34, 0.3, 0.3), (0.6, 0.02, 0.0), 0.55, 0.3))
