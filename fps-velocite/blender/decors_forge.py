"""🌋 La Forge infernale : basalte, obsidienne gravée, fer noir et lave."""
from decors_outils import *

CLARTE = 2.3
PALETTE = {
    "basalte": ((104, 92, 92), 0.0, 0.85, 1.4, {"fissures": 0.7, "usure": 0.8, "salete": 0.4}),
    "basalte2": ((82, 72, 76), 0.0, 0.85, 1.4, {"fissures": 0.8, "usure": 0.8, "salete": 0.4}),
    "pierre": ((142, 120, 110), 0.0, 0.85, 1.0, {"briques": 0.8, "fissures": 0.4, "usure": 0.9, "salete": 0.6}),
    "dalle": ((130, 112, 104), 0.0, 0.85, 1.1, {"fissures": 0.6, "usure": 0.9, "salete": 0.6}),
    "obsidienne": ((58, 46, 68), 0.2, 0.18, 0.6, {"fissures": 0.6, "usure": 0.8, "salete": 0.1}),
    "fer": ((92, 86, 90), 0.75, 0.5, 0.9, {"usure": 1.0, "salete": 0.8}),
    "fer2": ((62, 58, 64), 0.7, 0.45, 0.8, {"usure": 1.0, "salete": 0.6}),
    "bronze": ((168, 108, 58), 0.8, 0.4, 0.7, {"usure": 1.0, "salete": 0.8}),
    "os": ((206, 180, 150), 0.0, 0.7, 0.9, {"fissures": 0.7, "usure": 0.7, "salete": 0.9}),
    "noir": ((22, 16, 18), 0.0, 0.9, 0.4, {}),
    "bois": ((104, 70, 48), 0.0, 0.8, 0.9, {"planches": 1, "usure": 0.8, "salete": 0.8}),
    "sol": ((96, 80, 78), 0.0, 0.9, 2.0, {"fissures": 1.0, "salete": 0.3}),
    "sol2": ((78, 66, 66), 0.0, 0.9, 2.0, {"fissures": 1.0, "salete": 0.3}),
}


def sol():
    """Lave durcie : des plaques irrégulières, avec du feu dans les fentes."""
    m = Modele("ForgeSol")
    al = random.Random(5)
    m.boite((32, 0.06, 32), (0, 0, 0), "noir", ch=0)
    n = 5
    P = {}
    for i in range(n + 1):
        for j in range(n + 1):
            bord = i in (0, n) or j in (0, n)
            P[i, j] = (-16 + 32 * i / n + (0 if bord else al.uniform(-1.9, 1.9)), -16 + 32 * j / n + (0 if bord else al.uniform(-1.9, 1.9)))
    for i in range(n):
        for j in range(n):
            q = [P[i, j], P[i + 1, j], P[i + 1, j + 1], P[i, j + 1]]
            cx, cz = sum(a for a, _ in q) / 4, sum(b for _, b in q) / 4
            q = [(cx + (a - cx) * 0.95, cz + (b - cz) * 0.95) for a, b in q]
            haut = [(a, 0.08, b) for a, b in q]
            bas = [(cx + (a - cx) * 1.04, 0.0, cz + (b - cz) * 1.04) for a, b in q]
            m.poser(haut + bas, [(3, 2, 1, 0)] + [((k + 1) % 4, (k + 1) % 4 + 4, k + 4, k) for k in range(4)], "sol" if (i + j) % 2 else "sol2")
    return m


def braises():
    """Les fentes de lave, posées sur le sol (32 x 32)."""
    m = Modele("ForgeBraises")
    al = random.Random(9)
    for k in range(7):
        x, z, a = al.uniform(-13, 13), al.uniform(-13, 13), al.uniform(0, 6.3)
        pts = []
        for i in range(7):
            pts.append((x, z))
            a += al.uniform(-0.8, 0.8)
            x, z = max(-15, min(15, x + 2.2 * math.cos(a))), max(-15, min(15, z + 2.2 * math.sin(a)))
        for i in range(6):
            (x0, z0), (x1, z1) = pts[i], pts[i + 1]
            l = math.hypot(x1 - x0, z1 - z0) or 1
            w0, w1 = 0.42 * math.sin(math.pi * i / 6) + 0.05, 0.42 * math.sin(math.pi * (i + 1) / 6) + 0.05
            nx, nz = -(z1 - z0) / l, (x1 - x0) / l
            m.poser([(x0 + nx * w0, 0, z0 + nz * w0), (x0 - nx * w0, 0, z0 - nz * w0), (x1 - nx * w1, 0, z1 - nz * w1), (x1 + nx * w1, 0, z1 + nz * w1), ((x0 + x1) / 2, 0.06, (z0 + z1) / 2)],
                    [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], "NeonA" if k % 3 else "NeonC")
    return m


def pave():
    m = Modele("ForgePaveSol")
    m.boite((32, 0.06, 32), (0, 0, 0), "noir", ch=0)
    for i in range(4):
        for j in range(8):
            m.boite((7.7, 0.1, 3.7), (-12 + i * 8 + (2 if j % 2 else -2) * (0 if i in (0, 3) else 1), 0.03, -14 + j * 4), "dalle" if (i + j) % 3 else "basalte", ch=0.06)
    return m


def colonne_hexa(m, x, z, r, h, mat, a=0.0, chapeau=True):
    m.tour([(r, 0), (r * 0.98, h - 0.35), (r * 0.86, h)], (x, 0, z), mat, 6, lisse=False, phase=a)


def orgue():  # une colonne de basalte pour un bloc de 7 x 20 x 7, posée
    m = Modele("ForgeOrgue")
    al = random.Random(3)
    colonne_hexa(m, 0, 0, 2.9, 20, "basalte", 0.2)
    for i in range(6):
        a = i * math.pi / 3 + 0.2
        colonne_hexa(m, 2.55 * math.cos(a), 2.55 * math.sin(a), 1.55, 20 * al.uniform(0.62, 0.97), "basalte2" if i % 2 else "basalte", 0.5)
    for i in range(3):
        a = i * 2.1 + 0.7
        m.tube([(3.05 * math.cos(a), 2 + i, 3.05 * math.sin(a)), (3.2 * math.cos(a + 0.12), 6 + i, 3.2 * math.sin(a + 0.12)), (3.0 * math.cos(a), 10 + i * 1.5, 3.0 * math.sin(a))], 0.13, "NeonA", 4)
    return m


def falaise():  # 24 x 80 x 22, posée ; face vers +z
    m = Modele("ForgeFalaise")
    al = random.Random(8)
    for j in range(3):
        for i in range(6):
            x = -10 + i * 4 + (2 if j % 2 else 0) - 1
            h = 80 * al.uniform(0.55, 0.8) if j == 2 else 80 * al.uniform(0.75, 0.9) if j == 1 else 80
            colonne_hexa(m, x, -6 + j * 4.4, 2.6, h, ("basalte", "basalte2")[(i + j) % 2], 0.5)
    m.boite((24, 70, 10), (0, 35, -7), "basalte2", ch=0)
    for i in range(5):  # veines de lave
        x, z = -9 + i * 4.4, 5.1
        y = al.uniform(4, 34)
        m.tube([(x + al.uniform(-0.8, 0.8), y + k * 3.4, z + 0.1 * (k % 2)) for k in range(5)], lambda t: 0.3 * math.sin(math.pi * min(1, max(0, t))) + 0.06, "NeonA", 4)
    return m


RUNES = [[[(0, 0), (0, 1)], [(0, 0.9), (0.5, 0.6), (0, 0.4)]], [[(0.1, 0), (0.1, 1)], [(0.5, 0), (0.5, 1)], [(0.1, 0.6), (0.5, 0.4)]], [[(0.3, 0), (0.3, 1)], [(0, 0.7), (0.3, 1), (0.6, 0.7)]],
         [[(0, 1), (0.5, 0.5), (0, 0)], [(0.5, 1), (0, 0.5), (0.5, 0)]], [[(0, 0), (0, 1), (0.5, 0.7), (0.5, 0.3), (0, 0)]], [[(0.3, 0), (0.3, 1)], [(0.3, 0.8), (0.6, 0.6)], [(0.3, 0.5), (0.6, 0.3)]],
         [[(0, 0), (0.3, 1), (0.6, 0)], [(0.3, 1), (0.3, 0.2)]]]


def dalle():  # stèle d'obsidienne : 40 x 18 x 3, centrée
    m = Modele("ForgeStele")
    al = random.Random(4)
    dessus = [(-20, 7.4), (-18.6, 9.0)] + [(-15 + i * 5, 9 - al.uniform(0, 1.3)) for i in range(7)] + [(18.8, 8.6), (20, 6.8)]
    m.prisme([(-20, -9), (20, -9)] + dessus[::-1], 2.4, (0, 0, 0), "obsidienne")
    m.boite((41.4, 2, 4.4), (0, -8.8, 0), "basalte", ch=0.4)
    for s in (-1, 1):
        for y in (-5, 0, 5):
            m.boite((1.6, 1.3, 3.2), (s * 19.6, y, 0), "bronze", ch=0.2)
        colonne_hexa(m, s * 14.4, 0, 1.5, 1, "basalte2")
        m.boite((2.4, 14, 2.4), (s * 14.4, -16.6, 0), "basalte2", ch=0.4)
    for cote in (0, 180):
        with m.dans(rot=(0, cote, 0)):
            m.boite((36, 0.9, 0.3), (0, -6.6, 1.28), "bronze", ch=0.08)
            for i in range(7):
                for t in RUNES[(i + (3 if cote else 0)) % 7]:
                    m.ruban([((x - 0.3) * 4.2 - 13.5 + i * 4.5, (y - 0.5) * 4.6 + (4.2 if i == 3 else 0.6)) for x, y in t], 0.36, 0.2, 1.24, "NeonB")
            m.ruban([(-17.6, -5.2), (17.6, -5.2)], 0.24, 0.2, 1.24, "NeonA")
            # crâne au centre
            with m.dans((0, -1.2, 1.3), ech=0.62):
                crane(m, petit=True)
    return m


def crane(m, petit=False):
    """Crâne de démon tourné vers +z : 10 de large sans les cornes, 9 de haut."""
    d = 2 if not petit else 1
    m.rocher((3.6, 3.3, 2.4), (0, 1.6, -0.4), "os", 1, detail=d, rugueux=0.08)
    m.rocher((2.4, 1.9, 1.7), (0, -1.4, 0.6), "os", 2, detail=d, rugueux=0.1)
    for s in (-1, 1):
        m.rocher((1.0, 0.8, 0.8), (s * 2.5, -0.4, 1.0), "os", 3, detail=1, rugueux=0.15)              # pommette
        m.boite((2.3, 0.55, 1.0), (s * 1.5, 1.7, 1.9), "os", rot=(0, s * 18, s * 20), ch=0.18)         # arcade
        m.rocher((1.0, 0.75, 0.5), (s * 1.45, 0.75, 1.72), "noir", 4, detail=1, rugueux=0.05, rot=(0, 0, s * 14))
        m.rocher((0.42, 0.32, 0.3), (s * 1.4, 0.75, 2.12), "NeonA", 5, detail=1, rugueux=0)
        m.coin((0.4, 0.9, 0.4), (s * 0.35, -0.55, 2.2), "noir", rot=(20, 0, s * 12))
        cote = [(s * 2.6, 3.2, -0.4), (s * 4.4, 4.0, -0.2), (s * 5.7, 5.4, 0.6), (s * 5.9, 7.2, 1.8), (s * 5.2, 8.8, 2.8)]
        m.tube(lisser(cote, n=3 if not petit else 2), lambda t: 0.95 * (1 - t) ** 0.8 + 0.06, "basalte2", 7 if not petit else 5)
        for k in range(4):                                                                              # dents
            x = s * (0.32 + k * 0.52)
            l = 1.3 if k == 2 else 0.75
            m.tour([(0.26, 0), (0.2, -l * 0.5), (0.03, -l)], (x, -2.5, 1.9 - k * 0.2), "os", 5, lisse=False)
    if not petit:  # mâchoire du bas
        m.tube(lisser([(-2.6, -1.4, -0.6), (-2.5, -3.8, 0.2), (-1.4, -4.7, 1.8), (0, -4.9, 2.3), (1.4, -4.7, 1.8), (2.5, -3.8, 0.2), (2.6, -1.4, -0.6)]), 0.55, "os", 6)
        for k in range(6):
            x = -1.5 + k * 0.6
            m.tour([(0.22, 0), (0.03, 0.8)], (x, -4.4, 2.1 - abs(x) * 0.35), "os", 5, lisse=False)
        m.rocher((1.7, 0.9, 1.0), (0, -3.4, 0.4), "NeonC", 6, detail=1, rugueux=0.1)


def grand_crane():
    m = Modele("ForgeCrane")
    with m.dans(ech=1.0):
        crane(m)
    return m


def fourneau():  # rayon 11, 36 de haut, gueule vers +z
    m = Modele("ForgeFourneau")
    m.tour([(11.6, 0), (11.6, 1.6), (11, 2.2), (10.6, 12), (10.2, 21), (10.8, 22), (8.4, 23.4)], (0, 0, 0), "pierre", 20, lisse=False)
    m.tour([(8, 23), (7.6, 30), (7.8, 34.4), (8.8, 35), (8.8, 36), (6.9, 36), (6.6, 34)], (0, 0, 0), "fer", 20, lisse=False)
    for y, r in ((4, 11.0), (12, 10.75), (20, 10.45), (26, 8.0), (31, 7.85)):
        m.tore(r, 0, (0, y, 0), "bronze", 20, carre=(0.7, 1.0))
        for i in range(10):
            a = i * 36 + 18
            with m.dans(rot=(0, a, 0)):
                m.rocher((0.34, 0.34, 0.34), (0, y, r + 0.35), "fer2", detail=0, rugueux=0)
    m.cyl(6.7, 0.5, (0, 35.4, 0), "NeonC", 20)
    # la gueule
    m.boite((9.6, 11, 3), (0, 5.5, 10), "fer2", ch=0.4)
    m.boite((6.4, 6.8, 0.6), (0, 4.6, 11.4), "NeonA", ch=0)
    for x in (-2, 0, 2):
        m.boite((0.5, 6.8, 0.6), (x, 4.6, 11.8), "fer2", ch=0.1)
    m.boite((8.6, 1.2, 1.4), (0, 0.9, 11.8), "bronze", ch=0.2)
    with m.dans((0, 11.6, 11.2), ech=0.72):
        crane(m, petit=True)
    for s in (-1, 1):
        m.tube(lisser([(s * 7.6, 0, 8.4), (s * 8.8, 8, 7.6), (s * 8.4, 17, 6.8), (s * 5.4, 25, 5.4)]), 0.8, "bronze", 8)
        m.ruban([(s * 7.4, 6), (s * 7.4, 18)], 0.4, 0.4, 7.9, "NeonA")
    return m


def wagonnet():  # 5 x 4.4 x 8
    m = Modele("ForgeWagonnet")
    for s in (-1, 1):
        m.boite((0.3, 2.8, 7.6), (s * 2.3, 2.7, 0), "fer", rot=(0, 0, -s * 5), ch=0.08)
        m.boite((4.6, 2.8, 0.3), (0, 2.7, s * 3.7), "fer", ch=0.08)
        for z in (-2.6, 0, 2.6):
            m.boite((0.3, 3.0, 0.5), (s * 2.52, 2.7, z), "bronze", rot=(0, 0, -s * 5), ch=0.06)
        for z in (-2.5, 2.5):
            m.cyl(0.95, 0.4, (s * 2.3, 0.95, z), "fer2", 14, "x")
            m.cyl(0.35, 0.6, (s * 2.4, 0.95, z), "bronze", 8, "x")
    m.boite((4.6, 0.5, 7.4), (0, 1.35, 0), "fer2", ch=0.08)
    m.boite((5.2, 0.4, 8.2), (0, 4.05, 0), "fer2", ch=0.1)
    for k in range(7):
        m.rocher((0.9, 0.7, 0.9), (-1.2 + (k % 3) * 1.2, 4.3 + (k % 2) * 0.25, -2.7 + k * 0.9), "NeonA" if k % 3 == 0 else "basalte2", k, detail=1, rugueux=0.4)
    return m


def torche():  # brasero : 6.5 de haut
    m = Modele("ForgeBrasero")
    m.tour([(1.3, 0), (1.3, 0.4), (0.6, 0.9), (0.45, 3.6), (0.7, 4.2)], (0, 0, 0), "fer2", 10, lisse=False)
    m.tour([(0.7, 4.2), (1.7, 5.1), (1.9, 5.9), (1.65, 5.9), (1.4, 5.3)], (0, 0, 0), "bronze", 12, lisse=False)
    for i in range(4):
        with m.dans(rot=(0, i * 90, 0)):
            m.tube(lisser([(0, 0.2, 1.4), (0, 2.6, 0.9), (0, 4.4, 1.7), (0, 6.4, 2.3), (0, 7.2, 1.9)]), lambda t: 0.2 * (1 - t * 0.75), "fer2", 5)
    m.rocher((1.2, 0.55, 1.2), (0, 5.8, 0), "NeonC", 2, detail=1, rugueux=0.35)
    return m


def epee():  # plantée dans le sol : 26 de haut ; le bloc de collision fait 1.6 x 17 x 5
    m = Modele("ForgeEpee")
    m.poser([(0, 0, -2.3), (0.55, 0, 0), (0, 0, 2.3), (-0.55, 0, 0), (0, 16.6, -2.7), (0.75, 16.6, 0), (0, 16.6, 2.7), (-0.75, 16.6, 0)],
            [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0), (4, 7, 6, 5), (0, 1, 2, 3)], "obsidienne")
    for s in (-1, 1):
        with m.dans((s * 0.62, 0, 0), (0, s * 90, 0)):
            m.ruban([(0, 1), (0, 15.4)], 0.5, 0.36, 0, "NeonA")
            for k in range(4):
                for t in RUNES[k]:
                    m.ruban([((x - 0.3) * 1.5 + (1.3 if k % 2 else -1.3), y * 1.7 + 2.4 + k * 3) for x, y in t], 0.16, 0.5, -0.1, "NeonB")
    m.tube(lisser([(0, 19.2, -6.4), (0, 18.0, -4.6), (0, 17.2, -2), (0, 17.0, 0), (0, 17.2, 2), (0, 18.0, 4.6), (0, 19.2, 6.4)]), lambda t: 1.0 - 1.5 * abs(t - 0.5), "bronze", 7)
    with m.dans((0.9, 17.6, 0), (0, 90, 0), 0.34):
        crane(m, petit=True)
    with m.dans((-0.9, 17.6, 0), (0, -90, 0), 0.34):
        crane(m, petit=True)
    m.tour([(0.7, 17.6), (0.6, 23.6)], (0, 0, 0), "fer2", 9, lisse=False)
    for k in range(6):
        m.tore(0.7, 0, (0, 18.6 + k * 0.85, 0), "bronze", 9, carre=(0.2, 0.24))
    m.rocher((1.3, 1.3, 1.3), (0, 24.7, 0), "NeonA", 3, detail=1, rugueux=0.1)
    for i in range(4):
        with m.dans((0, 24.7, 0), (0, i * 90 + 45, 0)):
            m.tube([(0, -1.4, 0.7), (0, 0, 1.6), (0, 1.5, 0.6)], 0.24, "bronze", 5)
    m.rocher((3.2, 1.1, 3.4), (0, 0.1, 0), "basalte2", 7, detail=1, rugueux=0.4, plat=0.6)
    return m


def enclume():  # posée ; table à y = 8, de x = -7.5 à 6.5, pointe jusqu'à 12.5
    m = Modele("ForgeEnclume")
    m.boite((9.4, 1.6, 6.4), (0, 0.8, 0), "fer2", ch=0.3)
    with m.dans(rot=(0, 0, 0)):
        m.prisme([(-4, 1.6), (4, 1.6), (2.4, 3.2), (2.4, 4.0), (6, 5.2), (-6, 5.2), (-2.6, 4.0), (-2.6, 3.2)], 4.2, (0, 0, 0), "fer")
    m.boite((14, 2.9, 6), (-0.5, 6.5, 0), "fer2", ch=0.35)
    m.tour([(2.4, 0), (1.9, 3), (0.9, 5.6), (0.15, 6.8)], (6.4, 6.9, 0), "fer2", 12, "x", lisse=False)
    m.boite((14.2, 0.7, 6.3), (-0.5, 5.4, 0), "bronze", ch=0.15)
    for s in (0, 180):
        with m.dans((0, 0, 0), (0, s, 0)):
            for i in range(5):
                for t in RUNES[i]:
                    m.ruban([((x - 0.3) * 1.6 - 5 + i * 2.4, y * 1.5 + 5.95) for x, y in t], 0.18, 0.16, 3.02, "NeonA")
            m.tube([(-3.6, 1.2, 3.3), (3.6, 1.2, 3.3)], 0.25, "bronze", 5)
    m.prisme([(-7, -0.6), (3.4, -0.6), (5.4, 0), (3.4, 0.6), (-7, 0.6)], 0.24, (0, 8.1, 0), "NeonC", rot=(90, 0, 0))  # la lame qu'on forge
    m.boite((0.7, 0.4, 2.6), (-4.6, 8.15, 0), "bronze", ch=0.1)
    return m


def marteau():  # suspendu, tête centrée en y = 0 (20 x 11 x 11), manche vers le haut
    m = Modele("ForgeMarteau")
    m.boite((14, 9, 9), (0, 0, 0), "fer", ch=1.0)
    for s in (-1, 1):
        m.boite((4, 11, 11), (s * 8, 0, 0), "fer2", ch=0.8)
        m.boite((1.0, 11.8, 11.8), (s * 6.2, 0, 0), "bronze", ch=0.3)
        for y in (-3.4, 3.4):
            for z in (-3.4, 3.4):
                m.tour([(0.9, 0), (0.1, 1.6)], (s * 9.9, y, z), "bronze", 6, "x", rot=(0, 0 if s > 0 else 180, 0), lisse=False)
        with m.dans((0, 0, 0), (0, 0 if s > 0 else 180, 0)):
            with m.dans((0, -0.3, 4.3), ech=0.8):
                crane(m, petit=True)
            for i in (-1, 1):
                for t in RUNES[2 + i]:
                    m.ruban([((x - 0.3) * 3 + i * 4.6, (y - 0.5) * 4) for x, y in t], 0.36, 0.3, 4.6, "NeonB")
    m.tour([(2.0, 4), (2.0, 5.6), (1.4, 6.4), (1.4, 36)], (0, 0, 0), "bois", 10, lisse=False)
    for k in range(7):
        m.tore(1.5, 0, (0, 8 + k * 4, 0), "bronze", 10, carre=(0.5, 0.7))
    return m


def foyer():  # four : 10 x 9 x 12, gueule vers -x, cheminée 16 de haut ; posé
    m = Modele("ForgeFoyer")
    m.boite((9.6, 9, 11.6), (0, 4.5, 0), "pierre", ch=0.3)
    m.boite((10.6, 1.1, 12.6), (0, 9.0, 0), "bronze", ch=0.25)
    m.boite((10.4, 1.2, 12.4), (0, 0.6, 0), "basalte", ch=0.25)
    m.tour([(4.2, 9), (3.4, 11), (3.1, 22), (3.8, 23), (3.8, 25), (2.8, 25), (2.7, 23.6)], (2, 0, 0), "pierre", 10, lisse=False)
    m.cyl(2.8, 0.4, (2, 24.4, 0), "NeonC", 10)
    for y in (13, 18):
        m.tore(3.3, 0, (2, y, 0), "bronze", 10, carre=(0.5, 0.7))
    with m.dans((-4.9, 0, 0), (0, -90, 0)):
        m.prisme([(-3.6, 1.2), (3.6, 1.2), (3.6, 4.4), (2.4, 6.4), (0, 7.2), (-2.4, 6.4), (-3.6, 4.4)], 0.7, (0, 0, 0.1), "fer2")
        m.prisme([(-2.8, 1.4), (2.8, 1.4), (2.8, 4.2), (1.8, 5.6), (0, 6.3), (-1.8, 5.6), (-2.8, 4.2)], 0.3, (0, 0, 0.5), "NeonA")
        for x in (-1.6, 0, 1.6):
            m.boite((0.3, 5, 0.3), (x, 3.6, 0.75), "fer2", ch=0.05)
        with m.dans((0, 8.4, 0.2), ech=0.42):
            crane(m, petit=True)
    return m


def anneau():  # morceau d'anneau : 20 x 12 x 17.2, le dessus à y = 6
    m = Modele("ForgeAnneau")
    m.boite((19.6, 11.4, 17), (0, -0.4, 0), "basalte", ch=0.4)
    for i in range(3):
        for j in range(3):
            m.boite((6.3, 0.5, 5.5), (-6.6 + i * 6.6, 5.76, -5.7 + j * 5.7), "dalle" if (i + j) % 2 else "basalte2", ch=0.12)
    for s in (-1, 1):
        for k in range(4):
            colonne_hexa_l(m, s * 9.0, -6.4 + k * 4.3, 1.7, -6, 11.4 - (k * 7 % 3), "basalte2" if k % 2 else "basalte")
        m.boite((0.36, 0.3, 17), (s * 9.7, 6.0, 0), "NeonA")
        m.tube([(s * 10.4, -4, -3), (s * 10.6, 0, -2.4), (s * 10.4, 3, -3.2)], 0.2, "NeonA", 4)
    return m


def colonne_hexa_l(m, x, z, r, y, h, mat):
    m.tour([(r, 0), (r * 0.97, h - 0.3), (r * 0.85, h)], (x, y, z), mat, 6, lisse=False, phase=0.5)


def pont():  # 28 x 1.6 x 9, le dessus à y = 0
    m = Modele("ForgePont")
    for k in range(9):
        m.boite((2.98, 0.9, 8.6), (-12.45 + k * 3.11, -0.46, 0), "dalle" if k % 2 else "basalte", ch=0.12)
    for s in (-1, 1):
        m.boite((28, 1.3, 0.8), (0, -0.55, s * 4.3), "fer2", ch=0.15)
        m.boite((27, 0.24, 0.2), (0, -0.4, s * 4.75), "NeonA")
        for k in range(5):
            m.boite((1.0, 1.9, 1.2), (-12 + k * 6, -0.5, s * 4.3), "bronze", ch=0.15)
    m.boite((26, 1.0, 2), (0, -1.6, 0), "fer2", ch=0.2)
    return m


def galerie():  # 22 x 3 x 28, le dessus à y = 0 ; bord intérieur vers -x
    m = Modele("ForgeGalerie")
    m.boite((21.4, 2.4, 27.6), (0, -1.7, 0), "pierre", ch=0.2)
    for i in range(3):
        for j in range(4):
            m.boite((6.9, 0.5, 6.7), (-7.2 + i * 7.2, -0.26, -10.35 + j * 6.9), "dalle" if (i + j) % 2 else "basalte", ch=0.1)
    m.boite((1.2, 1.7, 28), (-10.9, -0.7, 0), "bronze", ch=0.2)
    m.boite((0.2, 0.4, 27), (-11.55, -0.7, 0), "NeonA")
    for z in (-9, 9):
        m.boite((3, 21, 3), (-8, -13.4, z), "basalte2", ch=0.4)
        m.coin((3, 6, 5), (-8, -5.8, z * 0.62), "basalte", rot=(180, 0 if z < 0 else 180, 0))
    return m


def autel():  # trois marches : rayons 30, 22, 15 ; hauteurs 0, 2.4, 4.8 (le sol est à -9)
    m = Modele("ForgeAutel")
    m.tour([(30.4, -9), (30.4, -7), (29.4, -6), (29.4, -1.4), (30, -0.8), (30, -0.2), (29.6, 0), (20, 0)], (0, 0, 0), "basalte", 36, lisse=False)
    m.tour([(22, 0), (22, 1.9), (21.5, 2.4), (14, 2.4)], (0, 0, 0), "pierre", 32, lisse=False)
    m.tour([(15, 2.4), (15, 4.3), (14.5, 4.8), (2, 4.8)], (0, 0, 0), "basalte2", 28, lisse=False)
    m.tore(29.0, 0, (0, 0.06, 0), "NeonA", 36, carre=(0.5, 0.14))
    m.tore(21.0, 0, (0, 2.46, 0), "NeonB", 32, carre=(0.36, 0.14))
    m.tore(17.0, 0, (0, 2.46, 0), "NeonB", 32, carre=(0.3, 0.14))
    m.tore(14.0, 0, (0, 4.86, 0), "NeonB", 32, carre=(0.4, 0.14))
    for i in range(5):  # l'étoile rituelle
        a, b = math.radians(72 * i), math.radians(72 * (i + 2))
        m.tube([(math.cos(a) * 13.8, 4.84, math.sin(a) * 13.8), (math.cos(b) * 13.8, 4.84, math.sin(b) * 13.8)], 0.16, "NeonB", 4)
    for i in range(14):
        with m.dans((0, 2.44, 0), (0, i * 360 / 14, 0)):
            with m.dans((0, 0, 19), (-90, 0, 0)):
                for t in RUNES[i % 7]:
                    m.ruban([((x - 0.3) * 2.4, (y - 0.5) * 2.6) for x, y in t], 0.26, 0.12, 0, "NeonA")
    for i in range(12):
        with m.dans(rot=(0, i * 30, 0)):
            m.boite((3.2, 6.6, 1.6), (0, -4, 29.6), "bronze" if i % 3 == 0 else "basalte2", ch=0.3)
            if i % 3 != 0:
                m.boite((0.6, 4, 0.2), (0, -4, 30.46), "NeonA")
    return m


def disque():  # l'arène des lames : rayon 27 h 5, puis rayon 12 h 3 ; posé
    m = Modele("ForgeDisque")
    m.tour([(27.4, 0), (27.4, 1.4), (26.8, 2), (26.8, 4.2), (27, 4.6), (26.6, 5), (10, 5)], (0, 0, 0), "pierre", 36, lisse=False)
    m.tour([(12.2, 5), (12.2, 5.8), (11.8, 6.2), (11.8, 7.6), (11.4, 8), (1, 8)], (0, 0, 0), "basalte2", 24, lisse=False)
    m.tore(26.0, 0, (0, 5.06, 0), "NeonA", 36, carre=(0.46, 0.14))
    m.tore(17.0, 0, (0, 5.06, 0), "NeonB", 30, carre=(0.36, 0.14))
    m.tore(10.8, 0, (0, 8.06, 0), "NeonB", 24, carre=(0.36, 0.14))
    for i in range(12):
        with m.dans(rot=(0, i * 30 + 15, 0)):
            m.boite((2.4, 4.6, 1.4), (0, 2.4, 26.9), "basalte", ch=0.3)
            with m.dans((0, 5.04, 21.4), (-90, 0, 0)):
                for t in RUNES[i % 7]:
                    m.ruban([((x - 0.3) * 2.6, (y - 0.5) * 3) for x, y in t], 0.26, 0.12, 0, "NeonA")
    return m


def mur():  # paroi de pierre 20 x 10 (plaquée sur z = 0, vers +z)
    m = Modele("ForgeMur")
    m.boite((20, 10, 0.6), (0, 5, -0.1), "pierre", ch=0)
    for s in (-1, 0, 1):
        m.boite((1.8, 10, 1.4), (s * 9.1, 5, 0.3), "basalte2", ch=0.3)
        m.boite((2.3, 1.2, 1.8), (s * 8.85, 8.9, 0.4), "bronze", ch=0.2)
    m.boite((20, 1.1, 1.3), (0, 9.7, 0.3), "basalte", ch=0.25)
    m.boite((20, 1.0, 1.4), (0, 0.5, 0.3), "basalte", ch=0.25)
    for x in (-4.6, 4.6):
        m.prisme([(-2.4, 1.6), (2.4, 1.6), (2.4, 5.6), (0, 8), (-2.4, 5.6)], 0.3, (x, 0, 0.3), "fer2")
        m.prisme([(-1.8, 2), (1.8, 2), (1.8, 5.3), (0, 7.1), (-1.8, 5.3)], 0.2, (x, 0, 0.46), "NeonA")
        for k in (-1, 0, 1):
            m.boite((0.24, 5.4, 0.24), (x + k * 0.9, 4.6, 0.64), "fer2", ch=0)
        m.boite((3.8, 0.24, 0.24), (x, 4.2, 0.68), "fer2", ch=0)
    return m


def rampe():
    m = Modele("ForgeRampe")
    escalier(m, ("dalle", "basalte"), "basalte2", "NeonA", None, 16)
    return m


def chaine():  # 6 maillons, 10 de long le long de z, centrée
    m = Modele("ForgeChaine")
    for i in range(6):
        with m.dans((0, 0, -4.17 + i * 1.667), (0, 0, 90 * (i % 2))):
            pts = [(0.62 * math.sin(a), 0, 1.22 * math.cos(a)) for a in [k * math.pi / 5 for k in range(10)]]
            m.tube(pts, 0.24, "fer2" if i % 2 else "fer", 5, True)
    return m


def stalactite():  # accrochée en y = 0, descend jusqu'à -30
    m = Modele("ForgeStalactite")
    al = random.Random(2)
    for x, z, r, l in ((0, 0, 4, 30), (3.4, 1.6, 2.4, 17), (-3, 2, 2.6, 20), (-1, -3.4, 2.4, 14), (2.6, -2.6, 1.8, 11)):
        m.tour([(r * 1.2, 0), (r, -l * 0.12), (r * 0.62, -l * 0.4), (r * 0.3, -l * 0.72), (0.06, -l)][::-1], (x, 0, z), "basalte" if l > 15 else "basalte2", 8, lisse=False, phase=al.uniform(0, 1))
    m.tube([(1.6, -9, 1.4), (1.2, -14, 1.0), (0.7, -19, 0.7), (0.3, -24, 0.3)], lambda t: 0.3 * (1 - t) + 0.05, "NeonA", 4)
    return m


def muret():  # 10 x 3.4 x 3, posé
    m = Modele("ForgeMuret")
    for k in range(3):
        m.boite((3.2, 3.2 - (k % 2) * 0.3, 2.8), (-3.35 + k * 3.35, 1.6 - (k % 2) * 0.1, 0), "pierre" if k % 2 else "basalte", ch=0.2)
    m.boite((10.2, 0.6, 3.1), (0, 3.1, 0), "fer2", ch=0.12)
    for s in (0, 180):
        with m.dans(rot=(0, s, 0)):
            m.boite((8.6, 0.24, 0.16), (0, 2.5, 1.46), "NeonA")
            for x in (-3.35, 0, 3.35):
                m.boite((1.1, 1.1, 0.3), (x, 1.3, 1.42), "bronze", rot=(0, 0, 45), ch=0.08)
    return m


def modeles():
    return [sol(), braises(), pave(), orgue(), falaise(), dalle(), grand_crane(), fourneau(), wagonnet(), torche(), epee(), enclume(), marteau(), foyer(), anneau(), pont(),
            galerie(), autel(), disque(), mur(), rampe(), chaine(), stalactite(), muret()]
