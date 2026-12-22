"""🏛️ Le Temple perdu : pierre sculptée, mousse, jade, or et grands arbres."""
from decors_outils import *

CLARTE = 1.15
PALETTE = {
    "pierre": ((172, 158, 128), 0.0, 0.88, 1.2, {"briques": 1, "fissures": 0.4, "usure": 0.8, "salete": 0.8}),
    "bloc": ((178, 164, 134), 0.0, 0.88, 1.2, {"fissures": 0.7, "usure": 0.9, "salete": 0.8}),
    "bloc2": ((148, 138, 114), 0.0, 0.88, 1.2, {"fissures": 0.7, "usure": 0.9, "salete": 0.8}),
    "sculpte": ((204, 188, 150), 0.0, 0.85, 0.9, {"fissures": 0.5, "usure": 1.0, "salete": 0.9}),
    "creux": ((66, 58, 46), 0.0, 0.95, 0.8, {}),
    "or": ((236, 184, 72), 0.9, 0.34, 0.7, {"usure": 0.7, "salete": 0.7}),
    "jade": ((62, 150, 112), 0.1, 0.3, 0.7, {"usure": 0.6, "salete": 0.5}),
    "mousse": ((94, 128, 54), 0.0, 0.95, 1.8, {}),
    "mousse2": ((126, 158, 66), 0.0, 0.95, 1.4, {}),
    "ecorce": ((112, 82, 56), 0.0, 0.92, 1.6, {"planches": 0.4, "salete": 0.6}),
    "bois": ((156, 112, 70), 0.0, 0.8, 0.9, {"planches": 1, "usure": 0.8, "salete": 0.7}),
    "paille": ((204, 168, 94), 0.0, 0.95, 1.6, {"planches": 0.7, "salete": 0.4}),
    "corde": ((186, 152, 100), 0.0, 0.9, 0.9, {"salete": 0.6}),
    "feuille": ((58, 106, 40), 0.0, 0.85, 1.2, {}),
    "feuille2": ((92, 146, 54), 0.0, 0.8, 0.9, {}),
    "feuille3": ((136, 180, 70), 0.0, 0.8, 0.7, {}),
    "fleur": ((236, 92, 132), 0.0, 0.7, 0.4, {}),
    "falaise": ((142, 128, 108), 0.0, 0.92, 1.8, {"fissures": 0.6, "salete": 0.7}),
    "sol": ((176, 162, 132), 0.0, 0.9, 1.4, {"fissures": 0.7, "salete": 0.6}),
    "sol2": ((156, 146, 118), 0.0, 0.9, 1.4, {"fissures": 0.7, "salete": 0.6}),
}
VERT = ("feuille", "feuille2", "feuille3")


def sol():
    m = Modele("TempleSol")
    al = random.Random(2)
    m.boite((32, 0.06, 32), (0, 0, 0), "mousse", ch=0)
    for j in range(8):
        d = 1.6 if j % 2 else -1.0
        x = -16.0
        while x < 15.9:
            l = min(16 - x, al.choice((4, 5.3, 6.4)))
            if 16 - x - l < 2:
                l = 16 - x
            m.boite((l - 0.34, 0.1, 3.66), (x + l / 2, 0.03, -14 + j * 4), al.choice(("sol", "sol", "sol2")), ch=0.06)
            x += l
    return m


def spirale(cx, cy, r, s=1, n=22):
    return [(cx + s * r * (1 - i / n * 0.85) * math.cos(i / n * 9.4), cy + r * (1 - i / n * 0.85) * math.sin(i / n * 9.4)) for i in range(n + 1)]


def glyphe(m, k, c, t, zone):
    """Symboles inventés, gravés dans des carrés."""
    x, y, z = c
    if k == 0:
        m.ruban([(x + a, y + b) for a, b in spirale(0, 0, t * 0.42)], t * 0.09, 0.2, z, zone)
    elif k == 1:
        m.ruban([(x - t * 0.4, y - t * 0.4), (x - t * 0.4, y + t * 0.4), (x + t * 0.4, y + t * 0.4), (x + t * 0.4, y - t * 0.15), (x - t * 0.1, y - t * 0.15), (x - t * 0.1, y + t * 0.12)], t * 0.1, 0.2, z, zone)
    elif k == 2:
        m.ruban(arc(x, y, t * 0.4, 0, 360, 14)[:-1], t * 0.1, 0.2, z, zone, True)
        m.boite((t * 0.2, t * 0.2, 0.2), (x, y, z), zone, rot=(0, 0, 45))
    else:
        for s in (-1, 1):
            m.ruban([(x + s * t * 0.1, y + t * 0.4), (x + s * t * 0.4, y + t * 0.1), (x + s * t * 0.1, y - t * 0.1), (x + s * t * 0.4, y - t * 0.4)], t * 0.1, 0.2, z, zone)


def visage(m, or_=True):
    """Visage de pierre tourné vers +z : 6 de large, 8 de haut, centré."""
    m.prisme([(-2.6, 3), (-2.9, 0), (-2.3, -2.6), (-1.2, -3.8), (1.2, -3.8), (2.3, -2.6), (2.9, 0), (2.6, 3)], 1.2, (0, 0, 0.3), "sculpte")
    m.boite((6.4, 1.1, 1.8), (0, 3.3, 0.4), "or" if or_ else "sculpte", ch=0.2)
    for i in range(5):
        m.boite((0.9, 1.5 - abs(i - 2) * 0.24, 0.8), (-2.3 + i * 1.15, 4.4, 0.4), "sculpte" if i % 2 else "jade", ch=0.12)
    for s in (-1, 1):
        m.boite((2.1, 0.5, 0.7), (s * 1.3, 1.9, 1.1), "sculpte", rot=(0, 0, s * 12), ch=0.12)
        m.boite((1.6, 0.9, 0.2), (s * 1.3, 1.1, 0.94), "creux", ch=0)
        m.boite((1.0, 0.44, 0.2), (s * 1.3, 1.1, 1.06), "NeonA")
        m.rocher((0.75, 0.9, 0.5), (s * 1.7, -0.8, 0.9), "sculpte", 2, detail=1, rugueux=0.05)
        m.tour([(0.7, -0.2), (0.7, 0.3)], (s * 3.2, 0, 0.3), "or" if or_ else "sculpte", 10, "z", lisse=False)
    m.prisme([(-0.35, 1.6), (-0.8, -0.9), (0.8, -0.9), (0.35, 1.6)], 1.1, (0, 0, 1.2), "sculpte")
    m.boite((2.8, 1.1, 0.3), (0, -2.2, 0.9), "creux", ch=0)
    m.boite((3.0, 0.4, 0.7), (0, -1.6, 1.0), "sculpte", ch=0.1)
    m.boite((2.6, 0.4, 0.7), (0, -2.9, 1.0), "sculpte", ch=0.1)
    for i in range(4):
        m.boite((0.44, 0.6, 0.3), (-0.9 + i * 0.6, -2.0, 1.1), "sculpte", ch=0.05)


def mur():  # 32 x 20 x 3, posé
    m = Modele("TempleMur")
    m.seuil = 0.6
    al = random.Random(4)
    m.boite((31.4, 19, 2), (0, 9.8, 0), "creux", ch=0)
    m.boite((33.4, 1.7, 4.4), (0, 0.85, 0), "bloc2", ch=0.3)
    x = -16.5
    while x < 16:
        l = al.uniform(3, 5)
        l = min(l, 16.5 - x)
        m.boite((l - 0.1, 1.5 + al.uniform(0, 0.4), 3.9), (x + l / 2, 20.0, 0), al.choice(("bloc", "bloc2")), ch=0.25)
        x += l
    for cote in (0, 180):
        with m.dans(rot=(0, cote, 0)):
            for j in range(5):
                y = 3.3 + j * 3.4
                x = -15.9 + (0 if j % 2 else -0.0)
                while x < 15.8:
                    l = min(al.uniform(3.2, 5.6), 15.9 - x)
                    if 15.9 - x - l < 1.6:
                        l = 15.9 - x
                    m.boite((l - 0.12, 3.26, 0.7), (x + l / 2, y, 1.1 + al.uniform(-0.1, 0.12)), al.choice(("bloc", "bloc", "bloc2")), ch=0.2)
                    x += l
            for i, x in enumerate((-12.4, -7.6, 7.6, 12.4)):
                m.boite((3.8, 3.8, 0.7), (x, 10.4, 1.5), "sculpte", ch=0.2)
                glyphe(m, i, (x, 10.4, 1.9), 3.2, "NeonA")
                m.boite((3.4, 0.7, 0.9), (x, 7.8, 1.5), "or", ch=0.12)
            with m.dans((0, 10, 1.4), ech=1.12):
                visage(m)
            for k in range(6):  # mousse et lianes
                x = -14 + k * 5.4 + al.uniform(-1, 1)
                buisson(m, (x, 19.4, 1.6), (1.5, 0.6, 0.7), VERT, k, 5, 0.9)
                if k % 2 == cote // 180:
                    liane(m, (x, 19.2, 1.75), al.uniform(5, 10), VERT, 0.1, 4)
    return m


def facade():  # parement de pyramide : 16 x 10, plaqué sur z = 0, vers +z
    m = Modele("TempleFacade")
    m.seuil = 0.6
    al = random.Random(7)
    for j in range(3):
        x = -8.0
        while x < 7.9:
            l = min(al.uniform(2.6, 4.4), 8 - x)
            if 8 - x - l < 1.4:
                l = 8 - x
            m.boite((l - 0.1, 2.3, 0.7), (x + l / 2, 1.9 + j * 2.4, 0.0 + al.uniform(0, 0.14)), al.choice(("bloc", "bloc", "bloc2")), ch=0.16)
            x += l
    m.boite((16, 0.9, 1.3), (0, 0.4, 0.2), "bloc2", ch=0.16)
    m.boite((16, 1.5, 1.5), (0, 9.2, 0.3), "bloc2", ch=0.2)
    for i in range(4):
        m.boite((1.5, 0.9, 0.5), (-6 + i * 4, 9.2, 1.05), "sculpte" if i % 2 else "or", ch=0.1)
    m.boite((4.4, 4.6, 0.8), (0, 4.4, 0.5), "sculpte", ch=0.2)
    glyphe(m, 0, (0, 4.4, 0.96), 3.6, "NeonA")
    for i, x in enumerate((-5.6, 5.6)):
        m.boite((2.6, 2.6, 0.7), (x, 4.4, 0.5), "sculpte", ch=0.16)
        glyphe(m, 1 + i, (x, 4.4, 0.9), 2.1, "NeonB")
    buisson(m, (-6.4, 9.9, 0.5), (1.6, 0.5, 0.8), VERT, 1, 14, 0.7)
    liane(m, (-5.8, 9.6, 1.0), 4.6, VERT, 0.09, 6)
    buisson(m, (4.4, 0.6, 0.8), (1.7, 0.6, 0.6), VERT, 2, 12, 0.7)
    return m


def colonne():  # 20 de haut + chapiteau, posée
    m = Modele("TempleColonne")
    m.boite((6, 1.0, 6), (0, 0.5, 0), "bloc2", ch=0.2)
    m.tour([(2.8, 1), (2.8, 1.6), (2.2, 2.2)], (0, 0, 0), "sculpte", 16, lisse=False)
    for i in range(5):
        y = 2.2 + i * 3.4
        m.tour([(1.95, y), (2.05, y + 0.3), (2.0, y + 3.0), (1.9, y + 3.3)], (0, 0, 0), "bloc", 16, lisse=False, phase=i * 0.3)
    m.tore(2.1, 0, (0, 11, 0), "or", 16, carre=(0.4, 0.9))
    m.tour([(1.9, 19.2), (2.9, 20.4), (2.9, 21)], (0, 0, 0), "sculpte", 16, lisse=False)
    m.boite((6, 1.1, 6), (0, 21.3, 0), "bloc2", ch=0.2)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.boite((2.1, 2.6, 0.5), (0, 7, 1.95), "sculpte", ch=0.12)
            glyphe(m, a, (0, 7, 2.24), 1.8, "NeonA")
            m.boite((1.4, 0.9, 0.4), (0, 20.4, 2.8), "or", ch=0.1)
    buisson(m, (1.6, 22, 1.6), (1.9, 0.7, 1.8), VERT, 3, 26, 0.8)
    liane(m, (2.4, 21.6, 3.0), 9, VERT, 0.1, 9)
    liane(m, (-1.2, 21.4, 3.1), 5, VERT, 0.09, 5)
    return m


def colonne_cassee():  # 10 de haut
    m = Modele("TempleRuine")
    m.boite((6, 1.0, 6), (0, 0.5, 0), "bloc2", ch=0.2)
    m.tour([(2.8, 1), (2.8, 1.6), (2.2, 2.2)], (0, 0, 0), "sculpte", 16, lisse=False)
    for i in range(2):
        y = 2.2 + i * 3.4
        m.tour([(1.95, y), (2.05, y + 0.3), (2.0, y + 3.0), (1.9, y + 3.3)], (0, 0, 0), "bloc", 16, lisse=False, phase=i * 0.3)
    m.rocher((1.95, 1.4, 1.95), (0.1, 9.2, 0), "bloc", 8, detail=1, rugueux=0.5)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.boite((2.1, 2.6, 0.5), (0, 5.4, 1.95), "sculpte", ch=0.12)
            glyphe(m, a, (0, 5.4, 2.24), 1.8, "NeonA")
    for k in range(4):
        m.rocher((0.9, 0.6, 0.8), (3.0 * math.cos(k * 1.7), 0.4, 3.0 * math.sin(k * 1.7)), "bloc2", k, detail=1, rugueux=0.4)
    buisson(m, (-0.4, 10.2, 0.4), (1.7, 0.7, 1.6), VERT, 5, 26, 0.8)
    liane(m, (1.6, 10, 1.5), 6, VERT, 0.1, 7)
    return m


def arbre():  # 60 de haut
    m = Modele("TempleArbre")
    al = random.Random(11)
    tronc = [(0, 0, 0), (0.8, 10, 0.4), (-0.4, 22, 0.8), (0.6, 34, -0.4), (0, 46, 0.4)]
    m.tube(lisser(tronc, n=3), lambda t: 3.3 - 1.5 * t + 1.6 * max(0, 0.16 - t) * 6, "ecorce", 9)
    for i in range(7):  # racines
        a = i * 0.9
        c, s = math.cos(a), math.sin(a)
        m.tube(lisser([(c * 1.6, 7.5, s * 1.6), (c * 3.8, 3.4, s * 3.8), (c * 6.6, 1.0, s * 6.6), (c * 9.4, -0.5, s * 9.4)], n=3), lambda t: 1.35 * (1 - t * 0.7), "ecorce", 6)
    bouts = []
    for i in range(6):  # branches
        a = i * 1.05 + 0.3
        c, s = math.cos(a), math.sin(a)
        y = 30 + (i % 3) * 5
        r = 13 + (i % 2) * 4
        m.tube(lisser([(c * 1.0, y, s * 1.0), (c * r * 0.5, y + 6, s * r * 0.5), (c * r, y + 13, s * r)], n=3), lambda t: 1.0 * (1 - t * 0.7), "ecorce", 5)
        bouts.append((c * r, y + 14, s * r))
    for i, p in enumerate(bouts + [(0, 53, 0), (5, 50, -4), (-6, 49, 5)]):
        rr = al.uniform(7.0, 9.4)
        buisson(m, p, (rr, rr * 0.52, rr), VERT, 50 + i, 62, 3.6, detail=1)
    for i in range(7):
        p = bouts[i % 6]
        liane(m, (p[0] * al.uniform(0.6, 1.1), p[1] - 3, p[2] * al.uniform(0.6, 1.1)), al.uniform(10, 24), VERT, 0.16, 9)
    for i in range(3):
        buisson(m, (6 * math.cos(i * 2.2), 0.8, 6 * math.sin(i * 2.2)), (1.8, 1.1, 1.8), VERT, 70 + i, 16, 1.0)
    return m


def fougere():  # rayon ~3
    m = Modele("TempleFougere")
    for i in range(9):
        a = i * 40 + (i % 2) * 14
        with m.dans(rot=(0, a, 0)):
            l = 3.2 if i % 2 else 2.6
            for k in range(6):  # folioles le long d'une tige courbée
                t = (k + 0.6) / 6
                y, z = 2.0 * math.sin(t * 2.2) * (l / 3.2), l * t
                w = 0.75 * math.sin(math.pi * min(1, t * 0.95 + 0.12)) + 0.1
                for s in (-1, 1):
                    A, B, C = (0, y, z), (s * w, y - 0.1, z + 0.42), (0, y + 0.02, z + 0.62)
                    m.poser([A, B, C, (s * w * 0.4, y - 0.14, z + 0.4)], [(0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)], VERT[(i + k // 3) % 3])
    for i in range(3):
        with m.dans((0.5 * math.cos(i * 2.1), 0, 0.5 * math.sin(i * 2.1)), (12 * (i - 1), 0, 10)):
            m.tube([(0, 0, 0), (0, 2.3 + i * 0.3, 0)], 0.05, "feuille2", 4)
            for k in range(5):
                m.boite((0.36, 0.08, 0.7), (0.3 * math.sin(k * 1.257), 2.35 + i * 0.3, 0.3 * math.cos(k * 1.257)), "fleur", rot=(-28, k * 72, 0), ch=0)
            m.rocher((0.16, 0.16, 0.16), (0, 2.45 + i * 0.3, 0), "NeonB", detail=0, rugueux=0)
    return m


def tete():  # tête géante à moitié enterrée : 26 x 28 x 23, visage vers -z
    m = Modele("TempleTete")
    with m.dans(rot=(0, 180, 0)):
        m.boite((21, 24, 17), (0, 11, -1), "bloc", ch=3.0)
        m.boite((26, 4.6, 23), (0, 24.8, 0), "bloc2", ch=0.8)
        m.boite((23, 2, 20), (0, 27.4, 0), "mousse", ch=0.7)
        for i in range(5):
            m.boite((3.4, 5.4 - abs(i - 2) * 0.7, 1.6), (-9.6 + i * 4.8, 25.2, 11.4), "or" if i % 2 == 0 else "jade", ch=0.35)
        with m.dans((0, 0, 7)):
            m.boite((21, 2.6, 3.4), (0, 19.8, 0.6), "sculpte", ch=0.7)
            for s in (-1, 1):
                m.boite((6.6, 3.4, 1), (s * 5, 16.2, 0.6), "creux", ch=0.2)
                m.rocher((2.5, 1.4, 1.0), (s * 5, 16.2, 1.0), "sculpte", 1, detail=2, rugueux=0.02)
                m.cyl(0.85, 0.5, (s * 5, 16.2, 1.9), "NeonA", 14, "z")
                m.rocher((3.8, 3.2, 2.2), (s * 6.2, 9.6, 0.6), "bloc", 2, detail=2, rugueux=0.1)
                m.tour([(2.4, -1.2), (2.4, 1.0), (1.6, 1.4)], (s * 11.4, 12, -6), "or", 16, "z", lisse=False)
                m.boite((3, 11, 6), (s * 11, 14, -7), "bloc2", ch=0.8)
            m.prisme([(-1.3, 18), (-2.9, 9.4), (-1.4, 8.6), (1.4, 8.6), (2.9, 9.4), (1.3, 18)], 4.4, (0, 0, 1.4), "sculpte")
            m.boite((11, 1.8, 2.4), (0, 6.6, 1.0), "sculpte", ch=0.6)
            m.boite((10, 1.6, 1), (0, 5.2, 0.8), "creux", ch=0)
            m.boite((10.4, 1.9, 2.2), (0, 3.6, 0.8), "sculpte", ch=0.6)
            for i in range(6):
                m.boite((1.3, 1.1, 0.7), (-3.7 + i * 1.48, 5.4, 1.2), "sculpte", ch=0.15)
    al = random.Random(5)
    for i in range(12):
        a = i * 0.524
        x, z = 11.6 * math.cos(a), 10 * math.sin(a)
        buisson(m, (x, 28, z), (2.6, 1.0, 2.4), VERT, i, 14, 1.3)
        if i % 2:
            liane(m, (x * 1.12, 27.4, z * 1.14), al.uniform(8, 16), VERT, 0.14, 9)
    for i in range(8):
        a = i * 0.8
        buisson(m, (12 * math.cos(a), 0.6, 11 * math.sin(a)), (2.4, 1.3, 2.2), VERT, 20 + i, 18, 1.0)
    return m


def cabane():  # plancher en y = 0 : 26 x 21 ; toit au-dessus de 12
    m = Modele("TempleCabane")
    for k in range(13):
        m.boite((1.94, 1.0, 21), (-12 + k * 2, -0.52, 0), "bois", ch=0.08)
    for z in (-7, 0, 7):
        m.boite((26.6, 0.9, 1.0), (0, -1.4, z), "ecorce", ch=0.15)
    for k in range(10):  # mur du fond
        m.boite((1.94, 6 + 0.4 * (k % 2), 0.6), (-9 + k * 2, 3, 8.6), "bois", ch=0.1)
    m.boite((20.4, 0.7, 1.1), (0, 5.4, 8.6), "ecorce", ch=0.12)
    for k in range(6):
        m.boite((0.5, 3 + 0.2 * (k % 2), 2.3), (10.6, 1.5, -6.2 + k * 2.45), "bois", ch=0.08)
    m.tube([(10.6, 3.3, -7.6), (10.6, 3.3, 7.6)], 0.24, "ecorce", 6)
    # toit de paille en couches
    for s in (-1, 1):
        for k in range(4):
            t = k / 3
            m.boite((28.6 - k * 0.8, 1.5, 4.6), (0, 12.0 + k * 1.75, s * (10.2 - k * 2.9)), "paille", rot=(s * 30, 0, 0), ch=0.3)
    m.boite((27, 1.2, 2.2), (0, 18.4, 0), "corde", ch=0.3)
    m.boite((26, 0.6, 20), (0, 11.2, 0), "paille", ch=0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.tube([(sx * 10, -1.4, sz * 8), (sx * 10, 11.6, sz * 8)], 0.85, "ecorce", 8)
            m.tore(0.95, 0, (sx * 10, 10.4, sz * 8), "corde", 8, carre=(0.3, 1.0))
        m.tube([(sx * 13, 14, 0), (sx * 13.4, 19.4, 0)], 0.3, "ecorce", 5)
        m.tube([(sx * 10, 11, -9.4), (sx * 10, 9.4, -9.4)], 0.07, "corde", 4)
        m.tour([(0.5, -0.8), (0.75, 0), (0.5, 0.8)], (sx * 10, 8.5, -9.4), "NeonB", 8, lisse=False)
        m.tore(0.7, 0, (sx * 10, 9.3, -9.4), "ecorce", 8, carre=(0.3, 0.24))
        m.tore(0.7, 0, (sx * 10, 7.7, -9.4), "ecorce", 8, carre=(0.3, 0.24))
    for k in range(5):  # petits totems et jarres
        m.tour([(0.4, 0), (0.75, 0.7), (0.6, 1.5), (0.4, 1.7), (0.5, 1.9)], (-9 + k * 1.7, 0, 7.4 - (k % 2) * 0.7), "sculpte" if k % 2 else "jade", 10, lisse=False)
    buisson(m, (9, 12.6, -9), (3, 0.9, 1.6), VERT, 4, 26, 0.9)
    return m


def pilotis():  # 1.8 de large, 24 de haut, posé
    m = Modele("TemplePilotis")
    m.tube([(0, 0, 0), (0.1, 8, 0.05), (-0.05, 16, 0), (0, 24, 0)], 0.95, "ecorce", 8)
    for y in (1.5, 9, 17):
        m.tore(1.0, 0, (0, y, 0), "corde", 8, carre=(0.3, 0.8))
    m.rocher((1.7, 0.8, 1.7), (0, 0.1, 0), "bloc2", 1, detail=1, rugueux=0.3)
    return m


def pont():  # 6 de large, 7.2 de long, dessus en y = 0
    m = Modele("TemplePont")
    for k in range(6):
        m.boite((6.2 - (k % 3) * 0.2, 0.34, 1.04), (0.06 * (-1) ** k, -0.16, -3 + k * 1.2), "bois", rot=(0, (k % 3 - 1) * 1.5, 0), ch=0.06)
    for s in (-1, 1):
        m.tube([(s * 2.7, -0.4, -3.6), (s * 2.7, -0.4, 3.6)], 0.16, "corde", 5)
        m.tube(lisser([(s * 3.2, 3.2, -3.6), (s * 3.25, 2.9, 0), (s * 3.2, 3.2, 3.6)]), 0.15, "corde", 5)
        for z in (-3.0, -1.0, 1.0, 3.0):
            m.tube([(s * 3.2, 3.0, z), (s * 2.9, -0.3, z)], 0.07, "corde", 4)
        feuilles(m, (s * 3.2, 2.9, 1.4), (0.2, 0.3, 1.0), 7, 0.7, VERT)
    return m


def bloc():  # 7 x 5 x 5, posé
    m = Modele("TempleBloc")
    m.boite((6.8, 4.7, 4.8), (0, 2.35, 0), "bloc", ch=0.5)
    m.boite((5.2, 3.2, 5.1), (0, 2.3, 0), "sculpte", ch=0.2)
    for s in (0, 180):
        with m.dans(rot=(0, s, 0)):
            glyphe(m, 1 if s else 0, (0, 2.3, 2.6), 2.8, "NeonA")
    buisson(m, (-1.6, 4.7, 0.8), (2.0, 0.6, 1.7), VERT, 6, 26, 0.8)
    for k in range(5):
        m.rocher((0.8, 0.5, 0.7), (3.6 * math.cos(k * 1.3), 0.3, 2.8 * math.sin(k * 1.3)), "bloc2", k, detail=1, rugueux=0.4)
    buisson(m, (3.2, 0.5, 2.2), (1.0, 0.7, 1.0), VERT, 7, 14, 0.7)
    return m


def falaise():  # 24 x 70 x 26, posée ; face vers +z ; arbres au sommet
    m = Modele("TempleFalaise")
    al = random.Random(9)
    m.boite((24, 66, 14), (0, 33, -5), "falaise", ch=0)
    for j in range(8):
        for i in range(3):
            m.rocher((al.uniform(4.6, 6.4), al.uniform(5, 7), al.uniform(3.6, 5.6)), (-8 + i * 8 + (j % 2) * 3 - 1.5, 3 + j * 8.6, 3.2 + al.uniform(-1, 1.2)), "falaise", j * 3 + i, detail=1, rugueux=0.4)
    for i in range(4):
        y = 14 + i * 14
        x = -7 + (i * 5) % 14
        m.boite((9, 1.2, 4), (x, y, 7.2), "mousse", ch=0.5)
        buisson(m, (x, y + 1.4, 7.4), (3.6, 1.6, 2.0), VERT, 80 + i, 14, 2.0)
        liane(m, (x + 3, y, 9), 11, VERT, 0.18, 4)
    for i in range(5):
        buisson(m, (-10 + i * 5, 69 + (i % 2) * 3, -2 + (i % 3) * 2), (6, 4.6, 6), VERT, 90 + i, 26, 3.4)
    return m


def relique():  # centrée : un masque de jade dans deux anneaux d'or
    m = Modele("TempleRelique")
    m.tour([(0.05, -2.1), (1.35, 0), (0.05, 2.1)], (0, 0, 0), "NeonA", 6, lisse=False)
    for a, r in ((28, 2.7), (-24, 3.4)):
        with m.dans(rot=(a, 0, a * 0.8)):
            m.tore(r, 0, (0, 0, 0), "or", 28, carre=(0.3, 0.4))
            for i in range(8):
                with m.dans(rot=(0, i * 45, 0)):
                    m.boite((0.5, 0.7, 0.4), (0, 0, r), "or" if i % 2 else "jade", ch=0.08)
    return m


def serpent():  # tête de serpent à plumes, vers +z : 5 x 5 x 8, posée
    m = Modele("TempleSerpent")
    m.boite((3.6, 2.4, 6), (0, 1.3, 0), "sculpte", ch=0.6)
    m.boite((3.2, 1.5, 5.4), (0, 3.4, 0.6), "sculpte", rot=(-10, 0, 0), ch=0.5)
    m.boite((2.6, 0.7, 4), (0, 2.55, 1.6), "creux", ch=0)
    for s in (-1, 1):
        m.boite((0.5, 0.9, 1.2), (s * 1.65, 3.9, 0.6), "or", ch=0.12)
        m.cyl(0.34, 0.3, (s * 1.92, 3.9, 0.7), "NeonA", 10, "x")
        for k in range(3):
            m.tour([(0.26, 0), (0.03, -0.9)], (s * 1.1, 2.95 - k * 0.06, 3.0 - k * 1.0), "sculpte", 5, lisse=False)
        for k in range(4):  # collerette de plumes
            with m.dans((s * 1.4, 2.2, -2.4), (0, 0, -s * (20 + k * 32))):
                m.prisme([(-0.55, 0), (0.55, 0), (0.75, 2.2), (0, 3.4), (-0.75, 2.2)], 0.4, (0, 0.6, -0.1 * k), "jade" if k % 2 else "or")
    m.tour([(0.4, 0), (0.7, 0.4)], (0, 3.0, 3.9), "or", 8, "z", lisse=False)
    return m


def obelisque():  # 4 x 16 x 4, posé
    m = Modele("TempleObelisque")
    m.boite((5, 1.2, 5), (0, 0.6, 0), "bloc2", ch=0.25)
    m.tour([(2.7, 1.2), (2.2, 12), (0.1, 15.6)], (0, 0, 0), "jade", 4, lisse=False, phase=math.pi / 4)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            for k in range(3):
                glyphe(m, (a + k) % 4, (0, 3.6 + k * 3.1, 1.86 - k * 0.1), 2.0, "NeonB")
    m.tore(2.0, 0, (0, 12, 0), "or", 4, carre=(0.7, 0.6), rot=(0, 45, 0))
    return m


def arche():  # 40 x 31 x 9, posée (piliers à x = ±14.5)
    m = Modele("TempleArche")
    al = random.Random(3)
    for s in (-1, 1):
        for k in range(7):
            m.boite((7 - 0.3 * (k % 2), 3.5, 8 - 0.4 * (k % 2)), (s * 14.5 + al.uniform(-0.1, 0.1), 1.7 + k * 3.55, 0), "bloc" if k % 2 else "bloc2", ch=0.35)
        m.boite((8.2, 1.4, 9), (s * 14.5, 14, 0), "or", ch=0.25)
        for f in (0, 180):
            with m.dans((s * 14.5, 8, 0), (0, f, 0)):
                m.boite((4.4, 5.6, 0.6), (0, 0, 4.0), "sculpte", ch=0.2)
                glyphe(m, 0 if s > 0 else 3, (0, 0, 4.4), 4.0, "NeonA")
    for k in range(7):
        m.boite((5.6, 5.6 + (k == 3) * 1.4, 9 + (k == 3)), (-17.1 + k * 5.7, 27.8, 0), "bloc" if k % 2 else "bloc2", ch=0.4)
    m.boite((41, 1.2, 10), (0, 31, 0), "bloc2", ch=0.3)
    for f in (0, 180):
        with m.dans((0, 27.4, 0), (0, f, 0)):
            with m.dans((0, 0, 4.9), ech=0.95):
                visage(m)
            for x in (-12.6, 12.6):
                glyphe(m, 2, (x, 0.4, 4.62), 3.2, "NeonB")
    for i in range(7):
        x = -18 + i * 6
        buisson(m, (x, 31.8, al.uniform(-2, 2)), (3, 1.1, 3), VERT, i, 26, 1.1)
        liane(m, (x + 1, 31, 5.1 * (-1) ** i), al.uniform(6, 15), VERT, 0.13, 9)
    return m


def escalier_t():
    m = Modele("TempleRampe")
    escalier(m, ("bloc", "bloc2"), "sculpte", "NeonA", None, 14)
    return m


def gueule():  # entrée du tunnel : 20 x 16 x 3, posée, ouverture de 14 x 9, vers +z
    m = Modele("TempleGueule")
    for s in (-1, 1):
        for k in range(4):
            m.boite((3.4, 3.0, 2.6 + 0.3 * (k % 2)), (s * 8.7, 1.5 + k * 3.0, 0), "bloc" if k % 2 else "bloc2", ch=0.3)
        m.boite((1.9, 4.6, 0.5), (s * 8.7, 6, 1.5), "sculpte", ch=0.15)
        glyphe(m, 3, (s * 8.7, 6, 1.84), 2.2, "NeonA")
        m.boite((4.6, 1.6, 1.2), (s * 4.6, 14.9, 1.3), "sculpte", rot=(0, 0, s * 14), ch=0.3)
        m.boite((3.4, 1.7, 0.4), (s * 4.6, 13.4, 1.3), "creux", ch=0)
        m.rocher((1.0, 0.7, 0.5), (s * 4.6, 13.4, 1.5), "NeonA", 1, detail=1, rugueux=0)
    m.boite((21, 3.2, 3), (0, 11.4, 0), "sculpte", ch=0.4)
    m.boite((16, 4.4, 2.2), (0, 14.4, 0), "bloc", ch=0.5)
    m.prisme([(-1.4, 11.4), (1.4, 11.4), (0.7, 15.4), (-0.7, 15.4)], 1.6, (0, 0, 1.4), "sculpte")
    for q in range(7):
        x = -5.4 + q * 1.8
        m.prisme([(-0.8, 0), (0.8, 0), (0, -2.4 if q in (1, 5) else -1.5)], 0.9, (x, 10.0, 1.2), "or")
    for x in (-8, 0, 7):
        buisson(m, (x, 16.8 if abs(x) < 6 else 13.4, 0.6), (2.2, 0.7, 1.2), VERT, int(x) + 9, 20, 0.9)
    liane(m, (-7.4, 13.2, 1.9), 6, VERT, 0.1, 7)
    return m


def sanctuaire():  # au sommet : 28 x 16 x 28, posé
    m = Modele("TempleSanctuaire")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((3.6, 1.2, 3.6), (sx * 11, 0.6, sz * 11), "bloc2", ch=0.2)
            m.boite((2.8, 11, 2.8), (sx * 11, 6.4, sz * 11), "sculpte", ch=0.3)
            m.boite((3.5, 0.9, 3.5), (sx * 11, 8, sz * 11), "or", ch=0.2)
            for a in range(4):
                with m.dans((sx * 11, 4.6, sz * 11), (0, a * 90, 0)):
                    glyphe(m, a, (0, 0, 1.46), 2.0, "NeonA")
    m.boite((28.6, 2, 28.6), (0, 13, 0), "bloc2", ch=0.4)
    m.boite((22, 1.8, 22), (0, 14.8, 0), "bloc", ch=0.4)
    m.boite((14, 1.6, 14), (0, 16.4, 0), "sculpte", ch=0.4)
    m.boite((24, 0.24, 24), (0, 11.95, 0), "creux", ch=0)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            for k in range(5):
                m.boite((1.9, 1.2, 0.6), (-10 + k * 5, 13, 14.3), "or" if k % 2 else "jade", ch=0.12)
            with m.dans((0, 14.6, 11.4), ech=0.5):
                visage(m)
            buisson(m, (9, 14.4, 12), (3, 0.9, 1.6), VERT, a, 24, 0.9)
            liane(m, (10.6, 13.6, 14.4), 5, VERT, 0.1, 6)
    m.tour([(3.4, 0), (3.4, 0.6), (2.8, 1.0), (2.6, 1.6)], (0, 0, 0), "jade", 12, lisse=False)
    m.tore(8.6, 0, (0, 0.08, 0), "NeonA", 32, carre=(0.4, 0.14))
    m.tore(7.4, 0, (0, 0.06, 0), "or", 32, carre=(0.5, 0.1))
    return m


def modeles():
    return [sol(), mur(), facade(), colonne(), colonne_cassee(), arbre(), fougere(), tete(), cabane(), pilotis(), pont(), bloc(), falaise(), relique(), serpent(),
            obelisque(), arche(), escalier_t(), gueule(), sanctuaire()]
