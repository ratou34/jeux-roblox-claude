"""🚢 Base boréale, 1re partie : le brise-glace « BORÉAL » (coque, château, mât, grue, passerelle).
Repère du navire : l'avant vers -z, la flottaison à y = 0, le pont à y = 16,6 (voir Cartes/Glacier.luau)."""
from decors_outils import *

CLARTE = 1.0
PALETTE = {
    "coque": ((206, 62, 34), 0.1, 0.5, 0.5, {"panneaux": 0.75, "usure": 0.9, "salete": 0.75}),
    "rouille": ((116, 40, 30), 0.1, 0.72, 0.9, {"panneaux": 0.6, "usure": 0.6, "salete": 0.9}),
    "blanc": ((228, 232, 238), 0.05, 0.45, 0.35, {"panneaux": 0.7, "usure": 0.6, "salete": 0.65}),
    "marine": ((38, 56, 92), 0.15, 0.45, 0.4, {"usure": 0.9, "salete": 0.5}),
    "pont": ((86, 108, 112), 0.1, 0.6, 0.7, {"panneaux": 0.8, "usure": 0.7, "salete": 0.7}),
    "acier": ((138, 146, 160), 0.7, 0.36, 0.4, {"usure": 1.0, "salete": 0.5}),
    "sombre": ((52, 58, 70), 0.5, 0.45, 0.4, {"usure": 0.9, "salete": 0.4}),
    "noir": ((22, 25, 32), 0.2, 0.5, 0.3, {}),
    "orange": ((242, 116, 34), 0.05, 0.45, 0.4, {"usure": 0.8, "salete": 0.5}),
    "jaune": ((242, 190, 56), 0.05, 0.5, 0.4, {"usure": 0.9, "salete": 0.5}),
    "vitre": ((44, 78, 104), 0.5, 0.12, 0.2, {"usure": 0, "salete": 0.2}),
    "givre": ((214, 230, 244), 0.0, 0.7, 0.8, {"usure": 0, "salete": 0.1}),
}
P = 16.6


def coupe(z):
    """Demi-coupe de la coque à la profondeur z : (demi-largeur, hauteur) du fond jusqu'au plat-bord."""
    if z < -38:  # l'étrave : la coque se resserre, et le haut avance plus que le bas
        t = min(1.0, (-38 - z) / 23)
        haut = 13 * (1 - t ** 2.1)
        bas = 11 * max(0.0, 1 - (t * 1.35) ** 1.5)
        levee = 1.6 * t * t
    else:
        t = max(0.0, (z - 38) / 9)
        haut, bas, levee = 13 - 1.0 * t * t, 11 - 2.6 * t * t, 0
    mil = bas + (haut - bas) * 0.62
    return [(0.0, -2.2), (bas * 0.8, -2.2), (bas, -0.4), (mil, 3.2), (haut - (haut - mil) * 0.3, 8.5), (haut, 14.0 + levee), (haut, 17.6 + levee)]


def bordage(m, zs):
    """Peau de la coque entre plusieurs coupes, avec ses couleurs par bande."""
    C = [coupe(z) for z in zs]
    n = len(C[0])
    mats = ["rouille", "rouille", "rouille", "coque", "coque", "coque"]
    for s in (-1, 1):
        for k in range(n - 1):
            v, f = [], []
            for i, z in enumerate(zs):
                for a in (k, k + 1):
                    # l'étrave est inclinée : le bas recule
                    r = max(0.0, (-38 - z) / 23)
                    v.append((s * C[i][a][0], C[i][a][1], z + r * 5.5 * max(0, 1 - C[i][a][1] / 16)))
            for i in range(len(zs) - 1):
                q = (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)
                f.append(q if s > 0 else q[::-1])
            m.poser(v, f, mats[k], lisse=False)
    for i, avant in ((0, True), (len(zs) - 1, False)):  # les deux bouts
        c = C[i]
        pts = [(x, y, zs[i]) for x, y in c] + [(-x, y, zs[i]) for x, y in reversed(c[1:])]
        if max(p[0] for p in pts) > 1:
            f = tuple(range(len(pts)))
            m.poser(pts, [f if avant else f[::-1]], "coque")


def hublot(m, x, y, z, s, allume):
    with m.dans((x, y, z), (0, 90 * s, 0)):
        m.tore(1.0, 0.2, (0, 0, 0.12), "acier", 14, 5, "z")
        m.cyl(0.85, 0.16, (0, 0, 0.1), "NeonC" if allume else "vitre", 12, "z", ch=0)
        for a in range(6):
            m.cyl(0.09, 0.12, (1.02 * math.cos(a * 1.047), 1.02 * math.sin(a * 1.047), 0.32), "sombre", 5, "z", ch=0)


def lisse(m, pts, h=2.7):
    """Garde-corps le long d'une liste de points du pont."""
    for a, b in zip(pts, pts[1:]):
        for y, r in ((h, 0.13), (h * 0.62, 0.07), (h * 0.3, 0.07)):
            m.tube([(a[0], a[1] + y, a[2]), (b[0], b[1] + y, b[2])], r, "blanc", 5 if r > 0.1 else 4)
    for p in pts:
        m.cyl(0.12, h, (p[0], p[1] + h / 2, p[2]), "blanc", 5, ch=0)


def coque():
    m = Modele("NavireCoque")
    avant = [-61, -60.2, -58, -55, -51.5, -47.5, -43, -38, -30, -7.2]
    bordage(m, avant)
    bordage(m, [9.2, 20, 38, 42, 45, 47])
    # le tunnel : deux cadres de tôle déchirée et la poutre du dessus
    m.boite((26.2, 5.8, 16.6), (0, 14, 1), "coque", ch=0.1)
    for z in (-7.4, 9.4):
        m.boite((24.5, 0.8, 0.8), (0, 11.1, z), "sombre", ch=0.15)
        for s in (-1, 1):
            m.boite((0.9, 11.5, 0.9), (s * 11.9, 5.4, z), "sombre", ch=0.15)
            for k in range(4):
                m.prisme([(0, 0), (1.4 + k % 2, 0.5), (0.3, 1.6)], 0.14, (s * 10.6, 2 + k * 2.4, z + (0.3 if z < 0 else -0.3)), "coque", rot=(0, 25 * s, 40 * k))
    for k in range(5):
        m.boite((23.4, 0.5, 0.5), (0, 10.8, -5 + k * 3), "sombre", ch=0.1)
    m.boite((18, 0.24, 0.4), (0, 10.6, -2), "NeonB")
    m.boite((18, 0.24, 0.4), (0, 10.6, 4), "NeonB")
    # le pont, la descente vers l'avant, les écoutilles
    zs = [-59, -56, -52, -47.5, -43, -38, 38, 42, 45, 46.6]
    v = [(s * (coupe(z)[-1][0] - 0.25), P + (0.9 * max(0, (-38 - z) / 23) if z < -38 else 0), z) for z in zs for s in (-1, 1)]
    m.poser(v, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(len(zs) - 1)], "pont")
    for z in range(-36, 46, 6):
        m.boite((25.2, 0.1, 0.16), (0, P + 0.02, z), "sombre", ch=0)
    for x, z, l, w in ((-8, 10.5, 5, 4), (9, -14, 5, 6)):
        m.boite((l, 0.9, w), (x, P + 0.4, z), "sombre", ch=0.12)
        m.boite((l - 0.6, 0.3, w - 0.6), (x, P + 0.95, z), "orange", ch=0.1)
        m.cyl(0.4, 0.14, (x, P + 1.14, z), "acier", 10)
    for s in (-1, 1):
        # ceintures de choc, bande blanche, marques de tirant d'eau
        for (a, b) in ((-38, -7.4), (9.4, 40)):
            m.boite((0.7, 0.8, b - a), (s * 13.0, 14.6, (a + b) / 2), "sombre", ch=0.15)
            m.boite((0.4, 1.3, b - a), (s * 12.86, 12.4, (a + b) / 2), "blanc", ch=0.05)
            for k in range(int((b - a) / 3)):
                z = a + 1.5 + k * 3
                m.boite((0.24, 11, 0.24), (s * 12.35, 7, z), "coque", rot=(0, 0, -s * 6.0), ch=0.05)
        m.boite((0.5, 1.3, 16), (s * 13.05, 12.4, 1), "blanc", ch=0.05)
        for i in range(10):
            z = -35 + i * 8.4
            if abs(z - 1) > 9.5:
                hublot(m, s * 12.6, 9.2, z, s, i % 3 == 0)
        # le nom, de chaque côté de l'étrave
        with m.dans((s * 12.75, 7.0, 25 if s > 0 else 25), (0, 90 * s, 0)):
            m.ecrire("BOREAL", 3.0, (0, -1.6, 0.3), "blanc", 0.5, 0.2)
        for i in range(6):
            m.boite((0.2, 0.28, 0.9), (s * 10.9, -1.4 + i * 1.5, -36.6), "blanc", rot=(0, 0, -s * 14), ch=0)
        # l'ancre et son écubier
        with m.dans((s * 10.4, 10.6, -47.6), (0, s * (90 + 24), 0)):
            m.tore(1.1, 0.3, (0, 0, 0.1), "sombre", 14, 5, "z")
            m.boite((0.5, 4.2, 0.5), (0, -1.6, 0.6), "acier", ch=0.1)
            m.tube(arc(0, -2.2, 1.9, 200, 340, 8) and [(x, y, 0.6) for x, y in arc(0, -1.9, 1.9, 200, 340, 8)], 0.3, "acier", 6)
            for q in (-1, 1):
                m.coin((0.9, 1.1, 0.5), (q * 1.9, -2.2, 0.6), "acier")
        # pavois de l'étrave et garde-corps (ouverts aux passerelles)
        bords = [(s * (coupe(z)[-1][0] - 0.3), P, z) for z in (-37, -33, -29, -26.4)]
        lisse(m, bords)
        lisse(m, [(s * 12.7, P, z) for z in (-13.6, -9, -4, 1, 6, 11, 16, 20, 23.4)])
        lisse(m, [(s * (coupe(z)[-1][0] - 0.3), P, z) for z in (36.6, 40, 43, 46)])
        # bollards et chaumards
        for z in (-40, -30, 12, 42):
            for d in (-0.7, 0.7):
                m.cyl(0.42, 1.3, (s * 10.6, P + 0.65, z + d), "sombre", 8)
            m.boite((1.2, 0.2, 2.8), (s * 10.6, P + 0.1, z), "sombre", ch=0.05)
    lisse(m, [(x, P, 46.3) for x in (-11.6, -6, 0, 6, 11.6)])
    # guindeau à l'avant
    m.cyl(1.2, 5, (0, P + 1.5, -45), "orange", 14, "x")
    for x in (-2.8, 0, 2.8):
        m.cyl(1.6, 0.5, (x, P + 1.5, -45), "sombre", 14, "x")
    m.boite((7.5, 0.6, 3.4), (0, P + 0.3, -45), "sombre", ch=0.1)
    m.tube([(0, P + 1.5, -46.5), (0, P + 0.8, -52), (0, P + 1.2, -57)], 0.25, "acier", 5)
    # givre sur l'étrave
    al = random.Random(4)
    for i in range(24):
        s = -1 if i % 2 else 1
        z = -57 + i * 1.6
        x = coupe(z)[-1][0]
        h = al.uniform(0.8, 3.2)
        if abs(z + 20) > 7:
            m.cyl(0.34, h, (s * (x + 0.1), 17.3 - h / 2, z), "givre", 5, r2=0.4, ch=0, lisse=False)
    return m


def fenetres(m, l, h, y, z, n, mat="vitre"):
    """Rangée de fenêtres inclinées, tournées vers +z."""
    w = l / n
    for i in range(n):
        x = (i + 0.5) * w - l / 2
        m.boite((w - 0.5, h, 0.2), (x, y, z + 0.02), mat, ch=0.05)
        m.boite((w - 0.9, 0.12, 0.3), (x, y - h / 2 - 0.1, z + 0.05), "acier", ch=0)
    for i in range(n + 1):
        m.boite((0.36, h + 0.5, 0.45), (i * w - l / 2, y, z), "blanc", ch=0.06)


def porte(m, x, z, rot, y=0.0):
    with m.dans((x, y, z), (0, rot, 0)):
        m.boite((3.0, 6.4, 0.3), (0, 3.4, 0), "marine", ch=0.2)
        m.boite((2.3, 5.6, 0.3), (0, 3.4, 0.14), "orange", ch=0.2)
        m.cyl(0.5, 0.14, (0, 4.7, 0.32), "vitre", 12, "z", ch=0)
        m.tore(0.4, 0.07, (0.5, 3.0, 0.45), "acier", 10, 4, "z")
        m.boite((3.2, 0.3, 1.0), (0, 0.1, 0.4), "sombre", ch=0.06)


def chateau():  # posé sur le pont : l'origine au milieu du premier étage (z = 28 dans le navire)
    m = Modele("NavireChateau")
    m.boite((18, 11, 24), (0, 5.5, 0), "blanc", ch=0.5)
    m.boite((18.4, 1.3, 24.4), (0, 0.65, 0), "marine", ch=0.15)
    m.boite((24, 1.0, 26), (0, 11.5, 0), "pont", ch=0.15)
    m.boite((24.4, 0.4, 26.4), (0, 11.2, 0), "marine", ch=0.1)
    m.boite((14, 8, 14), (0, 16, 0), "blanc", ch=0.4)
    m.boite((14.4, 0.8, 14.4), (0, 12.5, 0), "marine", ch=0.1)
    m.boite((17, 1.0, 17), (0, 20.5, 0), "marine", ch=0.25)
    m.boite((15, 0.4, 15), (0, 21.15, 0), "givre", ch=0.18)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            fenetres(m, 13.4, 2.9, 17.1, 7.1, 6)
            m.boite((16.4, 0.22, 0.3), (0, 20.35, 8.5), "NeonA")
            m.boite((12.6, 0.4, 0.5), (0, 14.9, 7.15), "acier", ch=0.08)
            # garde-corps de la terrasse
            d, l = (12.8, 23) if a % 2 == 0 else (11.8, 25)
            lisse(m, [(-l / 2, 12, d), (-l / 4, 12, d), (0, 12, d), (l / 4, 12, d), (l / 2, 12, d)], 2.5)
    for s in (-1, 1):
        with m.dans((s * 9.05, 0, 0), (0, 90 * s, 0)):
            for i in range(5):
                x = -8.8 + i * 4.4
                if i != 2:
                    m.boite((2.9, 2.5, 0.24), (x, 7.0, 0), "acier", ch=0.1)
                    m.boite((2.3, 1.9, 0.3), (x, 7.0, 0.04), "NeonC" if i == 1 else "vitre", ch=0)
                    m.boite((2.9, 0.18, 0.6), (x, 8.45, 0.25), "acier", ch=0)
            porte(m, 0, 0.1, 0)
            m.tube([(-10.8, 9.8, 0.35), (10.8, 9.8, 0.35)], 0.17, "acier", 5)
            m.tube([(-10.8, 2.2, 0.3), (-3, 2.2, 0.3)], 0.13, "orange", 5)
        # canots de sauvetage et leurs bossoirs
        with m.dans((s * 11.2, 8.0, 6)):
            m.rocher((1.45, 1.35, 4.4), (0, 0, 0), "orange", 3, detail=2, rugueux=0.0)
            m.rocher((1.1, 0.9, 3.0), (0, 1.0, 0.2), "blanc", 3, detail=2, rugueux=0.0)
            m.tore(1.5, 0, (0, 0, 0), "sombre", 16, axe="z", carre=(0.12, 0.5))
            for z in (-3, 3):
                m.tube([(-s * 2.1, -2, z), (-s * 1.6, 1.8, z), (0, 3.0, z), (s * 0.3, 1.2, z)], 0.22, "acier", 6)
        # projecteurs sur le toit
        with m.dans((s * 6.6, 21.6, -6.6), (0, 0, 0)):
            m.cyl(0.2, 1.4, (0, 0.6, 0), "sombre", 6)
            m.cyl(0.75, 1.0, (0, 1.7, 0), "sombre", 12, "z")
            m.cyl(0.62, 0.12, (0, 1.7, -0.55), "NeonC", 12, "z")
        # échelle vers la terrasse
        with m.dans((s * 6.4, 0, 12.3)):
            for x in (-0.7, 0.7):
                m.boite((0.16, 12, 0.16), (x, 6, 0.3), "jaune", ch=0)
            for k in range(11):
                m.boite((1.4, 0.13, 0.13), (0, 0.8 + k * 1.05, 0.3), "jaune", ch=0)
    with m.dans((0, 0, -12.05), (0, 180, 0)):
        for i in (-2, -1, 1, 2):
            m.boite((2.9, 2.5, 0.24), (i * 3.6, 7.0, 0), "acier", ch=0.1)
            m.boite((2.3, 1.9, 0.3), (i * 3.6, 7.0, 0.04), "NeonC" if i == 1 else "vitre", ch=0)
        porte(m, 0, 0.1, 0)
        m.boite((13, 0.24, 0.3), (0, 10.4, 0.1), "NeonB")
    # boîtes et manches à air
    for x, z in ((-9, -9), (9, -9)):
        m.tube([(x, 11.8, z), (x, 14.2, z), (x, 15.2, z - 0.7), (x, 15.3, z - 1.6)], 0.62, "blanc", 10)
        m.cyl(0.95, 0.4, (x, 15.3, z - 1.9), "orange", 12, "z", r2=0.7)
    m.boite((4, 2.4, 3), (0, 13.2, 10), "marine", ch=0.2)
    m.grille(3, 1.6, (0, 13.2, 11.55), "acier", "sombre", 5)
    # la cheminée (derrière, sur le pont)
    with m.dans((0, 0, 16)):
        m.tour([(3.5, 0), (3.5, 0.5), (3.3, 0.8), (3.3, 13.2), (3.6, 13.5), (3.6, 14.3), (2.9, 14.3), (2.9, 12.6)], (0, 0, 0), "orange", 20)
        m.tour([(3.42, 9.4), (3.42, 11.6)], (0, 0, 0), "blanc", 20)
        m.tour([(3.44, 10.1), (3.44, 10.9)], (0, 0, 0), "marine", 20)
        for a in range(3):
            m.cyl(0.7, 2.6, (1.4 * math.cos(a * 2.1), 14.2, 1.4 * math.sin(a * 2.1)), "sombre", 10)
        for a in range(8):
            m.boite((0.24, 8, 0.24), (3.35 * math.cos(a * 0.785), 4.8, 3.35 * math.sin(a * 0.785)), "sombre", ch=0)
    return m


def mat():  # posé sur le toit du château, 20 de haut
    m = Modele("NavireMat")
    b, h = 1.5, 18.5
    pieds = [(sx * b, sz * b) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = lambda t: 1 - 0.75 * t
    for x, z in pieds:
        m.tube([(x, 0, z), (x * f(1), h, z * f(1))], 0.2, "blanc", 6)
    for k in range(9):
        t, t2 = k / 9, (k + 1) / 9
        for i in range(4):
            a, c = pieds[i], pieds[(i + 1) % 4]
            m.tube([(a[0] * f(t), h * t, a[1] * f(t)), (c[0] * f(t2), h * t2, c[1] * f(t2))], 0.1, "acier", 4)
            m.tube([(a[0] * f(t2), h * t2, a[1] * f(t2)), (c[0] * f(t2), h * t2, c[1] * f(t2))], 0.1, "acier", 4)
    m.tube([(0, h - 1, 0), (0, h + 3, 0)], 0.14, "blanc", 6)
    for y, l in ((13, 12), (17, 7)):
        m.boite((l, 0.4, 0.5), (0, y, 0), "blanc", ch=0.1)
        for s in (-1, 1):
            m.tube([(s * l / 2, y, 0), (s * l / 2, y + 3.2, 0)], 0.08, "sombre", 4)
            m.cyl(0.4, 0.8, (s * l / 4, y + 0.6, 0), "NeonA" if y < 15 else "NeonC", 8)
            m.tube([(s * l / 2, y - 0.1, 0), (0, y - 2.6, 0)], 0.08, "acier", 4)
    m.cyl(2.4, 0.3, (0, 9.2, 0), "pont", 14)
    m.rocher((1.4, 1.4, 1.4), (0, 10.8, -1.6), "blanc", detail=2, rugueux=0)
    m.tore(2.4, 0.09, (0, 11.0, 0), "blanc", 16, 4)
    return m


def grue():  # posée sur le pont ; la flèche part vers l'avant gauche
    m = Modele("NavireGrue")
    m.cyl(2.5, 1.6, (0, 0.8, 0), "sombre", 18)
    for a in range(10):
        m.cyl(0.2, 0.4, (2.15 * math.cos(a * 0.628), 1.7, 2.15 * math.sin(a * 0.628)), "acier", 6)
    m.tour([(1.75, 1.6), (1.6, 3), (1.6, 19), (1.9, 19.4), (1.9, 20)], (0, 0, 0), "orange", 16)
    for y in (6, 11, 16):
        m.tour([(1.72, y), (1.72, y + 0.7)], (0, 0, 0), "sombre", 16)
    for k in range(15):
        m.boite((1.1, 0.12, 0.12), (0, 2.6 + k * 1.1, 1.95), "jaune", ch=0)
    for x in (-0.55, 0.55):
        m.boite((0.12, 17, 0.12), (x, 10.4, 1.95), "jaune", ch=0)
    m.cyl(2.3, 0.7, (0, 20.3, 0), "sombre", 18)
    ang = math.degrees(math.atan2(17, 14))
    with m.dans((0, 20.6, 0), (0, ang, 0)):  # -z = la direction de la flèche
        m.boite((3.4, 3.2, 4.6), (0, 1.8, 1.4), "orange", ch=0.35)
        m.boite((3.0, 2.2, 2.0), (0, 2.0, 4.4), "sombre", ch=0.3)
        with m.dans((2.7, 1.6, -0.6)):
            m.boite((2.2, 3.0, 3.0), (0, 0, 0), "blanc", ch=0.25)
            m.boite((1.7, 1.7, 0.2), (0, 0.35, -1.5), "vitre", ch=0.05)
            m.boite((0.2, 1.7, 2.0), (1.1, 0.35, -0.2), "vitre", ch=0.05)
        L = 21
        with m.dans((0, 2.4, -0.6), (10, 0, 0)):
            c = [(-0.9, -0.8), (0.9, -0.8), (0, 0.9)]
            g = lambda t: 1 - 0.5 * t
            for x, y in c:
                m.tube([(x, y, 0), (x * g(1), y * g(1), -L)], 0.2, "orange", 6)
            for k in range(10):
                t, u = k / 10, (k + 1) / 10
                for i in range(3):
                    a, b = c[i], c[(i + 1) % 3]
                    m.tube([(a[0] * g(t), a[1] * g(t), -L * t), (b[0] * g(u), b[1] * g(u), -L * u)], 0.09, "acier", 4)
            m.cyl(0.8, 0.9, (0, 0, -L - 0.2), "sombre", 12, "x")
            m.boite((0.5, 0.5, 0.5), (0, 1.0, -L), "NeonA")
        m.tube([(0, 5.8, -21.4), (0, -4.6, -21.4)], 0.09, "noir", 4)
        m.tube([(0, 3.4, 2), (0, 5.6, 0.6), (0, 6.6, -21)], 0.08, "noir", 4)
        m.boite((0.9, 1.3, 0.9), (0, -4.8, -21.4), "jaune", ch=0.2)
        m.tube([(0, -5.4, -21.4), (0, -6.4, -21.4), (0.6, -7, -21.4), (0, -7.5, -21.4), (-0.6, -7, -21.4)], 0.16, "acier", 5)
    return m


def passerelle():  # dans la même boîte que le coin de Roblox : 11 x 16 x 31, monte vers +z
    m = Modele("NavirePasserelle")
    pente = math.degrees(math.atan2(16, 31))
    L = math.hypot(16, 31)
    with m.dans(rot=(-pente, 0, 0)):
        m.boite((10.6, 0.5, L), (0, -0.28, 0), "pont", ch=0.1)
        for k in range(28):
            m.boite((9.6, 0.16, 0.24), (0, 0.04, -L / 2 + 0.8 + k * (L - 1.6) / 27), "acier", ch=0)
        for s in (-1, 1):
            m.boite((0.6, 1.4, L), (s * 5.35, -0.5, 0), "orange", ch=0.12)
            m.tube([(s * 5.3, 2.9, -L / 2 + 0.5), (s * 5.3, 2.9, L / 2)], 0.15, "blanc", 6)
            m.tube([(s * 5.3, 1.6, -L / 2 + 0.5), (s * 5.3, 1.6, L / 2)], 0.08, "blanc", 4)
            m.boite((0.16, 0.2, L - 2), (s * 5.72, -0.4, 0), "NeonA")
            for k in range(9):
                m.tube([(s * 5.3, 0, -L / 2 + 0.6 + k * (L - 1) / 8), (s * 5.3, 2.9, -L / 2 + 0.6 + k * (L - 1) / 8)], 0.12, "blanc", 5)
    # les béquilles
    for z, h in ((-2, 6), (6, 10.4), (13.5, 14.4)):
        for s in (-1, 1):
            m.boite((0.6, h, 0.6), (s * 4.7, -8 + h / 2, z), "sombre", ch=0.1)
        m.tube([(-4.7, -7.6, z), (4.7, -8 + h - 1, z)], 0.16, "acier", 5)
        m.tube([(4.7, -7.6, z), (-4.7, -8 + h - 1, z)], 0.16, "acier", 5)
    return m


def modeles():
    return [coque(), chateau(), mat(), grue(), passerelle()]
