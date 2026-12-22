"""🛰️ Station orbitale : coques blanches, feuille d'or, panneaux solaires et roche lunaire."""
from decors_outils import *

CLARTE = 1.0
PALETTE = {
    "blanc": ((226, 230, 238), 0.1, 0.42, 0.3, {"panneaux": 0.7, "usure": 0.5, "salete": 0.45}),
    "gris": ((158, 166, 182), 0.4, 0.42, 0.4, {"panneaux": 0.6, "usure": 0.8, "salete": 0.5}),
    "acier": ((118, 126, 144), 0.7, 0.36, 0.4, {"usure": 1.0, "salete": 0.5}),
    "sombre": ((62, 67, 82), 0.5, 0.45, 0.4, {"usure": 0.9, "salete": 0.4}),
    "noir": ((24, 26, 34), 0.3, 0.4, 0.3, {}),
    "or": ((232, 178, 84), 0.85, 0.32, 1.2, {"usure": 0.6, "salete": 0.3}),
    "orange": ((236, 122, 42), 0.1, 0.45, 0.5, {"usure": 1.0, "salete": 0.5}),
    "bleu": ((58, 112, 178), 0.2, 0.45, 0.5, {"usure": 1.0, "salete": 0.5}),
    "jaune": ((240, 192, 60), 0.1, 0.5, 0.5, {"usure": 1.0, "salete": 0.5}),
    "solaire": ((26, 48, 120), 0.5, 0.16, 0.3, {"usure": 0.2, "salete": 0.1}),
    "roche": ((138, 124, 118), 0.0, 0.9, 1.8, {"fissures": 0.5, "salete": 0.4}),
    "roche2": ((104, 94, 96), 0.0, 0.9, 1.8, {"fissures": 0.5, "salete": 0.4}),
    "sol": ((136, 144, 160), 0.4, 0.42, 0.7, {"usure": 0.7, "salete": 0.4}),
    "sol2": ((112, 120, 138), 0.4, 0.45, 0.7, {"usure": 0.7, "salete": 0.4}),
}


def sol():
    m = Modele("OrbiteSol")
    m.boite((32, 0.06, 32), (0, 0, 0), "noir", ch=0)
    for i in range(4):
        for j in range(4):
            x, z = -12 + i * 8, -12 + j * 8
            m.boite((7.7, 0.1, 7.7), (x, 0.03, z), "sol" if (i + j) % 2 else "sol2", ch=0.06)
            for a in (-3.2, 3.2):
                for b in (-3.2, 3.2):
                    m.boite((0.4, 0.1, 0.4), (x + a, 0.06, z + b), "acier", ch=0.05)
            if (i * 3 + j) % 5 == 0:
                for k in range(7):
                    m.boite((5, 0.1, 0.3), (x, 0.055, z - 1.8 + k * 0.6), "noir", ch=0)
            elif (i + j * 2) % 5 == 1:
                m.boite((4.6, 0.1, 4.6), (x, 0.06, z), "sol", ch=0.08)
    return m


def module():  # 37 x 7 x 31 : la coque sous un module, dessus à y = 0 ; moteurs en dessous
    m = Modele("OrbiteModule")
    m.boite((36, 1.4, 30), (0, -0.75, 0), "acier", ch=0.3)
    m.boite((37, 4.6, 31), (0, -4.4, 0), "blanc", ch=1.4)
    m.boite((26, 5, 21), (0, -8.6, 0), "sombre", ch=1.2)
    for a, l, p in ((0, 37, 15.5), (180, 37, 15.5), (90, 31, 18.5), (270, 31, 18.5)):
        with m.dans(rot=(0, a, 0)):
            m.boite((l - 1.5, 0.3, 0.2), (0, -1.75, p + 0.02), "NeonA")
            n = int(l / 7)
            for k in range(n):
                x = (k - (n - 1) / 2) * 7
                m.tour([(1.3, 0), (1.3, 0.3), (0.95, 0.36), (0.95, 0.2)], (x, -4.4, p - 0.05), "acier", 14, "z", lisse=False)
                m.cyl(0.95, 0.12, (x, -4.4, p + 0.2), "NeonC", 14, "z")
            for k in range(n + 1):
                m.boite((0.8, 4.9, 0.7), ((k - n / 2) * 7, -4.4, p), "gris", ch=0.15)
    for x in (-8, 0, 8):
        m.tour([(1.2, -10.8), (2.0, -12), (2.5, -15.4), (2.2, -15.4), (1.6, -12.6)][::-1], (x, 0, 0), "or", 16, lisse=False)
        m.cyl(1.9, 0.2, (x, -14.9, 0), "NeonB", 14)
        for z in (-7, 7):
            m.rocher((1.7, 1.7, 1.7), (x, -10.8, z), "or", int(x + z) + 40, detail=1, rugueux=0.1)
    for s in (-1, 1):  # repères au sol
        for k in range(8):
            m.boite((1.3, 0.06, 1.2), (s * 17, 0.0, -11.4 + k * 3.2), "jaune", rot=(0, 40, 0), ch=0)
    return m


def toit():  # au-dessus d'un module : 36 x 16 x 31, posé en y = 0
    m = Modele("OrbiteToit")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((2, 14, 2), (sx * 16, 7, sz * 13), "blanc", ch=0.3)
            m.boite((2.6, 1.2, 2.6), (sx * 16, 0.6, sz * 13), "acier", ch=0.2)
            m.boite((2.6, 1.0, 2.6), (sx * 16, 11, sz * 13), "gris", ch=0.2)
            m.boite((0.3, 8, 0.2), (sx * 16, 6, sz * 13 - sz * 1.02), "NeonA")
            m.coin((1.0, 4, 4), (sx * 16, 12, sz * 13 - sz * 3), "gris", rot=(180, 0 if sz < 0 else 180, 0))
    m.boite((36.4, 1.6, 21), (0, 14.8, 4.5), "blanc", ch=0.5)
    m.boite((30, 0.6, 16), (0, 15.8, 4.5), "gris", ch=0.2)
    for z in (-2, 6):
        m.boite((24, 0.24, 1.0), (0, 13.94, z), "NeonC")
    for z in (-6.1, 15.1):
        m.boite((35, 0.3, 0.2), (0, 14.8, z), "NeonA")
    for x in (-12, -4, 4, 12):
        m.boite((0.8, 0.8, 20), (x, 13.8, 4.5), "acier", ch=0.12)
    m.boite((26, 8, 0.3), (0, 4.5, 14), "Verre", ch=0)
    for y in (0.5, 8.6):
        m.boite((26.6, 0.8, 1.0), (0, y, 14), "gris", ch=0.12)
    for k in range(5):
        m.boite((0.5, 8, 0.8), (-13 + k * 6.5, 4.5, 14), "gris", ch=0.1)
    with m.dans((9, 16, 8), (0, 30, 0), 1.0):
        parabole(m)
    return m


def parabole(m):
    m.tour([(1.1, 0), (1.1, 0.6), (0.5, 0.9), (0.4, 2.6)], (0, 0, 0), "acier", 12, lisse=False)
    with m.dans((0, 3.2, 0), (-50, 0, 0)):
        m.tour([(0.4, -0.6), (2.0, -0.1), (3.2, 0.9), (3.3, 1.0), (3.1, 1.0), (1.9, 0.15), (0.3, -0.2)], (0, 0, 0), "blanc", 20, "z")
        for a in range(3):
            m.tube([(3.0 * math.cos(a * 2.09), 3.0 * math.sin(a * 2.09), 1), (0, 0, 2.7)], 0.07, "acier", 4)
        m.rocher((0.3, 0.3, 0.3), (0, 0, 2.7), "NeonB", detail=1, rugueux=0)


def aile():  # 34 x 16 x 1.6, centrée
    m = Modele("OrbiteAile")
    m.boite((33, 15, 0.7), (0, 0, 0), "sombre", ch=0)
    for i in range(8):
        for j in range(4):
            for s in (-1, 1):
                m.boite((3.8, 3.35, 0.14), (-14.4 + i * 4.115, -5.55 + j * 3.7, s * 0.42), "solaire", ch=0.03)
    for y in (-7.7, 7.7):
        m.boite((34.6, 1.0, 2.0), (0, y, 0), "or", ch=0.2)
        m.boite((33, 0.2, 2.2), (0, y - math.copysign(0.75, y), 0), "NeonB")
    for x in (-17, 0, 17):
        m.boite((1.0, 16.2, 1.8), (x, 0, 0), "or", ch=0.2)
    for x in (-17, 17):
        m.cyl(0.4, 0.5, (x, 8.6, 0), "acier", 10)
        m.rocher((0.42, 0.42, 0.42), (x, 9.0, 0), "NeonA", detail=1, rugueux=0)
        m.boite((2.2, 1.6, 2.6), (x, -5, 0), "blanc", ch=0.25)
    for s in (-1, 1):
        m.tube([(-16.4, -7, s * 0.8), (0, 7, s * 0.8)], 0.09, "acier", 4)
        m.tube([(0, 7, s * 0.8), (16.4, -7, s * 0.8)], 0.09, "acier", 4)
    return m


def caisse():  # 5 x 4 x 4, posée
    m = Modele("OrbiteCaisse")
    m.boite((4.6, 3.7, 3.7), (0, 2, 0), "blanc", ch=0.3)
    for x in (-2.1, 2.1):
        m.boite((0.7, 4.1, 4.1), (x, 2.03, 0), "sombre", ch=0.2)
    m.boite((1.6, 4.05, 4.0), (0, 2.02, 0), "orange", ch=0.2)
    for a in (0, 180):
        with m.dans(rot=(0, a, 0)):
            m.boite((3.4, 0.24, 0.12), (0, 3.2, 1.98), "NeonA")
            m.boite((1.1, 1.1, 0.24), (0, 1.8, 2.02), "sombre", ch=0.08)
            m.cyl(0.3, 0.2, (0, 1.8, 2.16), "acier", 10, "z")
        m.tube([(-0.9, 4.0, 0), (-0.9, 4.4, 0), (0.9, 4.4, 0), (0.9, 4.0, 0)], 0.1, "acier", 5)
    return m


def conteneur(coul):  # 8 x 8.2 x 18, posé
    m = Modele("OrbiteConteneur" + ("A" if coul == "orange" else "B"))
    m.boite((7.6, 7.6, 17.4), (0, 4.05, 0), coul, ch=0.1)
    for z in (-8.7, 0, 8.7):
        for (l, h, x, y) in ((8.3, 0.7, 0, 0.35), (8.3, 0.7, 0, 7.85), (0.7, 8.2, -3.85, 4.1), (0.7, 8.2, 3.85, 4.1)):
            m.boite((l, h, 0.8), (x, y, z), "sombre", ch=0.12)
    for s in (0, 180):
        with m.dans(rot=(0, s, 0)):
            for k in range(14):
                z = -7.7 + k * 1.18
                m.boite((0.24, 6.2, 0.55), (3.86, 4.1, z), coul, ch=0.08)
            m.boite((0.1, 1.5, 4.4), (4.02, 5.6, 4.2), "blanc", ch=0)
            for k in range(3):
                m.boite((0.12, 1.0, 0.4), (4.06, 5.6, 2.9 + k * 1.1), "sombre", rot=(25, 0, 0), ch=0)
            for x in (-1.9, 1.9):
                m.boite((3.4, 6.4, 0.2), (x, 4.1, 8.86), coul, ch=0.06)
                m.tube([(x * 0.55, 1, 9.08), (x * 0.55, 7.2, 9.08)], 0.1, "acier", 5)
            m.boite((0.2, 0.24, 15.6), (4.1, 7.25, 0), "NeonC")
    return m


def hangar():  # 44.6 x 20 x 46.6, posé, ouvert vers ±z
    m = Modele("OrbiteHangar")
    for sx in (-1, 1):
        m.boite((1.6, 18, 46), (sx * 21, 9, 0), "blanc", ch=0.2)
        for q in range(-2, 3):
            m.boite((3.0, 18, 1.5), (sx * 21, 9, q * 11), "gris", ch=0.3)
            m.coin((1.4, 5, 5), (sx * 18.0, 15.5, q * 11), "gris", rot=(180, 90 * sx, 0))
        for y in (3, 15):
            for f in (-1, 1):
                m.boite((0.2, 0.36, 44), (sx * 21 + f * 1.0, y, 0), "NeonA")
        for q in (-1.5, -0.5, 0.5, 1.5):
            with m.dans((sx * 20.1, 8.6, q * 11), (0, -90 * sx, 0)):
                m.plaque(7.6, 6.4, (0, 0, 0), "gris", "acier", ep=0.3)
                if q in (-0.5, 1.5):
                    m.grille(4.4, 3.4, (0, 0, 0.3), "acier", "acier", 6)
                else:
                    m.boite((4.6, 2.6, 0.2), (0, 0.6, 0.24), "noir", ch=0.05)
                    for k in range(3):
                        m.boite((3.6 - k, 0.24, 0.1), (-0.4 * k, 1.3 - k * 0.7, 0.38), "NeonC")
            with m.dans((sx * 21.9, 8.6, q * 11), (0, 90 * sx, 0)):
                m.plaque(8.4, 9, (0, 0, 0), "gris" if q > 0 else "blanc", "acier", ep=0.3)
    m.boite((44, 1.7, 46), (0, 18.9, 0), "gris", ch=0.3)
    for i in range(4):
        for j in range(4):
            m.boite((10.6, 0.3, 11.1), (-16.4 + i * 10.9, 19.86, -17.1 + j * 11.4), "blanc" if (i + j) % 2 else "gris", ch=0.1)
    for z in (-23.1, 23.1):
        m.boite((45, 2.4, 1.0), (0, 18.6, z), "orange", ch=0.25)
        m.boite((40, 0.36, 0.2), (0, 18.6, z + math.copysign(0.55, z)), "NeonA")
    for q in (-1, 0, 1):
        m.boite((30, 0.24, 1.2), (0, 17.9, q * 14), "NeonC")
        m.boite((40, 0.9, 1.0), (0, 17.7, q * 14 + 5), "acier", ch=0.12)
    return m


def navette():  # avant vers -z ; 22 x 8 x 26 ; posée (y = 0 : les patins)
    m = Modele("OrbiteNavette")
    m.tour([(0.5, -14.6), (1.6, -13.2), (2.9, -10), (3.5, -6), (3.6, 6), (3.2, 8.6), (2.6, 9.4)], (0, 3.6, 0), "blanc", 18, "z")
    m.tour([(3.66, -5.2), (3.66, -4.2)], (0, 3.6, 0), "orange", 18, "z")
    m.tour([(3.7, 4.2), (3.7, 5.4)], (0, 3.6, 0), "bleu", 18, "z")
    with m.dans((0, 5.6, -8.6), (14, 0, 0)):
        m.rocher((1.9, 1.3, 3.0), (0, 0, 0), "noir", 3, detail=2, rugueux=0)
    m.prisme([(-3, -2.5), (-11, 3.4), (-11, 6.8), (-3, 6.4), (3, 6.4), (11, 6.8), (11, 3.4), (3, -2.5)], 0.7, (0, 2.6, 1), "gris", rot=(90, 0, 0))
    m.boite((22, 0.24, 0.4), (0, 2.6, 7.9), "NeonA")
    for s in (-1, 1):
        m.boite((0.5, 3.4, 3.4), (s * 10.8, 3.9, 5.8), "orange", rot=(-14, 0, 0), ch=0.12)
        m.tour([(1.3, -2.6), (1.7, 0), (1.6, 3), (1.2, 4.6)], (s * 5.4, 3.0, 4.6), "gris", 14, "z", lisse=False)
        m.cyl(1.0, 0.2, (s * 5.4, 3.0, 9.25), "NeonB", 14, "z")
        m.boite((0.5, 0.4, 9), (s * 2.2, 0.2, -1), "sombre", ch=0.08)
        for z in (-3.6, 2):
            m.boite((0.4, 1.6, 0.5), (s * 2.2, 0.9, z), "acier", ch=0.05)
        for k in range(3):
            with m.dans((0, 3.6, -1.6 + k * 2.2), (0, 0, s * 62)):
                m.cyl(0.55, 0.2, (0, 3.62, 0), "NeonC", 10)
    m.boite((0.5, 4.4, 4), (0, 8.2, 6.4), "orange", rot=(-24, 0, 0), ch=0.12)
    m.cyl(2.2, 0.2, (0, 3.6, 9.45), "NeonB", 16, "z")
    return m


def asteroide():  # rayon ~10
    m = Modele("OrbiteAsteroide")
    m.rocher((10, 7, 9), (0, 0, 0), "roche", 5, detail=3, rugueux=0.34)
    al = random.Random(6)
    for k in range(9):
        a, y = al.uniform(0, 6.3), al.uniform(-0.6, 0.3)
        r = math.sqrt(1 - y * y)
        m.rocher((al.uniform(2, 4),) * 3, (r * 8.4 * math.cos(a), y * 6.4, r * 7.8 * math.sin(a)), "roche2" if k % 2 else "roche", 30 + k, detail=1, rugueux=0.4)
    for k in range(6):
        a = k * 1.05 + 0.4
        with m.dans((8.4 * math.cos(a), 1.6 + (k % 3), 7.4 * math.sin(a)), (20 * (k % 3 - 1), k * 50, 30 * (k % 2) - 15)):
            m.tour([(0.75, -1.2), (0.85, 1.6), (0.05, 3.4)], (0, 0, 0), "NeonB", 6, lisse=False)
    return m


def cristaux():
    m = Modele("OrbiteCristaux")
    al = random.Random(3)
    for k in range(9):
        with m.dans((al.uniform(-5.5, 5.5), 0, al.uniform(-1, 1)), (al.uniform(-24, 24), al.uniform(0, 90), al.uniform(-24, 24))):
            r = al.uniform(0.35, 0.8)
            m.tour([(r, -0.4), (r * 1.1, 1.8 + r * 2), (0.05, 3 + r * 3)], (0, 0, 0), "NeonB", 6, lisse=False)
    for k in range(5):
        m.rocher((1.2, 0.7, 1.1), (-5 + k * 2.5, 0, (-1) ** k * 0.8), "roche2", k, detail=1, rugueux=0.4)
    return m


def moyeu():  # rayon 25 ; dessus en y = 0 ; coque et réacteur en dessous (jusqu'à -29)
    m = Modele("OrbiteMoyeu")
    m.tour([(9, -20), (16, -19), (16.4, -11), (22, -10), (25, -8.4), (25.2, -3.4), (24.4, -2.2), (24.4, -0.3), (24, 0), (20, 0)], (0, 0, 0), "blanc", 40, lisse=False)
    m.tour([(5.6, -28), (9.4, -27), (9.6, -21), (7, -19)], (0, 0, 0), "or", 24, lisse=False)
    m.cyl(5.4, 0.4, (0, -28.1, 0), "NeonB", 24)
    m.tore(24.6, 0, (0, -1.2, 0), "NeonA", 40, carre=(0.4, 0.5))
    m.tore(23.2, 0, (0, 0.08, 0), "orange", 40, carre=(1.0, 0.12))
    m.tore(16.5, 0, (0, -15, 0), "acier", 32, carre=(1.0, 2.2))
    for i in range(12):
        with m.dans(rot=(0, i * 30, 0)):
            m.boite((2.2, 7, 1.8), (0, -5.8, 24.9), "gris", ch=0.35)
            m.cyl(1.2, 0.3, (6.3, -5.6, 24.3), "NeonC", 12, "z")
            m.tube([(0, -10, 21), (0, -14, 17.6), (0, -19, 16)], 0.35, "acier", 6)
    return m


def colonne():  # réacteur : rayon 5, 26 de haut, posé
    m = Modele("OrbiteColonne")
    m.tour([(6.4, 0), (6.4, 1), (5.4, 2), (4.6, 2.4), (4.6, 24), (5.6, 25), (5.6, 26)], (0, 0, 0), "blanc", 20, lisse=False)
    for y in (4, 12, 20):
        m.tore(5.0, 0, (0, y, 0), "acier", 20, carre=(1.0, 1.4))
        m.tore(5.55, 0, (0, y, 0), "NeonA", 20, carre=(0.14, 0.4))
    for i in range(6):
        with m.dans(rot=(0, i * 60, 0)):
            m.boite((1.0, 20, 0.7), (0, 13, 4.6), "gris", ch=0.15)
            m.boite((0.4, 18, 0.3), (0, 13, 5.02), "NeonB")
        with m.dans(rot=(0, i * 60 + 30, 0)):
            m.tube([(0, 1, 5.6), (0, 3, 5.1), (0, 24, 5.1)], 0.22, "or", 6)
    return m


def plateforme():  # atterrissage : rayon 24, dessus en y = 0, 2 d'épaisseur + structure
    m = Modele("OrbitePlateforme")
    m.tour([(6, -5), (14, -3.4), (23, -2.2), (24.2, -1.6), (24.2, -0.4), (23.6, 0), (12, 0)], (0, 0, 0), "gris", 40, lisse=False)
    m.tore(23.2, 0, (0, 0.06, 0), "NeonA", 40, carre=(0.5, 0.16))
    m.tore(16, 0, (0, 0.04, 0), "jaune", 40, carre=(0.8, 0.08))
    m.tore(9, 0, (0, 0.04, 0), "blanc", 32, carre=(0.5, 0.08))
    for i in range(12):
        with m.dans(rot=(0, i * 30, 0)):
            m.boite((0.7, 0.08, 4), (0, 0.04, 19.4), "jaune" if i % 3 else "orange", ch=0)
            m.boite((2, 1.8, 1.4), (0, -1.0, 24.0), "acier", ch=0.25)
            m.cyl(0.3, 0.3, (0, 0.1, 22.2), "NeonB", 8)
    return m


def pilier():  # rayon 9, 26 de haut, posé
    m = Modele("OrbitePilier")
    m.tour([(11, 0), (11, 1.2), (9, 3), (8.4, 4), (8.4, 22), (9, 23), (10.6, 25), (10.6, 26)], (0, 0, 0), "blanc", 24, lisse=False)
    for y in (5, 13, 21):
        m.tore(8.7, 0, (0, y, 0), "gris", 24, carre=(1.0, 1.6))
        m.tore(9.25, 0, (0, y, 0), "NeonB", 24, carre=(0.16, 0.5))
    for i in range(8):
        with m.dans(rot=(0, i * 45, 0)):
            m.boite((1.6, 18, 1.2), (0, 13, 8.3), "acier" if i % 2 else "or", ch=0.25)
    return m


def bras():  # 9.4 de large, 8 de long, dessus en y = 0, avec une arche
    m = Modele("OrbiteBras")
    m.boite((8.8, 0.9, 8), (0, -0.52, 0), "sol2", ch=0)
    for k in range(4):
        m.boite((7.6, 0.12, 1.86), (0, -0.02, -3 + k * 2), "sol", ch=0.05)
    for s in (-1, 1):
        m.boite((0.6, 1.4, 8), (s * 4.5, -0.4, 0), "blanc", ch=0.12)
        m.boite((0.2, 0.2, 8), (s * 4.5, 0.36, 0), "NeonA")
        m.tube([(s * 4.2, -0.9, -4), (0, -3.2, 0), (s * 4.2, -0.9, 4)], 0.16, "acier", 5)
    m.tube([(0, -3.2, -4), (0, -3.2, 4)], 0.3, "acier", 6)
    arche = [(-5, -0.8), (-5.2, 5.4), (-3.4, 8.4), (3.4, 8.4), (5.2, 5.4), (5, -0.8)]
    ext = [(x * 1.12, y * 1.07 if y > 0 else y) for x, y in arche]
    for i in range(5):
        a, b, c, d = arche[i], arche[i + 1], ext[i + 1], ext[i]
        m.prisme([a, b, c, d], 1.1, (0, 0, 0), "gris")
    m.boite((5, 0.2, 0.4), (0, 8.24, 0), "NeonA")
    return m


def mur():  # 40 x 16 x 3, posé
    m = Modele("OrbiteMur")
    m.boite((39.4, 15.4, 2), (0, 7.9, 0), "gris", ch=0.2)
    m.boite((40, 1.4, 3.4), (0, 0.7, 0), "sombre", ch=0.3)
    m.boite((40, 1.2, 3), (0, 15.5, 0), "acier", ch=0.3)
    for x in (-19.4, 19.4):
        m.boite((1.4, 16, 3.2), (x, 8, 0), "acier", ch=0.3)
    for s in (0, 180):
        with m.dans(rot=(0, s, 0)):
            for k in range(4):
                x = -14.1 + k * 9.4
                m.plaque(8.8, 7, (x, 5.6, 1.05), "blanc", "acier", ep=0.5, ch=0.16)
                m.plaque(8.8, 3.6, (x, 12, 1.05), "blanc" if k % 2 else "orange", "acier", ep=0.5, ch=0.16)
                if k % 2:
                    m.tour([(1.9, 0), (1.9, 0.4), (1.4, 0.5), (1.4, 0.2)], (x, 5.6, 1.25), "acier", 16, "z", lisse=False)
                    m.cyl(1.4, 0.2, (x, 5.6, 1.5), "NeonC", 16, "z")
                else:
                    m.grille(4.6, 3, (x, 5.2, 1.4), "acier", "acier", 6)
            m.boite((37, 0.36, 0.2), (0, 9.7, 1.4), "NeonA")
            m.boite((37, 0.24, 0.2), (0, 14.4, 1.4), "NeonB")
            m.tube([(-18, 2.0, 1.5), (18, 2.0, 1.5)], 0.24, "or", 6)
    return m


def balise():  # 3 x 9 x 3, posée
    m = Modele("OrbiteBalise")
    m.boite((3, 1.2, 3), (0, 0.6, 0), "sombre", ch=0.3)
    m.prisme([(-1.2, 0), (1.2, 0), (0.7, 7.6), (-0.7, 7.6)], 1.8, (0, 1, 0), "blanc")
    m.boite((1.9, 0.6, 2.2), (0, 8.8, 0), "acier", ch=0.12)
    m.boite((1.7, 0.8, 2.0), (0, 8.1, 0), "NeonA")
    for z in (-0.94, 0.94):
        m.boite((0.36, 5, 0.1), (0, 4.4, z), "NeonB")
    return m


def anneaux():  # autour du réacteur du sommet : rayon 20, centré
    m = Modele("OrbiteAnneaux")
    with m.dans(rot=(20, 0, 0)):
        m.tore(20, 0, (0, 0, 0), "blanc", 48, carre=(1.6, 1.2))
        m.tore(20.9, 0, (0, 0, 0), "NeonB", 48, carre=(0.24, 0.5))
        for i in range(12):
            with m.dans(rot=(0, i * 30, 0)):
                m.boite((1.8, 2, 2.4), (0, 0, 20), "acier" if i % 3 else "orange", ch=0.3)
    with m.dans(rot=(-28, 0, 22)):
        m.tore(15, 0, (0, 0, 0), "or", 40, carre=(1.1, 0.8))
        m.tore(14.4, 0, (0, 0, 0), "NeonA", 40, carre=(0.2, 0.36))
    m.rocher((3.8, 3.8, 3.8), (0, 0, 0), "NeonC", detail=2, rugueux=0.03)
    return m


def modeles():
    return [sol(), module(), toit(), aile(), caisse(), conteneur("orange"), conteneur("bleu"), hangar(), navette(), asteroide(), cristaux(), moyeu(), colonne(),
            plateforme(), pilier(), bras(), mur(), balise(), anneaux()]
