"""Outils pour modéliser les décors des cartes (utilisés par generer_decors.py).

On travaille dans le repère de Roblox : x à droite, y en haut, z vers l'arrière, 1 unité = 1 stud.
Chaque modèle a une pièce « Corps » (une seule texture cuite pour toute la carte) et des zones
lumineuses à part (NeonA, NeonB, NeonC) ou vitrées (Verre), dont la couleur se choisit dans le jeu.
"""
import math, random
import numpy as np
from mathutils import Matrix, Vector

ZONES = ("NeonA", "NeonB", "NeonC", "Verre")


class Modele:
    def __init__(self, nom):
        self.nom = nom
        self.z = {}
        self.pile = [Matrix.Identity(4)]
        self.alea = random.Random(nom)
        self.seuil = 0  # modèle répété des centaines de fois : pas d'arêtes cassées sur les pièces plus fines que ça

    # --- repères -------------------------------------------------------------
    def dans(self, pos=(0, 0, 0), rot=(0, 0, 0), ech=1.0):
        """with m.dans((x, y, z), (rx, ry, rz)) : tout ce qui suit est placé dans ce repère (degrés)."""
        e = ech if isinstance(ech, tuple) else (ech,) * 3
        rx, ry, rz = (math.radians(a) for a in rot)
        M = (Matrix.Translation(pos) @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")
             @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Diagonal((*e, 1)))
        return _Repere(self, M)

    def poser(self, sommets, faces, mat, lisse=False):
        zone = mat if mat in ZONES else "Corps"
        v, f, m, l = self.z.setdefault(zone, ([], [], [], []))
        base, M = len(v), self.pile[-1]
        v.extend(tuple(M @ Vector(p)) for p in sommets)
        retourne = M.determinant() < 0
        for face in faces:
            face = tuple(base + i for i in face)
            f.append(face[::-1] if retourne else face)
            m.append(mat)
            l.append(lisse)

    # --- formes --------------------------------------------------------------
    def boite(self, t, c, mat, rot=(0, 0, 0), ch=None):
        """Boîte aux arêtes cassées (ch = largeur du chanfrein, 0 = arêtes vives)."""
        a, b, d = t[0] / 2, t[1] / 2, t[2] / 2
        if ch is None:
            ch = 0 if mat in ZONES else min(0.12, min(t) * 0.22)
        if min(t) < self.seuil:
            ch = 0
        ch = min(ch, min(t) * 0.42)
        with self.dans(c, rot):
            if ch <= 0:
                v = [(x * a, y * b, z * d) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
                f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
                self.poser(v, f, mat)
                return
            v, ix = [], {}
            for sx in (-1, 1):
                for sy in (-1, 1):
                    for sz in (-1, 1):
                        for k in range(3):
                            p = [sx * (a - ch), sy * (b - ch), sz * (d - ch)]
                            p[k] = (sx * a, sy * b, sz * d)[k]
                            ix[sx, sy, sz, k] = len(v)
                            v.append(tuple(p))
            f = []
            for k in range(3):
                i, j = (k + 1) % 3, (k + 2) % 3
                for s in (-1, 1):
                    q = []
                    for (si, sj) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                        c3 = [0, 0, 0]
                        c3[k], c3[i], c3[j] = s, si, sj
                        q.append(ix[c3[0], c3[1], c3[2], k])
                    f.append(tuple(q if s > 0 else q[::-1]))
                for si in (-1, 1):  # arête parallèle à l'axe k
                    for sj in (-1, 1):
                        A, B = [0, 0, 0], [0, 0, 0]
                        A[k], B[k] = -1, 1
                        A[i] = B[i] = si
                        A[j] = B[j] = sj
                        q = (ix[(*A, i)], ix[(*B, i)], ix[(*B, j)], ix[(*A, j)])
                        f.append(q if si * sj < 0 else q[::-1])
            for sx in (-1, 1):
                for sy in (-1, 1):
                    for sz in (-1, 1):
                        q = tuple(ix[sx, sy, sz, k] for k in range(3))
                        f.append(q if sx * sy * sz > 0 else q[::-1])
            self.poser(v, f, mat)

    def coin(self, t, c, mat, rot=(0, 0, 0)):
        """Comme le WedgePart de Roblox : la pente monte vers +z."""
        a, b, d = t[0] / 2, t[1] / 2, t[2] / 2
        with self.dans(c, rot):
            self.poser([(-a, -b, -d), (a, -b, -d), (-a, -b, d), (a, -b, d), (-a, b, d), (a, b, d)],
                       [(0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)], mat)

    def tour(self, profil, c, mat, seg=16, axe="y", rot=(0, 0, 0), lisse=True, phase=0.0):
        """Pièce de révolution : profil = [(rayon, hauteur), …] de bas en haut."""
        with self.dans(c, rot), self.dans(rot={"y": (0, 0, 0), "x": (0, 0, -90), "z": (90, 0, 0)}[axe]):
            v, f = [], []
            for r, h in profil:
                for i in range(seg):
                    a = 2 * math.pi * i / seg + phase
                    v.append((r * math.cos(a), h, r * math.sin(a)))
            for k in range(len(profil) - 1):
                for i in range(seg):
                    j = (i + 1) % seg
                    f.append((k * seg + i, (k + 1) * seg + i, (k + 1) * seg + j, k * seg + j))
            f.append(tuple(range(seg)))
            f.append(tuple((len(profil) - 1) * seg + i for i in range(seg))[::-1])
            self.poser(v, f, mat, lisse)

    def cyl(self, r, h, c, mat, seg=16, axe="y", rot=(0, 0, 0), ch=None, r2=None, lisse=True):
        r2 = r if r2 is None else r2
        if ch is None:
            ch = 0 if mat in ZONES else min(0.12, r * 0.2, h * 0.2)
        p = [(r, -h / 2), (r2, h / 2)] if ch <= 0 else [(r - ch, -h / 2), (r, -h / 2 + ch), (r2, h / 2 - ch), (r2 - ch, h / 2)]
        self.tour(p, c, mat, seg, axe, rot, lisse)

    def tore(self, R, r, c, mat, seg=32, cote=6, axe="y", rot=(0, 0, 0), arc=360, carre=None):
        """Anneau. carre = (largeur, hauteur) pour une section rectangulaire."""
        ferme = arc >= 360
        n = seg if ferme else seg + 1
        if carre:
            l, h = carre[0] / 2, carre[1] / 2
            sec = [(-l, -h), (l, -h), (l, h), (-l, h)]
        else:
            sec = [(r * math.cos(2 * math.pi * k / cote), r * math.sin(2 * math.pi * k / cote)) for k in range(cote)]
        m = len(sec)
        with self.dans(c, rot), self.dans(rot={"y": (0, 0, 0), "x": (0, 0, -90), "z": (90, 0, 0)}[axe]):
            v, f = [], []
            for i in range(n):
                a = math.radians(arc) * i / seg
                for (u, w) in sec:
                    v.append(((R + u) * math.cos(a), w, (R + u) * math.sin(a)))
            for i in range(seg):
                j = (i + 1) % n
                for k in range(m):
                    k2 = (k + 1) % m
                    f.append((i * m + k, i * m + k2, j * m + k2, j * m + k))
            if not ferme:
                f.append(tuple(range(m))[::-1])
                f.append(tuple((n - 1) * m + k for k in range(m)))
            self.poser(v, f, mat, not carre)

    def tube(self, pts, r, mat, cote=6, ferme=False, lisse=True):
        """Tuyau qui passe par une liste de points ; r = rayon, ou une fonction de l'avancement (0 à 1)."""
        P = [Vector(p) for p in pts]
        n = len(P)
        v, f = [], []
        ref = None
        for i in range(n):
            av = P[(i + 1) % n] if (ferme or i < n - 1) else P[i]
            ap = P[i - 1] if (ferme or i > 0) else P[i]
            d = (av - ap).normalized()
            if ref is None:
                ref = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
            x = d.cross(ref).normalized()
            ref = x.cross(d).normalized()
            rr = r(i / max(1, n - 1)) if callable(r) else r
            for k in range(cote):
                a = 2 * math.pi * k / cote + math.pi / cote
                v.append(tuple(P[i] + x * (rr * math.cos(a)) + ref * (rr * math.sin(a))))
        for i in range(n if ferme else n - 1):
            j = (i + 1) % n
            for k in range(cote):
                k2 = (k + 1) % cote
                f.append((i * cote + k, i * cote + k2, j * cote + k2, j * cote + k))
        if not ferme:
            f.append(tuple(range(cote))[::-1])
            f.append(tuple((n - 1) * cote + k for k in range(cote)))
        self.poser(v, f, mat, lisse and cote > 4)

    def prisme(self, pts, ep, c, mat, rot=(0, 0, 0), ch=0.0):
        """Forme plate découpée dans le plan (x, y), d'épaisseur ep. pts dans le sens inverse des aiguilles."""
        n = len(pts)
        aire = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
        if aire < 0:
            pts = pts[::-1]
        with self.dans(c, rot):
            v = [(x, y, ep / 2) for x, y in pts] + [(x, y, -ep / 2) for x, y in pts]
            f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
            f += [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
            self.poser(v, f, mat)

    def rocher(self, r, c, mat, graine=0, rot=(0, 0, 0), detail=2, rugueux=0.28, plat=0.0):
        """Rocher : une sphère à facettes, déformée. r = (rx, ry, rz)."""
        al = random.Random(graine)
        v, f = _icosphere(detail)
        ondes = [(Vector((al.uniform(-1, 1), al.uniform(-1, 1), al.uniform(-1, 1))).normalized() * al.uniform(1.5, 4.5), al.uniform(0, 6)) for _ in range(7)]
        out = []
        for p in v:
            d = Vector(p)
            k = 1 + rugueux * sum(math.sin(d.dot(o) + ph) for o, ph in ondes) / 3.2
            q = d * k
            y = max(q.y, -1 + plat)
            out.append((q.x * r[0], y * r[1], q.z * r[2]))
        with self.dans(c, rot):
            self.poser(out, f, mat, False)

    # --- néons dessinés -------------------------------------------------------
    def neon(self, chemins, zone, ep=0.28, prof=0.22, z=0.0, ech=1.0, dec=(0, 0), courbe=True, miroir=False, ferme=False):
        """Dessine des traits de néon dans le plan (x, y). chemins = listes de points 2D."""
        for ch in chemins:
            boucle = ferme or (len(ch) > 3 and ch[0] == ch[-1])
            pts = lisser(ch, boucle) if courbe else list(ch)
            if boucle and pts[0] == pts[-1]:
                pts = pts[:-1]
            for s in ((1, -1) if miroir else (1,)):
                self.ruban([(s * x * ech + dec[0], y * ech + dec[1]) for x, y in pts], ep, prof, z, zone, boucle)

    def ruban(self, pts, ep, prof, z, zone, ferme=False):
        n = len(pts)
        if n < 2:
            return
        v, f = [], []
        for i in range(n):
            a = pts[i - 1] if (ferme or i > 0) else pts[i]
            b = pts[(i + 1) % n] if (ferme or i < n - 1) else pts[i]
            dx, dy = b[0] - a[0], b[1] - a[1]
            l = math.hypot(dx, dy) or 1
            # angle vif : on élargit un peu pour garder l'épaisseur
            k = 1.0
            if (ferme or 0 < i < n - 1):
                ux, uy = pts[i][0] - a[0], pts[i][1] - a[1]
                lu = math.hypot(ux, uy) or 1
                k = 1 / max(0.5, abs((ux * dx + uy * dy) / (lu * l)))
            nx, ny = -dy / l * ep / 2 * k, dx / l * ep / 2 * k
            x, y = pts[i]
            v += [(x + nx, y + ny, z - prof / 2), (x - nx, y - ny, z - prof / 2), (x - nx, y - ny, z + prof / 2), (x + nx, y + ny, z + prof / 2)]
        for i in range(n if ferme else n - 1):
            j = (i + 1) % n
            for k in range(4):
                k2 = (k + 1) % 4
                f.append((i * 4 + k, i * 4 + k2, j * 4 + k2, j * 4 + k))
        if not ferme:
            f += [(3, 2, 1, 0), tuple((n - 1) * 4 + k for k in range(4))]
        self.poser(v, f, zone)

    def ecrire(self, texte, h, c, zone, ep=0.3, prof=0.25, inclinaison=0.16, espace=0.22, centre=True):
        """Écrit un mot en tubes de néon (alphabet dessiné plus bas)."""
        x, traits = 0.0, []
        for lettre in texte:
            if lettre == " ":
                x += 0.4
                continue
            l, tr = LETTRES[lettre]
            traits += [[(px + x, py) for px, py in t] for t in tr]
            x += l + espace
        x -= espace
        dx = -x / 2 if centre else 0
        for t in traits:
            boucle = len(t) > 3 and t[0] == t[-1]
            pts = [((px + dx + py * inclinaison) * h + c[0], (py - 0.5) * h + c[1]) for px, py in t]
            self.ruban(pts[:-1] if boucle else pts, ep, prof, c[2], zone, boucle)
        return x * h

    # --- petits détails réutilisables --------------------------------------------
    def boulons(self, points, mat, r=0.09, ep=0.08, axe="z"):
        for p in points:
            self.cyl(r, ep, p, mat, 6, axe, ch=0, lisse=False)

    def plaque(self, l, h, c, mat, boulon=None, ep=0.18, ch=0.07):
        """Plaque vissée, tournée vers +z."""
        self.boite((l, h, ep), c, mat, ch=ch)
        if boulon and l > 1 and h > 1:
            a, b = l / 2 - 0.28, h / 2 - 0.28
            self.boulons([(c[0] + sx * a, c[1] + sy * b, c[2] + ep / 2 + 0.02) for sx in (-1, 1) for sy in (-1, 1)], boulon)

    def grille(self, l, h, c, cadre, lame, n=6):
        """Grille d'aération tournée vers +z."""
        self.boite((l, h, 0.12), (c[0], c[1], c[2] - 0.06), "noir", ch=0)
        for s in (-1, 1):
            self.boite((0.18, h, 0.3), (c[0] + s * l / 2, c[1], c[2] + 0.06), cadre, ch=0.04)
            self.boite((l + 0.18, 0.18, 0.3), (c[0], c[1] + s * h / 2, c[2] + 0.06), cadre, ch=0.04)
        for i in range(n):
            self.boite((l - 0.1, h / n * 0.5, 0.08), (c[0], c[1] - h / 2 + (i + 0.5) * h / n, c[2] + 0.08), lame, rot=(35, 0, 0), ch=0)


class _Repere:
    def __init__(self, m, M):
        self.m, self.M = m, M

    def __enter__(self):
        self.m.pile.append(self.m.pile[-1] @ self.M)
        return self.m

    def __exit__(self, *_):
        self.m.pile.pop()


_ICO = {}


def _icosphere(n):
    if n in _ICO:
        return _ICO[n]
    t = (1 + 5 ** 0.5) / 2
    v = [Vector(p).normalized() for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(n):
        milieu, g = {}, []

        def mil(a, b):
            k = (min(a, b), max(a, b))
            if k not in milieu:
                milieu[k] = len(v)
                v.append(((v[a] + v[b]) / 2).normalized())
            return milieu[k]
        for a, b, c in f:
            x, y, z = mil(a, b), mil(b, c), mil(c, a)
            g += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = g
    _ICO[n] = ([tuple(p) for p in v], f)
    return _ICO[n]


def lisser(pts, ferme=False, n=4):
    """Courbe douce qui passe par les points (Catmull-Rom)."""
    P = list(pts[:-1]) if ferme and pts[0] == pts[-1] else list(pts)
    m = len(P)
    if m < 3:
        return P
    out = []
    for i in range(m if ferme else m - 1):
        p0 = P[(i - 1) % m] if (ferme or i > 0) else P[0]
        p1, p2 = P[i], P[(i + 1) % m]
        p3 = P[(i + 2) % m] if (ferme or i < m - 2) else P[-1]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(p0, p1, p2, p3)))
    if not ferme:
        out.append(P[-1])
    return out


def arc(cx, cy, r, a0, a1, n=10, ry=None):
    ry = r if ry is None else ry
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


# Alphabet en traits : lettre -> (largeur, [traits]). Hauteur 1.
LETTRES = {
    "V": (0.62, [[(0, 1), (0.3, 0), (0.62, 1)]]),
    "E": (0.5, [[(0.5, 1), (0, 1), (0, 0), (0.5, 0)], [(0.05, 0.52), (0.4, 0.52)]]),
    "É": (0.5, [[(0.5, 1), (0, 1), (0, 0), (0.5, 0)], [(0.05, 0.52), (0.4, 0.52)], [(0.18, 1.12), (0.4, 1.3)]]),
    "L": (0.46, [[(0, 1), (0, 0), (0.46, 0)]]),
    "O": (0.58, [[(0.12, 0), (0, 0.14), (0, 0.86), (0.12, 1), (0.46, 1), (0.58, 0.86), (0.58, 0.14), (0.46, 0), (0.12, 0)]]),
    "C": (0.54, [[(0.54, 0.8), (0.54, 0.88), (0.42, 1), (0.12, 1), (0, 0.86), (0, 0.14), (0.12, 0), (0.42, 0), (0.54, 0.12), (0.54, 0.2)]]),
    "I": (0.06, [[(0.03, 0), (0.03, 1)]]),
    "T": (0.56, [[(0, 1), (0.56, 1)], [(0.28, 0.95), (0.28, 0)]]),
    "N": (0.56, [[(0, 0), (0, 1), (0.56, 0), (0.56, 1)]]),
    "A": (0.6, [[(0, 0), (0.3, 1), (0.6, 0)], [(0.12, 0.34), (0.48, 0.34)]]),
    "R": (0.54, [[(0, 0), (0, 1), (0.42, 1), (0.54, 0.88), (0.54, 0.6), (0.42, 0.48), (0.04, 0.48)], [(0.26, 0.46), (0.54, 0)]]),
    "D": (0.56, [[(0, 0), (0, 1), (0.38, 1), (0.56, 0.8), (0.56, 0.2), (0.38, 0), (0, 0)]]),
    "S": (0.52, [[(0.52, 0.86), (0.42, 1), (0.12, 1), (0, 0.88), (0, 0.62), (0.12, 0.52), (0.4, 0.48), (0.52, 0.38), (0.52, 0.12), (0.4, 0), (0.1, 0), (0, 0.14)]]),
    "U": (0.56, [[(0, 1), (0, 0.14), (0.12, 0), (0.44, 0), (0.56, 0.14), (0.56, 1)]]),
    "M": (0.7, [[(0, 0), (0, 1), (0.35, 0.4), (0.7, 1), (0.7, 0)]]),
    "H": (0.54, [[(0, 0), (0, 1)], [(0.54, 0), (0.54, 1)], [(0.04, 0.5), (0.5, 0.5)]]),
    "K": (0.54, [[(0, 0), (0, 1)], [(0.54, 1), (0.05, 0.48), (0.54, 0)]]),
    "P": (0.52, [[(0, 0), (0, 1), (0.4, 1), (0.52, 0.88), (0.52, 0.58), (0.4, 0.46), (0.04, 0.46)]]),
    "B": (0.54, [[(0, 0), (0, 1), (0.38, 1), (0.5, 0.88), (0.5, 0.62), (0.38, 0.52), (0.04, 0.52)], [(0.4, 0.5), (0.54, 0.36), (0.54, 0.12), (0.42, 0), (0, 0)]]),
    "0": (0.56, [[(0.12, 0), (0, 0.14), (0, 0.86), (0.12, 1), (0.44, 1), (0.56, 0.86), (0.56, 0.14), (0.44, 0), (0.12, 0)], [(0.16, 0.22), (0.4, 0.78)]]),
    "7": (0.52, [[(0, 1), (0.52, 1), (0.18, 0)]]),
    "4": (0.56, [[(0.42, 0), (0.42, 1), (0, 0.3), (0.56, 0.3)]]),
}
# Katakana (ネオン = « néon »), largeur 1
KATAKANA = {
    "ne": [[(0.46, 1.0), (0.58, 0.88)], [(0.12, 0.76), (0.84, 0.76), (0.62, 0.52), (0.08, 0.24)], [(0.52, 0.48), (0.52, 0.0)], [(0.68, 0.4), (0.92, 0.22)]],
    "o": [[(0.06, 0.7), (0.94, 0.7)], [(0.62, 1.0), (0.62, 0.04), (0.44, 0.1)], [(0.58, 0.66), (0.4, 0.4), (0.08, 0.16)]],
    "n": [[(0.1, 0.88), (0.34, 0.7)], [(0.1, 0.06), (0.4, 0.14), (0.7, 0.4), (0.92, 0.8)]],
    "to": [[(0.32, 1.0), (0.32, 0.0)], [(0.34, 0.64), (0.8, 0.4)]],
    "ra": [[(0.2, 0.94), (0.8, 0.94)], [(0.08, 0.66), (0.9, 0.66), (0.72, 0.28), (0.26, 0.0)]],
}


# --- éléments communs à plusieurs cartes ----------------------------------------------------
def escalier(m, marches, limon, neon=None, nez=None, n=18, large=16, haut=8, long=32):
    """Escalier entre deux limons, dans la même boîte que le coin de Roblox (centré, monte vers +z)."""
    b = large * 0.08
    for i in range(n):
        z0 = -long / 2 + i * long / n
        h = haut * (i + 0.62) / n
        m.boite((large - 2.4 * b + 0.6, h, long / n + 0.02), (0, -haut / 2 + h / 2, z0 + long / n / 2), marches[i % len(marches)], ch=0.06)
        if nez:
            m.boite((large - 2.6 * b, 0.07, 0.2), (0, -haut / 2 + h + 0.01, z0 + 0.16), nez)
    for s in (-1, 1):
        with m.dans((s * (large / 2 - b / 2), 0, 0), (0, -90, 0)):
            m.prisme([(-long / 2, -haut / 2), (long / 2, -haut / 2), (long / 2, haut / 2 + 0.9), (long / 2 - 1, haut / 2 + 0.9), (-long / 2, -haut / 2 + 1.1)], b, (0, 0, 0), limon)
            if neon:
                m.ruban([(-long / 2 + 0.4, -haut / 2 + 1.25), (long / 2 - 1.1, haut / 2 + 1.02)], 0.22, b * 0.5, 0, neon)


def feuilles(m, c, r, n, t, mats, bas=-0.35):
    """Des feuilles pointues plantées sur une boule de verdure. r = (rx, ry, rz)."""
    al = m.alea
    for i in range(n):
        y = al.uniform(bas, 1)
        a = al.uniform(0, 2 * math.pi)
        k = math.sqrt(max(0, 1 - y * y))
        d = Vector((k * math.cos(a), y, k * math.sin(a)))
        p = Vector((c[0] + d.x * r[0], c[1] + d.y * r[1], c[2] + d.z * r[2]))
        s = t * al.uniform(0.7, 1.3)
        u = d.cross(Vector((al.uniform(-1, 1), al.uniform(-1, 1), al.uniform(-1, 1)))).normalized()
        w = (u.cross(d) + d * 0.55 + Vector((0, -0.35, 0))).normalized()
        A, B, C, D = p - w * s * 0.35, p + w * s * 0.25 + u * s * 0.4, p + w * s, p + w * s * 0.25 - u * s * 0.4
        A, C = A + d * s * 0.16, C + d * s * 0.1  # pliée le long de la nervure
        m.poser([tuple(x) for x in (A, B, C, D)], [(0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)], mats[i % len(mats)])


def buisson(m, c, r, mats, graine=0, n=60, t=0.7, detail=1):
    rr = r if isinstance(r, tuple) else (r, r, r)
    m.rocher(rr, c, mats[0], graine, detail=detail, rugueux=0.3)
    feuilles(m, c, tuple(x * 0.98 for x in rr), n, t, mats[1:] or mats)


def liane(m, p, l, mats, ep=0.12, n=8):
    pts = [(p[0] + 0.18 * math.sin(i * 1.3 + p[0]), p[1] - l * i / 6, p[2] + 0.14 * math.cos(i + p[2])) for i in range(7)]
    m.tube(pts, ep, mats[0], 4)
    for i in range(n):
        q = pts[1 + i * 5 // n]
        feuilles(m, q, (0.2, 0.3, 0.2), 1, 0.8, mats[1:] or mats)
