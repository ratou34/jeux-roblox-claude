"""🏙️ Arène Néon : un quartier cyberpunk de nuit, rose et cyan."""
from decors_outils import *

CLARTE = 1.9

PALETTE = {
    "mur": ((92, 86, 122), 0.25, 0.52, 0.5, {"panneaux": 1, "usure": 0.7, "salete": 0.55}),
    "mur2": ((70, 66, 98), 0.3, 0.5, 0.5, {"panneaux": 0.6, "usure": 0.7, "salete": 0.6}),
    "clair": ((142, 134, 172), 0.2, 0.46, 0.4, {"usure": 0.8, "salete": 0.6}),
    "acier": ((74, 74, 104), 0.7, 0.36, 0.5, {"usure": 1.0, "salete": 0.5}),
    "sombre": ((46, 44, 68), 0.55, 0.42, 0.4, {"usure": 0.9, "salete": 0.4}),
    "noir": ((22, 21, 34), 0.3, 0.35, 0.3, {"usure": 0.4, "salete": 0.2}),
    "ecran": ((30, 24, 48), 0.1, 0.22, 0.2, {"usure": 0.2, "salete": 0.2}),
    "beton": ((104, 100, 128), 0.0, 0.7, 0.9, {"fissures": 0.35, "usure": 0.7, "salete": 0.8}),
    "rouge": ((168, 40, 58), 0.1, 0.45, 0.6, {"usure": 1.0, "salete": 0.6}),
    "jaune": ((210, 156, 44), 0.1, 0.5, 0.6, {"usure": 1.0, "salete": 0.8}),
    "cuivre": ((150, 92, 78), 0.8, 0.38, 0.5, {"usure": 0.8, "salete": 0.6}),
    "sol": ((58, 55, 82), 0.35, 0.3, 0.75, {"usure": 0.4, "salete": 0.3}),
    "sol2": ((74, 70, 100), 0.35, 0.34, 0.75, {"usure": 0.5, "salete": 0.3}),
    "pneu": ((24, 24, 30), 0.0, 0.8, 0.4, {}),
    "carrosserie": ((104, 60, 150), 0.6, 0.28, 0.2, {"usure": 0.6, "salete": 0.4}),
}


def sol():
    m = Modele("NeonSol")
    m.boite((32, 0.06, 32), (0, 0, 0), "noir", ch=0)
    for i in range(4):
        for j in range(4):
            x, z = -12 + i * 8, -12 + j * 8
            if (i * 3 + j * 5) % 7 == 0:
                for a in (-1.95, 1.95):
                    for b in (-1.95, 1.95):
                        m.boite((3.6, 0.1, 3.6), (x + a, 0.03, z + b), "sol2" if a * b > 0 else "sol", ch=0.05)
            else:
                m.boite((7.56, 0.1, 7.56), (x, 0.03, z), "sol2" if (i + j) % 3 == 0 else "sol", ch=0.05)
    for (x, z) in ((-4, -4), (12, 4)):
        for k in range(9):
            m.boite((0.35, 0.1, 5.4), (x - 2.4 + k * 0.6, 0.045, z), "acier", ch=0)
    return m


def chevrons_danger(m, l, h, c, n=8):
    m.boite((l, h, 0.1), c, "noir", ch=0)
    p = l / n
    for i in range(n):
        x = c[0] - l / 2 + (i + 0.5) * p
        m.prisme([(-p * 0.42, -h / 2), (p * 0.06, -h / 2), (p * 0.42, h / 2), (-p * 0.06, h / 2)], 0.06, (x, c[1], c[2] + 0.06), "jaune")


def mur():  # 32 x 24 x 2, centré
    m = Modele("NeonMur")
    m.boite((30.4, 23.6, 1.3), (0, 0, 0), "sombre", ch=0)
    for s in (-1, 1):
        m.boite((1.7, 24, 2.7), (s * 15.15, 0, 0), "acier", ch=0.3)
        m.boite((0.35, 21, 2.9), (s * 15.15, 0, 0), "NeonB")
        for y in (-9, -3, 3, 9):
            m.boite((2.0, 0.7, 3.0), (s * 15.15, y, 0), "sombre", ch=0.12)
    m.boite((32, 1.3, 2.6), (0, 11.35, 0), "acier", ch=0.25)
    m.boite((32, 1.6, 2.5), (0, -11.2, 0), "mur2", ch=0.3)
    for cote in (0, 180):
        with m.dans(rot=(0, cote, 0)):
            for i in range(4):
                x = -10.65 + i * 7.1
                m.plaque(6.7, 8.4, (x, 5.7, 0.78), "mur" if i % 2 else "mur2", "clair", ep=0.4, ch=0.14)
                m.plaque(6.7, 7.2, (x, -6.4, 0.78), "mur2" if i % 2 else "mur", "clair", ep=0.4, ch=0.14)
                if i in (1, 2):
                    m.boite((4.6, 3.0, 0.2), (x, 6.6, 1.02), "sombre", ch=0.08)
                    for k in range(4):
                        m.boite((4.0, 0.28, 0.16), (x, 5.6 + k * 0.62, 1.16), "clair", ch=0.05)
                else:
                    m.grille(3.4, 2.2, (x, -7.6, 1.0), "acier", "clair", 6)
            m.boite((29, 1.9, 0.5), (0, -0.35, 0.82), "acier", ch=0.12)
            m.boite((28.6, 0.42, 0.16), (0, -0.35, 1.1), "NeonA")
            m.boite((28.6, 0.2, 0.14), (0, 10.45, 1.02), "NeonB")
            for i in range(3):
                m.boite((0.5, 1.9, 0.72), (-7.1 + i * 7.1, -0.35, 0.85), "sombre", ch=0.1)
            m.tube([(-14, -2.2, 1.12), (-4, -2.2, 1.12), (-3.5, -2.7, 1.12), (-3.5, -10, 1.12)], 0.17, "cuivre", 6)
            m.tube([(-14, -1.75, 1.08), (12.4, -1.75, 1.08), (12.9, -2.2, 1.08), (12.9, -10, 1.08)], 0.12, "clair", 6)
            chevrons_danger(m, 6.4, 0.8, (10.65, -9.7, 0.98), 7)
    return m


def pilier():  # 6 x 40 x 6, centré
    m = Modele("NeonPilier")
    m.boite((4.4, 39, 4.4), (0, 0, 0), "mur2", ch=0.7)
    for y, h, t in ((-18.6, 2.8, 6.4), (-16.6, 1.2, 5.6), (18.7, 2.6, 6.4), (16.9, 1.0, 5.6), (0, 1.6, 5.4)):
        m.boite((t, h, t), (0, y, 0), "acier", ch=0.35)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            for y in (-8.4, 8.4):
                m.plaque(2.9, 13.6, (0, y, 2.25), "mur", "clair", ep=0.5, ch=0.16)
                m.boite((0.5, 12.4, 0.2), (0, y, 2.56), "NeonA" if a % 2 else "NeonB")
                for k in range(5):
                    m.boite((1.5, 0.3, 0.32), (0, y - 5 + k * 2.5, 2.56), "sombre", ch=0.05)
            m.tube([(1.9, -16, 2.32), (1.9, 16, 2.32)], 0.16, "cuivre", 6)
            m.boite((1.8, 0.3, 0.2), (0, 0, 2.75), "NeonA")
    return m


def bloc():  # 16 x 8 x 16, centré
    m = Modele("NeonBloc")
    m.boite((15.4, 7.6, 15.4), (0, -0.1, 0), "sombre", ch=0.2)
    m.boite((16, 0.9, 16), (0, 3.52, 0), "acier", ch=0.2)
    m.boite((16, 1.0, 16), (0, -3.5, 0), "mur2", ch=0.25)
    for i in (-1, 1):
        for j in (-1, 1):
            m.boite((7.3, 0.12, 7.3), (i * 3.8, 3.97, j * 3.8), "sol2", ch=0.05)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.plaque(6.4, 4.8, (-3.7, -0.2, 7.72), "mur", "clair", ep=0.4)
            m.plaque(6.4, 4.8, (3.7, -0.2, 7.72), "mur2", "clair", ep=0.4)
            m.boite((15, 0.3, 0.14), (0, 2.72, 7.86), "NeonB" if a % 2 else "NeonA")
            m.grille(3.6, 1.8, (-3.7, -1.1, 7.96), "acier", "clair", 5)
            m.boite((4.4, 0.32, 0.12), (3.7, 1.0, 7.96), "NeonC")
            m.boite((2.4, 0.32, 0.12), (4.7, 0.4, 7.96), "NeonC")
            m.boite((1.3, 8, 1.3), (7.4, 0, 7.4), "acier", ch=0.25)
    return m


def rampe():  # 16 x 8 x 32, centrée, monte vers +z : un escalier entre deux limons
    m = Modele("NeonRampe")
    n = 20
    for i in range(n):
        z0 = -16 + i * 32 / n
        h = 8 * (i + 0.62) / n
        m.boite((13.6, h, 32 / n + 0.02), (0, -4 + h / 2, z0 + 16 / n), "mur" if i % 2 else "mur2", ch=0.06)
        m.boite((13.2, 0.07, 0.2), (0, -4 + h + 0.01, z0 + 0.16), "NeonC")
    for s in (-1, 1):
        prof = [(-16, -4), (16, -4), (16, 4.9), (15, 4.9), (-16, -2.9)]
        with m.dans((s * 7.4, 0, 0), (0, -90, 0)):
            m.prisme(prof, 1.2, (0, 0, 0), "acier")
            m.ruban([(-15.6, -2.75), (14.9, 5.02)], 0.22, 0.6, 0, "NeonB")
            for k in range(6):
                x = -9 + k * 4.4
                haut = (x + 16) / 32 * 8 - 1.6
                m.boite((3.4, max(0.8, haut), 0.2), (x + 1.4, -3.6 + max(0.8, haut) / 2, -s * 0.62), "mur2", ch=0.08)
    return m


def plateforme():  # 16 x 2 x 16, centrée
    m = Modele("NeonPlateforme")
    m.boite((16, 1.1, 16), (0, 0.42, 0), "acier", ch=0.3)
    m.boite((13, 1.2, 13), (0, -0.4, 0), "sombre", ch=0.4)
    for i in range(2):
        for j in range(2):
            m.boite((6.6, 0.12, 6.6), (-3.45 + i * 6.9, 0.98, -3.45 + j * 6.9), "sol2", ch=0.05)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.boite((13.4, 0.3, 0.14), (0, 0.4, 8.02), "NeonB")
            m.boite((2, 1.7, 2), (7, 0.05, 7), "clair", ch=0.4)
            m.boite((0.8, 0.12, 0.8), (7, 0.94, 7), "NeonA")
            m.tour([(1.3, -1.0), (1.5, -1.6), (0.9, -2.0)], (4.4, 0, 4.4), "acier", 14, lisse=False)
            m.cyl(0.8, 0.12, (4.4, -2.02, 4.4), "NeonB", 14)
    m.tore(5.2, 0, (0, -1.05, 0), "NeonA", 32, carre=(0.35, 0.16))
    return m


def caisse():  # 6 x 6 x 6
    m = Modele("NeonCaisse")
    m.boite((5.3, 5.3, 5.3), (0, 0, 0), "sombre", ch=0.1)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.boite((0.85, 6, 0.85), (2.58, 0, 2.58), "acier", ch=0.2)
            for y in (-2.62, 2.62):
                m.boite((5, 0.76, 0.6), (0, y, 2.7), "acier", ch=0.14)
            m.plaque(3.9, 3.9, (0, 0, 2.7), "mur2" if a % 2 else "mur", "clair", ep=0.24)
            m.boite((2.6, 0.34, 0.14), (0, 1.15, 2.86), "NeonA")
            if a % 2:
                m.boite((1.6, 0.34, 0.14), (-0.5, 0.5, 2.86), "NeonA")
            else:
                chevrons_danger(m, 3.2, 0.5, (0, -1.4, 2.86), 5)
            m.boite((1.0, 0.8, 0.3), (0, 2.6, 3.0), "clair", ch=0.08)
    m.boite((4.4, 0.3, 4.4), (0, 2.82, 0), "mur2", ch=0.08)
    m.boite((2.6, 0.12, 2.6), (0, 2.98, 0), "sombre", ch=0.05)
    return m


def barriere():  # 16 x 4 x 2
    m = Modele("NeonBarriere")
    with m.dans(rot=(0, 90, 0)):
        m.prisme([(-1, -2), (1, -2), (1, -1.2), (0.62, -0.5), (0.5, 1.3), (-0.5, 1.3), (-0.62, -0.5), (-1, -1.2)], 15.6, (0, 0, 0), "beton")
    m.boite((16.2, 0.6, 1.5), (0, 1.66, 0), "acier", ch=0.15)
    for s in (-1, 1):
        m.boite((0.9, 3.9, 2.05), (s * 7.6, 0, 0), "acier", ch=0.2)
    for cote in (0, 180):
        with m.dans(rot=(0, cote, 0)):
            m.boite((14.2, 0.24, 0.14), (0, 1.0, 0.6), "NeonA")
            chevrons_danger(m, 4.4, 0.9, (0, 0.1, 0.62), 5)
    return m


def fenetre(m, l, h, c, allumee=True):
    m.boite((l + 0.5, h + 0.5, 0.3), c, "sombre", ch=0.08)
    m.boite((l, h, 0.12), (c[0], c[1], c[2] + 0.14), "NeonC" if allumee else "ecran", ch=0)
    m.boite((0.14, h, 0.2), (c[0], c[1], c[2] + 0.18), "sombre", ch=0)
    m.boite((l + 0.7, 0.24, 0.6), (c[0], c[1] - h / 2 - 0.22, c[2] + 0.22), "acier", ch=0.05)


def facade(variante):  # 20 x 10, le mur est en z = 0, tourné vers +z
    m = Modele("NeonFacade" + variante)
    m.boite((20, 10, 0.5), (0, 5, -0.05), "mur" if variante != "B" else "mur2", ch=0)
    for s in (-1, 1):
        m.boite((0.9, 10, 0.9), (s * 9.55, 5, 0.3), "acier", ch=0.15)
    m.boite((20, 0.7, 0.9), (0, 9.65, 0.35), "acier", ch=0.12)
    if variante == "A":  # logements
        for i, x in enumerate((-6, 0, 6)):
            fenetre(m, 3.6, 3.0, (x, 6.6, 0.32), i != 1)
        m.boite((18.2, 0.3, 0.16), (0, 9.05, 0.4), "NeonA")
        m.boite((18.2, 0.5, 1.0), (0, 4.0, 0.5), "sombre", ch=0.1)
        for k in range(10):
            m.boite((0.12, 1.4, 0.12), (-8.1 + k * 1.8, 4.9, 0.9), "acier", ch=0)
        m.tube([(-8.6, 5.6, 0.9), (8.6, 5.6, 0.9)], 0.09, "clair", 5)
        m.boite((2.8, 1.8, 0.9), (-6, 2.0, 0.55), "clair", ch=0.12)  # climatiseur
        m.tour([(0.75, 0), (0.75, 0.16), (0.55, 0.16)], (-6.4, 2.0, 1.0), "sombre", 14, "z", lisse=False)
        m.boite((0.6, 1.2, 0.1), (-5.0, 2.0, 1.02), "sombre", ch=0)
        m.plaque(6, 2.6, (2.4, 1.9, 0.3), "mur2", "clair")
        m.tube([(8.2, 0, 0.6), (8.2, 3.6, 0.6), (7.6, 4.1, 0.6), (-3.2, 4.1, 0.75)], 0.2, "cuivre", 6)
        m.boite((3.2, 0.26, 0.14), (2.4, 1.9, 0.46), "NeonB")
    elif variante == "B":  # technique : grands panneaux, conduits, baie lumineuse
        for i, x in enumerate((-6.1, 0, 6.1)):
            m.plaque(5.5, 3.8, (x, 2.3, 0.3), "mur" if i % 2 else "sombre", "clair", ep=0.3)
        m.boite((17.6, 3.0, 0.4), (0, 7.0, 0.3), "sombre", ch=0.1)
        for k in range(6):
            m.boite((2.5, 2.1, 0.12), (-7.0 + k * 2.8, 7.0, 0.52), "NeonC" if k not in (2,) else "ecran", ch=0)
        m.boite((18.2, 0.34, 0.16), (0, 4.75, 0.45), "NeonB")
        m.grille(3.6, 2.2, (-6.1, 2.3, 0.5), "acier", "clair", 6)
        m.tour([(0.9, 0), (0.9, 0.3), (0.65, 0.34)], (6.1, 2.3, 0.45), "acier", 16, "z", lisse=False)
        for k in range(4):
            m.boite((1.4, 0.16, 0.08), (6.1, 2.3, 0.72), "clair", rot=(0, 0, k * 45), ch=0)
        m.tube([(-9, 5.3, 0.7), (9, 5.3, 0.7)], 0.24, "acier", 7)
        m.tube([(-9, 5.85, 0.62), (9, 5.85, 0.62)], 0.14, "cuivre", 6)
    else:  # rez-de-chaussée : boutique, porte, rideau de fer
        m.boite((8.4, 6.4, 0.5), (-4.6, 3.3, 0.35), "sombre", ch=0.12)
        m.boite((7.4, 4.4, 0.14), (-4.6, 3.0, 0.62), "NeonC", ch=0)
        for x in (-7.0, -4.6, -2.2):
            m.boite((0.2, 4.4, 0.24), (x, 3.0, 0.68), "acier", ch=0)
        m.boite((9.4, 0.5, 1.5), (-4.6, 6.6, 0.85), "acier", ch=0.12)
        m.boite((9.4, 0.24, 0.16), (-4.6, 6.6, 1.64), "NeonA")
        m.boite((5.2, 6.6, 0.4), (4.4, 3.3, 0.35), "acier", ch=0.15)
        for k in range(11):
            m.boite((4.2, 0.42, 0.16), (4.4, 0.6 + k * 0.5, 0.58), "clair" if k % 5 else "sombre", ch=0.06)
        m.ruban([(1.7, 0.2), (1.7, 6.9), (7.1, 6.9), (7.1, 0.2)], 0.24, 0.2, 0.62, "NeonB")
        m.boite((17.4, 1.7, 0.4), (0, 8.35, 0.35), "ecran", ch=0.1)
        for k in range(5):
            x = 1.4 + k * 1.3
            m.ruban([(x, 7.8), (x + 0.6, 8.35), (x, 8.9)], 0.26, 0.14, 0.62, "NeonB")
        with m.dans((-4.6, 8.35, 0.62), ech=1.25):
            for i, c in enumerate(("ne", "o", "n")):
                m.neon(KATAKANA[c], "NeonA", 0.14, 0.12, ech=1.0, dec=(-2.2 + i * 1.5, -0.5), courbe=False)
        m.boite((1.1, 2.2, 0.8), (8.35, 1.2, 0.6), "rouge", ch=0.1)
        m.boite((0.8, 1.2, 0.1), (8.35, 1.5, 1.02), "NeonC", ch=0)
    return m


def cadre_ecran():  # 40 x 16 x 2 : posé au sol, le tableau va de y = 1 à y = 17
    m = Modele("NeonCadre")
    m.boite((39, 15, 1.5), (0, 9, 0), "ecran", ch=0.1)
    for y in (16.5, 1.7):
        m.boite((40.6, 1.3, 2.5), (0, y, 0), "acier", ch=0.3)
    for s in (-1, 1):
        m.boite((1.4, 16, 2.6), (s * 19.6, 9, 0), "acier", ch=0.3)
        m.boite((3.4, 2.4, 3.6), (s * 14, 0.9, 0), "sombre", ch=0.3)
        m.coin((1.4, 5, 1.2), (s * 14, 4.2, 1.35), "acier", rot=(0, 180, 0))
        m.coin((1.4, 5, 1.2), (s * 14, 4.2, -1.35), "acier")
        for y in (4, 9, 14):
            m.boite((1.7, 0.8, 2.9), (s * 19.6, y, 0), "clair", ch=0.12)
    for cote in (0, 180):
        with m.dans(rot=(0, cote, 0)):
            m.ruban([(-18.4, 2.8), (18.4, 2.8), (18.4, 15.5), (-18.4, 15.5)], 0.3, 0.2, 0.86, "NeonB", True)
            for i in range(6):
                m.plaque(5.6, 0.7, (-15.5 + i * 6.2, 16.5, 1.3), "sombre", None, ep=0.12)
            for i in range(5):
                m.boite((0.08, 12, 0.05), (-12 + i * 6, 9.1, 0.78), "sombre", ch=0)
    return m


def dragon():
    """Dragon d'Orient, dessiné en tubes de néon (30 x 13, centré)."""
    m = Modele("NeonArtDragon")
    # la colonne du dragon : une grande courbe en S
    dos = lisser([(-3.4, 2.6), (-1.2, 4.6), (2.0, 4.9), (4.6, 3.2), (4.9, 0.6), (3.0, -1.4), (0.2, -2.2), (-2.6, -3.0), (-4.0, -4.6), (-2.8, -5.8), (0.6, -5.6), (5, -4.6), (9.4, -4.8), (12.6, -3.2), (13.8, -0.6)], n=5)
    n = len(dos)
    haut, bas = [], []
    for i, (x, y) in enumerate(dos):
        a, b = dos[max(0, i - 1)], dos[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy)
        t = i / (n - 1)
        e = (1.25 * (1 - t) ** 0.55 + 0.08) * (0.86 + 0.14 * math.sin(t * 9))
        haut.append((x - dy / l * e, y + dx / l * e))
        bas.append((x + dy / l * e, y - dx / l * e))
    m.ruban(haut, 0.2, 0.2, 0, "NeonA")
    m.ruban(bas, 0.2, 0.2, 0, "NeonA")
    for i in range(3, n - 3, 2):  # écailles
        (x0, y0), (x1, y1) = haut[i], bas[i]
        cx, cy = dos[min(n - 1, i + 1)]
        m.ruban(lisser([(x0 * 0.8 + x1 * 0.2, y0 * 0.8 + y1 * 0.2), (cx, cy), (x0 * 0.2 + x1 * 0.8, y0 * 0.2 + y1 * 0.8)]), 0.11, 0.14, 0, "NeonA")
    for i in range(2, n - 4, 3):  # crête
        x, y = haut[i]
        px, py = haut[i + 2]
        ox, oy = haut[i][0] - dos[i][0], haut[i][1] - dos[i][1]
        k = 1.05 * (1 - i / n) + 0.35
        l = math.hypot(ox, oy)
        m.ruban([(x, y), ((x + px) / 2 + ox / l * k + (px - x) * 0.6, (y + py) / 2 + oy / l * k + (py - y) * 0.6), (px, py)], 0.14, 0.16, 0, "NeonB")
    tete = [
        [(-3.2, 3.8), (-4.6, 4.5), (-6.0, 4.3), (-7.4, 3.4), (-9.2, 3.1), (-10.4, 2.5), (-10.6, 1.8), (-9.8, 1.5), (-8.4, 1.7), (-7.0, 1.6)],
        [(-7.0, 1.6), (-8.0, 0.9), (-9.4, 0.5), (-9.9, 0.0), (-9.2, -0.4), (-7.4, -0.2), (-5.8, 0.4), (-4.4, 1.2), (-3.2, 1.5)],
        [(-10.4, 2.5), (-10.9, 3.2), (-10.2, 3.5), (-9.4, 3.1)],
    ]
    m.neon(tete, "NeonA", 0.22, 0.2)
    m.neon([[(-6.9, 2.9), (-6.0, 3.5), (-5.3, 3.0), (-6.1, 2.75), (-6.9, 2.9)]], "NeonB", 0.16, 0.2)
    m.neon([[(-9.8, 1.5), (-9.6, 0.95), (-9.2, 1.55)], [(-8.6, 1.65), (-8.35, 1.0), (-8.0, 1.65)], [(-9.0, 0.45), (-8.8, 0.95), (-8.4, 0.75)], [(-7.6, 1.6), (-7.3, 1.05), (-7.0, 1.55)]], "NeonB", 0.12, 0.18, courbe=False)
    m.neon([[(-5.0, 4.5), (-4.0, 5.8), (-2.2, 6.4), (-2.9, 5.5), (-3.4, 4.6)], [(-6.0, 4.4), (-5.6, 5.6), (-4.6, 6.6), (-4.7, 5.6)]], "NeonB", 0.18, 0.2)
    m.neon([[(-10.3, 2.0), (-11.8, 2.6), (-12.6, 1.6), (-13.8, 2.0)], [(-10.0, 0.2), (-11.4, -0.4), (-11.8, -1.6), (-13.0, -1.8)], [(-6.2, 0.2), (-6.6, -1.2), (-7.8, -2.2)], [(-5.2, 0.6), (-5.2, -0.8), (-6.0, -2.0)]], "NeonA", 0.14, 0.18)
    for x, y, s in ((3.6, -1.6, 1), (-3.6, -3.6, -1)):  # pattes griffues
        m.neon([[(x, y), (x + 1.2 * s, y - 1.2), (x + 2.6 * s, y - 1.0)]] + [[(x + 2.6 * s, y - 1.0), (x + (3.4 + 0.1 * k) * s, y - 0.6 - k * 0.6), (x + (3.7 + 0.1 * k) * s, y - 1.1 - k * 0.7)] for k in range(3)], "NeonB", 0.15, 0.18)
    m.neon([[(13.8, -0.6), (14.8, 0.8), (13.6, 0.4), (13.9, 1.9), (12.8, 0.6), (12.4, 1.4), (12.6, -0.2)]], "NeonB", 0.16, 0.18, courbe=False)
    m.neon([[(8.4, 3.0), (10.0, 4.2), (11.6, 3.2), (13.2, 4.4)], [(7.2, 1.2), (8.8, 2.2), (10.2, 1.4), (11.4, 2.0)]], "NeonB", 0.16, 0.16)
    return m


def masque_oni(m, zone="NeonA", zone2="NeonB", relief=True):
    """Masque de démon japonais en néon, face à +z, environ 9 de large."""
    traits = [
        ([(0, 3.3), (1.4, 3.2), (2.7, 2.5), (3.3, 1.2), (3.2, -0.4), (2.6, -2.0), (1.8, -3.5), (0.8, -4.7), (0, -5.0)], zone, 0.2),       # visage
        ([(1.0, 3.2), (1.6, 4.6), (2.9, 5.8), (4.6, 6.6), (4.2, 5.2), (3.6, 3.6), (2.8, 2.5)], zone, 0.2),                                 # corne
        ([(1.5, 3.7), (2.4, 3.3), (3.3, 3.1)], zone, 0.12), ([(2.1, 4.8), (2.9, 4.3), (3.8, 4.1)], zone, 0.12),
        ([(3.2, 0.9), (4.4, 1.9), (5.0, 1.5), (4.5, 0.2), (3.7, -0.9), (3.1, -0.7)], zone, 0.17),                                           # oreille
        ([(3.5, 0.6), (4.3, 1.0), (3.8, -0.1)], zone, 0.11),
        ([(0.35, 1.0), (1.2, 1.5), (2.3, 2.1), (2.9, 1.8)], zone, 0.24),                                                                    # sourcil
        ([(0.6, 0.6), (1.5, 1.05), (2.5, 1.1), (1.9, 0.35), (1.0, 0.2), (0.6, 0.6)], zone2, 0.2),                                           # œil
        ([(0, 1.6), (0.35, 0.6), (0.45, -0.5), (1.1, -1.0), (0.9, -1.5), (0.3, -1.35), (0, -1.6)], zone, 0.16),                             # nez
        ([(1.3, -0.9), (2.0, -1.6), (1.9, -2.6)], zone, 0.13),
        ([(0, -2.1), (1.0, -2.0), (1.9, -2.6), (1.5, -3.6), (0.7, -3.9), (0, -3.95)], zone, 0.18),                                          # bouche
        ([(0.55, -2.05), (0.75, -2.75), (0.95, -2.02)], zone2, 0.13), ([(1.25, -3.65), (1.55, -2.3), (1.75, -3.0)], zone2, 0.16),           # crocs
        ([(0, -2.75), (0.8, -2.85), (1.4, -3.0)], zone, 0.11),
        ([(0, 2.6), (0.6, 2.4), (1.1, 1.9)], zone, 0.12), ([(0.4, -4.3), (0.9, -4.2), (1.3, -3.9)], zone, 0.11),
    ]
    for pts, z, ep in traits:
        droit = z == zone2 and len(pts) == 3
        ferme = pts[0] == pts[-1]
        P = pts if droit else lisser(pts, ferme)
        for s in (1, -1):
            T = [(s * x, y, (1.7 * math.sqrt(max(0.0, 1 - (x / 5.4) ** 2)) - 0.03 * (y + 1) ** 2 + (0.5 if abs(x) < 0.5 and -1.8 < y < 0.6 else 0)) if relief else 0.0) for x, y in P]
            m.tube(T[:-1] if ferme else T, ep * 0.62, z, 4, ferme, False)


def oni():
    m = Modele("NeonOni")
    masque_oni(m)
    return m


def art_oni():
    m = Modele("NeonArtOni")
    with m.dans(ech=1.12):
        masque_oni(m, relief=False)
    for s in (-1, 1):
        for k in range(3):
            m.ruban([(s * (8 + k * 2.2), 3.6 - k * 0.6), (s * (9.6 + k * 2.2), 0), (s * (8 + k * 2.2), -3.6 + k * 0.6)], 0.3, 0.2, 0, "NeonB")
    return m


def art_titre():
    m = Modele("NeonArtTitre")
    l = m.ecrire("VÉLO", 4.6, (0.6, 2.7, 0), "NeonA", 0.42, 0.24)
    m.ecrire("CITÉ", 4.6, (2.8, -3.2, 0), "NeonA", 0.42, 0.24)
    m.ruban([(-12.4, -5.9), (-1.8, -5.9)], 0.3, 0.2, 0, "NeonB")
    for k in range(6):
        x = -12.4 + k * 1.3
        m.ruban([(x, -4.9), (x + 1.2, -3.0)], 0.42, 0.2, 0, "NeonB")
    m.ruban([(9.4, 5.6), (13.2, 5.6), (13.2, 2.4)], 0.26, 0.2, 0, "NeonB")
    return m


def art_fleches():
    m = Modele("NeonArtFleches")
    for k in range(3):
        x = 3.4 + k * 3.6
        m.ruban([(x, 4.4), (x + 3.0, 0), (x, -4.4)], 0.8, 0.22, 0, "NeonB")
    m.ecrire("SAUTE", 3.6, (-6.4, 1.6, 0), "NeonB", 0.36, 0.22)
    m.ruban([(-12.6, -2.2), (0.4, -2.2)], 0.28, 0.2, 0, "NeonA")
    m.ruban([(-12.6, -3.4), (-3.4, -3.4)], 0.28, 0.2, 0, "NeonA")
    return m


def enseigne():  # verticale, accrochée à un mur (le mur est en z = 0) : 5 x 17
    m = Modele("NeonEnseigne")
    m.boite((5.0, 17, 0.9), (0, 0, 1.2), "ecran", ch=0.15)
    for y in (-6, 6):
        m.boite((1.0, 0.6, 1.4), (0, y, 0.4), "acier", ch=0.08)
    m.ruban([(-2.35, -8.35), (2.35, -8.35), (2.35, 8.35), (-2.35, 8.35)], 0.24, 0.24, 1.7, "NeonA", True)
    for i, c in enumerate(("ne", "o", "n")):
        with m.dans((-1.6, 2.9 - i * 4.7, 1.74)):
            m.neon(KATAKANA[c], "NeonB", 0.46, 0.2, ech=3.2, courbe=False)
    m.boite((3.0, 0.2, 0.2), (0, -7.4, 1.72), "NeonB")
    return m


def torii():  # portique rouge : 26 de large, 21 de haut
    m = Modele("NeonTorii")
    for s in (-1, 1):
        with m.dans((s * 8.6, 0, 0), (0, 0, s * 2.4)):
            m.tour([(1.5, 0), (1.5, 1.0), (1.25, 1.2)], (0, 0, 0), "noir", 14, lisse=False)
            m.tour([(1.0, 1.0), (0.86, 17.4)], (0, 0, 0), "rouge", 14)
            m.tore(1.02, 0, (0, 11.2, 0), "noir", 14, carre=(0.3, 0.7))
            m.tore(1.18, 0, (0, 1.5, 0), "NeonA", 16, carre=(0.14, 0.2))
    m.boite((21, 1.3, 1.1), (0, 12.4, 0), "rouge", ch=0.14)
    m.boite((1.5, 3.2, 0.9), (0, 14.5, 0), "noir", ch=0.1)
    m.ruban([(-0.5, 13.3), (0.5, 13.3), (0.5, 15.8), (-0.5, 15.8)], 0.12, 0.2, 0.5, "NeonA", True)
    dessus = lambda y0, e: [(x, y0 + abs(x / 13.4) ** 2.4 * 2.0) for x in [-13.4 + i * 26.8 / 18 for i in range(19)]] + [(x, y0 - e + abs(x / 13.4) ** 2.4 * 1.8) for x in [13.0 - i * 26.0 / 18 for i in range(19)]]
    m.prisme(dessus(17.6, 1.3), 1.5, (0, 0, 0), "rouge")
    m.prisme(dessus(18.5, 0.9), 2.3, (0, 0, 0), "noir")
    haut = dessus(18.72, 0.2)[:19]
    for z in (-1.0, 1.0):
        m.ruban(haut, 0.16, 0.2, z, "NeonB")
    m.tube([(-7.6, 11.0, 0.9), (-4, 10.0, 1.0), (0, 9.6, 1.0), (4, 10.0, 1.0), (7.6, 11.0, 0.9)], 0.32, "clair", 7)  # corde
    for x in (-3.4, 0, 3.4):
        m.prisme([(-0.4, 0), (0.4, 0), (0.1, -0.8), (0.6, -0.8), (0.1, -2.0), (0.1, -1.1), (-0.4, -1.1)], 0.06, (x, 9.5, 1.0), "clair")
    return m


def socle_holo():  # le socle de la place : rayon 7, hauteur 3, avec un grand anneau au-dessus
    m = Modele("NeonSocle")
    m.tour([(7.6, 0), (7.6, 0.7), (7.0, 1.1), (6.6, 1.1), (6.6, 2.0), (7.0, 2.4), (7.0, 3.0), (6.6, 3.02)], (0, 0, 0), "acier", 24, lisse=False)
    m.tore(6.75, 0, (0, 1.55, 0), "NeonA", 24, carre=(0.2, 0.34))
    m.tour([(5.4, 2.9), (5.4, 3.12), (4.6, 3.3), (4.4, 3.16)], (0, 0, 0), "sombre", 24, lisse=False)
    m.tore(4.9, 0, (0, 3.24, 0), "NeonB", 24, carre=(0.24, 0.12))
    for i in range(8):
        with m.dans(rot=(0, i * 45, 0)):
            m.boite((1.9, 2.8, 1.3), (0, 1.45, 6.9), "mur2", ch=0.3)
            m.boite((0.5, 1.8, 0.2), (0, 1.5, 7.56), "NeonA" if i % 2 else "NeonB")
    # l'anneau suspendu, à y = 26
    m.tore(9.6, 0, (0, 26, 0), "sombre", 40, carre=(2.2, 1.3))
    m.tore(9.6, 0, (0, 26.75, 0), "acier", 40, carre=(1.2, 0.5))
    m.tore(8.4, 0, (0, 25.9, 0), "NeonA", 40, carre=(0.2, 0.7))
    m.tore(9.6, 0, (0, 25.3, 0), "NeonB", 40, carre=(0.5, 0.14))
    for i in range(10):
        with m.dans(rot=(0, i * 36, 0)):
            m.boite((1.6, 1.7, 2.7), (0, 26, 9.7), "acier", ch=0.25)
    return m


def voiture():  # 5.4 x 4.4 x 12, l'avant vers -z
    m = Modele("NeonVoiture")
    with m.dans(rot=(0, -90, 0)):   # profil dessiné dans (x = avant/arrière, y)
        bas = [(-6, 0.9), (-5.7, 0.5), (5.6, 0.5), (6, 1.0), (6, 2.0), (5.6, 2.6), (2.2, 2.75), (-2.6, 2.5), (-5.4, 2.0), (-6, 1.5)]
        m.prisme(bas, 4.7, (0, 0, 0), "carrosserie")
        m.prisme([(-2.9, 2.4), (4.4, 2.6), (3.0, 4.1), (0.6, 4.3), (-0.8, 4.0)], 3.9, (0, 0, 0), "noir")
        m.prisme([(-0.7, 3.95), (0.7, 4.22), (2.9, 4.05), (2.5, 4.35), (0.5, 4.48), (-0.5, 4.2)], 3.5, (0, 0, 0), "carrosserie")
        for s in (-1, 1):
            m.prisme([(-2.3, 2.62), (0.7, 2.7), (0.7, 3.95), (-0.5, 3.75)], 0.06, (0, 0, s * 1.97), "ecran")
            m.prisme([(1.0, 2.7), (3.8, 2.75), (2.8, 3.85), (1.0, 4.0)], 0.06, (0, 0, s * 1.97), "ecran")
            m.prisme([(-5.0, 0.5), (5.0, 0.5), (4.6, 1.3), (-4.6, 1.3)], 0.5, (0, 0, s * 2.45), "sombre")
            m.ruban([(-4.0, 0.66), (4.0, 0.66)], 0.16, 0.1, s * 2.74, "NeonA")
            m.ruban([(-5.6, 1.9), (5.6, 2.2)], 0.1, 0.08, s * 2.38, "NeonB")
    for sx in (-1, 1):
        for z in (-3.7, 3.7):
            m.cyl(1.15, 0.9, (sx * 2.3, 1.15, z), "pneu", 18, "x")
            m.tour([(0.75, 0), (0.75, 0.12), (0.3, 0.16)], (sx * 2.74, 1.15, z), "clair", 12, "x", rot=(0, 0 if sx > 0 else 180, 0), lisse=False)
            m.tore(0.82, 0, (sx * 2.8, 1.15, z), "NeonB", 16, axe="x", carre=(0.08, 0.08))
        m.boite((1.5, 0.24, 0.3), (sx * 1.5, 1.7, -5.9), "NeonC")
        m.boite((0.5, 0.5, 0.5), (sx * 2.5, 2.9, -1.7), "carrosserie", ch=0.1)
    m.boite((4.2, 0.22, 0.2), (0, 2.2, 5.98), "NeonA")
    m.boite((4.4, 0.16, 1.1), (0, 3.5, 5.3), "noir", ch=0.05)
    for sx in (-1, 1):
        m.boite((0.16, 0.9, 0.6), (sx * 1.6, 3.0, 5.3), "noir", ch=0)
        m.cyl(0.25, 0.4, (sx * 1.0, 0.8, 5.95), "acier", 10, "z")
    m.boite((4.4, 0.4, 1.2), (0, 0.55, -5.6), "noir", ch=0.08)
    return m


def volante():  # voiture volante, l'avant vers -z
    m = Modele("NeonVolante")
    with m.dans(rot=(0, -90, 0)):
        m.prisme([(-5.6, 0), (-4.2, -0.7), (4.4, -0.7), (5.2, 0), (5.0, 0.8), (1.5, 1.0), (-3.2, 0.7)], 3.6, (0, 0, 0), "carrosserie")
        m.prisme([(-3.0, 0.7), (2.6, 1.0), (1.4, 1.9), (-0.8, 1.8)], 2.8, (0, 0, 0), "ecran")
        for s in (-1, 1):
            m.prisme([(-4.4, 0.2), (3.6, 0.3), (3.0, -0.5), (-3.2, -0.5)], 0.5, (0, 0, s * 2.0), "sombre")
            m.ruban([(-4.2, 0.36), (3.6, 0.46)], 0.12, 0.1, s * 2.3, "NeonB")
    for sx in (-1, 1):
        for z in (-2.6, 3.0):
            m.tour([(0.9, -0.5), (1.0, 0.0), (0.8, 0.5)], (sx * 2.5, -0.3, z), "acier", 14, lisse=False)
            m.cyl(0.72, 0.14, (sx * 2.5, -0.84, z), "NeonB", 14)
        m.boite((1.1, 0.2, 0.2), (sx * 1.1, 0.1, -5.0), "NeonC")
        m.boite((1.2, 0.2, 0.2), (sx * 1.0, 0.4, 5.05), "NeonA")
    return m


def lampadaire():  # 13 de haut
    m = Modele("NeonLampadaire")
    m.boite((1.5, 1.2, 1.5), (0, 0.6, 0), "sombre", ch=0.2)
    m.boite((0.7, 12.4, 0.7), (0, 6.6, 0), "acier", ch=0.12)
    m.boite((0.16, 8.6, 0.16), (0, 6.2, 0.4), "NeonA")
    for s in (-1, 1):
        m.tube([(0, 11.6, 0), (s * 1.2, 12.7, 0), (s * 3.0, 13.1, 0)], 0.17, "acier", 6)
        m.boite((2.6, 0.4, 1.1), (s * 3.0, 13.1, 0), "sombre", ch=0.12)
        m.boite((2.2, 0.14, 0.7), (s * 3.0, 12.86, 0), "NeonB")
    m.boite((1.7, 2.2, 0.16), (0, 9.2, 0.5), "ecran", ch=0.04)
    m.neon([KATAKANA["o"][0], KATAKANA["o"][1], KATAKANA["o"][2]], "NeonB", 0.14, 0.1, 0.62, 1.4, (-0.7, 8.5), courbe=False)
    m.boite((1.0, 1.4, 0.5), (0, 3.4, -0.5), "clair", ch=0.08)
    return m


def pile():  # pilier de l'autoroute : 5 x 20 x 5
    m = Modele("NeonPile")
    m.boite((3.6, 20, 3.6), (0, 10, 0), "beton", ch=0.5)
    m.boite((5.2, 1.6, 5.2), (0, 0.8, 0), "mur2", ch=0.3)
    with m.dans((0, 18.4, 0)):
        m.prisme([(-1.8, -2.6), (1.8, -2.6), (5.4, 1.5), (-5.4, 1.5)], 4.4, (0, 0, 0), "beton")
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.boite((0.36, 11, 0.16), (0, 9, 1.84), "NeonA" if a % 2 else "NeonB")
            chevrons_danger(m, 3.0, 0.8, (0, 2.6, 1.82), 4)
    return m


def route():  # morceau d'autoroute suspendue : 25.45 x 2 x 14 (centré, y = 0 est le dessus)
    m = Modele("NeonRoute")
    m.boite((25.5, 0.9, 14), (0, -0.5, 0), "sol", ch=0)
    m.boite((25.5, 1.2, 10), (0, -1.4, 0), "beton", ch=0)
    m.boite((6, 0.08, 0.4), (0, 0.0, 0), "clair", ch=0)
    for s in (-1, 1):
        m.boite((25.5, 1.3, 0.7), (0, 0.0, s * 7.0), "mur2", ch=0.15)
        m.boite((25.5, 0.24, 0.16), (0, 0.1, s * 7.38), "NeonA")
        m.boite((25.5, 0.16, 0.2), (0, 0.72, s * 7.0), "NeonB")
        for k in range(5):
            m.boite((0.7, 1.7, 1.0), (-10.2 + k * 5.1, -0.2, s * 7.0), "acier", ch=0.12)
    for k in range(5):
        m.boite((0.6, 0.9, 12), (-10.2 + k * 5.1, -1.7, 0), "acier", ch=0.1)
    return m


def tour(variante):  # gratte-ciel du fond : 34 x 120 x 34
    m = Modele("NeonTour" + variante)
    if variante == "A":
        etages = ((34, 0, 70), (27, 70, 30), (19, 100, 16))
    else:
        etages = ((34, 0, 46), (30, 46, 40), (24, 86, 34))
    for l, y, h in etages:
        m.boite((l, h, l), (0, y + h / 2, 0), "mur2", ch=0.6)
        m.boite((l + 1.6, 1.6, l + 1.6), (0, y + h - 0.8, 0), "acier", ch=0.3)
        for a in range(4):
            with m.dans(rot=(0, a * 90, 0)):
                n = max(2, int(l / 7))
                for k in range(n):
                    x = (k - (n - 1) / 2) * l / n
                    m.boite((0.9, h, 1.0), (x - l / n / 2 + 0.2, y + h / 2, l / 2 + 0.1), "acier", ch=0)
                for q in range(int(h / 7)):
                    yy = y + 4 + q * 7
                    g = (q * 5 + a * 3) % 7
                    if g != 0:
                        m.boite((l * (0.3 + 0.09 * g), 2.2, 0.3), ((g - 3) * l * 0.045, yy, l / 2 + 0.12), "NeonC")
                m.boite((0.8, h * 0.86, 0.6), (l / 2 - 1.6 if a % 2 else -l / 2 + 1.6, y + h / 2, l / 2 + 0.5), "NeonA" if a % 2 else "NeonB")
    if variante == "A":
        m.tour([(2.0, 116), (0.9, 126), (0.35, 150)], (0, 0, 0), "acier", 8, lisse=False)
        m.cyl(0.8, 1.2, (0, 150, 0), "NeonA", 8)
        for i, c in enumerate(("to", "ra")):
            with m.dans((-6, 88 - i * 14, 14.4)):
                m.neon(KATAKANA[c], "NeonA", 1.5, 0.5, ech=11, courbe=False)
    else:
        m.tore(9, 0, (0, 121, 0), "acier", 24, carre=(1.6, 1.6))
        m.tore(9, 0, (0, 122.2, 0), "NeonB", 24, carre=(0.8, 0.6))
        for x in (-6, 5):
            m.boite((0.5, 22, 0.5), (x, 131, 2), "acier", ch=0)
        for i, c in enumerate(("ne", "o", "n")):
            with m.dans((-6, 104 - i * 15, 12.4 if i == 0 else 15.4)):
                m.neon(KATAKANA[c], "NeonA", 1.5, 0.5, ech=11, courbe=False)
    return m


def toiture():  # édicule technique posé sur un toit : 12 x 6 x 8
    m = Modele("NeonToiture")
    m.boite((11, 4.4, 7), (0, 2.2, 0), "mur2", ch=0.3)
    m.boite((12, 0.5, 8), (0, 4.6, 0), "acier", ch=0.12)
    for a, l in ((0, 11), (180, 11)):
        with m.dans(rot=(0, a, 0)):
            m.grille(3.4, 2.4, (-3.2, 2.3, 3.56), "acier", "clair", 6)
            m.grille(3.4, 2.4, (0.8, 2.3, 3.56), "acier", "clair", 6)
            m.boite((2.0, 0.24, 0.12), (4.2, 3.4, 3.56), "NeonB")
            m.boite((1.7, 3.0, 0.16), (4.2, 1.6, 3.54), "sombre", ch=0.05)
    for x in (-3, 3):
        m.tour([(1.9, 4.8), (1.9, 5.6), (1.6, 5.8)], (x, 0, 0), "acier", 18, lisse=False)
        for k in range(4):
            m.boite((3.0, 0.12, 0.4), (x, 5.8, 0), "clair", rot=(0, k * 45, 0), ch=0)
    return m


def modeles():
    return [sol(), mur(), pilier(), bloc(), rampe(), plateforme(), caisse(), barriere(), facade("A"), facade("B"), facade("C"), cadre_ecran(),
            dragon(), oni(), art_oni(), art_titre(), art_fleches(), enseigne(), torii(), socle_holo(), voiture(), volante(), lampadaire(), pile(),
            route(), tour("A"), tour("B"), toiture()]
