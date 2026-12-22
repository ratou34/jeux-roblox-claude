"""Les objets de jeu, présents sur toutes les cartes : trampoline, point de grappin, soin, apparition."""
from decors_outils import *

CLARTE = 1.7

PALETTE = {
    "acier": ((92, 96, 112), 0.7, 0.42, 0.5, {"usure": 1.0, "salete": 0.6}),
    "sombre": ((46, 49, 60), 0.6, 0.5, 0.5, {"usure": 0.9, "salete": 0.5}),
    "clair": ((150, 156, 172), 0.5, 0.4, 0.4, {"usure": 0.8, "salete": 0.6}),
    "noir": ((18, 19, 24), 0.3, 0.6, 0.3, {}),
    "jaune": ((214, 158, 40), 0.1, 0.5, 0.5, {"usure": 1.0, "salete": 0.7}),
}


def trampoline():
    m = Modele("Trampoline")
    m.tour([(4.0, -0.5), (4.0, -0.3), (3.7, 0.05), (3.45, 0.12)], (0, 0, 0), "sombre", 32, lisse=False)
    m.tore(3.62, 0, (0, 0.18, 0), "acier", 32, carre=(0.5, 0.22))
    for i in range(8):
        with m.dans(rot=(0, i * 45 + 22.5, 0)):
            m.boite((1.1, 0.42, 0.9), (0, -0.08, 3.62), "acier", ch=0.1)
            m.boite((0.5, 0.1, 0.34), (0, 0.16, 3.66), "jaune", ch=0.02)
            m.boulons([(-0.38, 0.16, 3.62), (0.38, 0.16, 3.62)], "clair", axe="y")
    m.tour([(3.3, 0.02), (3.3, 0.14), (0.9, 0.2), (0.9, 0.05)], (0, 0, 0), "noir", 32)
    for i in range(12):  # ressorts
        with m.dans(rot=(0, i * 30, 0)):
            m.boite((0.16, 0.12, 0.7), (0, 0.2, 2.95), "clair", ch=0.02)
    m.tore(2.45, 0, (0, 0.24, 0), "NeonA", 32, carre=(0.3, 0.1))
    for k in range(3):  # flèches vers l'avant
        z = -1.2 + k * 0.85
        m.poser([(-0.9, 0.26, z + 0.55), (0, 0.26, z), (0.9, 0.26, z + 0.55), (0.9, 0.26, z + 0.95), (0, 0.26, z + 0.4), (-0.9, 0.26, z + 0.95),
                 (-0.9, 0.14, z + 0.55), (0, 0.14, z), (0.9, 0.14, z + 0.55), (0.9, 0.14, z + 0.95), (0, 0.14, z + 0.4), (-0.9, 0.14, z + 0.95)],
                [(0, 5, 4, 1), (1, 4, 3, 2), (6, 7, 10, 11), (7, 8, 9, 10), (0, 1, 7, 6), (1, 2, 8, 7), (2, 3, 9, 8), (3, 4, 10, 9), (4, 5, 11, 10), (5, 0, 6, 11)], "NeonA")
    return m


def grappin():
    m = Modele("PointGrappin")
    m.rocher((1.05, 1.05, 1.05), (0, 0, 0), "NeonA", 1, rugueux=0, detail=2)
    for i in range(3):
        with m.dans(rot=(0, i * 60, 0)):
            m.tore(1.5, 0, (0, 0, 0), "acier", 28, axe="z", carre=(0.2, 0.34))
    m.tore(1.62, 0, (0, 0, 0), "sombre", 28, carre=(0.34, 0.3))
    for i in range(6):
        with m.dans(rot=(0, i * 60 + 30, 0)):
            m.boite((0.34, 0.5, 0.26), (0, 0, 1.72), "jaune", ch=0.05)
    m.tour([(0.42, 1.4), (0.42, 1.7), (0.2, 1.9), (0.2, 4.6), (0.6, 4.9), (0.6, 5.3)], (0, 0, 0), "acier", 10, lisse=False)
    m.tore(2.2, 0.07, (0, 0, 0), "NeonA", 32, 5)
    return m


def soin():
    m = Modele("Soin")
    a, b = 0.42, 1.25
    croix = [(-a, b), (-a, a), (-b, a), (-b, -a), (-a, -a), (-a, -b), (a, -b), (a, -a), (b, -a), (b, a), (a, a), (a, b)]
    m.prisme(croix, 0.7, (0, 0, 0), "NeonA")
    for s in (-1, 1):
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.boite((0.24, 0.24, 1.0), (sx * 0.62, sy * 0.62, 0), "clair", ch=0.05)
        m.tore(1.62, 0, (0, 0, s * 0.42), "clair", 28, axe="z", carre=(0.16, 0.16))
    return m


def socle():
    m = Modele("SoinSocle")
    m.tour([(2.3, -0.3), (2.3, -0.08), (2.0, 0.18), (1.5, 0.22)], (0, 0, 0), "sombre", 24, lisse=False)
    m.tore(1.75, 0, (0, 0.24, 0), "NeonA", 24, carre=(0.2, 0.12))
    m.tour([(1.0, 0.1), (1.0, 0.3), (0.6, 0.42)], (0, 0, 0), "acier", 16, lisse=False)
    for i in range(4):
        with m.dans(rot=(0, i * 90, 0)):
            m.boite((0.6, 0.5, 0.5), (0, -0.02, 2.15), "clair", ch=0.08)
    return m


def apparition():
    m = Modele("Apparition")
    m.tour([(4.0, -0.2), (4.0, -0.05), (3.8, 0.14), (3.5, 0.16)], (0, 0, 0), "sombre", 32, lisse=False)
    m.tore(3.3, 0, (0, 0.19, 0), "NeonA", 32, carre=(0.22, 0.1))
    m.tore(2.2, 0, (0, 0.18, 0), "acier", 32, carre=(0.7, 0.08))
    for i in range(6):
        with m.dans(rot=(0, i * 60, 0)):
            m.boite((0.5, 0.1, 0.9), (0, 0.2, 2.2), "NeonA")
            m.boite((0.7, 0.32, 0.5), (0, 0.02, 3.85), "clair", ch=0.06)
    m.cyl(1.1, 0.14, (0, 0.16, 0), "acier", 20, lisse=False)
    return m


def roquette():
    return None


def modeles():
    return [trampoline(), grappin(), soin(), socle(), apparition()]
