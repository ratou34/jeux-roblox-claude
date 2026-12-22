"""🌇 Toits de Néo-Cité : le coucher du soleil sur les toits, briques, bois et plantes."""
from decors_outils import *

CLARTE = 1.25
PALETTE = {
    "brique": ((176, 96, 72), 0.0, 0.8, 0.7, {"briques": 1, "usure": 0.6, "salete": 0.6}),
    "brique2": ((196, 140, 104), 0.0, 0.8, 0.7, {"briques": 1, "usure": 0.6, "salete": 0.6}),
    "crepi": ((226, 200, 164), 0.0, 0.85, 0.8, {"fissures": 0.3, "usure": 0.5, "salete": 0.7}),
    "creme": ((236, 220, 190), 0.0, 0.7, 0.5, {"usure": 0.8, "salete": 0.5}),
    "beton": ((158, 148, 142), 0.0, 0.8, 0.9, {"fissures": 0.4, "usure": 0.7, "salete": 0.7}),
    "bois": ((156, 104, 64), 0.0, 0.7, 0.8, {"planches": 1, "usure": 0.8, "salete": 0.6}),
    "vert": ((52, 124, 116), 0.2, 0.55, 0.6, {"usure": 1.0, "salete": 0.6}),
    "orange": ((222, 116, 54), 0.1, 0.55, 0.6, {"usure": 1.0, "salete": 0.6}),
    "acier": ((112, 110, 118), 0.7, 0.42, 0.5, {"usure": 1.0, "salete": 0.7}),
    "sombre": ((62, 58, 68), 0.5, 0.5, 0.5, {"usure": 0.9, "salete": 0.5}),
    "noir": ((30, 28, 36), 0.2, 0.5, 0.3, {}),
    "rouille": ((156, 90, 56), 0.5, 0.7, 1.0, {"usure": 0.8, "salete": 0.9}),
    "affiche": ((44, 40, 70), 0.0, 0.5, 0.4, {"usure": 0.3, "salete": 0.4}),
    "feuille": ((64, 116, 54), 0.0, 0.8, 1.2, {"salete": 0.2}),
    "feuille2": ((112, 158, 64), 0.0, 0.75, 0.8, {"salete": 0.0}),
    "fleur": ((236, 120, 104), 0.0, 0.7, 0.3, {"salete": 0.0}),
    "terre": ((92, 66, 48), 0.0, 0.95, 1.2, {}),
    "solaire": ((34, 58, 118), 0.4, 0.18, 0.3, {"usure": 0.2, "salete": 0.2}),
    "sol": ((168, 152, 142), 0.0, 0.85, 1.2, {"fissures": 0.5, "salete": 0.7}),
    "sol2": ((150, 132, 124), 0.0, 0.85, 1.2, {"fissures": 0.5, "salete": 0.7}),
    "goudron": ((92, 86, 96), 0.0, 0.85, 1.4, {"fissures": 0.6, "salete": 0.5}),
    "pneu": ((30, 29, 33), 0.0, 0.8, 0.4, {}),
}


def sol():
    m = Modele("ToitsSol")
    m.boite((32, 0.06, 32), (0, 0, 0), "noir", ch=0)
    for i in range(6):
        for j in range(6):
            m.boite((5.18, 0.1, 5.18), (-13.33 + i * 5.333, 0.03, -13.33 + j * 5.333), "sol" if (i * 2 + j * 3) % 5 else "sol2", ch=0.05)
    return m


def rue():
    m = Modele("ToitsRueSol")
    m.boite((32, 0.1, 32), (0, 0.03, 0), "goudron", ch=0)
    return m


def fenetre(m, x, y, l, h, volets=None, store=None):
    m.boite((l + 0.6, h + 0.6, 0.35), (x, y, 0.3), "creme", ch=0.08)
    m.boite((l, h, 0.12), (x, y, 0.46), "NeonC", ch=0)
    m.boite((0.16, h, 0.18), (x, y, 0.5), "bois", ch=0)
    m.boite((l, 0.16, 0.18), (x, y + h * 0.16, 0.5), "bois", ch=0)
    m.boite((l + 1.0, 0.3, 0.9), (x, y - h / 2 - 0.4, 0.5), "creme", ch=0.07)
    if volets:
        for s in (-1, 1):
            m.boite((l * 0.42, h + 0.3, 0.18), (x + s * (l * 0.72 + 0.3), y, 0.4), volets, ch=0.04)
            for k in range(5):
                m.boite((l * 0.34, 0.12, 0.1), (x + s * (l * 0.72 + 0.3), y - h * 0.38 + k * h * 0.19, 0.52), volets, rot=(30, 0, 0), ch=0)
    if store:
        with m.dans((x, y + h / 2 + 0.3, 0.4), (28, 0, 0)):
            for k in range(6):
                m.boite((l * 1.1 / 6, 0.12, 1.8), (x * 0 - l * 0.55 + (k + 0.5) * l * 1.1 / 6, 0, 0.9), store if k % 2 else "creme", ch=0)


def facade(v):  # 20 x 10
    m = Modele("ToitsFacade" + v)
    m.seuil = 0.75
    m.boite((20, 10, 0.5), (0, 5, -0.05), "brique" if v == "A" else "crepi" if v == "B" else "brique2", ch=0)
    m.boite((20, 0.7, 1.0), (0, 9.65, 0.35), "creme", ch=0.15)
    for k in range(14):
        m.boite((0.6, 0.5, 0.6), (-9.3 + k * 1.43, 9.1, 0.3), "creme", ch=0.06)
    for s in (-1, 1):
        for k in range(5):
            m.boite((1.5 if k % 2 else 1.1, 1.75, 0.35), (s * (9.25 if k % 2 else 9.45), 1.0 + k * 1.85, 0.22), "creme", ch=0.08)
    if v == "A":  # fenêtres à volets, jardinières, balcon
        for i, x in enumerate((-5.6, 5.6)):
            fenetre(m, x, 5.6, 2.6, 4.0, "vert")
            m.boite((3.6, 0.8, 1.0), (x, 2.55, 0.8), "bois", ch=0.08)
            buisson(m, (x, 3.1, 0.85), (1.7, 0.45, 0.5), ("feuille", "feuille2", "fleur"), i, 9, 0.7)
        m.boite((4.6, 0.4, 1.7), (0, 2.3, 1.0), "creme", ch=0.08)
        fenetre(m, 0, 5.2, 2.4, 5.0)
        for k in range(9):
            m.boite((0.12, 1.7, 0.12), (-2.1 + k * 0.525, 3.3, 1.7), "sombre", ch=0)
        m.tube([(-2.2, 4.2, 0.3), (-2.2, 4.2, 1.7), (2.2, 4.2, 1.7), (2.2, 4.2, 0.3)], 0.1, "sombre", 5)
        m.tube([(8.6, 0, 0.5), (8.6, 8.8, 0.5)], 0.2, "rouille", 6)
        m.ruban([(-2.6, 8.4), (2.6, 8.4)], 0.22, 0.2, 0.5, "NeonB")
    elif v == "B":  # grandes baies, clim, linge qui sèche
        for x in (-6.2, 0, 6.2):
            fenetre(m, x, 6.2, 3.6, 3.0, None, "orange" if x else "vert")
        m.boite((18.4, 0.5, 0.4), (0, 3.4, 0.3), "creme", ch=0.08)
        m.boite((2.8, 1.8, 1.0), (-6.4, 1.8, 0.6), "creme", ch=0.12)
        m.tour([(0.75, 0), (0.75, 0.16), (0.55, 0.16)], (-6.8, 1.8, 1.1), "sombre", 14, "z", lisse=False)
        m.tube([(-3.4, 2.9, 0.5), (0, 2.5, 0.9), (3.6, 2.6, 0.9), (7.4, 3.0, 0.5)], 0.06, "noir", 4)
        for x, l, h, c in ((-1.8, 1.3, 1.5, "orange"), (0.2, 1.0, 1.7, "creme"), (2.0, 1.6, 1.3, "vert"), (4.4, 1.1, 1.6, "fleur")):
            m.boite((l, h, 0.1), (x, 2.55 - h / 2, 0.9), c, ch=0)
        m.tube([(8.9, 0, 0.5), (8.9, 9, 0.5)], 0.2, "vert", 6)
    else:  # boutique
        m.boite((11, 6.4, 0.5), (-3.6, 3.3, 0.3), "vert", ch=0.12)
        for x in (-7.2, -3.6, 0):
            m.boite((3.1, 4.4, 0.14), (x, 3.3, 0.56), "NeonC", ch=0)
            m.boite((3.3, 0.16, 0.2), (x, 4.3, 0.6), "vert", ch=0)
        with m.dans((-3.6, 6.9, 0.5), (32, 0, 0)):  # auvent rayé
            for k in range(12):
                m.boite((0.96, 0.14, 3.2), (-5.3 + k * 0.96, 0, 1.6), "orange" if k % 2 else "creme", ch=0)
                m.boite((0.96, 0.7, 0.1), (-5.3 + k * 0.96, -0.3, 3.2), "orange" if k % 2 else "creme", ch=0)
        m.boite((3.4, 6.6, 0.4), (5.6, 3.3, 0.35), "bois", ch=0.1)
        m.boite((2.0, 1.8, 0.14), (5.6, 4.9, 0.56), "NeonC", ch=0)
        m.cyl(0.16, 0.3, (6.8, 3.0, 0.7), "jaune" if "jaune" in PALETTE else "orange", 8, "z")
        m.boite((3.0, 1.1, 0.3), (5.6, 7.5, 0.4), "affiche", ch=0.05)
        m.ecrire("ICI", 0.7, (5.6, 7.5, 0.6), "NeonB", 0.12, 0.1)
        for x, g in ((-9.0, 1), (3.0, 2), (8.4, 3)):
            m.tour([(0.5, 0), (0.7, 1.1)], (x, 0, 1.0), "orange", 10, lisse=False)
            buisson(m, (x, 1.7, 1.0), 0.75, ("feuille", "feuille2"), g, 7, 0.7)
        m.boite((18, 0.24, 0.16), (0, 8.5, 0.4), "NeonA")
    return m


def facade_simple():  # deux étages d'un coup, léger (20 x 20) : pour le milieu des immeubles et les fonds
    m = Modele("ToitsFacadeD")
    m.boite((20, 20, 0.5), (0, 10, -0.05), "brique", ch=0)
    for s in (-1, 1):
        m.boite((1.2, 20, 0.7), (s * 9.4, 10, 0.3), "creme", ch=0)
    for j in range(2):
        m.boite((20, 0.7, 0.9), (0, 9.6 + j * 10, 0.3), "creme", ch=0.1)
        for i in range(3):
            x, y = -5.8 + i * 5.8, 5.2 + j * 10
            m.boite((3.4, 5.0, 0.3), (x, y, 0.3), "creme", ch=0)
            m.boite((2.7, 4.3, 0.12), (x, y, 0.46), "NeonC" if (i + j * 2) % 3 else "sombre", ch=0)
            m.boite((0.16, 4.3, 0.16), (x, y, 0.5), "bois", ch=0)
            m.boite((3.9, 0.35, 0.9), (x, y - 2.6, 0.5), "creme", ch=0)
            if (i + j) % 2 == 0:
                for s in (-1, 1):
                    m.boite((1.0, 4.5, 0.2), (x + s * 2.3, y, 0.4), "vert", ch=0)
    m.boite((2.6, 1.7, 0.9), (0, 11.7, 0.6), "creme", ch=0.1)
    m.tube([(8.2, 0, 0.45), (8.2, 20, 0.45)], 0.2, "rouille", 5)
    return m


def clim():  # 7 x 4.4 x 4.5, posé au sol
    m = Modele("ToitsClim")
    m.boite((6.8, 3.6, 4.3), (0, 2.3, 0), "creme", ch=0.15)
    for s in (-1, 1):
        m.boite((0.7, 0.5, 4.6), (s * 2.6, 0.25, 0), "sombre", ch=0.06)
        m.tour([(1.55, 4.1), (1.55, 4.55), (1.3, 4.6), (1.25, 4.2)], (s * 1.7, 0, 0), "acier", 20, lisse=False)
        for k in range(5):
            m.boite((0.42, 0.07, 1.15), (s * 1.7 + 0.62 * math.sin(k * 1.257), 4.42, 0.62 * math.cos(k * 1.257)), "sombre", rot=(0, k * 72, 22), ch=0)
        for k in range(4):
            m.boite((2.7, 0.07, 0.07), (s * 1.7, 4.6, 0), "acier", rot=(0, k * 45, 0), ch=0)
        with m.dans(rot=(0, 0 if s > 0 else 180, 0)):
            m.grille(2.6, 2.3, (-1.6, 2.3, 2.2), "acier", "acier", 8)
            m.grille(2.6, 2.3, (1.6, 2.3, 2.2), "acier", "acier", 8)
            m.boite((0.14, 2.8, 3.6), (3.42, 2.3, 0), "vert", ch=0.05)
    m.tube([(3.4, 1.0, 1.2), (3.9, 1.0, 1.2), (3.9, 0.25, 1.2)], 0.16, "rouille", 6)
    return m


def citerne():  # rayon 4, 14 de haut
    m = Modele("ToitsCiterne")
    m.tour([(3.95, 5.1), (4.0, 8.5), (3.9, 12)], (0, 0, 0), "bois", 20, lisse=False)
    for y in (5.7, 7.6, 9.5, 11.4):
        m.tore(4.02, 0, (0, y, 0), "rouille", 20, carre=(0.2, 0.28))
    m.tour([(4.6, 11.8), (4.6, 12.1), (0.5, 14.3), (0.3, 14.7)], (0, 0, 0), "rouille", 20, lisse=False)
    m.cyl(4.2, 0.5, (0, 4.95, 0), "sombre", 16, lisse=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((0.6, 5, 0.6), (sx * 2.6, 2.5, sz * 2.6), "acier", ch=0.08)
            m.boite((1.2, 0.3, 1.2), (sx * 2.6, 0.15, sz * 2.6), "beton", ch=0.06)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            m.tube([(-2.6, 0.5, 2.6), (2.6, 4.6, 2.6)], 0.11, "acier", 5)
            m.tube([(2.6, 0.5, 2.6), (-2.6, 4.6, 2.6)], 0.11, "acier", 5)
    for s in (-0.5, 0.5):
        m.tube([(s, 0, 4.4), (s, 12, 4.25)], 0.08, "acier", 4)
    for k in range(12):
        m.boite((1.0, 0.1, 0.1), (0, 0.8 + k, 4.38), "acier", ch=0)
    m.tube([(0, 5, 0), (0, 0, 0)], 0.35, "rouille", 7)
    return m


def antenne():  # 26 de haut
    m = Modele("ToitsAntenne")
    m.boite((2.6, 1, 2.6), (0, 0.5, 0), "beton", ch=0.15)
    c = [(0.9, 0.9), (-0.9, 0.9), (-0.9, -0.9), (0.9, -0.9)]
    for x, z in c:
        m.tube([(x, 1, z), (x * 0.3, 22, z * 0.3)], 0.12, "orange", 5)
    for i in range(9):
        y = 1 + i * 2.35
        k, k2 = 1 - 0.7 * (y - 1) / 21, 1 - 0.7 * (y + 1.35) / 21
        for j in range(4):
            a, b = c[j], c[(j + 1) % 4]
            m.tube([(a[0] * k, y, a[1] * k), (b[0] * k2, y + 2.35, b[1] * k2)], 0.06, "creme" if i % 2 else "orange", 4)
    m.tube([(0, 21, 0), (0, 26, 0)], 0.1, "acier", 5)
    m.rocher((0.5, 0.5, 0.5), (0, 26.3, 0), "NeonA", detail=1, rugueux=0)
    for y, a, s in ((9, 20, 1.5), (14, 200, 1.1)):  # paraboles
        with m.dans((0, y, 0), (0, a, 0)):
            m.tour([(0.2, 0), (s, 0.45), (s * 1.05, 0.5), (s * 0.96, 0.52), (0.2, 0.12)], (0, 0, 0.8), "creme", 18, "z")
            m.tube([(0, 0, 1.0), (0, 0, 1.9)], 0.06, "acier", 4)
    for y in (17, 19):
        m.boite((3.4, 0.14, 0.14), (0, y, 0), "acier", ch=0)
        for k in range(5):
            m.boite((0.08, 0.08, 1.4), (-1.4 + k * 0.7, y, 0), "acier", ch=0)
    return m


def abri():  # 9 x 8.6 x 7
    m = Modele("ToitsAbri")
    m.boite((9, 8, 7), (0, 4, 0), "brique2", ch=0.1)
    m.boite((10, 0.6, 8), (0, 8.3, 0), "creme", ch=0.12)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((0.9, 8, 0.9), (sx * 4.25, 4, sz * 3.25), "creme", ch=0.1)
    m.boite((4.2, 6.6, 0.3), (-1.5, 3.3, 3.55), "creme", ch=0.08)
    m.boite((3.4, 5.9, 0.2), (-1.5, 3.0, 3.72), "vert", ch=0.06)
    for y in (1.6, 4.3):
        m.boite((2.5, 2.0, 0.12), (-1.5, y, 3.84), "vert", ch=0.05)
    m.boite((0.16, 0.6, 0.3), (-0.2, 2.9, 3.95), "orange", ch=0.03)
    m.boite((4.0, 0.24, 0.4), (-1.5, 6.9, 3.8), "NeonA")
    m.boite((2.2, 2.4, 0.14), (2.7, 4.6, 3.58), "NeonC", ch=0)
    m.boite((2.7, 0.24, 0.5), (2.7, 3.25, 3.7), "creme", ch=0.05)
    for k in range(3):
        m.boite((0.12, 2.4, 0.16), (2.0 + k * 0.7, 4.6, 3.68), "sombre", ch=0)
    with m.dans(rot=(0, 180, 0)):
        m.grille(3.4, 2.6, (0, 4.4, 3.56), "acier", "acier", 6)
    m.tour([(0.6, 8.5), (0.6, 10), (0.9, 10.1), (0.9, 10.5)], (2.8, 0, -1.8), "rouille", 10, lisse=False)
    buisson(m, (-3, 8.9, -1.5), (1.4, 0.7, 1.4), ("feuille", "feuille2", "fleur"), 3, 30, 0.6)
    return m


def panneau():  # 40 x 20 x 2, centré
    m = Modele("ToitsPanneau")
    m.boite((39, 19, 1.3), (0, 0, 0), "affiche", ch=0.1)
    for y in (-9.7, 9.7):
        m.boite((40.6, 0.9, 2.4), (0, y, 0), "bois", ch=0.15)
    for s in (-1, 1):
        m.boite((0.9, 20, 2.4), (s * 19.9, 0, 0), "bois", ch=0.15)
    for cote in (0, 180):
        with m.dans(rot=(0, cote, 0)):
            m.ruban([(-18.9, -8.8), (18.9, -8.8), (18.9, 8.8), (-18.9, 8.8)], 0.26, 0.18, 0.76, "NeonB", True)
            for i in range(5):  # spots qui éclairent l'affiche
                x = -14 + i * 7
                m.tube([(x, 10, 0.8), (x, 10.8, 1.6), (x, 10.6, 2.4)], 0.09, "sombre", 4)
                m.boite((1.2, 0.4, 0.8), (x, 10.5, 2.6), "sombre", rot=(35, 0, 0), ch=0.06)
            for i in range(6):
                m.boite((0.06, 17.4, 0.05), (-15 + i * 6, 0, 0.67), "noir", ch=0)
    return m


def art_soleil():  # soleil couchant sur les vagues
    m = Modele("ToitsArtSoleil")
    m.ruban(arc(0, -1.5, 6.6, 0, 180, 26), 0.34, 0.2, 0, "NeonA")
    for k in range(5):
        y = -1.5 + k * 1.25
        x = math.sqrt(max(0, 6.6 ** 2 - (y + 1.5) ** 2)) - 0.5
        m.ruban([(-x, y), (x, y)], 0.5 - k * 0.08, 0.2, 0, "NeonA")
    for k in range(3):
        y = -3.6 - k * 1.6
        l = 16 - k * 2
        m.ruban([(-l + i * l / 20, y + 0.5 * math.sin(i * 0.62 + k)) for i in range(41)], 0.26, 0.2, 0, "NeonB")
    for s in (-1, 1):
        for i in range(3):
            x, y = s * (10 + i * 2.4), 3.6 + i * 1.3
            m.ruban(lisser([(x - 1.2, y + 0.5), (x - 0.5, y + 0.6), (x, y), (x + 0.5, y + 0.6), (x + 1.2, y + 0.5)]), 0.2, 0.18, 0, "NeonB")
    return m


def art_chat():  # un chat qui guette, sur un toit
    m = Modele("ToitsArtChat")
    corps = [(-7, -5.2), (-7.4, -2.5), (-6.4, 0.4), (-4.4, 1.8), (-4.8, 3.6), (-4.6, 6.2), (-3.0, 5.0), (-1.2, 5.0), (0.4, 6.2), (0.6, 3.6), (0.1, 2.0), (-0.8, 1.0),
             (0.6, -0.8), (1.0, -3.0), (0.8, -5.2)]
    m.neon([corps], "NeonA", 0.34, 0.2)
    m.neon([[(0.8, -4.6), (4, -5.0), (6.8, -3.4), (7.2, -0.6), (5.8, 0.8), (4.6, -0.2), (5.2, -1.6)]], "NeonA", 0.34, 0.2)
    for x in (-3.5, -0.7):
        m.neon([[(x - 0.7, 3.5), (x, 4.0), (x + 0.7, 3.5), (x, 3.1), (x - 0.7, 3.5)]], "NeonB", 0.18, 0.2)
    m.neon([[(-2.4, 2.7), (-2.1, 2.4), (-1.8, 2.7)], [(-2.1, 2.4), (-2.1, 2.0)]], "NeonB", 0.16, 0.2, courbe=False)
    for s in (-1, 1):
        for k in range(2):
            m.ruban([(-2.1 + s * 1.2, 2.5 - k * 0.4), (-2.1 + s * 4.2, 2.9 - k * 1.0)], 0.12, 0.18, 0, "NeonB")
    m.ruban([(-15, -5.6), (15, -5.6)], 0.3, 0.2, 0, "NeonB")
    m.ruban(arc(11, 3.2, 2.6, 60, 300, 18), 0.3, 0.2, 0, "NeonB")
    m.ruban(arc(12.2, 3.2, 2.2, 90, 270, 14), 0.24, 0.2, 0, "NeonB")
    return m


def art_sauter():
    m = Modele("ToitsArtSaut")
    m.ecrire("SAUTE", 5.0, (-4.2, 2.6, 0), "NeonA", 0.5, 0.22)
    m.ecrire("COURS", 3.4, (-6.0, -4.0, 0), "NeonB", 0.4, 0.22)
    for k in range(4):
        m.ruban([(5.4 + k * 2.7, -6), (8.2 + k * 2.7, -2.9), (5.4 + k * 2.7, 0.2)], 0.55, 0.2, 0, "NeonB")
    m.ruban([(-17, -7.2), (3, -7.2)], 0.24, 0.2, 0, "NeonA")
    return m


def passerelle():  # 7 de large, 8 de long, le dessus est à y = 0
    m = Modele("ToitsPasserelle")
    for k in range(10):
        m.boite((6.6, 0.3, 0.72), (0, -0.16, -3.6 + k * 0.8), "bois", ch=0.05)
    for s in (-1, 1):
        m.boite((0.4, 0.9, 8), (s * 3.3, -0.5, 0), "sombre", ch=0.06)
        for z in (-2, 2):
            m.boite((0.28, 3.4, 0.28), (s * 3.4, 1.4, z), "vert", ch=0.05)
        m.tube([(s * 3.4, 3.05, -4), (s * 3.4, 3.05, 4)], 0.14, "vert", 6)
        m.tube([(s * 3.4, 1.6, -4), (s * 3.4, 1.6, 4)], 0.07, "acier", 4)
        m.boite((0.14, 0.14, 8), (s * 3.12, 0.08, 0), "NeonB")
    m.boite((6.4, 0.6, 0.5), (0, -0.9, 0), "sombre", ch=0.06)
    return m


def voiture():  # petite fourgonnette : 5.4 x 4.4 x 12, avant vers -z
    m = Modele("ToitsVoiture")
    with m.dans(rot=(0, -90, 0)):
        m.prisme([(-5.9, 0.7), (5.8, 0.7), (5.9, 4.0), (5.4, 4.5), (-1.6, 4.5), (-3.4, 2.8), (-5.7, 2.4)], 4.8, (0, 0, 0), "vert")
        m.prisme([(-5.95, 1.5), (5.95, 1.5), (5.95, 2.3), (-5.8, 2.3)], 4.9, (0, 0, 0), "creme")
        for s in (-1, 1):
            m.prisme([(-3.0, 2.7), (-0.6, 2.7), (-0.6, 4.05), (-1.6, 4.05)], 0.06, (0, 0, s * 2.42), "noir")
            for x in (1.2, 3.8):
                m.boite((2.1, 1.2, 0.06), (x, 3.3, s * 2.42), "noir", ch=0)
        m.boite((5.4, 0.25, 4.2), (2.0, 4.62, 0), "bois", ch=0.05)
        for x in (0.6, 3.2):
            m.boite((1.9, 1.0, 2.4), (x, 5.2, 0), "orange" if x < 1 else "bois", ch=0.12)
    with m.dans((0, 3.35, -2.6), (46, 0, 0)):
        m.boite((4.2, 2.3, 0.08), (0, 0.15, 0), "noir", ch=0)
    for sx in (-1, 1):
        for z in (-3.7, 3.7):
            m.cyl(1.1, 0.8, (sx * 2.25, 1.1, z), "pneu", 16, "x")
            m.tour([(0.6, 0), (0.6, 0.12), (0.2, 0.2)], (sx * 2.64, 1.1, z), "creme", 12, "x", rot=(0, 0 if sx > 0 else 180, 0), lisse=False)
        m.cyl(0.5, 0.2, (sx * 1.6, 1.9, -5.86), "NeonC", 14, "z")
        m.boite((0.4, 0.8, 0.16), (sx * 2.0, 2.6, 5.94), "NeonA")
    m.boite((4.9, 0.5, 0.5), (0, 0.85, -5.9), "creme", ch=0.1)
    m.boite((4.9, 0.5, 0.5), (0, 0.85, 5.9), "creme", ch=0.1)
    return m


def jardin():  # bac de 4 x 18
    m = Modele("ToitsJardin")
    m.boite((4, 1.9, 18), (0, 0.95, 0), "bois", ch=0.1)
    m.boite((3.5, 0.2, 17.5), (0, 1.86, 0), "terre", ch=0)
    for s in (-1, 1):
        for z in (-8.7, -2.9, 2.9, 8.7):
            m.boite((0.3, 2.1, 0.5), (s * 2.05, 1.0, z), "sombre", ch=0.05)
        m.boite((0.12, 0.16, 17.8), (s * 2.08, 1.6, 0), "NeonB")
    for q in range(5):
        buisson(m, ((-1) ** q * 0.3, 2.9 + 0.3 * (q % 2), -7 + q * 3.5), (1.6, 1.3, 1.7), ("feuille", "feuille2", "feuille2", "fleur"), q, 70, 0.75)
    m.tube([(0, 2, 5), (0.2, 5, 5.1), (-0.2, 7.4, 5)], 0.2, "bois", 6)
    buisson(m, (0, 8.2, 5), (2.0, 1.7, 2.0), ("feuille", "feuille2"), 9, 90, 0.8)
    return m


def solaire():  # comme un coin de 16 x 4 x 6 (monte vers +z)
    m = Modele("ToitsSolaire")
    a = math.degrees(math.atan2(4, 6))
    with m.dans(rot=(-a, 0, 0)):
        m.boite((16, 0.35, 7.2), (0, -0.05, 0), "acier", ch=0.08)
        for i in range(6):
            for j in range(3):
                m.boite((2.5, 0.12, 2.2), (-6.6 + i * 2.64, 0.16, -2.35 + j * 2.35), "solaire", ch=0.03)
    for x in (-6.5, 0, 6.5):
        m.boite((0.4, 3.8, 0.4), (x, -0.1, 2.7), "sombre", ch=0.05)
        m.boite((0.4, 0.3, 5.8), (x, -1.85, 0), "sombre", ch=0.05)
        m.tube([(x, -1.8, -0.5), (x, 1.2, 2.6)], 0.12, "sombre", 4)
    m.boite((15.6, 0.16, 0.2), (0, 2.05, 3.05), "NeonB")
    return m


def bus():  # abri de bus : 12 x 9.4 x 5, ouvert vers -z
    m = Modele("ToitsBus")
    m.boite((12.4, 0.6, 5.4), (0, 9, 0), "vert", ch=0.15)
    m.boite((12, 0.3, 5), (0, 9.4, 0), "bois", ch=0.05)
    for x in (-5.7, 0, 5.7):
        m.boite((0.5, 9, 0.5), (x, 4.5, 2.2), "vert", ch=0.08)
    m.boite((11.4, 5.4, 0.12), (0, 5.4, 2.2), "Verre", ch=0)
    m.boite((11.4, 1.4, 0.3), (0, 1.6, 2.2), "bois", ch=0.05)
    for k in range(4):
        m.boite((9, 0.2, 0.44), (0, 1.6, -0.2 + k * 0.5), "bois", ch=0.05)
    for x in (-3.8, 3.8):
        m.boite((0.5, 1.5, 1.8), (x, 0.75, 0.6), "sombre", ch=0.08)
    m.boite((3.0, 4.6, 0.3), (-4.0, 5.2, 1.95), "affiche", ch=0.05)
    m.ruban(arc(-4.0, 5.0, 1.0, 0, 180, 12), 0.18, 0.12, 1.75, "NeonA")
    m.ruban([(-5.2, 4.6), (-2.8, 4.6)], 0.16, 0.12, 1.75, "NeonB")
    m.boite((12.2, 0.24, 0.24), (0, 8.95, -2.72), "NeonA")
    return m


def lampadaire():  # 14
    m = Modele("ToitsLampadaire")
    m.tour([(0.9, 0), (0.9, 0.8), (0.5, 1.2), (0.36, 1.6), (0.3, 11.6)], (0, 0, 0), "vert", 10, lisse=False)
    for y in (4, 8):
        m.tore(0.4, 0, (0, y, 0), "orange", 10, carre=(0.2, 0.3))
    for s in (-1, 1):
        m.tube(lisser([(0, 11.2, 0), (s * 0.8, 12.8, 0), (s * 2.0, 13.4, 0), (s * 2.6, 12.9, 0)]), 0.14, "vert", 6)
        m.tour([(0.2, 0.9), (0.9, 0.2), (0.9, 0)], (s * 2.6, 12.1, 0), "vert", 12, lisse=False)
        m.rocher((0.62, 0.62, 0.62), (s * 2.6, 12.0, 0), "NeonC", detail=1, rugueux=0)
    m.tour([(0.6, 0), (0.9, 0.7)], (0, 9.0, 0.9), "bois", 10, lisse=False)
    buisson(m, (0, 9.9, 0.9), 0.8, ("feuille", "feuille2", "fleur"), 4, 24, 0.5)
    return m


def heliport():  # rayon 15, hauteur 1.4
    m = Modele("ToitsHeliport")
    m.tour([(15, 0), (15, 1.0), (14.6, 1.38), (14.2, 1.4)], (0, 0, 0), "beton", 36, lisse=False)
    m.tore(13.4, 0, (0, 1.42, 0), "orange", 40, carre=(0.7, 0.06))
    for x in (-3.4, 3.4):
        m.boite((1.9, 0.08, 11), (x, 1.42, 0), "creme", ch=0)
    m.boite((5.2, 0.08, 1.9), (0, 1.42, 0), "creme", ch=0)
    for i in range(12):
        with m.dans(rot=(0, i * 30, 0)):
            m.cyl(0.36, 0.24, (0, 1.5, 14.0), "NeonA" if i % 2 else "NeonB", 8)
            m.boite((3.6, 0.5, 0.4), (0, 0.6, 15.0), "sombre", ch=0.06)
    return m


def muret():  # 10 x 3 x 3, posé : un bac de briques plein de plantes
    m = Modele("ToitsMuret")
    m.boite((9.8, 2.5, 2.8), (0, 1.25, 0), "brique2", ch=0.08)
    m.boite((10.2, 0.45, 3.1), (0, 2.6, 0), "creme", ch=0.1)
    m.boite((9.2, 0.14, 2.2), (0, 2.82, 0), "terre", ch=0)
    for q in range(4):
        buisson(m, (-3.4 + q * 2.3, 3.0, 0.1 * (-1) ** q), (1.2, 0.5, 1.0), ("feuille", "feuille2", "fleur"), 20 + q, 22, 0.55)
    return m


def bloc():  # 4 x 5 x 4, posé : armoire technique
    m = Modele("ToitsBloc")
    m.boite((3.8, 4.8, 3.8), (0, 2.5, 0), "orange", ch=0.15)
    m.boite((4.2, 0.4, 4.2), (0, 4.95, 0), "sombre", ch=0.1)
    m.boite((4.1, 0.4, 4.1), (0, 0.2, 0), "sombre", ch=0.1)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            if a % 2:
                m.grille(2.8, 3.2, (0, 2.6, 1.95), "sombre", "acier", 8)
            else:
                m.plaque(3.0, 3.8, (0, 2.6, 1.95), "orange", "acier", ep=0.16)
                m.boite((1.6, 0.2, 0.12), (0, 3.9, 2.08), "NeonB")
    return m


def tour():  # tour du fond : 32 x 120 x 32
    m = Modele("ToitsTour")
    for l, y, h, mat in ((32, 0, 78, "brique"), (26, 78, 26, "brique2"), (18, 104, 14, "crepi")):
        m.boite((l, h, l), (0, y + h / 2, 0), mat, ch=0.3)
        m.boite((l + 2, 1.6, l + 2), (0, y + h - 0.6, 0), "creme", ch=0.3)
        for a in range(4):
            with m.dans(rot=(0, a * 90, 0)):
                n = max(3, int(l / 6))
                for k in range(n + 1):
                    m.boite((1.0, h, 0.8), (-l / 2 + k * l / n, y + h / 2, l / 2 + 0.1), "creme" if k % 2 == 0 else mat, ch=0)
                for q in range(int(h / 9)):
                    for k in range(n):
                        if (q * 7 + k * 5 + a * 3) % 5:
                            m.boite((l / n - 2.0, 3.6, 0.3), (-l / 2 + (k + 0.5) * l / n, y + 6 + q * 9, l / 2 + 0.12), "NeonC")
    m.tour([(9, 118), (9, 121), (2, 129), (0.4, 142)], (0, 0, 0), "vert", 12, lisse=False)
    m.boite((22, 0.9, 0.8), (0, 100, 13.6), "NeonA")
    m.boite((22, 0.9, 0.8), (0, 100, -13.6), "NeonB")
    return m


def dirigeable():  # avant vers -z, 14 de long
    m = Modele("ToitsDirigeable")
    m.tour([(0.2, -7), (1.5, -5.8), (2.5, -3), (2.7, 0), (2.4, 3), (1.4, 5.8), (0.5, 7)], (0, 0, 0), "orange", 14, "z")
    for z in (-3, 0, 3):
        m.tore(2.72 - abs(z) * 0.08, 0, (0, 0, z), "creme", 14, axe="z", carre=(0.14, 0.4))
    m.boite((1.5, 1.2, 4.2), (0, -3.0, -0.6), "bois", ch=0.2)
    m.boite((1.56, 0.5, 3.0), (0, -2.9, -0.8), "NeonC")
    for a in range(4):
        with m.dans(rot=(0, 0, a * 90 + 45)):
            m.boite((0.16, 2.2, 2.4), (0, 2.4, 5.4), "vert", ch=0.04)
    for s in (-1, 1):
        m.cyl(0.45, 1.4, (s * 1.5, -2.8, 0.6), "acier", 10, "z")
        m.boite((0.16, 0.16, 8), (s * 2.5, -0.9, 0), "NeonB")
    return m


def modeles():
    return [sol(), rue(), facade("A"), facade("B"), facade("C"), facade_simple(), clim(), citerne(), antenne(), abri(), panneau(), art_soleil(), art_chat(), art_sauter(),
            passerelle(), voiture(), jardin(), solaire(), bus(), lampadaire(), heliport(), muret(), bloc(), tour(), dirigeable()]
