# ===========================================================================
#  LA COLLECTION : dix skins sculptés, sur le même principe qu'Infernal Wrath (infernal.py)
#    fichier 6 : Frostbite, Cyber Core, Abyss Galaxy, Golden Sun, Toxic Mutation
#    fichier 7 : Steampunk, Stormbreaker, Candy Pop, Jade Serpent, Phantom Reaper
#
#  Chaque skin est une classe : ses plaques, sa sculpture centrale (embleme), ses pointes (pic)
#  et ses gravures (decor). `habiller` les pose au bon endroit sur chaque arme.
#  Matières (attribut « mat ») : 0 panneau, 1 sculpture, 2 accent, 3 bordure.
#  f.c = plein, f.l = lumineux, f.g = transparent (glace, verre, gelée).
# ===========================================================================
PANNEAU, SCULPT, ACCENT, BORD = range(4)


# --- outils ----------------------------------------------------------------
class Embleme:
    """Repère de la sculpture centrale : face à +X, rayon ~1."""

    def __init__(self, f, z, y, x, t, prof=0.62):
        self.f = f
        self.m = Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((t * prof, t, t, 1))

    def c(self, ob, mat=SCULPT):
        return self.f.c(transformer(ob, self.m), mat)

    def l(self, ob):
        return self.f.l(transformer(ob, self.m))

    def g(self, ob):
        return self.f.g(transformer(ob, self.m))


def normales(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def disque(prof, seg=16, y=0.0, z=0.0, tourne=0.0):
    """Pièce ronde face à +X : liste de (x, rayon)."""
    ob = tour(prof, (0, 0), seg)
    ob.data.transform(Matrix.Translation(Vector((0, y, z))) @ rot_roblox(0, 90, 0).to_4x4() @ rot_roblox(0, 0, tourne).to_4x4())
    return normales(ob)


def dir_(a, x=0.0):
    a = math.radians(a)
    return (x, math.sin(a), math.cos(a))


def pos_(a, r, x=0.0, y=0.0, z=0.0):
    a = math.radians(a)
    return (x, y + math.sin(a) * r, z + math.cos(a) * r)


def facettes(points, sommet):
    """Pierre plate : un contour et un sommet (étoiles, éclairs, écailles)."""
    bm = bmesh.new()
    vs = [bm.verts.new(v3(p)) for p in points]
    h = bm.verts.new(v3(sommet))
    for i in range(len(vs)):
        bm.faces.new((vs[i], vs[(i + 1) % len(vs)], h))
    bm.normal_update()
    if sum(q.normal.x * q.calc_area() for q in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return objet_depuis_bmesh("facettes", bm)


def etoile_plate(p, r1, r0, n, ep, tourne=90):
    x, y, z = p
    return facettes([pos_(tourne + 180 * k / n, r1 if k % 2 == 0 else r0, x, y, z) for k in range(2 * n)], (x + ep, y, z))


def cristal_taille(p0, direction, lg, r, graine=0, cotes=6):
    """Cristal de quartz : pied étroit, corps à facettes, pointe taillée de travers."""
    al = _rd.Random(graine)
    p, d = v3(p0), v3(direction).normalized()
    u = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))).normalized()
    w = d.cross(u)
    bm, ann = bmesh.new(), []
    for t, k in ((0, 0.7), (0.14, 1.0), (0.66, 0.9)):
        a_ = []
        for i in range(cotes):
            an = 2 * math.pi * i / cotes
            tt = t + (al.uniform(-0.1, 0.12) if t > 0.5 else 0)
            a_.append(bm.verts.new(p + d * lg * tt + (u * math.cos(an) + w * math.sin(an)) * r * k))
        ann.append(a_)
    bout = bm.verts.new(p + d * lg + (u * al.uniform(-1, 1) + w * al.uniform(-1, 1)) * r * 0.35)
    for a, b in zip(ann, ann[1:]):
        for i in range(cotes):
            bm.faces.new((a[i], a[(i + 1) % cotes], b[(i + 1) % cotes], b[i]))
    for i in range(cotes):
        bm.faces.new((ann[-1][i], ann[-1][(i + 1) % cotes], bout))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("cristal", bm)


def cristal_vivant(f, p, d, lg, r, graine, genre):
    """genre 0 : transparent avec une lueur dedans ; 1 : transparent ; 2 : plein."""
    (f.g if genre < 2 else lambda o: f.c(o, ACCENT))(cristal_taille(p, d, lg, r, graine))
    if genre == 0:
        f.l(cristal_taille(v3(p) + v3(d).normalized() * lg * 0.06, d, lg * 0.62, r * 0.34, graine + 1, 4))


def lame(p, d, n, lg, larg, ep, bout=0.45, biais=0.0):
    """Aileron net : une barre plate au bout coupé."""
    p, d, n = v3(p), v3(d).normalized(), v3(n).normalized()
    n = (n - d * n.dot(d)).normalized()
    c = n.cross(d)
    bm, ann = bmesh.new(), []
    for t, w, e in ((0, 1, 1), (0.72, 0.92, 0.9), (1, bout, 0.55)):
        q = p + d * lg * t + c * larg * biais * t
        ann.append([bm.verts.new(q + v) for v in (c * larg * w / 2 + n * ep * e / 2, -c * larg * w / 2 + n * ep * e / 2, -c * larg * w / 2 - n * ep * e / 2, c * larg * w / 2 - n * ep * e / 2)])
    for a, b in zip(ann, ann[1:]):
        for k in range(4):
            bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    bm.faces.new(ann[0]); bm.faces.new(ann[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("lame", bm)


def ligne(f, x, points, larg=0.009, mat=None, haut=0.008):
    """Trait en relief sur une plaque, le long de points (z, y). Lumineux si mat est None."""
    for (z0, y0), (z1, y1) in zip(points, points[1:]):
        lg = math.hypot(z1 - z0, y1 - y0)
        if lg < 1e-4:
            continue
        ob = boite((haut, lg + larg * 0.7, larg))
        ob.data.transform(Matrix.Translation(Vector((x, (y0 + y1) / 2, (z0 + z1) / 2))) @ Matrix.Rotation(math.atan2(z1 - z0, y1 - y0), 4, "X"))
        f.l(ob) if mat is None else f.c(ob, mat)


def anneau_plat(f, x, z, y, r, larg=0.009, seg=12, mat=None, a0=0, a1=360):
    n = max(2, int(seg * abs(a1 - a0) / 360))
    pts = [pos_(a0 + (a1 - a0) * k / n, r, x, y, z) for k in range(n + 1)]
    ob = tube_chemin(pts, larg / 2, 4, bouts=False)
    f.l(ob) if mat is None else f.c(ob, mat)


def verser(e, m, f, mat):
    for ob in e.corps:
        f.c(transformer(ob, m), mat)
    for ob in e.lueurs:
        f.l(transformer(ob, m))


def roue(f, z, y, x, r, dents, mat, prof=0.35, rayons_=5):
    e = Sculpture()
    if r > 0.3:  # la grande roue est ajourée ; les petites ont juste un moyeu et des rayons en relief
        engrenage(e, 1.0, 0, 0, 0, dents, 0.3, rayons_)
    else:
        pts = [pos_((i + da) / dents * 360, rr) for i in range(dents) for da, rr in ((0.0, 0.82), (0.3, 1.0), (0.55, 1.0), (0.85, 0.82))]
        e.c(profil([(q[2], q[1]) for q in pts], 0.3, x=0.15)) if dents > 8 else e.c(facettes([(0.0, q[1], q[2]) for q in pts], (0.3, 0, 0)))
        if dents <= 8:
            e.c(facettes([(0.24, q[1] * 0.96, q[2] * 0.96) for q in pts], (0.26, 0, 0)))
        e.c(disque([(0.28, 0.3), (0.55, 0.24), (0.55, 0.02)], 8))
        e.c(etoile_plate((0.3, 0, 0), 0.8, 0.22, rayons_, 0.16))
    verser(e, Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((r * prof / 0.35, r, r, 1)), f, mat)


def maillon(p, d, tourne, r):
    """Un maillon de chaîne, allongé dans la direction d."""
    d = v3(d).normalized()
    pts = []
    n = Vector((1, 0, 0)) if tourne else d.cross(Vector((1, 0, 0))).normalized()
    for k in range(9):
        a = 2 * math.pi * k / 8
        pts.append(v3(p) + d * math.cos(a) * r * 1.35 + n * math.sin(a) * r * 0.8)
    return tube_chemin(pts, r * 0.26, 5, bouts=False)


def goutte_(p, lg, r, cotes=6):
    """Goutte qui pend (glaçage, glace, acide)."""
    p = v3(p)
    return tube_chemin([p + Vector((0, -lg * t, 0)) for t in (0, 0.35, 0.72, 0.92, 1)], r, cotes, rayons=[r, r * 0.72, r * 0.85, r * 0.55, 0.002])


def congere(f, z0, z1, y, x, r, graine, mat=SCULPT):
    """Bourrelet mou posé sur une arête (neige, glaçage) entre z0 et z1."""
    al = _rd.Random(graine)
    n = max(3, int(abs(z1 - z0) / (r * 1.5)))
    boules = [ellipsoide((x - r * 0.35, y + r * al.uniform(-0.1, 0.12), z0 + (z1 - z0) * (i + 0.5) / n), (r * al.uniform(0.9, 1.15), r * al.uniform(0.42, 0.75), r * al.uniform(1.0, 1.4)), u=8, v=6) for i in range(n)]
    f.c(sculpter(boules, (), r * 0.33, 50 + 18 * n, 1), mat)


# --- la pose commune -------------------------------------------------------
def habiller(T):
    def orne(s, anc):
        f = Forge(s)
        fl, comete = anc["flancs"], anc is ANCRAGES["Comete"]
        ez, ey, ex, et = anc["embleme"]
        t = et * 1.02
        T.embleme(f, ez, ey - 0.01, ex - 0.02, t)

        def plaque(poly, cadre, ep, i, sorte):
            z, e, m, h, x = cadre
            pts = [(z + e * a, m + h * b) for a, b in poly]
            c = (z + e * 0.5, m) if T.taillee and i % 2 == 0 else None
            plaque_lave(f, pts, x - 0.004, ep, lueur=T.lueur, bord=min(0.02, h * 0.16), centre=c)
            T.decor(f, sorte, i, lambda a, b: (z + e * a, m + h * b), e, h, x + ep * (0.66 if c is None else 0.95))

        # le garde-main
        if not comete:
            z0, z1, y0, y1, x = fl[1]
            h, m, n = (y1 - y0) / 2, (y0 + y1) / 2, 3
            e = abs(z1 - z0) / n
            if not T.garde_main(f, z0, z1, m, h, x, ez, t):
                for i in range(n):
                    z = z1 + e * i
                    if abs(z + e / 2 - ez) >= t * 0.75:
                        plaque(T.plaques[i % len(T.plaques)], (z, e, m, h, x), 0.032 + 0.005 * i, i, "garde")
        # le boîtier
        z0, z1, y0, y1, x = fl[0]
        h, m = (y1 - y0) / 2, (y0 + y1) / 2
        if comete:
            L = (z0 - z1) / 2
            for i in range(2):
                plaque(T.plaques[i % len(T.plaques)], (z1 + L * (0.04 + 0.96 * i), L, m, h, x), 0.036 + 0.005 * i, i, "tube")
        else:
            debut, fin = ez + t * 0.66, z0 + 0.02
            plaque(T.plaques[-1], (debut, fin - debut, m - h * 0.12, h * 0.8, x), 0.036, 1, "boitier")
            z0, z1, y0, y1, x = fl[2]
            z0, z1 = min(z0, z1), max(z0, z1)
            L, h, m = z1 - z0, (y1 - y0) / 2, (y0 + y1) / 2
            plaque(T.plaques[0], (z0 - 0.02, L * 0.56, m, h * 0.95, x), 0.03, 1, "crosse")
            plaque([(a, b) for a, b in T.plaques[-1]], (z0 + L * 0.66, L * 0.38, m + h * 0.42, h * 0.48, x), 0.026, 3, "petit")
            plaque([(a, b) for a, b in T.plaques[-1]], (z0 + L * 0.62, L * 0.4, m - h * 0.42, h * 0.42, x), 0.026, 5, "petit")
            T.medaillon(f, z0 + L * 0.27, m, x + 0.026, min(h * 0.55, L * 0.19))
        # le chargeur
        if fl[4]:
            f.mobile = True
            T.chargeur(f, *fl[4])
            f.mobile = False
        # la poignée
        z0, z1, y0, y1, x = fl[3]
        for i in range(3):
            y = y1 - 0.05 - (y1 - y0 - 0.08) * i / 3
            T.serre(f, (x - 0.004, y, z0 + 0.21 * (y1 - y) - 0.01), i)
        # les pointes : penchées vers l'extérieur, jamais dans la lunette
        dessus = sorted(anc["crete"])
        for i, (z, y, x) in enumerate(dessus):
            g_ = 0.75 + 0.45 * math.sin(math.pi * (i + 0.5) / len(dessus))
            T.pic(f, (x, y - 0.015, z), (0.75, 1, 0.55), (1, -0.5, 0), g_, i)
        for i, (z, y, x) in enumerate(sorted(anc["crete_crosse"])):
            T.pic(f, (x, y - 0.015, z), (0.25, 1, 0.8), (1, 0, 0), 0.8 + 0.12 * i, i + 1)
        for i, (z, y, x) in enumerate(anc["ventre"]):
            T.dessous(f, (x, y + 0.012, z), (0.12, -1, 0.4), 1.0, i)
        for i, (z, y, x) in enumerate(anc["ventre_crosse"]):
            T.dessous(f, (x, y + 0.02, z), (0.1, -1, 0.7), 0.75 + 0.1 * i, i + 1)
        T.neige(f, anc)
        # la bouche du canon
        f.miroir = False
        T.bouche(f, *anc["bouche"])
    return orne


class Theme:
    """Les choix par défaut ; chaque skin change ce qui le rend unique."""
    plaques = [[(0, 0.6), (0.2, 1), (1, 1), (1, -1), (0.2, -1), (0, -0.6)]]
    lueur = (0.012, -0.008)
    taillee = False

    @classmethod
    def garde_main(T, f, z0, z1, m, h, x, ez, t):
        return False

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        pass

    @classmethod
    def medaillon(T, f, z, y, x, r):
        pass

    @classmethod
    def neige(T, f, anc):
        pass

    @classmethod
    def dessous(T, f, p, d, g, i):
        T.pic(f, p, d, (1, 0, 0), g * 0.85, i)

    @classmethod
    def serre(T, f, p, i):
        f.c(griffe(p, (0, -0.35, -1), (1, 0, 0), 0.13, 0.05, 0.02, 0.35, 0.0, 5, 0.3), BORD)

    @classmethod
    def bouche(T, f, z, y, r, n=6, ouvre=0.32):
        f.c(tore(r * 1.04, 0.022, (0, y, z + 0.03), 16, 6), BORD)
        for i in range(n):
            a = (i + 0.5) / n * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            T.pic(f, (d.x * r * 0.96, y + d.y * r * 0.96, z + 0.03), (d.x * ouvre, d.y * ouvre, -1), d, 1.15 + r * 1.6, i)

    @classmethod
    def chargeur(T, f, z0, z1, y0, y1, x):
        """Un réservoir lumineux derrière une vitre, tenu par des sangles."""
        mz, L = (z0 + z1) / 2, z0 - z1
        pente = lambda y: -0.12 * (y1 - y)
        dedans_ = [(mz + 0.03 + pente(y1 - 0.03), y1 - 0.03), (mz + 0.03 + pente(y0 + 0.05), y0 + 0.05), (mz - 0.03 + pente(y0 + 0.05), y0 + 0.05), (mz - 0.03 + pente(y1 - 0.03), y1 - 0.03)]
        f.l(profil(dedans_, 0.01, x=x + 0.004))
        f.g(profil([(z + (0.018 if k < 2 else -0.018), y + (0.012 if k in (0, 3) else -0.012)) for k, (z, y) in enumerate(dedans_)], 0.026, x=x + 0.012, b=0.006, seg=1))
        for i in range(3):
            y = y1 - 0.045 - (y1 - y0 - 0.1) * i / 2
            T.sangle(f, x, y, mz + pente(y), L, i)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(boite((0.034, 0.022, L * 0.98), (x + 0.014, y, z), (7, 0, 0), b=0.005, seg=1), BORD)


# ===========================================================================
#  1. FROSTBITE : étoile de givre en argent, cœur de glace, cristaux transparents
# ===========================================================================
class Frostbite(Theme):
    plaques = [[(-0.02, -0.25), (0.1, 0.85), (0.52, 1.12), (1.2, 0.95), (1.02, 0.35), (1.18, -0.15), (0.98, -0.6), (0.92, -1.15), (0.3, -1.0)],
               [(-0.02, 0.3), (0.16, 1.0), (0.8, 1.1), (1.05, 0.6), (1.2, 0.1), (1.0, -0.5), (1.08, -1.1), (0.4, -1.08), (0.08, -0.65)]]
    lueur = (0.01, -0.007)
    taillee = True

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        for k, (a, lg, r, g) in enumerate(((14, 1.5, 0.15, 0), (-14, 1.3, 0.13, 2), (40, 1.0, 0.13, 1), (64, 0.8, 0.12, 0), (90, 0.72, 0.13, 2), (116, 0.8, 0.12, 1), (142, 1.0, 0.13, 0), (166, 1.4, 0.14, 1),
                                           (-166, 1.25, 0.13, 0), (-140, 1.15, 0.13, 2), (-114, 1.1, 0.13, 0), (-90, 1.3, 0.15, 1), (-66, 1.15, 0.13, 0), (-40, 1.1, 0.13, 1))):
            cristal_vivant(e_f(e), pos_(a, 0.22, 0.02), dir_(a, 0.22 + 0.13 * (k % 3)), lg - 0.2, r, k * 3 + 1, g)
        # l'étoile de givre
        for k in range(6):
            a = 90 + 60 * k
            e.c(pointe(pos_(a, 0.3, 0.3), dir_(a, 0.05), (1, 0, 0), 0.66, 0.17, 0.13), BORD)
            for r, lg in ((0.5, 0.3), (0.68, 0.22)):
                for q in (1, -1):
                    e.c(pointe(pos_(a, r, 0.3), dir_(a + 58 * q, 0.06), (1, 0, 0), lg, 0.09, 0.09), BORD)
        e.c(disque([(0.1, 0.42), (0.34, 0.4), (0.4, 0.34), (0.34, 0.29), (0.1, 0.29)], 6, tourne=30), BORD)
        # le cœur : une gemme transparente, et la lumière dedans
        e.g(disque([(0.12, 0.3), (0.34, 0.29), (0.56, 0.17), (0.58, 0.02)], 6, tourne=30))
        e.l(disque([(0.14, 0.2), (0.3, 0.19), (0.42, 0.1), (0.43, 0.02)], 6))

    @classmethod
    def flocon(T, f, x, z, y, r):
        for k in range(3):
            a = 90 + 60 * k
            p, q = pos_(a, r), pos_(a + 180, r)
            ligne(f, x, [(z + p[2], y + p[1]), (z + q[2], y + q[1])], r * 0.13)
        for k in range(6):
            a = 90 + 60 * k
            c = pos_(a, r * 0.55)
            for s in (1, -1):
                d = pos_(a + 60 * s, r * 0.34)
                ligne(f, x, [(z + c[2], y + c[1]), (z + c[2] + d[2], y + c[1] + d[1])], r * 0.1)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if i % 2 and sorte in ("garde", "tube", "boitier"):
            z, y = u(0.5, 0.05)
            T.flocon(f, x, z, y, h * 0.6)
        elif sorte in ("garde", "tube"):  # des cristaux percent la plaque
            for k in range(3):
                z, y = u(0.86 + 0.09 * k, 0.45 - 0.5 * k)
                cristal_vivant(f, (x - 0.03, y, z), (0.55, 0.35 - 0.4 * k, 0.8), 0.13 + 0.025 * (k % 2), 0.02, i * 5 + k, k % 3)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        T.flocon(f, x + 0.004, z, y, r)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, n = v3(d).normalized(), v3(n)
        cote = n.cross(d).normalized()
        cristal_vivant(f, p, d, 0.165 * g, 0.024 * g, i * 7, i % 3)
        cristal_vivant(f, v3(p) + cote * 0.028, d + cote * 0.55, 0.1 * g, 0.018 * g, i * 7 + 2, 2 if i % 3 != 2 else 1)

    @classmethod
    def dessous(T, f, p, d, g, i):
        for k in range(3):  # stalactites
            q = (p[0], p[1], p[2] + 0.034 * (k - 1))
            (f.g if (i + k) % 3 else lambda o: f.c(o, ACCENT))(goutte_(q, (0.16, 0.1, 0.07)[(i + k) % 3] * g, 0.016))

    @classmethod
    def serre(T, f, p, i):
        f.c(cristal_taille(p, (0.12, -0.5, -1), 0.11, 0.017, i), ACCENT)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        for k in range(2):
            cristal_vivant(f, (x + 0.004, y + 0.01, z + L * (0.42 - 0.84 * k)), (0.35, 0.3 - 0.5 * k, -0.9 + 1.8 * k), 0.085, 0.016, i * 3 + k, 2 if i % 2 else 1)

    @classmethod
    def neige(T, f, anc):
        fl = anc["flancs"]
        z0, z1, y0, y1, x = fl[2]
        a, b = min(z0, z1), max(z0, z1)
        congere(f, a + 0.04, a + (b - a) * 0.6, y1 + 0.012, x, 0.032, 3)
        z0, z1, y0, y1, x = fl[1]
        L = z1 - z0
        congere(f, z0 + L * 0.3, z0 + L * 0.52, y1 + 0.004, x + 0.012, 0.028, 5)
        congere(f, z0 + L * 0.68, z0 + L * 0.95, y1 + 0.004, x + 0.012, 0.03, 8)


class e_f:
    """Donne à un emblème les mêmes méthodes qu'une forge (pour réutiliser les cristaux)."""

    def __init__(self, e):
        self.e = e

    def c(self, ob, mat=PANNEAU):
        return self.e.c(ob, mat)

    def l(self, ob):
        return self.e.l(ob)

    def g(self, ob):
        return self.e.g(ob)


# ===========================================================================
#  2. CYBER CORE : réacteur holographique sous verre, blindage net, circuits cyan
# ===========================================================================
class CyberCore(Theme):
    plaques = [[(0.0, 0.55), (0.1, 1.05), (0.8, 1.05), (0.93, 0.5), (0.93, -0.5), (0.8, -1.05), (0.1, -1.05), (0.0, -0.55)],
               [(0.0, 0.55), (0.1, 1.05), (0.62, 1.05), (0.7, 0.72), (0.93, 0.72), (0.93, -0.5), (0.8, -1.05), (0.34, -1.05), (0.26, -0.7), (0.0, -0.7)]]
    lueur = (0.0, -0.007)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        # quatre bras de blindage autour du réacteur
        for a in (35, 145, 215, 325):
            e.c(lame(pos_(a, 0.42, 0.2), dir_(a, 0.0), (1, 0, 0), 0.74, 0.44, 0.24, 0.5, 0.18 if a in (35, 215) else -0.18), PANNEAU)
            e.c(lame(pos_(a, 0.5, 0.34), dir_(a, 0.0), (1, 0, 0), 0.5, 0.2, 0.1, 0.5), BORD)
            e.l(lame(pos_(a, 0.58, 0.39), dir_(a, 0.0), (1, 0, 0), 0.36, 0.05, 0.06, 0.9))
        for q in (1, -1):  # rails de données
            e.c(boite((0.2, 0.3, 0.62), (0.14, 0.0, 0.92 * q), b=0.03, seg=1), PANNEAU)
            for k in range(3):
                e.l(boite((0.06, 0.05, 0.5 - 0.1 * k), (0.25, 0.09 - 0.09 * k, (0.92 - 0.04 * k) * q)))
        e.c(disque([(0.0, 0.68), (0.26, 0.68), (0.34, 0.6), (0.34, 0.52), (0.2, 0.47), (0.2, 0.3)], 8, tourne=22.5), PANNEAU)
        e.c(disque([(0.28, 0.5), (0.42, 0.48), (0.46, 0.43), (0.42, 0.38), (0.2, 0.38)], 16), BORD)
        for k in range(8):
            e.c(boite((0.12, 0.1, 0.12), pos_(45 * k, 0.6, 0.34), (-45 * k, 0, 0), b=0.02, seg=1), ACCENT)
        # l'hologramme : une sphère de verre, un noyau et ses anneaux
        e.g(ellipsoide((0.36, 0, 0), (0.42, 0.38, 0.38), u=14, v=9))
        e.l(cristal_taille((0.36, -0.24, 0), (0, 1, 0), 0.48, 0.13, 3, 6))
        for ax in (25, -35):
            pts = [Matrix.Rotation(math.radians(ax), 3, "X") @ Vector((0.4 + 0.3 * math.sin(2 * math.pi * k / 14), 0.05 * math.cos(2 * math.pi * k / 14), 0.3 * math.cos(2 * math.pi * k / 14))) for k in range(15)]
            e.l(tube_chemin(pts, 0.018, 4, bouts=False))

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        w = h * 0.075
        if sorte == "petit":
            ligne(f, x, [u(0.2, 0.0), u(0.7, 0.0)], w * 1.6)
            return
        ligne(f, x, [u(0.1, 0.5), u(0.35, 0.5), u(0.46, 0.1), u(0.78, 0.1)], w)
        ligne(f, x, [u(0.2, -0.65), u(0.42, -0.65), u(0.54, -0.25), u(0.68, -0.25)], w)
        ligne(f, x, [u(0.5, 0.62), u(0.72, 0.62)], w)
        for a, b in ((0.1, 0.5), (0.78, 0.1), (0.2, -0.65), (0.68, -0.25)):
            z, y = u(a, b)
            f.c(boite((0.02, h * 0.2, h * 0.2), (x, y, z), b=0.003, seg=1), ACCENT)
        z, y = u(0.26, -0.12)
        f.c(boite((0.024, h * 0.42, h * 0.62), (x, y, z), b=0.004, seg=1), PANNEAU)  # une puce
        f.l(boite((0.012, h * 0.16, h * 0.3), (x + 0.012, y, z)))

    @classmethod
    def medaillon(T, f, z, y, x, r):
        f.c(transformer(disque([(0, 0.95), (0.3, 0.9), (0.3, 0.7), (0, 0.66)], 6), Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((r * 0.4, r, r, 1))), BORD)
        f.l(transformer(disque([(0, 0.5), (0.2, 0.45), (0.22, 0.02)], 6), Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((r * 0.3, r, r, 1))))

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d = v3(d).normalized()
        f.c(lame(p, d, n, 0.12 * g, 0.1 * g, 0.03, 0.55, 0.35), PANNEAU if i % 2 else BORD)
        f.l(lame(v3(p) + d * 0.03 * g + v3(n).normalized() * 0.013, d, n, 0.075 * g, 0.018, 0.01, 0.9, 1.6))

    @classmethod
    def dessous(T, f, p, d, g, i):
        f.c(boite((0.03, 0.05 * g, 0.12), (p[0], p[1] - 0.025 * g, p[2]), b=0.008, seg=1), PANNEAU)
        f.l(boite((0.006, 0.012, 0.09), (p[0] + 0.016, p[1] - 0.028 * g, p[2])))

    @classmethod
    def serre(T, f, p, i):
        f.c(boite((0.02, 0.028, 0.12), (p[0] + 0.004, p[1], p[2] - 0.05), (10, 0, 0), b=0.005, seg=1), PANNEAU)

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tour([(z + 0.06, r * 1.0), (z + 0.06, r * 1.24), (z - 0.05, r * 1.24), (z - 0.07, r * 1.0)], (0, y), 6), PANNEAU)
        f.l(tour([(z - 0.075, r * 1.02), (z - 0.075, r * 1.13), (z - 0.095, r * 1.13), (z - 0.095, r * 1.02)], (0, y), 18))
        for i in range(3):
            a = math.radians(90 + 120 * i)
            d = Vector((math.cos(a), math.sin(a), 0))
            b = Vector((d.x * r * 1.12, y + d.y * r * 1.12, z - 0.03))
            f.c(lame(b, (d.x * 0.1, d.y * 0.1, -1), d, 0.24 + r * 0.2, 0.07 + r * 0.12, 0.04, 0.4), BORD)
            f.l(lame(b + d * 0.022 + Vector((0, 0, -0.03)), (d.x * 0.1, d.y * 0.1, -1), d, 0.15 + r * 0.15, 0.018, 0.012, 0.9))


# ===========================================================================
#  3. ABYSS GALAXY : planète aux anneaux flottants, bras de galaxie, étoiles
# ===========================================================================
class AbyssGalaxy(Theme):
    plaques = [[(-0.02, 0.0), (0.2, 0.8), (0.6, 1.1), (1.25, 1.18), (0.98, 0.55), (0.92, 0.0), (1.0, -0.6), (1.2, -1.12), (0.55, -1.05), (0.18, -0.75)]]
    lueur = (0.013, -0.008)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        # les bras de la galaxie s'enroulent autour
        for k in range(4):
            pts = [pos_(90 * k + 20 + 150 * q, 0.36 + 0.86 * q ** 0.8, 0.06 + 0.12 * math.sin(q * 3)) for q in (0, 0.2, 0.4, 0.6, 0.8, 1)]
            pts = [(p[0], p[1] * 0.92, p[2] * 1.12) for p in pts]
            e.c(corne(pts, 0.15, 0.01, 1, 0, 6), PANNEAU)
            ch = spline(pts, 3)
            for q in range(2, len(ch) - 1, 3):
                e.l(etoile_plate((ch[q].x + 0.15 * (1 - q / len(ch)) + 0.03, ch[q].y, ch[q].z), 0.085 - 0.004 * q, 0.025, 4, 0.04))
        e.c(ellipsoide((0.24, 0, 0), (0.42, 0.42, 0.42), u=18, v=12), SCULPT)
        # deux anneaux inclinés qui ne touchent rien
        for r, w, inc, mat in ((0.68, 0.07, 24, BORD), (0.88, 0.045, 24, ACCENT)):
            m = Matrix.Translation(Vector((0.26, 0, 0))) @ Matrix.Rotation(math.radians(inc), 4, "X") @ Matrix.Rotation(math.radians(-24), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X")
            ob = tour([(-0.025, r - w), (-0.025, r + w), (0.025, r + w), (0.025, r - w)], (0, 0), 24)
            normales(ob)
            e.c(transformer(ob, m), mat)
        m = Matrix.Translation(Vector((0.26, 0, 0))) @ Matrix.Rotation(math.radians(24), 4, "X") @ Matrix.Rotation(math.radians(-24), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X")
        e.l(transformer(tore(0.78, 0.022, (0, 0, 0), 24, 4), m))
        for a, r, s in ((60, 0.92, 0.1), (200, 1.0, 0.075), (300, 0.95, 0.09)):  # lunes
            e.c(ellipsoide(pos_(a, r, 0.32), (s * 1.3, s, s), u=9, v=6), ACCENT)
        e.l(etoile_plate((0.66, 0.16, 0.12), 0.2, 0.04, 4, 0.05))

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        al = _rd.Random(i * 13 + len(sorte))
        if sorte == "petit":
            z, y = u(0.5, 0)
            f.l(etoile_plate((x, y, z), h * 0.6, h * 0.14, 4, 0.01))
            return
        pts = [u(0.22 + 0.15 * k, al.uniform(-0.55, 0.6)) for k in range(5)]  # une constellation
        ligne(f, x, pts, h * 0.035, haut=0.005)
        for k, (z, y) in enumerate(pts):
            f.l(etoile_plate((x, y, z), h * (0.34 if k % 2 == 0 else 0.2), h * 0.07, 4, 0.012))

    @classmethod
    def medaillon(T, f, z, y, x, r):
        anneau_plat(f, x, z, y, r, r * 0.13, 16, BORD)
        f.l(etoile_plate((x, y, z), r * 0.85, r * 0.2, 4, 0.016))

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d = v3(d).normalized()
        cristal_vivant(f, p, d, 0.12 * g, 0.022 * g, i * 5, 2 if i % 2 else 1)
        # un éclat qui flotte au-dessus
        q = v3(p) + d * 0.135 * g
        f.c(cristal_taille(q, d, 0.055 * g, 0.013 * g, i, 4), BORD) if i % 2 else f.l(cristal_taille(q, d, 0.05 * g, 0.012 * g, i, 4))

    @classmethod
    def bouche(T, f, z, y, r):
        Theme.bouche.__func__(T, f, z, y, r, 6, 0.3)
        f.l(tore(r * 1.5, 0.008, (0, y, z - 0.08), 24, 4))
        f.c(tore(r * 1.75, 0.014, (0, y, z - 0.02), 24, 5), BORD)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(transformer(tore(1, 0.16, (0, 0, 0), 12, 4), Matrix.Translation(Vector((x + 0.012, y, z))) @ Matrix.Rotation(math.radians(80), 4, "X") @ Matrix.Diagonal((0.026, L * 0.5, 0.05, 1))), BORD)


# ===========================================================================
#  4. GOLDEN SUN : masque du soleil en or, rayons droits et ondulés, lumière blanche
# ===========================================================================
class GoldenSun(Theme):
    plaques = [[(-0.06, 0.0), (0.14, 0.72), (0.5, 1.08), (0.95, 0.72), (1.28, 0.0), (0.95, -0.72), (0.5, -1.08), (0.14, -0.72)]]
    lueur = (0.01, -0.006)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        for k in range(16):
            a = 22.5 * k
            haut = 0.8 if 40 < a < 140 else 1.0
            if k % 2 == 0:
                e.c(pointe(pos_(a, 0.5, 0.14), dir_(a, 0.05), (1, 0, 0), 0.72 * haut, 0.24, 0.13), BORD)
            else:
                p = [pos_(a + da, r, 0.12) for da, r in ((0, 0.48), (7, 0.66), (-6, 0.84 * haut), (4, 1.0 * haut), (0, 1.14 * haut))]
                e.c(corne(p, 0.085, 0.006, 1, 0, 5), SCULPT)
        e.l(disque([(0.05, 0.66), (0.12, 0.66), (0.12, 0.6), (0.05, 0.6)], 24))
        e.c(disque([(0.0, 0.6), (0.16, 0.6), (0.24, 0.54), (0.2, 0.47), (0.1, 0.45)], 24), BORD)
        # le visage : front large, nez droit, yeux mi-clos, lèvres
        aj = [ellipsoide((0.12, 0, 0), (0.34, 0.5, 0.42)), capsule((0.42, 0.12, 0), (0.5, -0.1, 0), 0.05, 0.075), ellipsoide((0.36, -0.4, 0), (0.1, 0.08, 0.11))]
        re = []
        for q in (1, -1):
            aj += [capsule((0.44, 0.15, 0.05 * q), (0.32, 0.2, 0.3 * q), 0.05, 0.035), ellipsoide((0.33, -0.08, 0.2 * q), (0.12, 0.12, 0.11)), capsule((0.43, -0.24, 0.0), (0.39, -0.23, 0.11 * q), 0.032, 0.02)]
            re += [ellipsoide((0.47, 0.055, 0.17 * q), (0.13, 0.05, 0.11), (-8 * q, 0, 0))]
        aj += [capsule((0.42, -0.3, -0.06), (0.42, -0.3, 0.06), 0.035)]
        e.c(sculpter(aj, re, 0.026, 1900, 1), SCULPT)
        for q in (1, -1):
            e.l(ellipsoide((0.36, 0.045, 0.17 * q), (0.05, 0.026, 0.09), (-8 * q, 0, 0), 8, 5))
        e.l(facettes([(0.4, 0.38, 0), (0.41, 0.29, 0.06), (0.43, 0.2, 0), (0.41, 0.29, -0.06)], (0.5, 0.29, 0)))
        for q in (-1, 0, 1):  # couronne
            e.c(pointe((0.26, 0.42, 0.17 * q), (0.12, 1, 0.5 * q), (1, 0, 0), 0.36 - 0.08 * abs(q), 0.13, 0.08), BORD)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        z, y = u(0.42, 0)
        r = h * (0.24 if sorte != "petit" else 0.3)
        f.l(transformer(ellipsoide((0, 0, 0), (0.012, r, r), u=10, v=6), Matrix.Translation(Vector((x, y, z)))))
        if sorte == "petit":
            return
        for k in range(8):
            a = 45 * k
            p, q = pos_(a, r * 1.5), pos_(a, r * (2.7 if k % 4 == 0 else 2.2))
            ligne(f, x, [(z + p[2], y + p[1]), (z + q[2], y + q[1])], r * 0.28, BORD)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        anneau_plat(f, x, z, y, r * 1.05, r * 0.16, 20, BORD)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, n = v3(d).normalized(), v3(n)
        c = n.cross(d).normalized()
        f.c(pointe(p, d, n, 0.17 * g, 0.05 * g, 0.035), BORD)
        for q in (1, -1):
            f.c(pointe(p, d + c * 0.55 * q, n, 0.11 * g, 0.038 * g, 0.026), SCULPT)

    @classmethod
    def bouche(T, f, z, y, r):
        Theme.bouche.__func__(T, f, z, y, r, 8, 0.75)
        f.l(tore(r * 1.16, 0.009, (0, y, z - 0.005), 24, 4))

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(facettes([(x, y, z + L * 0.62), (x, y + 0.03, z), (x, y, z - L * 0.62), (x, y - 0.03, z)], (x + 0.034, y, z)), BORD)


# ===========================================================================
#  5. TOXIC MUTATION : œil mutant, chair, tentacules, bulbes et cristaux d'acide
# ===========================================================================
def _blob(graine, n=11):
    al = _rd.Random(graine)
    return [(0.5 + 0.56 * al.uniform(0.86, 1.12) * math.cos(2 * math.pi * k / n), 1.02 * al.uniform(0.8, 1.12) * math.sin(2 * math.pi * k / n)) for k in range(n)]


class ToxicMutation(Theme):
    plaques = [_blob(3), _blob(8), _blob(12)]
    lueur = (0.008, -0.012)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        al = _rd.Random(5)
        aj = [ellipsoide((0.06, 0, 0), (0.36, 0.62, 0.72)), capsule((0.34, 0.36, -0.42), (0.42, 0.4, 0.3), 0.1, 0.12), capsule((0.36, -0.34, -0.4), (0.4, -0.36, 0.38), 0.11, 0.09),
              capsule((0.42, 0.4, 0.3), (0.16, 0.1, 0.72), 0.1, 0.06), capsule((0.34, 0.36, -0.42), (0.14, 0.0, -0.74), 0.1, 0.06)]
        for k in range(9):
            a = 40 * k + 10
            aj.append(ellipsoide(pos_(a, al.uniform(0.52, 0.66), 0.18), (0.16, 0.13, 0.14), u=10, v=7))
        e.c(sculpter(aj, [ellipsoide((0.5, 0.0, 0), (0.34, 0.27, 0.42))], 0.03, 1700, 2), SCULPT)
        e.c(ellipsoide((0.26, 0, 0), (0.26, 0.31, 0.38), u=16, v=10), ACCENT)  # l'œil
        e.l(transformer(disque([(0.49, 0.2), (0.53, 0.17), (0.56, 0.05), (0.565, 0.01)], 14), Matrix.Diagonal((1, 1, 1, 1))))
        e.c(facettes([(0.555, 0.17, 0), (0.56, 0, 0.045), (0.555, -0.17, 0), (0.56, 0, -0.045)], (0.6, 0, 0)), PANNEAU)  # pupille fendue
        # tentacules
        for k, (a, lg, q) in enumerate(((12, 1.55, 1), (-22, 1.3, -1), (165, 1.45, -1), (200, 1.35, 1), (-60, 1.2, 1), (-115, 1.2, -1), (60, 0.95, -1), (120, 0.95, 1))):
            p = [pos_(a, 0.5, 0.12), pos_(a + 12 * q, lg * 0.6, 0.2), pos_(a - 6 * q, lg * 0.82, 0.12), pos_(a + 8 * q, lg, 0.24)]
            e.c(corne(p, 0.12, 0.018, 1, 0, 6), SCULPT)
            e.g(ellipsoide(p[-1], (0.12, 0.085, 0.085), u=8, v=6)) if k % 2 == 0 else None
            if k % 2 == 0:
                e.l(ellipsoide(p[-1], (0.05, 0.04, 0.04), u=6, v=4))
        for k in range(5):  # cristaux d'acide au-dessus et dessous
            a = (35, 78, 142, -90, -140)[k]
            cristal_vivant(e_f(e), pos_(a, 0.5, 0.1), dir_(a, 0.35), 0.45, 0.085, k, k % 2)

    @classmethod
    def bulbe(T, f, x, z, y, r):
        f.g(ellipsoide((x, y, z), (r * 0.75, r, r), u=7, v=5))
        f.l(ellipsoide((x, y, z), (r * 0.42, r * 0.5, r * 0.5), u=5, v=4))
        f.c(transformer(tore(r * 0.98, r * 0.24, (0, 0, 0), 8, 4), Matrix.Translation(Vector((x - r * 0.1, y, z))) @ rot_roblox(0, 90, 0).to_4x4()), SCULPT)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        al = _rd.Random(i * 5 + len(sorte))
        if sorte != "petit":
            fissure(f, x, u(0.12, 0.1), -0.1, e * 0.75, 31 + i, 0.02, 3)
        for k in range(1 if sorte == "petit" else 3):
            z, y = u((0.32, 0.62, 0.78)[k] if sorte != "petit" else 0.5, (0.45, -0.4, 0.3)[k] if sorte != "petit" else 0)
            T.bulbe(f, x, z, y, h * al.uniform(0.17, 0.27))

    @classmethod
    def medaillon(T, f, z, y, x, r):
        T.bulbe(f, x, z, y, r * 0.72)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, p = v3(d).normalized(), v3(p)
        c = v3(n).cross(d).normalized() * (1 if i % 2 else -1)
        bout = p + d * 0.14 * g + c * 0.035 * g
        f.c(corne([p, p + d * 0.07 * g + c * 0.03 * g, bout], 0.026 * g, 0.006, 1, 0, 5), SCULPT)
        if i % 2:
            f.g(ellipsoide(bout, (0.02 * g, 0.02 * g, 0.02 * g), u=6, v=4))
            f.l(ellipsoide(bout, (0.01 * g, 0.01 * g, 0.01 * g), u=5, v=4))

    @classmethod
    def dessous(T, f, p, d, g, i):
        for k in range(2):
            (f.g if (i + k) % 2 else lambda o: f.c(o, SCULPT))(goutte_((p[0], p[1], p[2] + 0.045 * k - 0.02), (0.13, 0.08)[(i + k) % 2] * g, 0.018, 5))

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(corne([(x + 0.006, y + 0.02, z + L * 0.55), (x + 0.036, y, z + 0.01), (x + 0.03, y - 0.02, z - L * 0.3), (x + 0.006, y + 0.012, z - L * 0.55)], 0.018, 0.008, 1, 0, 6), SCULPT)


# ===========================================================================
#  6. STEAMPUNK : hibou mécanique de cuivre, engrenages, tuyaux, cadrans
# ===========================================================================
class Steampunk(Theme):
    plaques = [[(0.0, 0.7), (0.08, 0.7), (0.08, 1.02), (0.84, 1.02), (0.84, 0.7), (0.93, 0.7), (0.93, -0.7), (0.84, -0.7), (0.84, -1.02), (0.08, -1.02), (0.08, -0.7), (0.0, -0.7)]]
    lueur = None

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        g_ = e_f(e)
        roue(g_, 0, -0.02, -0.02, 0.98, 16, ACCENT, 0.2, 4)
        # plumes de laiton en éventail sur les côtés et dessous
        for q in (1, -1):
            for k in range(5):
                a = 8 - 24 * k
                a = a if q == 1 else 180 - a
                e.c(lame(pos_(a, 0.42, 0.14 - 0.012 * k), dir_(a, 0.0), (1, 0, 0), 0.92 - 0.07 * k, 0.24, 0.07, 0.35, 0.1 * q), BORD if k % 2 else SCULPT)
        e.c(sculpter([ellipsoide((0.12, 0.12, 0), (0.3, 0.46, 0.56)), ellipsoide((0.12, -0.3, 0), (0.28, 0.36, 0.4))], (), 0.05, 700, 1), SCULPT)
        for q in (1, -1):
            # les yeux : cadrans sous verre
            c = (0.17, 0.27 * q)
            e.c(disque([(0.2, 0.3), (0.46, 0.3), (0.5, 0.27), (0.46, 0.225), (0.38, 0.22)], 18, *c), BORD)
            e.c(disque([(0.36, 0.23), (0.4, 0.22), (0.4, 0.02)], 14, *c), PANNEAU)
            for k in range(8):
                e.l(boite((0.02, 0.05, 0.02), (0.41, c[0] + math.sin(k * math.pi / 4) * 0.17, c[1] + math.cos(k * math.pi / 4) * 0.17), (-45 * k + 90, 0, 0)))
            e.l(disque([(0.4, 0.09), (0.46, 0.07), (0.47, 0.01)], 10, *c))
            e.g(disque([(0.44, 0.225), (0.5, 0.18), (0.54, 0.09), (0.55, 0.01)], 14, *c))
            # aigrettes
            e.c(pointe((0.34, 0.4, 0.12 * q), (0.05, 0.62, 0.8 * q), (1, 0, 0), 0.8, 0.22, 0.12, -0.2 * q), ACCENT)
            for k in range(6):
                e.c(ellipsoide(pos_(60 * k, 0.265, 0.47, *c), (0.03, 0.022, 0.022), u=6, v=4), ACCENT)
        e.c(pointe((0.46, 0.1, 0), (0.2, -1, 0), (1, 0, 0), 0.38, 0.17, 0.2), ACCENT)  # bec
        for k in range(3):  # écailles du poitrail
            for q in range(-1 - k % 2, 2):
                e.c(facettes([(0.36, -0.28 - 0.14 * k, 0.17 * q + 0.085 * (k % 2) + d) for d in (0.09,)] + [(0.36, -0.42 - 0.14 * k, 0.17 * q + 0.085 * (k % 2)), (0.36, -0.28 - 0.14 * k, 0.17 * q + 0.085 * (k % 2) - 0.09)], (0.44, -0.33 - 0.14 * k, 0.17 * q + 0.085 * (k % 2))), BORD)

    @classmethod
    def rivets(T, f, x, u):
        for a, b in ((0.13, 0.82), (0.79, 0.82), (0.13, -0.82), (0.79, -0.82)):
            z, y = u(a, b)
            f.c(etoile_plate((x - 0.002, y, z), 0.012, 0.0104, 3, 0.012), ACCENT)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        T.rivets(f, x, u)
        if sorte == "petit":
            z, y = u(0.46, 0)
            roue(f, z, y, x - 0.006, h * 0.62, 8, ACCENT, 0.12, 4)
            return
        z, y = u(0.3, 0.12)
        roue(f, z, y, x - 0.008, h * 0.6, 10, BORD if i % 2 else ACCENT, 0.1)
        z2, y2 = u(0.66, -0.25)
        roue(f, z2, y2, x - 0.004, h * 0.46, 8, SCULPT, 0.12, 4)
        f.l(transformer(ellipsoide((0, 0, 0), (0.012, h * 0.1, h * 0.1), u=8, v=5), Matrix.Translation(Vector((x + 0.016, y, z)))))
        if sorte in ("garde", "boitier"):  # un tuyau qui longe la plaque
            ps = [u(0.05, -0.55), u(0.3, -0.72), u(0.62, -0.72), u(0.88, -0.4), u(1.05, -0.4)]
            f.c(tube_chemin(spline([(x + 0.012, b, a) for a, b in ps], 3), 0.011, 6), ACCENT)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        pass

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, p = v3(d).normalized(), v3(p)
        if i % 2:  # cheminée
            lg, r = 0.1 * g, 0.021 * g
            f.c(tube_chemin([p + d * lg * k for k in (0, 0.3, 0.32, 0.45, 0.47, 0.86, 0.88, 1)], r, 7, rayons=[r, r, r * 1.3, r * 1.3, r, r, r * 1.45, r * 1.45]), ACCENT)
            f.l(ellipsoide(p + d * lg, (r, r * 0.9, r), u=7, v=4))
        else:
            f.c(pointe(p, d, n, 0.14 * g, 0.075 * g, 0.04), BORD)

    @classmethod
    def dessous(T, f, p, d, g, i):
        roue(f, p[2], p[1] - 0.02, p[0] - 0.01, 0.055 * g, 8, ACCENT if i % 2 else BORD, 0.18, 4)

    @classmethod
    def serre(T, f, p, i):
        f.c(boite((0.018, 0.022, 0.12), (p[0] + 0.004, p[1], p[2] - 0.05), (10, 0, 0), b=0.004, seg=1), BORD)
        f.c(ellipsoide((p[0] + 0.015, p[1], p[2] - 0.05), (0.008, 0.008, 0.008), u=6, v=4), ACCENT)

    @classmethod
    def bouche(T, f, z, y, r):
        pts = []
        for i in range(14):
            for da, rr in ((0.0, 1.3), (0.2, 1.3), (0.28, 1.55), (0.5, 1.55), (0.58, 1.3)):
                a = (i + da) / 14 * 2 * math.pi
                pts.append((math.cos(a) * r * rr, y + math.sin(a) * r * rr))
        f.c(soustraire(section(pts, z + 0.05, z - 0.0), cylindre(r * 1.0, z + 0.2, z - 0.2, (0, y), 20)), ACCENT)
        for i in range(6):
            a = (i + 0.5) / 6 * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            b = Vector((d.x * r * 1.1, y + d.y * r * 1.1, z - 0.01))
            f.c(tube_chemin([b, b + Vector((0, 0, -0.12)), b + Vector((d.x * 0.02, d.y * 0.02, -0.17)), b + Vector((d.x * 0.045, d.y * 0.045, -0.19))], 0.017, 7, rayons=[0.017 + r * 0.04, 0.017 + r * 0.04, 0.02 + r * 0.05, 0.026 + r * 0.05]), BORD)
        f.c(tore(r * 1.12, 0.014, (0, y, z - 0.08), 18, 5), SCULPT)


# ===========================================================================
#  7. STORMBREAKER : grand éclair d'or, bobine de foudre, électrodes
# ===========================================================================
class Stormbreaker(Theme):
    plaques = [[(-0.02, 0.05), (0.3, 1.1), (1.2, 1.02), (0.92, 0.26), (1.24, 0.2), (0.76, -1.06), (0.08, -1.02), (0.34, -0.14)]]
    lueur = (0.013, -0.009)
    eclair_ = [(0.28, 1.0), (-0.42, 0.98), (-0.62, -0.12), (-0.16, -0.08), (-0.46, -1.05), (0.62, 0.22), (0.12, 0.2)]

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        # deux ailes de lames qui partent vers l'arrière et l'avant
        for q in (1, -1):
            for k in range(4):
                a = 24 - 25 * k
                a = a if q == 1 else 180 - a
                e.c(pointe(pos_(a, 0.5, 0.1), dir_(a, 0.08), (1, 0, 0), 1.06 - 0.13 * k, 0.24, 0.1, 0.18 * q), BORD if k % 2 else SCULPT)
        # la bobine
        e.c(disque([(0.0, 0.7), (0.2, 0.7), (0.26, 0.63), (0.2, 0.56), (0.05, 0.54), (0.05, 0.02)], 20), PANNEAU)
        for k in range(12):
            a = 30 * k
            e.c(capsule(pos_(a, 0.56, 0.2), pos_(a, 0.72, 0.2), 0.05, cotes=6), ACCENT)
        for r in (0.46, 0.36):
            e.l(transformer(tore(r, 0.02, (0, 0, 0), 20, 4), Matrix.Translation(Vector((0.1, 0, 0))) @ rot_roblox(0, 90, 0).to_4x4()))
        # l'éclair : cadre d'or, lame de lumière
        pl = [(a * 0.98, b * 0.98) for a, b in T.eclair_]
        e.c(armure(pl, 0.2, 0.22, bord=0.09, creux=0.3), BORD)
        c = (0.0, 0.05)
        e.l(profil([(c[0] + (a - c[0]) * 0.68, c[1] + (b - c[1]) * 0.7) for a, b in pl], 0.06, x=0.4))
        for a in (52, 128, 232, 308):
            p = pos_(a, 0.86, 0.22)
            e.c(tube_chemin([pos_(a, 0.6, 0.16), pos_(a, 0.8, 0.2)], 0.05, 6), ACCENT)
            e.l(ellipsoide(p, (0.09, 0.065, 0.065), u=8, v=6))

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "petit":
            return
        z, y = u(0.6, 0.0)
        a = math.radians(62)  # couché dans le sens de la plaque
        co, si = math.cos(a), math.sin(a)
        t = h * 0.82
        pts = [(z + (p * co - q * si) * t, y + (p * si + q * co) * t * 0.62) for p, q in T.eclair_]
        f.l(profil(pts, 0.012, x=x))
        for a, b in ((0.42, 0.72), (0.98, 0.72), (0.3, -0.72), (0.74, -0.72)):
            z, y = u(a, b)
            f.c(ellipsoide((x - 0.004, y, z), (0.01, h * 0.075, h * 0.075), u=6, v=4), ACCENT)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        f.l(profil([(z + a * r * 0.75, y + b * r * 0.95) for a, b in T.eclair_], 0.014, x=x))
        anneau_plat(f, x, z, y, r * 1.12, r * 0.14, 16, BORD)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, p = v3(d).normalized(), v3(p)
        if i % 2:
            r, lg = 0.013 * g, 0.105 * g
            ts = (0, 0.16, 0.2, 0.3, 0.34, 0.5, 0.54, 0.64, 0.68, 1)
            f.c(tube_chemin([p + d * lg * k for k in ts], r, 7, rayons=[r, r, r * 2.1, r * 2.1, r, r, r * 1.8, r * 1.8, r, r]), ACCENT)
            f.l(ellipsoide(p + d * lg * 1.1, (0.021 * g,) * 3, u=8, v=6))
        else:
            f.c(pointe(p, d, n, 0.16 * g, 0.085 * g, 0.035, 0.2), BORD)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(tube_chemin([(x + 0.004, y, z + L * 0.52), (x + 0.034, y + 0.012, z + L * 0.2), (x + 0.034, y - 0.012, z - L * 0.2), (x + 0.004, y, z - L * 0.52)], 0.011, 6), ACCENT)

    @classmethod
    def bouche(T, f, z, y, r):
        Theme.bouche.__func__(T, f, z, y, r, 6, 0.28)
        for k in range(3):
            f.c(tore(r * 1.12, 0.012, (0, y, z - 0.012 - 0.035 * k), 16, 5), ACCENT)


# ===========================================================================
#  8. CANDY POP : sucette géante, glaçage qui coule, donuts et ourson gélifié
# ===========================================================================
def _rond(n=12, p=2.6, l_=0.5, c=0.48):
    r = []
    for k in range(n):
        a = 2 * math.pi * k / n
        r.append((c + l_ * math.copysign(abs(math.cos(a)) ** (2 / p), math.cos(a)), 1.02 * math.copysign(abs(math.sin(a)) ** (2 / p), math.sin(a))))
    return r


class CandyPop(Theme):
    plaques = [_rond()]
    lueur = None

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        # bonbons emballés de chaque côté
        for q in (1, -1):
            e.c(ellipsoide((0.16, 0.12, 0.98 * q), (0.24, 0.2, 0.24), u=12, v=8), ACCENT)
            for s in (1, -1):
                for k in (-1, 0, 1):
                    e.c(pointe((0.16, 0.12, (0.98 + 0.18 * s) * q), (0.1 * k, 0.55 * k, s * q), (1, 0, 0), 0.26, 0.17, 0.05), BORD) if k else e.g(pointe((0.16, 0.12, (0.98 + 0.18 * s) * q), (0, 0, s * q), (1, 0, 0), 0.3, 0.3, 0.06))
        # la sucette : disque bombé, spirale
        e.c(disque([(0.0, 0.62), (0.16, 0.7), (0.3, 0.66), (0.4, 0.5), (0.45, 0.25), (0.46, 0.02)], 24), SCULPT)
        for b in range(2):
            pts = []
            for k in range(22):
                q = k / 21
                r = 0.05 + 0.6 * q
                pts.append(pos_(180 * b + 560 * q, r, 0.45 - 0.2 * max(0, r - 0.25) ** 1.3 * 2.0))
            rr = [0.03 + 0.055 * (k / 21) for k in range(22)]
            ob = tube_chemin(pts, 0.05, 5, rayons=rr)
            e.l(ob) if b == 0 else e.c(ob, BORD)
        # le glaçage qui coule dessous
        for k in range(7):
            zz = -0.54 + 0.18 * k
            e.c(goutte_((0.2, -0.5 + 0.12 * abs(k - 3) / 3, zz), (0.42, 0.6, 0.36, 0.7, 0.44, 0.62, 0.34)[k], 0.1, 7), ACCENT)
        # ourson gélifié
        o = lambda p, r: e.c(ellipsoide((p[0], p[1] * 1.45, p[2] * 1.45), tuple(v * 1.4 for v in r), u=9, v=6), ACCENT)
        zc, yc = 0.0, 0.0
        for q in (1, -1):  # ses yeux
            e.c(ellipsoide((0.79, 0.24, 0.07 * q), (0.03, 0.028, 0.028), u=5, v=4), PANNEAU)
        e.c(ellipsoide((0.8, 0.16, 0), (0.05, 0.04, 0.055), u=6, v=4), BORD)
        o((0.56, yc - 0.1, zc), (0.13, 0.17, 0.15)); o((0.6, yc + 0.14, zc), (0.14, 0.13, 0.14))
        for q in (1, -1):
            o((0.58, yc + 0.27, zc + 0.1 * q), (0.06, 0.055, 0.055)); o((0.66, yc - 0.06, zc + 0.14 * q), (0.08, 0.055, 0.055)); o((0.66, yc - 0.24, zc + 0.1 * q), (0.1, 0.06, 0.06))
        # petits cœurs
        for a in (52, 128, 235, 305):
            p = pos_(a, 0.9, 0.2)
            e.l(facettes([(p[0], p[1] + b * 0.13, p[2] + c * 0.13) for c, b in ((0, 0.45), (0.45, 0.85), (0.95, 0.6), (0.85, 0.0), (0, -1), (-0.85, 0.0), (-0.95, 0.6), (-0.45, 0.85))], (p[0] + 0.1, p[1], p[2])))

    @classmethod
    def vermicelles(T, f, x, u, h, n, graine):
        al = _rd.Random(graine)
        for k in range(n):
            z, y = u(0.18 + 0.6 * ((k * 0.618) % 1), al.uniform(-0.62, 0.62))
            a = al.uniform(0, 180)
            d = dir_(a)
            lg = h * 0.13
            ob = tube_chemin([(x, y - d[1] * lg, z - d[2] * lg), (x, y + d[1] * lg, z + d[2] * lg)], h * 0.065, 5)
            f.l(ob) if k % 4 == 0 else f.c(ob, (BORD, ACCENT, SCULPT)[k % 3])

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        z, y = u(0.48, 0)
        if sorte == "petit":
            T.vermicelles(f, x, u, h, 5, i)
        elif i % 2:  # un donut
            r = min(h * 0.6, e * 0.32)
            f.c(transformer(tore(r * 0.68, r * 0.34, (0, 0, 0), 14, 6), Matrix.Translation(Vector((x, y, z))) @ rot_roblox(0, 90, 0).to_4x4()), ACCENT)
            for k in range(7):
                p = pos_(51 * k + 13, r * (0.62 + 0.14 * (k % 2)), x + r * 0.3, y, z)
                d = dir_(77 * k)
                ob = tube_chemin([v3(p) - v3(d) * r * 0.11, v3(p) + v3(d) * r * 0.11], r * 0.05, 5)
                f.l(ob) if k % 3 == 0 else f.c(ob, BORD if k % 3 == 1 else SCULPT)
        else:
            T.vermicelles(f, x, u, h, 9, i)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        pass

    @classmethod
    def neige(T, f, anc):  # glaçage sur le dessus
        z0, z1, y0, y1, x = anc["flancs"][2]
        a, b = min(z0, z1), max(z0, z1)
        congere(f, a + 0.04, a + (b - a) * 0.85, y1 + 0.004, x + 0.006, 0.036, 3, ACCENT)
        z0, z1, y0, y1, x = anc["flancs"][1]
        congere(f, z0 + (z1 - z0) * 0.12, z0 + (z1 - z0) * 0.96, y1 - 0.002, x + 0.012, 0.03, 5, ACCENT)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, p = v3(d).normalized(), v3(p)
        b = p + d * 0.105 * g
        if i % 3 == 0:  # boule de gomme sur un bâton
            f.c(tube_chemin([p, b], 0.007, 5), BORD)
            f.c(ellipsoide(b, (0.034 * g,) * 3, u=8, v=5), SCULPT)
            f.l(transformer(tore(0.034 * g, 0.006, (0, 0, 0), 12, 4), Matrix.Translation(b) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()))
        elif i % 3 == 1:  # meringue
            r = 0.036 * g
            f.c(tube_chemin([p + d * 0.115 * g * k for k in (0, 0.25, 0.3, 0.52, 0.57, 0.78, 1)], r, 8, rayons=[r, r * 1.05, r * 0.78, r * 0.8, r * 0.52, r * 0.5, 0.002]), BORD)
        else:  # sucre d'orge
            c = v3(n).cross(d).normalized()
            ch = spline([p, p + d * 0.08 * g, p + d * 0.115 * g + c * 0.022 * g, p + d * 0.085 * g + c * 0.045 * g], 3)
            for k in range(len(ch) - 1):
                f.c(tube_chemin([ch[k], ch[k + 1]], 0.0125 * g, 6), SCULPT if k % 2 else BORD)

    @classmethod
    def dessous(T, f, p, d, g, i):
        for k in range(3):
            f.c(goutte_((p[0], p[1], p[2] + 0.036 * (k - 1)), (0.12, 0.075, 0.05)[(i + k) % 3] * g, 0.02, 5), ACCENT)

    @classmethod
    def serre(T, f, p, i):
        f.c(tube_chemin([(p[0] + 0.004, p[1], p[2] + 0.01), (p[0] + 0.01, p[1] - 0.012, p[2] - 0.05), (p[0] + 0.004, p[1] - 0.02, p[2] - 0.11)], 0.012, 6), (SCULPT, BORD, ACCENT)[i % 3])

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(ellipsoide((x + 0.022, y, z), (0.022, 0.026, 0.026), u=9, v=6), (SCULPT, ACCENT, BORD)[i % 3])

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tore(r * 1.14, 0.03 + r * 0.14, (0, y, z - 0.01), 20, 8), ACCENT)
        for k in range(14):
            a = 2 * math.pi * k / 14
            q = Vector((math.cos(a), math.sin(a), 0))
            b = Vector((0, y, z - 0.03 - r * 0.1)) + q * r * (1.14 + 0.12 * (k % 2))
            v = Vector((-q.y, q.x, 0)) * 0.012 + q * 0.008 * (1 if k % 2 else -1)
            ob = tube_chemin([b - v, b + v], 0.006, 5)
            f.l(ob) if k % 3 == 0 else f.c(ob, BORD if k % 3 == 1 else SCULPT)
        f.c(tore(r * 1.04, 0.02, (0, y, z + 0.06), 16, 6), SCULPT)


# ===========================================================================
#  9. JADE SERPENT : un cobra de jade et d'or s'enroule tout le long de l'arme
# ===========================================================================
class JadeSerpent(Theme):
    plaques = [[(-0.04, 0.0), (0.12, 0.8), (0.5, 1.05), (0.86, 0.75), (1.2, 0.0), (0.86, -0.75), (0.5, -1.05), (0.12, -0.8)]]
    lueur = (0.009, -0.006)
    taillee = True

    @classmethod
    def corps(T, f, pts, r0, r1, n=6, ecailles=True):
        """Le corps du serpent : tube ovale, crête d'or et écailles du ventre."""
        ch = spline(pts, n)
        N = len(ch)
        ray = [r0 + (r1 - r0) * k / (N - 1) for k in range(N)]
        f.c(tube_chemin(ch, r0, 8, rayons=ray), SCULPT)
        for k in range(1, N - 1):
            d = (ch[k + 1] - ch[k - 1]).normalized()
            r = ray[k]
            if ecailles:
                c = Vector((1, 0, 0)).cross(d).normalized()
                p = ch[k] + Vector((r * 0.93, 0, 0))
                w = r * 0.72
                f.c(facettes([p - d * r * 0.62, p + c * w - Vector((r * 0.2, 0, 0)), p + d * r * 0.9, p - c * w - Vector((r * 0.2, 0, 0))], p + Vector((r * 0.3, 0, 0)) + d * r * 0.2), BORD if k % 2 else ACCENT)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        g_ = e_f(e)
        # anneau du corps enroulé derrière la tête
        T.corps(g_, [pos_(a, 0.72, 0.06) for a in range(-60, 270, 40)], 0.15, 0.13, 3)
        # le capuchon du cobra
        cap = [(0.0, 0.92), (0.34, 0.84), (0.6, 0.52), (0.66, 0.14), (0.5, -0.26), (0.24, -0.6), (0.0, -0.72)]
        cap = cap + [(-a, b) for a, b in reversed(cap[1:-1])]
        e.c(armure([(a, b) for a, b in cap], 0.14, 0.18, bord=0.07, creux=0.5), PANNEAU)
        for q in (1, -1):
            for k in range(3):
                e.l(facettes([(0.27, 0.42 - 0.24 * k, 0.24 * q), (0.27, 0.48 - 0.24 * k, (0.46 - 0.05 * k) * q), (0.27, 0.34 - 0.24 * k, (0.5 - 0.06 * k) * q), (0.27, 0.32 - 0.24 * k, 0.24 * q)], (0.31, 0.39 - 0.24 * k, 0.36 * q)))
        # la tête
        aj = [ellipsoide((0.36, 0.2, 0), (0.24, 0.3, 0.34)), ellipsoide((0.56, 0.02, 0), (0.24, 0.2, 0.26)), ellipsoide((0.74, -0.1, 0), (0.17, 0.12, 0.17))]
        re = []
        e.c(ellipsoide((0.5, -0.33, 0), (0.24, 0.07, 0.17), u=10, v=6), SCULPT)  # mâchoire ouverte
        for q in (1, -1):
            aj.append(capsule((0.7, 0.1, 0.1 * q), (0.42, 0.3, 0.3 * q), 0.07, 0.06))
            re += [ellipsoide((0.66, 0.06, 0.25 * q), (0.12, 0.06, 0.09), (30 * q, 0, 0))]
            e.c(ellipsoide((0.895, -0.06, 0.07 * q), (0.02, 0.025, 0.022), u=5, v=4), PANNEAU)
        e.c(sculpter(aj, re, 0.026, 1800, 1), SCULPT)
        for q in (1, -1):
            e.l(ellipsoide((0.6, 0.06, 0.225 * q), (0.07, 0.045, 0.07), (30 * q, 0, 0), 8, 5))
            e.c(corne([(0.82, -0.17, 0.1 * q), (0.86, -0.3, 0.1 * q), (0.8, -0.42, 0.09 * q)], 0.036, 0.003, 1, 0, 5), BORD)
            e.c(pointe((0.4, 0.36, 0.2 * q), (0.1, 0.8, 0.6 * q), (1, 0, 0), 0.34, 0.16, 0.08, -0.3 * q), BORD)
            e.l(corne([(0.7, -0.27, 0.012 * q), (0.98, -0.34, 0.02 * q), (1.04, -0.5, 0.08 * q)], 0.014, 0.004, 1, 0, 4))  # langue
        e.c(facettes([(0.5, 0.48, 0), (0.56, 0.36, 0.08), (0.64, 0.22, 0), (0.56, 0.36, -0.08)], (0.68, 0.37, 0)), BORD)

    @classmethod
    def garde_main(T, f, z0, z1, m, h, x, ez, t):
        L = z1 - z0
        n = 7
        pts = [(x + 0.012 + 0.012 * (k % 2), m + h * 0.62 * (1 if k % 2 else -1) * (1 - 0.35 * k / n), z0 + L * (k / (n - 1)) * 0.98 + (0.05 if k == 0 else 0)) for k in range(n)]
        T.corps(f, pts, 0.062, 0.022, 3)
        for k in range(1, n - 1):  # feuilles d'or dans les courbes
            zc, yc = z0 + L * k / (n - 1), m - h * 0.5 * (1 if k % 2 else -1)
            f.c(facettes([(x + 0.002, yc, zc + 0.07), (x + 0.002, yc + 0.03, zc), (x + 0.002, yc, zc - 0.05), (x + 0.002, yc - 0.03, zc)], (x + 0.022, yc, zc)), BORD)
            f.l(ellipsoide((x + 0.02, yc, zc + 0.004), (0.008, 0.009, 0.014), u=6, v=4))
        return True

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        z, y = u(0.5, 0)
        if i % 2:
            r = h * 0.55
            if sorte == "petit":
                f.l(ellipsoide((x, y, z), (0.008, r * 0.4, r * 0.6), u=7, v=4))
                return
            pts = [(x + 0.004,) + pos_(90 + 430 * q, r * (1 - 0.8 * q), 0, y, z)[1:] for q in [k / 14 for k in range(15)]]
            f.l(tube_chemin(pts, h * 0.045, 4))  # volute

    @classmethod
    def pic(T, f, p, d, n, g, i):
        f.c(griffe(p, d, n, 0.155 * g, 0.075 * g, 0.026, -0.45, 0.0, 5, 0.3), BORD if i % 2 else ACCENT)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(facettes([(x, y + 0.004, z + L * 0.6), (x, y + 0.036, z), (x, y + 0.004, z - L * 0.6), (x, y - 0.036, z)], (x + 0.03, y - 0.006, z)), BORD if i % 2 else ACCENT)


# ===========================================================================
#  10. PHANTOM REAPER : faucheur sous sa capuche, faux, chaînes et voile de fantôme
# ===========================================================================
class PhantomReaper(Theme):
    plaques = [[(0.0, 0.85), (0.5, 1.02), (1.12, 1.0), (0.96, 0.62), (1.2, 0.22), (0.92, -0.1), (1.14, -0.62), (0.84, -0.66), (0.86, -1.22), (0.5, -0.86), (0.26, -1.15), (0.04, -0.7)],
               [(0.0, 0.8), (0.6, 1.05), (1.18, 0.86), (0.98, 0.4), (1.16, -0.1), (0.9, -0.4), (0.98, -1.12), (0.62, -0.84), (0.4, -1.22), (0.18, -0.8), (0.02, -0.6)]]
    lueur = (0.012, -0.01)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        # la faux derrière la tête : longue lame en croissant
        ext, inte = [], []
        for k in range(9):
            q = k / 8
            a = 172 - 150 * q
            ext.append(pos_(a, 1.0 + 0.42 * q, 0)); inte.append(pos_(a, (0.98 + 0.42 * q) - 0.3 * math.sin(math.pi * min(1, 0.18 + 0.82 * (1 - q))) * (1 - q ** 4), 0))
        poly = [(p[2], p[1] * 0.78) for p in ext] + [(p[2], p[1] * 0.78) for p in reversed(inte[:-1])]
        e.c(armure(poly, 0.0, 0.1, bord=0.035, creux=0.3), BORD)
        e.c(tube_chemin([(0.06, 0.3, -1.0), (0.05, -0.35, -1.02), (0.08, -1.1, -0.72)], 0.05, 7), ACCENT)
        # la capuche
        aj = [ellipsoide((0.06, 0.18, 0), (0.42, 0.6, 0.54)), capsule((0.2, 0.62, 0), (0.44, 0.52, 0), 0.2, 0.09), ellipsoide((0.04, -0.4, 0), (0.3, 0.36, 0.62))]
        for q in (1, -1):
            aj += [capsule((0.44, 0.5, 0.05 * q), (0.36, -0.08, 0.4 * q), 0.08, 0.09), capsule((0.36, -0.08, 0.4 * q), (0.3, -0.52, 0.2 * q), 0.09, 0.07)]
        e.c(sculpter(aj, [ellipsoide((0.46, 0.06, 0), (0.4, 0.42, 0.31))], 0.034, 2000, 1), PANNEAU)
        # le visage : os pâle dans l'ombre
        aj = [ellipsoide((0.1, 0.16, 0), (0.24, 0.3, 0.25)), ellipsoide((0.2, -0.12, 0), (0.14, 0.12, 0.13))]
        re = [ellipsoide((0.36, 0.1, 0.11 * q), (0.14, 0.085, 0.08), (22 * q, 0, 0)) for q in (1, -1)] + [ellipsoide((0.36, -0.035, 0), (0.08, 0.05, 0.03))]
        e.c(sculpter(aj, re, 0.028, 900, 1), SCULPT)
        for q in (1, -1):
            e.l(ellipsoide((0.27, 0.1, 0.11 * q), (0.05, 0.05, 0.055), (22 * q, 0, 0), 8, 5))
            e.l(corne([(0.32, 0.14, 0.16 * q), (0.42, 0.26, 0.3 * q), (0.36, 0.44, 0.36 * q)], 0.026, 0.003, 1, 0, 4))  # flammes des yeux
        for i in range(-2, 3):
            e.c(pointe((0.33 - abs(i) * 0.02, -0.14, i * 0.045), (0, -1, 0), (1, 0, 0), 0.12, 0.045, 0.045), SCULPT)
        # le voile qui part en lambeaux : transparent
        for k, (a, lg) in enumerate(((-158, 1.1), (-135, 0.95), (-112, 1.05), (-90, 1.2), (-68, 1.0), (-45, 1.05), (-22, 1.25), (-4, 1.35))):
            e.g(griffe(pos_(a, 0.42, 0.12 + 0.05 * (k % 2)), dir_(a, 0.1), (1, 0, 0), lg * 0.72, 0.3, 0.05, 0.4 if k % 2 else -0.3, 0.12, 6, 0.8)) if k % 2 == 0 else \
                e.c(griffe(pos_(a, 0.42, 0.1), dir_(a, 0.06), (1, 0, 0), lg * 0.62, 0.28, 0.05, -0.35, 0.08, 6, 0.8), PANNEAU)

    @classmethod
    def chaine(T, f, a, b, r, creux):
        a, b = v3(a), v3(b)
        n = max(3, int((b - a).length / (r * 1.9)))
        ch = [a.lerp(b, k / n) + Vector((0, -creux * math.sin(math.pi * k / n), 0)) for k in range(n + 1)]
        for k in range(n):
            f.c(maillon((ch[k] + ch[k + 1]) / 2, ch[k + 1] - ch[k], k % 2, r), BORD)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "petit":
            return
        if i % 2:  # un regard qui apparaît dans le tissu
            for a in (0.34, 0.62):
                z, y = u(a, 0.15)
                s = 1 if a < 0.5 else -1
                f.l(facettes([(x, y + h * 0.2, z - h * 0.32 * s), (x, y + h * 0.05, z), (x, y - h * 0.16, z + h * 0.2 * s), (x, y - h * 0.12, z - h * 0.14 * s)], (x + 0.008, y, z - h * 0.06 * s)))
            fissure(f, x, u(0.3, -0.42), 0.0, e * 0.42, 9 + i, 0.014, 2)
        else:
            for k, q in enumerate((0.5, 0.05, 0.5)):  # les phases de la lune
                z, y = u(0.24 + 0.22 * k, 0.1)
                R = h * (0.3 if k != 1 else 0.4)
                s_ = 1 if k == 2 else -1
                if k == 1:
                    f.l(transformer(disque([(0, 1), (0.02, 0.96), (0.02, 0.02)], 14), Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((0.3, R, R, 1))))
                else:
                    ext = [(z + s_ * R * math.cos(math.radians(a)), y + R * math.sin(math.radians(a))) for a in range(-80, 81, 20)]
                    inte = [(z + s_ * R * (0.17 + 0.32 * math.cos(math.radians(a))), y + R * 0.98 * math.sin(math.radians(a))) for a in range(60, -61, -20)]
                    f.l(profil(ext + inte, 0.012, x=x))

    @classmethod
    def neige(T, f, anc):
        z0, z1, y0, y1, x = anc["flancs"][1]
        T.chaine(f, (x + 0.045, y0 + 0.03, z0 + (z1 - z0) * 0.2), (x + 0.045, y0 + 0.03, z0 + (z1 - z0) * 0.62), 0.02, 0.07)
        T.chaine(f, (x + 0.045, y0 + 0.03, z0 + (z1 - z0) * 0.62), (x + 0.045, y0 + 0.04, z0 + (z1 - z0) * 0.97), 0.02, 0.05)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        anneau_plat(f, x, z, y, r, r * 0.13, 16, BORD)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        f.c(griffe(p, d, n, 0.17 * g, 0.07 * g, 0.026, 0.75, 0.0, 6, 0.25), BORD)

    @classmethod
    def dessous(T, f, p, d, g, i):
        ob = griffe(p, d, (1, 0, 0), 0.17 * g, 0.075, 0.014, 0.35 if i % 2 else -0.3, 0.02, 5, 0.9)
        f.g(ob) if i % 2 == 0 else f.c(ob, PANNEAU)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(corne([(x + 0.008, y + 0.025, z + L * 0.52), (x + 0.03, y, z), (x + 0.016, y - 0.04, z - L * 0.5)], 0.016, 0.006, 1, 0, 6), SCULPT)


# ===========================================================================
#  Les matières des sculptures : quatre matières par skin, avec des veines, des creux
#  colorés, des arêtes usées et parfois un voile sur le dessus (givre)
#    m : [(sombre, clair, arête, métal, rugosité)] × 4
# ===========================================================================
def matiere_collection(P):
    def fabriquer(nom, _matiere, masques):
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
        grain, gros = g.bruit(p, 60, 4, 0.65), g.bruit(p, P.get("gros", 10), 4, 0.6)

        def choisir(k0, couleur=False, table=None):
            v = table or [x[k0] for x in P["m"]]
            acc = v[0]
            for k in range(1, 4):
                acc = (g.melange_couleur if couleur else g.melange)(mats[k], acc, v[k])
            return acc
        fonds = []
        for sombre, clair, *_ in P["m"]:
            fonds.append(g.melange_couleur(gros, sombre, clair))
        relief = g.fois(grain, 0.3)
        lum = 0.0
        if P.get("veine"):
            coul, ech, larg = P["veine"]
            v, _ = g.voronoi(g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 7, 3), g.bruit(p, 8, 3), 0.0), P.get("tordu", 0.09))), ech, "DISTANCE_TO_EDGE")
            lum = g.fois(g.fois(g.m("SUBTRACT", 1.0, g.lisse(v, 0.0, larg)), g.lisse(g.bruit(p, 6, 2), 0.42, 0.56)), mats[0])
        if P.get("rayures"):  # rayures en spirale sur la matière 1
            coul_r, ech = P["rayures"]
            r = g.lisse(g.m("SINE", g.fois(g.m("ADD", g.m("ADD", *g.separer(p)[:2]), g.separer(p)[2]), ech)), -0.12, 0.12)
            fonds[P.get("rayee", 2)] = g.melange_couleur(r, fonds[P.get("rayee", 2)], coul_r)
        if P.get("etoiles"):
            d, col = g.voronoi(p, 46, "F1")
            h, _, _ = g.separer(col)
            pts = g.fois(g.m("SUBTRACT", 1.0, g.lisse(d, 0.05, 0.13)), g.m("GREATER_THAN", h, 0.45))
            nb = g.rampe(g.bruit(p, 7, 5, 0.6, 0.8), P["etoiles"])
            for k in (0, 1):
                fonds[k] = g.melange_couleur(pts, g.melange_couleur(0.85, fonds[k], nb, "ADD"), (1.0, 0.97, 0.9))
        c = choisir(0, True, fonds)
        c = g.melange_couleur(g.fois(grain, 0.22), c, (0, 0, 0))
        use = g.lisse(g.plus(arete, g.fois(g.m("SUBTRACT", grain, 0.5), 0.45)), 0.28, 0.85)
        c = g.melange_couleur(g.fois(use, P.get("usure", 0.5)), c, choisir(2, True))
        creux = g.m("SUBTRACT", 1.0, g.lisse(g.plus(ao, g.fois(g.m("SUBTRACT", gros, 0.5), 0.25)), 0.14, P.get("creux_large", 0.5)))
        c = g.melange_couleur(g.fois(creux, 0.85), c, P["creux"])
        if P.get("veine"):
            c = g.melange_couleur(lum, c, coul)
            relief = g.plus(relief, g.fois(lum, -0.8))
        met, rug = choisir(3), g.plus(choisir(4), g.fois(grain, 0.12))
        met = g.fois(met, g.m("SUBTRACT", 1.0, g.fois(creux, 0.8)))
        if P.get("dessus"):  # givre, poussière ou patine
            coul_d, force, seuil = P["dessus"]
            _, _, nz = g.separer(g.normale())
            d = g.fois(g.lisse(g.plus(g.plus(nz, g.fois(use, 0.55)), g.fois(g.m("SUBTRACT", g.bruit(p, 14, 4, 0.7), 0.5), 1.7)), seuil, seuil + 0.4), force)
            c, met, rug = g.melange_couleur(d, c, coul_d), g.melange(d, met, 0.0), g.melange(d, rug, 0.72)
            relief = g.plus(relief, g.fois(d, 0.5))
        bump = g.n("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.5
        bump.inputs["Distance"].default_value = 0.004
        g.brancher(bump.inputs["Height"], relief)
        return m, g, {"couleur": c, "metal": g.borne(met), "rugosite": g.borne(rug, 0.06, 1.0), "normale": bump.outputs["Normal"]}
    return fabriquer


# ===========================================================================
#  Les peintures de la carrosserie, et les grandes gravures lumineuses
# ===========================================================================
def base_veinee(g, rampe_, ech, veine, larg, halo, metal=0.3, rug=0.2, maille=3.8, tordu=0.12, distorsion=0.4, etoiles=False):
    """Fond nuageux parcouru de fissures lumineuses."""
    p = g.objet()
    q = g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 5, 4), g.bruit(g.vec("ADD", p, (3.1, 1.7, 0)), 5, 4), g.bruit(g.vec("ADD", p, (0, 5, 2)), 5, 4)), tordu))
    bord, _ = g.voronoi(q, maille, "DISTANCE_TO_EDGE")
    eclat, teinte = g.voronoi(p, 10, "F1")
    garde = g.lisse(g.bruit(p, 2.2, 2), 0.42, 0.56)
    v = g.fois(dedans(g, bord, larg, larg * 0.6), garde)
    h = g.fois(dedans(g, bord, larg * 5, larg * 4), garde)
    c = g.rampe(g.m("MULTIPLY_ADD", eclat, 0.18, g.bruit(p, ech, 5, 0.58, distorsion)), rampe_)
    if etoiles:
        pts = 0.0
        for e_, taille in ((26, 0.085), (60, 0.11)):
            d, col = g.voronoi(p, e_, "F1")
            hh, _, _ = g.separer(col)
            pts = g.m("MAXIMUM", pts, g.fois(dedans(g, d, taille, taille * 0.6), g.m("GREATER_THAN", hh, 0.45)))
        c = g.melange_couleur(pts, c, (1.0, 0.97, 0.9))
    c = g.melange_couleur(g.fois(h, 0.6), c, halo)
    c = g.melange_couleur(v, c, veine)
    return couche(c, g.fois(metal, g.m("SUBTRACT", 1.0, v)), g.m("MULTIPLY_ADD", eclat, 0.16, g.m("MULTIPLY_ADD", v, 0.4, rug)), g.plus(g.fois(v, -0.7), g.fois(eclat, 0.22)))


def base_hexagones(g, fond, joint, trace):
    """Blindage en tuiles hexagonales ; quelques tuiles s'allument."""
    def motif(v):
        x, y, _ = g.separer(g.echelle(v, (8.0, 8.0 / 1.7320508, 1)))
        res = []
        for dx in (0.0, 0.5):
            fx = g.m("ABSOLUTE", g.m("SUBTRACT", g.m("FRACT", g.plus(x, dx)), 0.5))
            fy = g.m("ABSOLUTE", g.m("SUBTRACT", g.m("FRACT", g.plus(y, dx)), 0.5))
            res.append(g.m("MAXIMUM", fx, g.plus(g.fois(fx, 0.5), g.fois(fy, 1.5))))
        d = g.m("MINIMUM", *res)
        return [dedans(g, g.m("SUBTRACT", 0.5, d), 0.022, 0.012), dedans(g, g.m("SUBTRACT", 0.5, d), 0.07, 0.03)]
    lig, large = g.triplanaire(motif, 1.0)
    p = g.objet()
    zone_ = g.lisse(g.bruit(p, 2.6, 2), 0.54, 0.6)
    c = g.melange_couleur(g.bruit(p, 7, 3), fond, tuple(x * 1.9 for x in fond))
    c = g.melange_couleur(large, c, joint)
    c = g.melange_couleur(g.fois(lig, zone_), c, trace)
    return couche(c, g.m("MULTIPLY_ADD", g.fois(lig, zone_), -0.8, 0.85), g.m("MULTIPLY_ADD", large, 0.25, 0.24), g.fois(large, -0.9))


def base_guilloche(g, fond, clair, trait, metal=1.0, rug=0.16):
    """Métal précieux gravé de lignes en vagues."""
    p = g.objet()
    _, y, z = g.separer(p)
    onde = g.m("SINE", g.plus(g.fois(z, 95.0), g.fois(g.m("SINE", g.fois(y, 17.0)), 2.6)))
    onde2 = g.m("SINE", g.plus(g.fois(y, 60.0), g.fois(g.m("SINE", g.fois(z, 26.0)), 2.0)))
    sect = g.lisse(g.bruit(p, 1.9, 1), 0.49, 0.51)
    lig = g.lisse(g.melange(sect, onde, onde2), 0.45, 0.85)
    c = g.melange_couleur(g.bruit(p, 3, 3), fond, clair)
    c = g.melange_couleur(g.fois(lig, 0.75), c, trait)
    return couche(c, metal, g.m("MULTIPLY_ADD", lig, 0.2, rug), g.fois(lig, -0.55))


def base_bonbon(g, a, b, c_):
    """Rayures de sucre d'orge et grains de sucre."""
    p = g.objet()
    x, y, z = g.separer(p)
    d = g.plus(g.fois(y, 24.0), g.plus(g.fois(z, 14.0), g.fois(x, 9.0)))
    r = g.lisse(g.m("SINE", d), -0.1, 0.1)
    fin = dedans(g, g.m("ABSOLUTE", g.m("SINE", g.plus(d, 0.55))), 0.09, 0.05)
    c = g.melange_couleur(r, a, b)
    c = g.melange_couleur(fin, c, c_)
    sucre, _ = g.voronoi(p, 120, "F1")
    s = g.fois(dedans(g, sucre, 0.2, 0.08), g.lisse(g.bruit(p, 4, 2), 0.52, 0.6))
    c = g.melange_couleur(g.fois(s, 0.8), c, (1.0, 0.97, 0.98))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", s, 0.3, 0.1), g.plus(g.fois(r, 0.25), g.fois(s, 0.5)))


def base_ecailles(g, sombre, clair, bord_c):
    """Écailles de serpent en rangs décalés, bordées d'or."""
    def motif(w):
        x, y, _ = g.separer(g.echelle(w, (9.0, 11.0, 1)))
        meil, bor = 0.0, 0.0
        for k in (0.0, 0.5):
            fx, fy = g.m("SUBTRACT", g.m("FRACT", g.plus(x, k)), 0.5), g.m("SUBTRACT", g.m("FRACT", g.plus(y, k)), 0.5)
            r = g.plus(g.m("ABSOLUTE", fx), g.m("ABSOLUTE", fy))
            h = g.m("SUBTRACT", 0.52, r)
            bor = g.m("MAXIMUM", bor, g.fois(dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", r, 0.45)), 0.03, 0.02), 1.0))
            meil = g.m("MAXIMUM", meil, h)
        return [meil, bor]
    h, b = g.triplanaire(motif, 1.0)
    p = g.objet()
    c = g.melange_couleur(g.lisse(g.plus(h, g.fois(g.m("SUBTRACT", g.bruit(p, 5, 4), 0.5), 0.6)), 0.0, 0.6), sombre, clair)
    c = g.melange_couleur(b, c, bord_c)
    return couche(c, g.fois(b, 0.95), g.m("MULTIPLY_ADD", b, 0.1, 0.14), g.plus(g.fois(h, 1.1), g.fois(b, 0.25)))


def base_cuivre(g):
    """Plaques de cuivre rivetées, patine verte."""
    def motif(v):
        x, y, (h1, _h2, _h3), _hv = cellules(g, v, (3.4, 5.2, 1.0), 2.0)
        d = g.m("SUBTRACT", 0.5, g.m("MAXIMUM", g.m("ABSOLUTE", x), g.m("ABSOLUTE", y)))
        u, w = g.m("SUBTRACT", g.m("ABSOLUTE", x), 0.42), g.m("SUBTRACT", g.m("ABSOLUTE", y), 0.38)
        return [dedans(g, d, 0.016, 0.008), dedans(g, longueur(g, u, w), 0.034, 0.01), h1]
    joint, rivet, h = g.triplanaire(motif, 1.0)
    p = g.objet()
    brosse = g.bruit(g.echelle(p, (70, 4, 70)), 1.0, 4)
    c = g.melange_couleur(h, (0.42, 0.13, 0.045), (0.68, 0.27, 0.1))
    c = g.melange_couleur(g.fois(brosse, 0.3), c, (0.14, 0.045, 0.02))
    patine = g.fois(g.lisse(g.plus(g.bruit(p, 6, 5, 0.65), g.fois(joint, 0.12)), 0.57, 0.68), 0.7)
    c = g.melange_couleur(patine, c, (0.09, 0.34, 0.28))
    c = g.melange_couleur(joint, c, (0.03, 0.013, 0.008))
    c = g.melange_couleur(rivet, c, (0.86, 0.58, 0.24))
    return couche(c, g.m("MULTIPLY_ADD", patine, -0.7, 1.0), g.m("MULTIPLY_ADD", patine, 0.4, g.m("MULTIPLY_ADD", brosse, 0.15, 0.25)), g.plus(g.fois(joint, -0.9), g.fois(rivet, 0.9)))


def gravure(motif, trait_c, halo_c, bandeau=None, voile=None):
    """Grave un grand motif rond sur le boîtier et la crosse, aux mêmes endroits que les cercles d'Infernal.
    motif(g, u, v, r, th) → distance aux traits, en rayons."""
    def surcouche(g, arme, s):
        _, py, pz = g.separer(g.objet())
        nx, _, nz = g.separer(g.normale())
        flanc = g.lisse(g.m("ABSOLUTE", nx), 0.45, 0.75)
        trait, halo = 0.0, 0.0
        for (cy, cz, R) in RITUELS[arme.nom]["cercles"]:
            R *= ECHELLE * 1.05
            u = g.fois(g.m("SUBTRACT", py, -cz * ECHELLE), 1 / R)
            v = g.fois(g.m("SUBTRACT", pz, cy * ECHELLE), 1 / R)
            r = longueur(g, u, v)
            d = g.plus(motif(g, u, v, r, g.m("ARCTAN2", v, u)), g.fois(g.m("GREATER_THAN", r, 1.12), 9.0))
            trait = g.m("MAXIMUM", trait, dedans(g, d, 0.026, 0.014))
            halo = g.m("MAXIMUM", halo, dedans(g, d, 0.09, 0.08))
        trait, halo = g.fois(trait, flanc), g.fois(halo, flanc)
        c, met, rug, rel = s["couleur"], s["metal"], s["rugosite"], s["relief"]
        if voile:  # givre sur le dessus et par plaques
            coul_v, seuil = voile
            p = g.objet()
            b = g.bruit(p, 6, 5, 0.68)
            d = g.borne(g.plus(g.lisse(g.plus(nz, g.fois(g.m("SUBTRACT", b, 0.5), 1.7)), 0.6, 0.95), g.fois(g.lisse(b, seuil, seuil + 0.09), 0.75)))
            grain = g.bruit(p, 90, 4, 0.7)
            c = g.melange_couleur(d, c, g.melange_couleur(grain, tuple(x * 0.72 for x in coul_v), coul_v))
            met, rug, rel = g.melange(d, met, 0.0), g.melange(d, rug, 0.8), g.plus(rel, g.fois(d, 0.7))
        c = g.melange_couleur(g.fois(halo, 0.75), c, halo_c)
        c = g.melange_couleur(trait, c, trait_c)
        return {"couleur": c, "metal": g.melange(g.borne(g.plus(trait, g.fois(halo, 0.3))), met, 0.0), "rugosite": g.melange(trait, rug, 0.5), "relief": g.m("MULTIPLY_ADD", trait, -0.9, rel)}
    return surcouche


def _plie(g, th, n):
    """Replie l'angle : |angle à la branche la plus proche| pour n branches."""
    pas = 2 * math.pi / n
    return g.m("ABSOLUTE", g.m("SUBTRACT", g.m("FLOORED_MODULO", g.plus(th, pas / 2 + 4 * math.pi), pas), pas / 2))


def _branche(g, r, a, r0, r1):
    """Distance à un trait droit de r0 à r1, a = angle replié."""
    x, y = g.fois(r, g.m("COSINE", a)), g.fois(r, g.m("SINE", a))
    hors = g.m("MAXIMUM", g.m("SUBTRACT", r0, x), g.m("SUBTRACT", x, r1))
    return g.m("MAXIMUM", y, hors), x, y


def _cercle(g, r, R):
    return g.m("ABSOLUTE", g.m("SUBTRACT", r, R))


def grav_flocon(g, u, v, r, th):
    a = _plie(g, th, 6)
    d, x, y = _branche(g, r, a, 0.0, 1.0)
    for x0, lg in ((0.34, 0.2), (0.56, 0.26), (0.78, 0.16)):  # barbes à 60°
        dx = g.m("SUBTRACT", x, x0)
        dist = g.m("ABSOLUTE", g.m("SUBTRACT", g.fois(dx, 0.866), g.fois(y, 0.5)))
        d = g.m("MINIMUM", d, g.m("MAXIMUM", dist, g.m("SUBTRACT", y, lg)))
    return g.m("MINIMUM", d, _cercle(g, x, 0.2))


def grav_noyau(g, u, v, r, th):
    a = _plie(g, th, 6)
    x = g.fois(r, g.m("COSINE", a))
    d = g.m("MINIMUM", _cercle(g, x, 0.86), _cercle(g, x, 0.52))
    d = g.m("MINIMUM", d, _cercle(g, r, 0.26))
    b, _, _ = _branche(g, r, _plie(g, g.plus(th, math.pi / 6), 6), 0.52, 0.99)
    return g.m("MINIMUM", d, g.m("MINIMUM", b, _cercle(g, r, 1.04)))


def grav_spirale(g, u, v, r, th):
    q = g.m("FRACT", g.fois(g.m("SUBTRACT", th, g.fois(g.m("LOGARITHM", g.m("MAXIMUM", r, 0.02), 2.718), 2.6)), 1 / math.pi))
    d = g.fois(g.m("SUBTRACT", g.m("ABSOLUTE", g.m("SUBTRACT", q, 0.5)), 0.0), g.fois(r, 1.1))
    return g.m("MINIMUM", g.plus(d, g.fois(g.m("LESS_THAN", r, 0.1), 0.3)), g.m("MINIMUM", _cercle(g, r, 1.02), g.m("SUBTRACT", r, 0.08)))


def grav_soleil(g, u, v, r, th):
    d1, _, _ = _branche(g, r, _plie(g, th, 12), 0.5, 0.98)
    d2, _, _ = _branche(g, r, _plie(g, g.plus(th, math.pi / 12), 12), 0.5, 0.74)
    return g.m("MINIMUM", g.m("MINIMUM", d1, d2), g.m("MINIMUM", _cercle(g, r, 0.42), _cercle(g, r, 0.32)))


def grav_cellules(g, u, v, r, th):
    d = _cercle(g, r, 0.24)
    for n, R, rr, ph in ((3, 0.56, 0.24, math.pi / 2), (6, 0.94, 0.12, 0.0)):  # des bulles autour d'un noyau
        a = _plie(g, g.plus(th, ph), n)
        x, y = g.m("SUBTRACT", g.fois(r, g.m("COSINE", a)), R), g.fois(r, g.m("SINE", a))
        d = g.m("MINIMUM", d, _cercle(g, longueur(g, x, y), rr))
    return d


def grav_rouage(g, u, v, r, th):
    dent = g.fois(g.lisse(g.m("COSINE", g.fois(th, 16.0)), -0.3, 0.3), 0.12)
    d = _cercle(g, r, g.plus(0.84, dent))
    b, _, _ = _branche(g, r, _plie(g, th, 6), 0.26, 0.68)
    return g.m("MINIMUM", g.m("MINIMUM", d, b), g.m("MINIMUM", _cercle(g, r, 0.68), _cercle(g, r, 0.22)))


def grav_foudre(g, u, v, r, th):
    zig = g.fois(g.m("SUBTRACT", g.m("PINGPONG", g.plus(r, 0.02), 0.14), 0.07), 1.5)
    x, y = g.fois(r, g.m("COSINE", _plie(g, th, 5))), None
    pas = 2 * math.pi / 5
    a = g.m("SUBTRACT", g.m("FLOORED_MODULO", g.plus(th, pas / 2 + 4 * math.pi), pas), pas / 2)
    d = g.m("ABSOLUTE", g.m("SUBTRACT", g.fois(r, g.m("SINE", a)), zig))
    d = g.plus(d, g.fois(g.m("LESS_THAN", r, 0.24), 1.0))
    return g.m("MINIMUM", d, g.m("MINIMUM", _cercle(g, r, 1.03), _cercle(g, r, 0.2)))


def grav_serpent(g, u, v, r, th):
    onde = g.fois(g.m("SINE", g.fois(th, 8.0)), 0.07)
    d = _cercle(g, r, g.plus(0.82, onde))
    d = g.m("MINIMUM", d, _cercle(g, r, g.m("SUBTRACT", 0.82, onde)))
    p, _, _ = _branche(g, r, _plie(g, th, 8), 0.3, 0.58)
    return g.m("MINIMUM", g.m("MINIMUM", d, p), g.m("MINIMUM", _cercle(g, r, 0.26), _cercle(g, r, 1.04)))


def grav_lune(g, u, v, r, th):
    r2 = longueur(g, g.m("SUBTRACT", u, 0.3), g.m("SUBTRACT", v, 0.12))
    d = g.m("MAXIMUM", g.m("SUBTRACT", r, 0.74), g.m("SUBTRACT", 0.62, r2))  # croissant plein
    d = g.m("ABSOLUTE", d)
    p, _, _ = _branche(g, r, _plie(g, th, 24), 0.88, 0.98)
    return g.m("MINIMUM", g.m("MINIMUM", d, p), g.m("MINIMUM", _cercle(g, r, 1.04), _cercle(g, r, 0.84)))


# ===========================================================================
#  La fiche de chaque skin
# ===========================================================================
_ULTIME = {"rarete": "Ultime", "couleur_rarete": (255, 20, 60)}
_MYTHIQUE = {"rarete": "Mythique", "couleur_rarete": (255, 60, 60)}


def _ajouter(theme, id_, nom, paquet, rarete, neon, verre, zones_, surcouche, secours, description, matiere, usure=0.12, salete=0.2, panneaux=0.0):
    SKINS_PLUS.append({"id": id_, "nom": nom, "paquet": paquet, "panneaux": panneaux, "marquage": tuple(c / 255 for c in neon), "neon": neon, "verre": verre,
                       "usure": usure, "salete": salete, "zones": zones_, "surcouche": surcouche, "secours": secours, "description": description, **rarete})
    MATERIAUX_ORNEMENTS[id_] = matiere_collection(matiere)
    ORNEMENTS[id_] = (habiller(theme), (matiere["m"][0][1], matiere["m"][3][1], matiere["creux"], 0.5, 0.3))
    COULEURS_COLLECTION[id_] = matiere["m"]


COULEURS_COLLECTION = {}  # pour les aperçus rapides

_ajouter(Frostbite, "Frostbite", "Frostbite", 6, _ULTIME, (60, 190, 255), (150, 220, 255),
         lambda g: [base_veinee(g, [(0.3, (0.002, 0.012, 0.045)), (0.55, (0.005, 0.042, 0.13)), (0.78, (0.02, 0.14, 0.32))], 2.6, (0.55, 0.92, 1.0), 0.013, (0.01, 0.17, 0.42), 0.1, 0.1),
                    metal_brosse(g, (0.12, 0.17, 0.25), 0.3), cuir(g, (0.02, 0.04, 0.08)), metal_brosse(g, (0.55, 0.7, 0.85), 0.2)],
         gravure(grav_flocon, (0.75, 0.96, 1.0), (0.03, 0.32, 0.65), voile=((0.86, 0.95, 1.0), 0.6)),
         [((24, 74, 130), "Ice"), ((70, 90, 118), "Metal"), ((30, 44, 70), "Fabric"), ((180, 214, 240), "Foil")],
         "Un cœur de glace bat au milieu : cristaux transparents, étoile de givre en argent et stalactites.",
         {"m": [((0.006, 0.035, 0.11), (0.03, 0.17, 0.36), (0.6, 0.86, 1.0), 0.1, 0.08), ((0.66, 0.8, 0.92), (0.95, 0.98, 1.0), (1, 1, 1), 0.0, 0.68),
                ((0.07, 0.36, 0.68), (0.42, 0.8, 0.97), (0.9, 0.98, 1.0), 0.05, 0.08), ((0.4, 0.5, 0.62), (0.74, 0.83, 0.92), (0.95, 0.98, 1.0), 1.0, 0.2)],
          "veine": ((0.6, 0.93, 1.0), 9, 0.02), "creux": (0.0, 0.14, 0.4), "dessus": ((0.92, 0.97, 1.0), 0.8, 0.75)})

_ajouter(CyberCore, "CyberCore", "Cyber Core", 6, _ULTIME, (0, 230, 255), (90, 235, 255),
         lambda g: [base_hexagones(g, (0.018, 0.024, 0.034), (0.004, 0.006, 0.009), (0.0, 0.85, 1.0)), metal_brosse(g, (0.09, 0.1, 0.12), 0.28), granule(g, (0.014, 0.017, 0.022)), metal_brosse(g, (0.36, 0.42, 0.5), 0.2)],
         gravure(grav_noyau, (0.45, 1.0, 1.0), (0.0, 0.2, 0.3)),
         [((26, 32, 42), "Metal"), ((58, 64, 76), "Metal"), ((22, 26, 32), "SmoothPlastic"), ((0, 220, 255), "Neon")],
         "Un réacteur holographique tourne sous le verre, relié à toute l'arme par des circuits cyan.",
         {"m": [((0.014, 0.018, 0.026), (0.034, 0.044, 0.06), (0.42, 0.5, 0.6), 0.85, 0.28), ((0.05, 0.06, 0.08), (0.1, 0.12, 0.15), (0.5, 0.58, 0.68), 0.9, 0.3),
                ((0.55, 0.62, 0.7), (0.82, 0.88, 0.94), (1, 1, 1), 1.0, 0.2), ((0.16, 0.2, 0.26), (0.32, 0.38, 0.46), (0.8, 0.88, 0.95), 1.0, 0.24)],
          "creux": (0.0, 0.1, 0.15), "usure": 0.6}, panneaux=0.6)

_ajouter(AbyssGalaxy, "AbyssGalaxy", "Abyss Galaxy", 6, _ULTIME, (176, 90, 255), (196, 150, 255),
         lambda g: [base_veinee(g, [(0.3, (0.004, 0.002, 0.02)), (0.48, (0.012, 0.004, 0.06)), (0.6, (0.07, 0.012, 0.2)), (0.72, (0.3, 0.05, 0.45)), (0.84, (0.12, 0.3, 0.8))], 2.0, (0.8, 0.6, 1.0), 0.006, (0.3, 0.05, 0.6), 0.35, 0.14, 3.0, 0.3, 1.2, True),
                    metal_brosse(g, (0.07, 0.05, 0.13), 0.26), cuir(g, (0.018, 0.01, 0.045)), metal_brosse(g, (0.45, 0.32, 0.75), 0.16)],
         gravure(grav_spirale, (0.9, 0.75, 1.0), (0.25, 0.04, 0.55)),
         [((44, 16, 92), "Glass"), ((48, 40, 74), "Metal"), ((26, 18, 46), "Fabric"), ((170, 110, 255), "Neon")],
         "Une planète et ses anneaux flottent sur l'arme, au milieu d'une nébuleuse violette et d'étoiles.",
         {"m": [((0.008, 0.004, 0.03), (0.05, 0.016, 0.14), (0.6, 0.4, 1.0), 0.5, 0.12), ((0.24, 0.05, 0.5), (0.85, 0.22, 0.8), (0.95, 0.8, 1.0), 0.0, 0.2),
                ((0.22, 0.12, 0.55), (0.5, 0.36, 0.95), (0.9, 0.82, 1.0), 0.6, 0.12), ((0.42, 0.34, 0.62), (0.74, 0.66, 0.92), (0.98, 0.94, 1.0), 1.0, 0.16)],
          "etoiles": [(0.4, (0, 0, 0)), (0.56, (0.12, 0.01, 0.26)), (0.7, (0.55, 0.1, 0.6)), (0.84, (0.15, 0.5, 0.95))], "creux": (0.12, 0.0, 0.3)})

_ajouter(GoldenSun, "GoldenSun", "Golden Sun", 6, _ULTIME, (255, 240, 190), (255, 236, 170),
         lambda g: [base_guilloche(g, (0.86, 0.46, 0.09), (1.0, 0.68, 0.22), (0.4, 0.15, 0.02)), metal_brosse(g, (0.5, 0.27, 0.07), 0.25), cuir(g, (0.62, 0.55, 0.45)), base_guilloche(g, (0.86, 0.83, 0.76), (0.97, 0.95, 0.9), (0.9, 0.55, 0.15), 0.0, 0.2)],
         gravure(grav_soleil, (1.0, 0.97, 0.82), (1.0, 0.72, 0.2)),
         [((240, 178, 60), "Foil"), ((150, 100, 40), "Metal"), ((215, 204, 184), "Fabric"), ((250, 246, 236), "Marble")],
         "Le masque du soleil en or massif : ses rayons percent l'arme et sa lumière est blanche.",
         {"m": [((0.8, 0.77, 0.7), (0.97, 0.95, 0.9), (1.0, 0.8, 0.35), 0.0, 0.2), ((0.82, 0.42, 0.08), (1.0, 0.64, 0.18), (1.0, 0.88, 0.55), 1.0, 0.2),
                ((0.5, 0.2, 0.03), (0.8, 0.38, 0.07), (1.0, 0.75, 0.3), 1.0, 0.25), ((0.9, 0.54, 0.13), (1.0, 0.74, 0.28), (1.0, 0.93, 0.68), 1.0, 0.14)],
          "veine": ((1.0, 0.62, 0.14), 6, 0.016), "creux": (0.3, 0.09, 0.01), "creux_large": 0.42}, usure=0.05)

_ajouter(ToxicMutation, "ToxicMutation", "Toxic Mutation", 6, _ULTIME, (140, 255, 20), (170, 255, 70),
         lambda g: [base_veinee(g, [(0.3, (0.012, 0.022, 0.012)), (0.5, (0.035, 0.085, 0.022)), (0.66, (0.1, 0.17, 0.03)), (0.8, (0.13, 0.05, 0.12))], 4.0, (0.6, 1.0, 0.04), 0.022, (0.1, 0.3, 0.01), 0.0, 0.26, 4.6, 0.22, 1.0),
                    metal_ronge(g), cuir(g, (0.05, 0.02, 0.06)), base_veinee(g, [(0.3, (0.1, 0.02, 0.1)), (0.7, (0.26, 0.05, 0.2))], 6.0, (0.6, 1.0, 0.05), 0.016, (0.14, 0.2, 0.02), 0.0, 0.25, 7.0)],
         gravure(grav_cellules, (0.8, 1.0, 0.2), (0.1, 0.36, 0.01)),
         [((40, 84, 30), "Slate"), ((70, 66, 54), "CorrodedMetal"), ((54, 28, 60), "Fabric"), ((150, 255, 40), "Neon")],
         "L'arme est vivante : un œil mutant te regarde, et des bulbes d'acide gonflent sous la peau.",
         {"m": [((0.02, 0.045, 0.016), (0.06, 0.13, 0.03), (0.45, 0.7, 0.16), 0.0, 0.26), ((0.09, 0.2, 0.04), (0.28, 0.42, 0.08), (0.62, 0.82, 0.26), 0.0, 0.3),
                ((0.6, 0.62, 0.32), (0.86, 0.88, 0.6), (0.98, 1.0, 0.8), 0.0, 0.14), ((0.13, 0.035, 0.13), (0.3, 0.08, 0.26), (0.66, 0.36, 0.58), 0.0, 0.32)],
          "veine": ((0.62, 1.0, 0.05), 11, 0.03), "creux": (0.1, 0.34, 0.0), "tordu": 0.16})

_ajouter(Steampunk, "Steampunk", "Steampunk", 7, _ULTIME, (255, 150, 40), (255, 214, 140),
         lambda g: [base_cuivre(g), metal_brosse(g, (0.62, 0.42, 0.16), 0.28), cuir(g, (0.13, 0.05, 0.022)), metal_brosse(g, (0.86, 0.6, 0.24), 0.2)],
         gravure(grav_rouage, (1.0, 0.72, 0.28), (0.24, 0.07, 0.01)),
         [((176, 96, 54), "CorrodedMetal"), ((168, 126, 66), "Metal"), ((86, 50, 32), "Fabric"), ((226, 172, 86), "Foil")],
         "Un hibou mécanique veille sur l'arme, entre les engrenages de cuivre, les cheminées et les cadrans.",
         {"m": [((0.2, 0.07, 0.03), (0.4, 0.15, 0.06), (0.95, 0.55, 0.28), 1.0, 0.32), ((0.62, 0.36, 0.1), (0.86, 0.56, 0.2), (1.0, 0.84, 0.5), 0.65, 0.3),
                ((0.5, 0.17, 0.06), (0.78, 0.32, 0.13), (1.0, 0.66, 0.42), 0.65, 0.3), ((0.7, 0.44, 0.13), (0.95, 0.67, 0.27), (1.0, 0.9, 0.6), 0.75, 0.24)],
          "creux": (0.09, 0.035, 0.012), "creux_large": 0.36}, usure=0.3, salete=0.5)

_ajouter(Stormbreaker, "Stormbreaker", "Stormbreaker", 7, _ULTIME, (120, 150, 255), (170, 190, 255),
         lambda g: [base_veinee(g, [(0.3, (0.01, 0.012, 0.04)), (0.55, (0.03, 0.036, 0.12)), (0.75, (0.1, 0.09, 0.26))], 2.4, (0.72, 0.82, 1.0), 0.008, (0.16, 0.16, 0.8), 0.6, 0.2, 2.9, 0.32),
                    metal_brosse(g, (0.13, 0.14, 0.2), 0.25), cuir(g, (0.02, 0.022, 0.05)), metal_brosse(g, (0.95, 0.66, 0.18), 0.18)],
         gravure(grav_foudre, (1.0, 0.93, 0.5), (0.2, 0.18, 0.85)),
         [((36, 38, 84), "Metal"), ((70, 74, 96), "Metal"), ((28, 30, 52), "Fabric"), ((250, 190, 60), "Foil")],
         "La foudre est enfermée dans la bobine : un éclair d'or géant et des électrodes qui crépitent.",
         {"m": [((0.012, 0.014, 0.05), (0.045, 0.05, 0.16), (0.42, 0.48, 0.95), 0.7, 0.22), ((0.16, 0.18, 0.3), (0.34, 0.38, 0.56), (0.8, 0.86, 1.0), 1.0, 0.22),
                ((0.58, 0.26, 0.08), (0.85, 0.44, 0.16), (1.0, 0.75, 0.45), 1.0, 0.22), ((0.86, 0.52, 0.09), (1.0, 0.74, 0.22), (1.0, 0.94, 0.62), 1.0, 0.16)],
          "veine": ((0.62, 0.74, 1.0), 7, 0.012), "creux": (0.05, 0.05, 0.4), "tordu": 0.2})

_ajouter(CandyPop, "CandyPop", "Candy Pop", 7, _MYTHIQUE, (255, 130, 210), (255, 120, 190),
         lambda g: [base_bonbon(g, (0.95, 0.13, 0.42), (1.0, 0.82, 0.9), (0.2, 0.8, 0.95)), metal_brosse(g, (0.55, 0.85, 0.95), 0.3), granule(g, (0.4, 0.16, 0.09)), base_bonbon(g, (0.35, 0.86, 0.88), (0.96, 0.99, 1.0), (1.0, 0.85, 0.3))],
         gravure(grav_spirale, (1.0, 1.0, 1.0), (1.0, 0.4, 0.7)),
         [((250, 130, 175), "SmoothPlastic"), ((150, 214, 235), "SmoothPlastic"), ((120, 66, 46), "SmoothPlastic"), ((130, 226, 230), "SmoothPlastic")],
         "Une sucette géante, des donuts, du glaçage qui coule et un ourson gélifié : l'arme la plus sucrée.",
         {"m": [((0.98, 0.62, 0.78), (1.0, 0.8, 0.88), (1.0, 0.95, 0.97), 0.0, 0.16), ((0.95, 0.12, 0.36), (1.0, 0.26, 0.5), (1.0, 0.7, 0.8), 0.0, 0.1),
                ((0.2, 0.72, 0.8), (0.42, 0.9, 0.92), (0.9, 1.0, 1.0), 0.0, 0.12), ((0.96, 0.9, 0.84), (1.0, 0.98, 0.94), (1, 1, 1), 0.0, 0.2)],
          "creux": (0.6, 0.06, 0.26), "usure": 0.35, "creux_large": 0.4}, usure=0.0, salete=0.05)

_ajouter(JadeSerpent, "JadeSerpent", "Jade Serpent", 7, _ULTIME, (90, 255, 160), (130, 255, 190),
         lambda g: [base_ecailles(g, (0.004, 0.06, 0.035), (0.03, 0.34, 0.19), (1.0, 0.66, 0.2)), metal_brosse(g, (0.55, 0.33, 0.1), 0.24), tresse(g, (0.02, 0.05, 0.035), (0.05, 0.2, 0.12)), metal_brosse(g, (1.0, 0.68, 0.22), 0.16)],
         gravure(grav_serpent, (0.75, 1.0, 0.8), (0.02, 0.4, 0.2)),
         [((22, 120, 76), "Marble"), ((160, 110, 50), "Metal"), ((24, 60, 44), "Fabric"), ((250, 190, 70), "Foil")],
         "Un cobra sculpté dans le jade s'enroule sur toute l'arme, les écailles bordées d'or.",
         {"m": [((0.006, 0.085, 0.05), (0.02, 0.26, 0.15), (0.35, 0.85, 0.55), 0.0, 0.1), ((0.02, 0.27, 0.15), (0.12, 0.58, 0.34), (0.6, 0.98, 0.74), 0.0, 0.12),
                ((0.2, 0.55, 0.36), (0.5, 0.85, 0.62), (0.85, 1.0, 0.9), 0.0, 0.12), ((0.86, 0.48, 0.1), (1.0, 0.7, 0.24), (1.0, 0.92, 0.6), 1.0, 0.16)],
          "creux": (0.0, 0.05, 0.03), "creux_large": 0.42})

_ajouter(PhantomReaper, "PhantomReaper", "Phantom Reaper", 7, _ULTIME, (50, 255, 205), (120, 255, 225),
         lambda g: [base_veinee(g, [(0.3, (0.008, 0.009, 0.014)), (0.55, (0.022, 0.026, 0.036)), (0.78, (0.05, 0.075, 0.085))], 3.0, (0.35, 1.0, 0.85), 0.007, (0.01, 0.22, 0.19), 0.1, 0.5, 3.2, 0.4, 1.4),
                    martele(g, (0.05, 0.055, 0.065)), tissu_toile(g, (0.02, 0.024, 0.03)), metal_brosse(g, (0.42, 0.46, 0.5), 0.24)],
         gravure(grav_lune, (0.55, 1.0, 0.88), (0.0, 0.24, 0.2)),
         [((26, 30, 38), "Fabric"), ((58, 62, 70), "Metal"), ((22, 26, 32), "Fabric"), ((120, 132, 142), "Metal")],
         "Le faucheur attend sous sa capuche, avec sa faux, ses chaînes et son voile de fantôme.",
         {"m": [((0.01, 0.012, 0.018), (0.035, 0.042, 0.055), (0.16, 0.24, 0.27), 0.0, 0.72), ((0.42, 0.42, 0.36), (0.74, 0.74, 0.64), (0.95, 0.95, 0.86), 0.0, 0.5),
                ((0.06, 0.035, 0.022), (0.14, 0.085, 0.05), (0.4, 0.28, 0.18), 0.0, 0.55), ((0.2, 0.22, 0.25), (0.42, 0.46, 0.5), (0.86, 0.92, 0.94), 1.0, 0.22)],
          "creux": (0.0, 0.11, 0.09), "gros": 14}, salete=0.4)
