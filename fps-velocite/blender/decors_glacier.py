"""🧊 Base boréale, 2e partie : glace, falaises, montagnes, laboratoires, luge."""
from decors_outils import *
from decors_outils import _icosphere
from mathutils import noise

CLARTE = 1.0
PALETTE = {
    "neige": ((232, 238, 246), 0.0, 0.82, 0.7, {"usure": 0, "salete": 0.12}),
    "neige2": ((204, 218, 236), 0.0, 0.82, 0.8, {"usure": 0, "salete": 0.15}),
    "glace": ((128, 188, 226), 0.05, 0.2, 0.8, {"fissures": 0.55, "usure": 0.7, "salete": 0.1}),
    "glace2": ((88, 150, 204), 0.05, 0.18, 0.8, {"fissures": 0.6, "usure": 0.7, "salete": 0.1}),
    "glace3": ((168, 214, 240), 0.05, 0.24, 0.8, {"fissures": 0.4, "usure": 0.6, "salete": 0.1}),
    "roche": ((112, 126, 152), 0.0, 0.9, 1.8, {"fissures": 0.6, "salete": 0.5}),
    "roche2": ((88, 100, 124), 0.0, 0.9, 1.8, {"fissures": 0.6, "salete": 0.5}),
    "marine": ((40, 58, 94), 0.15, 0.45, 0.4, {"panneaux": 0.7, "usure": 0.8, "salete": 0.5}),
    "orange": ((242, 116, 34), 0.05, 0.45, 0.4, {"panneaux": 0.7, "usure": 0.8, "salete": 0.5}),
    "peinture": ((242, 116, 34), 0.05, 0.4, 0.3, {"usure": 0.8, "salete": 0.4}),
    "blanc": ((228, 233, 240), 0.05, 0.45, 0.35, {"panneaux": 0.7, "usure": 0.6, "salete": 0.5}),
    "acier": ((138, 148, 164), 0.7, 0.36, 0.4, {"usure": 1.0, "salete": 0.4}),
    "sombre": ((50, 57, 70), 0.5, 0.45, 0.4, {"usure": 0.9, "salete": 0.4}),
    "noir": ((24, 27, 34), 0.2, 0.5, 0.3, {}),
    "vitre": ((40, 76, 104), 0.5, 0.12, 0.2, {"usure": 0, "salete": 0.2}),
    "bois": ((150, 108, 70), 0.0, 0.75, 1.0, {"planches": 0.9, "usure": 0.8, "salete": 0.6}),
}


def eclat(m, c, r, h, mat, graine, cap=None, seg=6, penche=(0, 0), haut=0.8, biais=0.35, tour=0.0):
    """Éclat de glace : un prisme irrégulier au sommet cassé en biais. r = (rx, rz) ; cap = neige dessus."""
    al = random.Random(graine)
    A = sorted((i + al.uniform(-0.28, 0.28)) / seg * 2 * math.pi for i in range(seg))
    R = [al.uniform(0.82, 1.08) for _ in range(seg)]
    dx, dz = al.uniform(-1, 1) * biais, al.uniform(-1, 1) * biais
    bas = [(r[0] * q * math.cos(a), 0, r[1] * q * math.sin(a)) for a, q in zip(A, R)]
    mil = [(x * (haut + 1) / 2 * al.uniform(0.97, 1.05), h * al.uniform(0.45, 0.6), z * (haut + 1) / 2 * al.uniform(0.97, 1.05)) for x, _, z in bas]
    top = [(x * haut, h * (1 + dx * x / r[0] * 0.5 + dz * z / r[1] * 0.5) , z * haut) for x, _, z in bas]
    with m.dans(c, (penche[0], math.degrees(tour), penche[1])):
        v = bas + mil + top
        f = [tuple(range(seg))]
        for k in range(2):
            f += [(k * seg + i, (k + 1) * seg + i, (k + 1) * seg + (i + 1) % seg, k * seg + (i + 1) % seg) for i in range(seg)]
        f.append(tuple(2 * seg + i for i in range(seg))[::-1])
        m.poser(v, f, mat)
        if cap:
            e = min(r) * 0.12 + 0.12
            a = [(x * 1.05, y - e * 0.5, z * 1.05) for x, y, z in top]
            b = [(x * 1.02, y + e, z * 1.02) for x, y, z in top]
            d = [(x * 0.7, y + e * 1.7, z * 0.7) for x, y, z in top]
            v = a + b + d
            f = [tuple(range(seg))]
            for k in range(2):
                f += [(k * seg + i, (k + 1) * seg + i, (k + 1) * seg + (i + 1) % seg, k * seg + (i + 1) % seg) for i in range(seg)]
            f.append(tuple(2 * seg + i for i in range(seg))[::-1])
            m.poser(v, f, cap, True)


def congere(m, c, r, graine, mat="neige", detail=2):
    m.rocher(r, c, mat, graine, detail=detail, rugueux=0.16)


def nappe(m, l, p, c, graine, haut=0.9, nx=16, nz=9):
    """Neige posée sur un toit plat : épaisse au milieu, fine sur les bords."""
    v = []
    for i in range(nx + 1):
        for j in range(nz + 1):
            u, w = i / nx * 2 - 1, j / nz * 2 - 1
            bord = min(1.0, (1 - abs(u)) * 5) * min(1.0, (1 - abs(w)) * 3)
            b = noise.noise(Vector((u * l * 0.09, w * p * 0.09, graine))) * 0.5 + 0.55
            e = 1 + 0.03 * noise.noise(Vector((u * 6, w * 6, graine + 5)))
            v.append((u * l / 2 * e, bord ** 0.6 * haut * (0.35 + b), w * p / 2 * e))
    f = [(i * (nz + 1) + j, i * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j) for i in range(nx) for j in range(nz)]
    with m.dans(c):
        m.poser(v, f, "neige", True)


def glacons(m, x0, x1, y, z, n, graine, mat="glace3", grand=3.5):
    """Stalactites sous une corniche."""
    al = random.Random(graine)
    for i in range(n):
        h = al.uniform(0.25, 1.0) * grand
        r = 0.12 + h * 0.07
        m.tour([(0.02, -h), (r * 0.5, -h * 0.5), (r, 0.2)], (x0 + (i + al.random()) * (x1 - x0) / n, y, z + al.uniform(-0.3, 0.3)), mat, 5, lisse=False)


def serac(nom, graine, trois):  # un mur de glace : 10 x 20 x 7,5 au milieu, posé
    m = Modele(nom)
    al = random.Random(graine)
    # le cœur : la boîte où l'on court (faces planes)
    eclat(m, (0, -1.5, 0), (6.1, 4.7), 20.5, "glace", graine, "neige", 7, haut=0.93, biais=0.16)
    for i, (x, z, r, h, t) in enumerate(trois):
        eclat(m, (x, -1.2, z), (r, r * 0.85), h, ("glace2", "glace3", "glace")[i % 3], graine * 7 + i, "neige" if i % 2 == 0 else None, 6, (al.uniform(-5, 5), al.uniform(-7, 7)), 0.72, 0.5, t)
    for i in range(6):
        a = i * 1.05 + graine
        congere(m, (math.cos(a) * 5.6, -0.2, math.sin(a) * 4.6), (2.6, al.uniform(0.7, 1.3), 2.2), graine * 3 + i, detail=1)
    return m


def falaise(nom, graine):  # 34 x 22, face vers +z, dépasse d'environ 1
    m = Modele(nom)
    al = random.Random(graine)
    x, i = -17.0, 0
    while x < 16.9:
        l = min(17 - x, al.uniform(2.6, 5.2))
        if 17 - x - l < 1.6:
            l = 17 - x
        d, h = al.uniform(0.25, 1.05), al.uniform(17.5, 21.4)
        t = al.uniform(-0.25, 0.25)
        # colonne à deux facettes, avec une cassure à mi-hauteur
        y1 = al.uniform(7, 14)
        v = []
        for y, e in ((-0.5, d * 1.05), (y1, d), (y1 + 0.5, d * 0.62), (h, d * 0.5)):
            v += [(x - 0.05, y, -1.2), (x + 0.02, y, e * 0.55), (x + l * (0.5 + t), y, e), (x + l - 0.02, y, e * 0.5), (x + l + 0.05, y, -1.2)]
        f = []
        for k in range(3):
            f += [(k * 5 + q, k * 5 + q + 1, k * 5 + q + 6, k * 5 + q + 5) for q in range(4)]
        f.append((15, 16, 17, 18, 19))
        m.poser(v, f, ("glace", "glace2", "glace", "glace3")[i % 4])
        x += l
        i += 1
    m.boite((34, 5, 1), (0, 19.4, -0.7), "glace3", ch=0)
    # la corniche de neige et ses stalactites
    n = 12
    prof = [(-1.6, 20.6), (0.3, 20.2), (1.3, 20.7), (1.5, 21.4), (0.9, 22.1), (-1.6, 22.3)]
    v = []
    for q in range(n + 1):
        k = 1 + 0.32 * math.sin(q * 1.7 + graine) * (0 if q in (0, n) else 1)
        v += [(-17 + 34 * q / n, 22.1 + (y - 22.1) * k, z * k if z > 0 else z) for z, y in prof]
    s = len(prof)
    m.poser(v, [(q * s + a, q * s + a + 1, (q + 1) * s + a + 1, (q + 1) * s + a) for q in range(n) for a in range(s - 1)], "neige", True)
    glacons(m, -16.5, 16.5, 20.5, 0.9, 22, graine)
    for q in range(5):
        congere(m, (-14 + q * 7 + al.uniform(-1, 1), -0.2, 1.0), (4.2, al.uniform(0.8, 1.6), 1.3), graine + q, detail=1)
    return m


def lame():  # 38 x 21 x 3,4 : un mur pour courir ; centré en x et z, posé
    m = Modele("GlacierLame")
    al = random.Random(5)
    for s in (0, 180):
        with m.dans(rot=(0, s, 0)):
            x = -19.0
            i = 0
            while x < 18.9:
                l = min(19 - x, al.uniform(4, 7.5))
                if 19 - x - l < 2:
                    l = 19 - x
                h = 19.6 + al.uniform(-0.5, 0.7)
                d = 1.72 + al.uniform(-0.1, 0.12)
                m.poser([(x, -1, 0), (x + l, -1, 0), (x + l, -1, d + 0.15), (x, -1, d + 0.15), (x, h, 0), (x + l, h, 0), (x + l, h, d - 0.1), (x, h, d - 0.1)],
                        [(0, 1, 2, 3), (4, 7, 6, 5), (3, 2, 6, 7), (0, 3, 7, 4), (1, 5, 6, 2)], ("glace", "glace3", "glace2")[i % 3])
                x += l
                i += 1
            for y in (13.7, 14.4):
                m.boite((37.4, 0.2 if y > 14 else 0.5, 0.3), (0, y, 1.8), "NeonB" if y < 14 else "sombre", ch=0)
            for k in range(6):
                m.boite((0.5, 2.0, 0.5), (-17.5 + k * 7, 13.9, 1.75), "acier", ch=0.1)
                m.cyl(0.2, 0.6, (-17.5 + k * 7, 13.9, 2.0), "sombre", 6, "z")
            for q in range(6):
                congere(m, (-16 + q * 6.4, -0.1, 2.6), (3.8, al.uniform(0.9, 1.8), 1.7), 60 + q + s, detail=1)
    nappe(m, 38.6, 4.4, (0, 19.7, 0), 90, 1.2, 18, 5)
    return m


def arche():  # une arche de glace en travers du canyon (le long de z) : 60 de large, 36 de haut
    m = Modele("GlacierArche")
    al = random.Random(8)
    n = 13
    for i in range(n):
        t = i / (n - 1)
        a = math.pi * (0.03 + 0.94 * t)
        z, y = -26.5 * math.cos(a), 31 * math.sin(a) ** 0.62
        t2 = (i + 0.01) / (n - 1)
        pente = math.degrees(math.atan2(31 * 0.62 * math.cos(a) * math.sin(a) ** -0.38, 26.5 * math.sin(a)))
        r = 4.6 + 1.5 * abs(2 * t - 1)
        with m.dans((0, y, z), (90 - pente, 0, 0)):
            eclat(m, (0, -4.0, 0), (r * 1.25, r), 8.2, ("glace", "glace2", "glace3")[i % 3], 20 + i, None, 7, haut=0.96, biais=0.12)
    for i in range(9):
        z = -16 + i * 4
        y = 31 * math.sqrt(max(0, 1 - (z / 26.5) ** 2)) ** 0.62 + 3.4
        congere(m, (0, y, z), (5.4, 1.5, 2.9), 40 + i, detail=1)
    with m.dans(rot=(0, 90, 0)):
        glacons(m, -15, 15, 27, 0, 20, 6, grand=6)
        glacons(m, -13, 13, 27.4, 2.6, 12, 7, grand=4)
    for s in (-1, 1):
        for i in range(5):
            congere(m, (-6 + i * 3, -0.3, s * (27 + i % 2 * 3)), (4, 2.2, 3.4), 70 + i, detail=1)
        eclat(m, (5, -1, s * 31), (3.4, 3), 15, "glace3", 90 + s, "neige", penche=(0, -8))
    return m


def cristaux():  # bouquet lumineux, rayon 4, 8 de haut
    m = Modele("GlacierCristaux")
    al = random.Random(3)
    for i in range(11):
        a, d = i * 2.4, 0.5 + (i % 4) * 0.75
        h = 7.6 - d * 1.9 + al.uniform(-0.6, 0.8)
        r = 0.36 + h * 0.085
        with m.dans((d * math.cos(a), -0.3, d * math.sin(a)), (0, -math.degrees(a), -d * 13)):
            m.tour([(r * 0.8, 0), (r, h * 0.2), (r * 0.92, h * 0.72), (0.02, h)], (0, 0, 0), "NeonB" if i % 3 == 0 else ("glace3", "glace2")[i % 2], 6, lisse=False)
    for i in range(5):
        congere(m, (2.4 * math.cos(i * 1.3), -0.2, 2.4 * math.sin(i * 1.3)), (1.5, 0.6, 1.4), i, "glace2", 1)
    return m


def bloc_casse(nom, graine):  # plaque de banquise soulevée, 8 de large
    m = Modele(nom)
    al = random.Random(graine)
    for i in range(4):
        with m.dans((-2.4 + i * 1.7, -0.4, al.uniform(-1.2, 1.2)), (al.uniform(-26, 26), al.uniform(0, 180), al.uniform(-34, 34))):
            eclat(m, (0, 0, 0), (al.uniform(2.2, 3.4), al.uniform(1.8, 2.8)), al.uniform(1.0, 1.9), ("glace", "glace3")[i % 2], graine + i, "neige", 6, haut=0.94, biais=0.1)
    return m


def crete(nom, graine):  # bord de la carte : 24 de large, environ 24 de haut, face vers -z
    m = Modele(nom)
    al = random.Random(graine)
    for i in range(5):
        x = -10 + i * 5
        h = al.uniform(11, 24)
        eclat(m, (x, -2, al.uniform(-1.6, 1.6)), (al.uniform(3.2, 4.6), 3.6), h, ("glace", "glace2", "glace3")[(i + graine) % 3], graine * 5 + i, "neige", 6, (al.uniform(-6, 9), al.uniform(-9, 9)), 0.6, 0.6)
    for i in range(6):
        congere(m, (-10.5 + i * 4.2, -0.6, -3.4 + (i % 2)), (4.2, al.uniform(2.2, 4.6), 3.4), graine + 30 + i, detail=1)
    return m


def montagne(nom, graine):  # au loin : modélisée au dixième (34 de large, 20 de haut)
    m = Modele(nom)
    n = 42
    al = random.Random(graine)
    dec = Vector((graine * 7.3, graine * 3.1, 0))
    # quelques sommets pointus, reliés par des arêtes
    S = [(0.0, 0.0, 20.0, 12.5)] + [(al.uniform(-10, 10), al.uniform(-4, 5), al.uniform(9, 15.5), al.uniform(7, 9.5)) for _ in range(5)]
    H = {}
    for i in range(n + 1):
        for j in range(n + 1):
            x, z = (i / n - 0.5) * 34, (j / n - 0.5) * 26
            q = Vector((x * 0.16, z * 0.16, 0)) + dec
            c = sum((1 - abs(noise.noise(q * 2 ** k)) * 2.2) * 0.5 ** k for k in range(4)) / 1.9
            tordu = 1 + 0.55 * noise.noise(q * 0.9 + Vector((9, 2, 0)))
            y = max(h * (1 - (math.hypot(x - a, (z - b) * 1.15) * tordu / r) ** 0.86) for a, b, h, r in S)
            y += (c - 0.45) * 3.4 * min(1.0, max(0.0, y) / 5)
            H[i, j] = (x, max(-0.4, y), z)
    par = {}
    for i in range(n):
        for j in range(n):
            for T in (((i, j), (i, j + 1), (i + 1, j)), ((i + 1, j), (i, j + 1), (i + 1, j + 1))):
                a, b, c = (Vector(H[k]) for k in T)
                if max(a.y, b.y, c.y) <= 0:
                    continue
                nn = (b - a).cross(c - a).normalized()
                y = (a.y + b.y + c.y) / 3
                bruit = noise.noise(Vector((a.x, a.z, 1)) * 0.5) * 0.16
                mat = "neige" if abs(nn.y) > 0.62 - y * 0.013 + bruit else "neige2" if abs(nn.y) > 0.54 + bruit and y > 5 else "roche" if (i + j) % 5 else "roche2"
                par.setdefault(mat, []).append(T)
    for mat, L in par.items():
        ix = {}
        for T in L:
            for k in T:
                ix.setdefault(k, len(ix))
        m.poser([H[k] for k in ix], [tuple(ix[k] for k in T) for T in L], mat, mat != "roche2")
    return m


def labo(coul):  # 46 x 14 x 22 (portes au milieu des grands côtés, tournés vers ±z)
    m = Modele("GlacierLabo" + ("A" if coul == "marine" else "B"))
    l, h, p = 46, 11, 22
    m.boite((l, 1.4, p), (0, 0.7, 0), "sombre", ch=0.2)
    for x in range(-20, 21, 8):
        for z in (-8, 8):
            m.cyl(0.9, 1.4, (x, 0.2, z * 1.32), "acier", 10)
    m.boite((l + 2, 1.2, p + 2), (0, h + 2, 0), "blanc", ch=0.35)
    m.boite((l + 2.3, 0.4, p + 2.3), (0, h + 1.55, 0), "sombre", ch=0.1)
    m.boite((l - 2, 0.2, p - 2), (0, 1.45, 0), "sombre", ch=0)
    m.boite((l - 2, 0.2, p - 2), (0, h + 1.3, 0), "blanc", ch=0)
    for s in (0, 180):
        with m.dans(rot=(0, s, 0)):
            # petit côté : bardage, tuyaux, gros ventilateur
            with m.dans((l / 2 - 0.6, 0, 0), (0, 90, 0)):
                m.boite((p, h, 1.2), (0, 1.4 + h / 2, 0), coul, ch=0.12)
                for k in range(9):
                    m.boite((0.35, h - 0.6, 0.3), (-9.6 + k * 2.4, 1.4 + h / 2, 0.68), coul, ch=0.08)
                m.tore(2.5, 0.35, (0, 7.6, 0.9), "acier", 22, 6, "z")
                m.cyl(2.4, 0.3, (0, 7.6, 0.75), "noir", 20, "z", ch=0)
                for k in range(6):
                    m.boite((0.7, 2.2, 0.12), (1.15 * math.sin(k * 1.047), 7.6 + 1.15 * math.cos(k * 1.047), 0.95), "acier", rot=(0, 24, -k * 60), ch=0.03)
                m.tube([(-9, 1.6, 1), (-9, 9.4, 1), (-4.5, 10.6, 1), (8, 10.6, 1), (9.4, 11.6, 0.6)], 0.32, "peinture", 7)
            # grand côté : deux murs et la porte
            bout = (l - 12) / 2
            for b in (-1, 1):
                with m.dans((b * (6 + bout / 2), 0, p / 2 - 0.6)):
                    m.boite((bout, h, 1.2), (0, 1.4 + h / 2, 0), coul, ch=0.12)
                    m.boite((bout + 0.1, 1.2, 1.5), (0, 2.6, 0), "blanc", ch=0.1)
                    m.boite((bout + 0.1, 0.4, 1.6), (0, 3.6, 0), "peinture" if coul == "marine" else "marine", ch=0.08)
                    for k in range(3):
                        x = -5.4 + k * 5.4
                        m.boite((4.2, 3.6, 0.5), (x, 7.8, 0.55), "acier", ch=0.18)
                        m.boite((3.4, 2.8, 0.4), (x, 7.8, 0.68), "NeonC" if (k + b + s // 90) % 3 == 0 else "vitre", ch=0)
                        m.boite((0.16, 2.8, 0.5), (x, 7.8, 0.7), "acier", ch=0)
                        m.boite((4.4, 0.3, 1.1), (x, 5.9, 0.9), "acier", ch=0.08)
                        congere(m, (x, 6.15, 1.0), (1.9, 0.3, 0.5), k + 5, detail=1)
                    for k in range(4):
                        m.boite((0.3, h, 0.36), (-8.1 + k * 5.4, 1.4 + h / 2, 0.7), "sombre", ch=0.07)
            with m.dans((0, 0, p / 2 - 0.6)):
                m.boite((12, 2.6, 1.6), (0, h + 0.1, 0), "sombre", ch=0.15)
                m.boite((11.4, 0.28, 0.3), (0, h - 1.05, 0.85), "NeonA")
                for b in (-1, 1):
                    m.boite((0.8, h - 1, 1.7), (b * 5.8, 6.1, 0), "acier", ch=0.12)
                    m.boite((2.4, h - 2.4, 0.4), (b * 4.7, 5.6, -0.4), "blanc", ch=0.08)
                m.boite((13, 0.4, 3.4), (0, h + 1.4, 2.0), "marine" if coul != "marine" else "peinture", ch=0.12, rot=(6, 0, 0))
                congere(m, (0, h + 1.8, 2.0), (6, 0.5, 1.5), 12, detail=1)
                m.coin((11.6, 1.3, 5), (0, 0.65, 3.1), "acier", rot=(0, 180, 0))
            glacons(m, -l / 2, l / 2, h + 1.5, p / 2 + 1, 26, 4 + s, grand=2.4)
    # le toit : neige soufflée, antennes, machines
    nappe(m, l + 1, p + 1, (0, h + 2.5, 0), 20)
    m.boite((5, 3.4, 4), (l * 0.3, h + 4.3, -4), "blanc", ch=0.25)
    m.grille(3.6, 2.2, (l * 0.3, h + 4.3, -1.95), "acier", "sombre", 6)
    m.cyl(1.2, 0.5, (l * 0.3, h + 6.2, -4), "sombre", 14)
    m.tube([(l * 0.3 - 2.5, h + 4, -4), (4, h + 4, -4), (2, h + 2.6, -4)], 0.35, "acier", 7)
    for x, y in ((-l * 0.4, 9), (-l * 0.36, 6)):
        m.tube([(x, h + 2.4, -8), (x, h + 2.4 + y, -8)], 0.09, "acier", 5)
        m.boite((1.6, 0.1, 0.1), (x, h + 1.6 + y, -8), "acier", ch=0)
    m.boite((0.4, 0.4, 0.4), (-l * 0.4, h + 11.6, -8), "NeonA")
    # l'intérieur : paillasse, écrans, rampes de lumière
    for z in (-5, 5):
        m.boite((l - 8, 0.2, 0.7), (0, h + 1.1, z), "NeonC")
        m.boite((l - 7, 0.3, 1.1), (0, h + 1.25, z), "acier", ch=0)
    m.boite((1.8, 3, p - 9), (l / 2 - 2.4, 2.9, 0), "blanc", ch=0.15)
    m.boite((2.2, 0.25, p - 8.6), (l / 2 - 2.4, 4.5, 0), "acier", ch=0.06)
    for i in (-1, 0, 1):
        m.boite((0.24, 2.6, 3.7), (l / 2 - 1.7, 6.7, i * 4.1), "sombre", ch=0.08)
        m.boite((0.24, 2.2, 3.3), (l / 2 - 1.84, 6.7, i * 4.1), "NeonB", ch=0)
        m.boite((1.2, 0.8, 1.6), (l / 2 - 2.5, 5.0, i * 4.1 + 1.4), "peinture", ch=0.12)
    return m


def dome():  # rayon 22, posé
    m = Modele("GlacierDome")
    m.tour([(25, -0.5), (25, 1.8), (24.4, 2.5), (22.6, 2.5)], (0, 0, 0), "sombre", 40, lisse=False)
    m.tour([(22.7, 2.3), (22.9, 3.4), (22.3, 4.0), (21.5, 4.0)], (0, 0, 0), "peinture", 40, lisse=False)
    # panneaux triangulaires : une sphère à facettes, chaque face un peu rentrée dans son cadre
    v, f = _icosphere(2)
    P = [Vector(q).normalized() * 22.15 for q in v]
    for i, t in enumerate(f):
        a, b, c = (P[k] for k in t)
        g = (a + b + c) / 3
        if min(a.y, b.y, c.y) < 1.2:
            continue
        s = [g + (q - g) * 0.93 for q in (a, b, c)]
        r = [q * 0.985 for q in s]
        n = g.normalized()
        ouvert = i % 9 == 4 and g.y < 15
        m.poser([tuple(q) for q in (*[g + (q - g) * 1.0 for q in (a, b, c)], *s)], [(0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], "acier")
        m.poser([tuple(q) for q in (*r, g * 0.95)], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)], "vitre" if ouvert else "blanc")
        m.poser([tuple(q) for q in (*s, *r)], [(0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], "sombre")
    # la neige qui tient sur le sommet
    m.tour([(9.4, 20.0), (8.8, 20.7), (6, 21.8), (3, 22.4), (0.4, 22.6)], (0, 0, 0), "neige", 22)
    m.cyl(2.6, 1.2, (0, 22.9, 0), "sombre", 14)
    m.tube([(0, 23, 0), (0, 25.6, 0)], 0.14, "acier", 5)
    for k in range(4):  # quatre sas autour
        with m.dans(rot=(0, k * 90 + 45, 0)):
            m.boite((7, 6.4, 6), (0, 3.6, 22), "peinture" if k % 2 else "marine", ch=0.6)
            m.boite((4.2, 5, 0.4), (0, 3.4, 25.0), "acier", ch=0.2)
            m.boite((3.4, 4.2, 0.4), (0, 3.4, 25.15), "sombre", ch=0.2)
            m.boite((3.8, 0.24, 0.3), (0, 6.3, 25.1), "NeonA")
            congere(m, (0, 6.9, 22), (3.8, 0.5, 3.2), 4 + k, detail=1)
    for k in range(16):
        with m.dans(rot=(0, k * 22.5 + 11, 0)):
            m.boite((0.8, 2.6, 0.9), (0, 2.2, 23.4), "acier", ch=0.12)
    return m


def tour_radar():  # tour 12 x 40 x 12, plate-forme de 24 au sommet, balcon à y = 20 vers -x
    m = Modele("GlacierTour")
    m.boite((13.4, 2, 13.4), (0, 0.6, 0), "sombre", ch=0.4)
    m.boite((11.2, 39, 11.2), (0, 20.5, 0), "marine", ch=0.3)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((1.7, 39.6, 1.7), (sx * 5.2, 20.2, sz * 5.2), "acier", ch=0.25)
    for a in range(4):
        with m.dans(rot=(0, a * 90, 0)):
            for y in (6, 14, 22, 30):
                m.boite((12.4, 0.9, 0.5), (0, y, 5.9), "acier", ch=0.12)
                m.boite((8.4, 0.22, 0.2), (0, y + 0.02, 6.2), "NeonA")
                m.boite((5.6, 3.7, 0.4), (0, y + 3.8, 5.75), "acier", ch=0.15)
                m.boite((4.8, 2.9, 0.4), (0, y + 3.8, 5.85), "NeonC" if (y // 8 + a) % 3 == 0 else "vitre", ch=0)
            for s in (-1, 1):  # les bras qui portent la plate-forme
                m.tube([(s * 4, 33.5, 5.6), (s * 7, 39.8, 11)], 0.36, "acier", 6)
            m.boite((24.4, 1.0, 0.7), (0, 40.6, 11.9), "peinture", ch=0.15)
            for y in (42.0, 43.4):
                m.tube([(-11.8, y, 11.8), (11.8, y, 11.8)], 0.13, "blanc", 5)
            for w in range(5):
                m.tube([(-11.8 + w * 5.9, 41, 11.8), (-11.8 + w * 5.9, 43.4, 11.8)], 0.13, "blanc", 5)
            glacons(m, -11.5, 11.5, 40.2, 11.7, 14, a + 3, grand=2.6)
    m.boite((24, 1.2, 24), (0, 40.6, 0), "sombre", ch=0.15)
    m.boite((23, 0.14, 23), (0, 41.18, 0), "acier", ch=0)
    m.boite((18, 1.0, 7), (-15, 20, 0), "sombre", ch=0.15)
    m.boite((17.6, 0.3, 0.2), (-15, 20, 3.55), "NeonB")
    m.boite((17.6, 0.3, 0.2), (-15, 20, -3.55), "NeonB")
    for z in (-3, 3):
        m.tube([(-22, 19.6, z), (-6, 11, z)], 0.36, "acier", 6)
    m.tube([(6.1, 2, -3), (6.4, 36, -3)], 0.3, "peinture", 7)
    m.tube([(6.1, 2, 3), (6.4, 36, 3)], 0.2, "blanc", 6)
    for i in range(6):
        congere(m, (6.6 * math.cos(i * 1.05), 0.2, 6.6 * math.sin(i * 1.05)), (3.6, 1.0, 3.2), 30 + i, detail=1)
    return m


def parabole():  # centrée sur l'axe ; elle tourne au sommet de la tour
    m = Modele("GlacierParabole")
    m.tour([(1.4, -9), (1.4, -8), (0.9, -7.5), (0.8, -1.5), (1.3, -1.2), (1.3, -0.2)], (0, 0, 0), "sombre", 14, lisse=False)
    with m.dans((0, 1, 0), (35, 0, 0)):
        m.tour([(0.5, -0.8), (3.4, -0.4), (6.4, 1.0), (8.8, 3.1), (9.0, 3.2), (8.7, 3.3), (6.2, 1.4), (3.2, 0.1), (0.4, -0.3)], (0, 0, 0), "blanc", 32)
        m.tore(8.9, 0.25, (0, 3.2, 0), "peinture", 32, 5)
        for a in range(8):
            with m.dans(rot=(0, a * 45, 0)):
                m.tube([(0.6, -1.1, 0), (3.4, -0.8, 0), (6.6, 0.6, 0), (8.7, 2.7, 0)], 0.16, "acier", 5)
        for a in range(3):
            m.tube([(8.0 * math.cos(a * 2.09), 2.7, 8.0 * math.sin(a * 2.09)), (0, 8, 0)], 0.14, "acier", 5)
        m.cyl(0.7, 1.6, (0, 8, 0), "sombre", 12)
        m.cyl(0.55, 0.3, (0, 7.1, 0), "NeonB", 12)
        m.boite((2.4, 1.6, 2.4), (0, -1.6, 0), "sombre", ch=0.25)
    return m


def motoneige():  # 2,8 x 3,8 x 8, l'avant vers -z
    m = Modele("GlacierMotoneige")
    m.boite((1.7, 0.9, 5.4), (0, 0.65, 1.0), "noir", ch=0.42)
    for k in range(12):
        m.boite((1.75, 0.14, 0.2), (0, 0.18, -1.4 + k * 0.44), "sombre", ch=0)
    for z in (-1, 0.6, 2.2, 3.2):
        for s in (-1, 1):
            m.cyl(0.32, 0.2, (s * 0.9, 0.62, z), "acier", 10, "x")
    prof = [(-3.9, 1.1), (-3.6, 1.9), (-2.2, 2.7), (-1.0, 3.0), (-0.7, 2.5), (0.2, 2.3), (0.4, 1.4), (-3.0, 0.9)]
    m.prisme([(-z, y) for z, y in prof], 2.1, (0, 0, 0), "peinture", rot=(0, 90, 0))
    for s in (-1, 1):
        m.prisme([(-z * 0.8 + 0.1, 0.5 + y * 0.72) for z, y in prof], 0.34, (s * 1.1, 0, 0), "blanc", rot=(0, 90, 0))
        m.boite((0.6, 0.36, 0.14), (s * 0.55, 1.75, -3.72), "NeonC", rot=(-20, 0, 0))
        m.tube([(s * 1.3, 0.5, -5.1), (s * 1.3, 0.14, -4.5), (s * 1.3, 0.12, -1.4)], 0.17, "noir", 5)
        m.tube([(s * 0.8, 1.3, -2.6), (s * 1.3, 0.3, -2.9)], 0.13, "acier", 5)
        m.boite((0.5, 0.14, 3.6), (s * 1.15, 1.1, 1.2), "sombre", ch=0.04)
    m.boite((1.3, 0.7, 3.1), (0, 2.1, 1.7), "noir", ch=0.28)
    m.boite((1.2, 1.1, 0.5), (0, 2.7, 3.2), "noir", ch=0.2, rot=(-14, 0, 0))
    m.boite((1.7, 1.2, 0.12), (0, 3.4, -1.1), "vitre", rot=(-32, 0, 0), ch=0.04)
    m.tube([(-1.1, 3.2, -0.1), (-0.4, 3.35, -0.5), (0.4, 3.35, -0.5), (1.1, 3.2, -0.1)], 0.12, "noir", 5)
    m.boite((0.9, 0.22, 0.12), (0, 1.9, 3.85), "NeonA")
    return m


def manchot():  # 3,2 de haut, regarde -z
    m = Modele("GlacierManchot")
    m.rocher((0.82, 1.25, 0.76), (0, 1.35, 0), "noir", 1, detail=2, rugueux=0)
    m.rocher((0.66, 1.08, 0.6), (0, 1.25, -0.22), "neige", 1, detail=2, rugueux=0)
    m.rocher((0.52, 0.5, 0.52), (0, 2.75, -0.04), "noir", 1, detail=2, rugueux=0)
    m.tour([(0.16, 0), (0.02, 0.5)], (0, 2.7, -0.48), "peinture", 6, "z", rot=(180, 0, 0), lisse=False)
    for s in (-1, 1):
        m.rocher((0.13, 0.16, 0.08), (s * 0.24, 2.86, -0.46), "neige", 1, detail=1, rugueux=0)
        m.rocher((0.14, 0.86, 0.36), (s * 0.86, 1.45, 0), "noir", 1, rot=(0, 0, s * 14), detail=1, rugueux=0)
        m.boite((0.5, 0.16, 0.8), (s * 0.34, 0.1, -0.3), "peinture", ch=0.05, rot=(0, -s * 12, 0))
        m.rocher((0.12, 0.2, 0.2), (s * 0.42, 2.5, -0.26), "peinture", 1, detail=1, rugueux=0)
    return m


def cuve():  # rayon 6, 13,5 de haut, posée
    m = Modele("GlacierCuve")
    m.tour([(6.4, -0.3), (6.4, 0.8), (5.9, 1.0), (5.9, 12.2), (5.4, 13.0), (3, 13.8), (0.5, 14.0)], (0, 0, 0), "blanc", 28)
    m.tour([(5.98, 6.2), (5.98, 8.2)], (0, 0, 0), "peinture", 28)
    for y in (3.6, 10.8):
        m.tore(5.95, 0.16, (0, y, 0), "acier", 28, 5)
    for x in (-0.6, 0.6):
        m.boite((0.14, 13.4, 0.14), (x, 6.9, 6.5), "acier", ch=0)
    for k in range(12):
        m.boite((1.2, 0.12, 0.12), (0, 1 + k * 1.05, 6.5), "acier", ch=0)
    m.tube([(4, 1.6, 4.6), (6.6, 1.6, 6.4), (8.4, 1.6, 6.4), (8.4, 0, 6.4)], 0.4, "peinture", 7)
    m.tore(0.7, 0.12, (6.6, 2.7, 6.4), "marine", 12, 5)
    m.tube([(6.6, 1.6, 6.4), (6.6, 2.7, 6.4)], 0.12, "acier", 5)
    congere(m, (0, 13.3, 0), (4.8, 0.9, 4.8), 3)
    m.tore(5.0, 0.12, (0, 14.4, 0), "peinture", 24, 5)
    for k in range(8):
        m.tube([(5 * math.cos(k * 0.785), 13, 5 * math.sin(k * 0.785)), (5 * math.cos(k * 0.785), 14.4, 5 * math.sin(k * 0.785))], 0.1, "peinture", 4)
    return m


def luge():  # tronçon de piste : 22 de large, 10 de long ; la surface à y = 0
    m = Modele("GlacierLuge")
    # la gouttière de glace, en U très ouvert
    prof = [(-10.9, 2.7), (-10.4, 3.0), (-9.4, 2.7), (-8.7, 0.9), (-7.6, 0.12), (-4, 0.05), (4, 0.05), (7.6, 0.12), (8.7, 0.9), (9.4, 2.7), (10.4, 3.0), (10.9, 2.7)]
    dessous = [(10.9, -1.4), (-10.9, -1.4)]
    P = prof + dessous
    n = len(P)
    mats = ["neige", "neige", "glace3", "glace3", "neige2", "neige2", "neige2", "glace3", "glace3", "neige", "neige", "bois", "bois", "bois"]
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        m.poser([(a[0], a[1], -5), (b[0], b[1], -5), (b[0], b[1], 5), (a[0], a[1], 5)], [(0, 1, 2, 3)], mats[i], i < 11)
    for z in (-5, 5):
        f = tuple(range(n))
        m.poser([(x, y, z) for x, y in P], [f if z < 0 else f[::-1]], "neige2")
    for z in (-3.4, 0, 3.4):
        m.boite((23, 0.8, 0.9), (0, -1.7, z), "bois", ch=0.1)
        for s in (-1, 1):
            m.boite((0.6, 3.6, 0.6), (s * 11.2, 0.2, z), "bois", ch=0.1)
    for s in (-1, 1):
        m.boite((0.26, 0.24, 9.6), (s * 11.25, 2.2, 0), "NeonB")
        m.boite((0.3, 0.8, 10), (s * 11.2, 1.4, 0), "bois", ch=0.06)
    m.prisme([(-2.4, -2.4), (0, 0), (2.4, -2.4), (2.4, -1.0), (0, 1.4), (-2.4, -1.0)], 0.08, (0, 0.09, 0), "NeonA", rot=(-90, 0, 0))
    return m


def cabane():  # le départ de la luge : plancher 26 x 20 à y = 0, portique vers -z
    m = Modele("GlacierDepart")
    m.boite((26, 1.6, 20), (0, -0.85, 0), "bois", ch=0.15)
    for s in (-1, 1):
        for z in (-8, 8):
            m.boite((1.5, 40, 1.5), (s * 11, -20, z), "bois", ch=0.15)
        for y in (-12, -26):
            m.tube([(s * 11, y - 6, -8), (s * 11, y + 6, 8)], 0.4, "bois", 5)
            m.tube([(s * 11, y + 6, -8), (s * 11, y - 6, 8)], 0.4, "bois", 5)
        m.boite((1.0, 10, 1.0), (s * 11, 5, -7), "sombre", ch=0.15)
        m.boite((0.24, 8, 0.3), (s * 10.4, 5, -7.1), "NeonB")
        for z in (-3, 2, 9):
            m.boite((0.6, 3.4, 0.6), (s * 12.4, 1.7, z), "bois", ch=0.08)
        m.tube([(s * 12.4, 3.1, -3), (s * 12.4, 3.1, 9)], 0.2, "bois", 5)
    for y in (-12, -26):
        m.tube([(-11, y - 6, 8), (11, y + 6, 8)], 0.4, "bois", 5)
        m.tube([(-11, y - 6, -8), (11, y + 6, -8)], 0.4, "bois", 5)
    m.boite((24.6, 3.4, 1.0), (0, 10.6, -7), "peinture", ch=0.25)
    with m.dans((0, 0, -7), (0, 180, 0)):
        m.ecrire("DEPART", 2.0, (0, 10.6, 0.6), "blanc", 0.34, 0.2)
    m.ecrire("DEPART", 2.0, (0, 10.6, -6.4), "blanc", 0.34, 0.2)
    m.boite((20, 0.26, 0.4), (0, 8.7, -7), "NeonA")
    congere(m, (0, 12.4, -7), (12, 0.7, 1.0), 2)
    congere(m, (-9, 0, 7), (4, 1.1, 3), 5)
    glacons(m, -13, 13, -1.6, -9.8, 16, 3, grand=3)
    return m


def tablier():  # tronçon de pont suspendu : 11 de large, 8 de long, dessus à y = 0
    m = Modele("GlacierPont")
    al = random.Random(2)
    for k in range(6):
        m.boite((10.6 + al.uniform(-0.5, 0.3), 0.44, 1.2), (al.uniform(-0.15, 0.15), -0.24 + al.uniform(-0.03, 0.03), -3.33 + k * 1.333), "bois", ch=0.08)
    for s in (-1, 1):
        m.boite((0.6, 0.7, 8.1), (s * 4.4, -0.75, 0), "sombre", ch=0.1)
        m.tube([(s * 5.2, 3.0, -4), (s * 5.2, 2.8, 0), (s * 5.2, 3.0, 4)], 0.12, "peinture", 5)
        for z in (-3.9, 0):
            m.tube([(s * 5.2, -0.4, z), (s * 5.2, 2.9, z)], 0.1, "acier", 4)
    congere(m, (4.6, -0.05, 1), (0.9, 0.35, 2.2), 1, detail=1)
    return m


def pylone():  # tête du pont : deux poteaux de 15 et leur traverse, posé au bord
    m = Modele("GlacierPylone")
    for s in (-1, 1):
        m.boite((3.0, 1.6, 3.0), (s * 6.4, 0.5, 0), "sombre", ch=0.3)
        m.boite((1.7, 14.6, 1.7), (s * 6.4, 7.0, 0), "marine", ch=0.25)
        m.boite((2.2, 0.8, 2.2), (s * 6.4, 14.4, 0), "acier", ch=0.2)
        m.boite((0.3, 6, 0.2), (s * 6.4, 7.5, 0.95), "NeonA")
        m.boite((0.3, 6, 0.2), (s * 6.4, 7.5, -0.95), "NeonA")
        m.tube([(s * 6.4, 13.4, 0), (s * 8.4, 0.2, 0)], 0.18, "acier", 5)
        congere(m, (s * 6.4, 15.0, 0), (1.2, 0.4, 1.2), 3, detail=1)
        congere(m, (s * 6.4, 0.2, 0.6), (2.6, 0.7, 2.4), 4, detail=1)
    m.boite((12, 0.9, 0.9), (0, 11.6, 0), "marine", ch=0.15)
    for s in (-1, 1):
        m.tube([(s * 5.6, 11.4, 0), (s * 2.8, 13.6, 0), (0, 11.8, 0)], 0.18, "acier", 5)
    return m


def cascade():  # une marche de la cascade gelée : 40 x 5,5 (face vers -z), dessus à y = 5,5
    m = Modele("GlacierCascade")
    al = random.Random(6)
    x, i = -20.0, 0
    while x < 19.6:
        l = al.uniform(1.4, 2.8)
        r = l * 0.62
        h = al.uniform(4.4, 5.6)
        m.tour([(r * 1.25, -0.4), (r, h * 0.3), (r * 0.72, h * 0.75), (r * 0.6, h)], (x + l / 2, 0, -0.1), ("glace3", "glace", "glace3", "glace2")[i % 4], 8)
        x += l
        i += 1
    for q in range(9):
        congere(m, (-18 + q * 4.5, 5.5, 0.4), (3.4, 0.5, 1.6), q, detail=1)
        congere(m, (-18 + q * 4.5, -0.2, -1.6), (3, 0.8, 1.4), q + 20, detail=1)
    return m


def lampadaire():  # 12 de haut, la lampe vers -z
    m = Modele("GlacierLampe")
    m.boite((2.0, 1.0, 2.0), (0, 0.4, 0), "sombre", ch=0.25)
    m.tube([(0, 0.8, 0), (0, 10.6, 0), (0, 11.8, -0.8), (0, 12.0, -3.2)], 0.24, "peinture", 7)
    m.boite((1.5, 0.5, 2.4), (0, 11.9, -3.4), "sombre", ch=0.18)
    m.boite((1.1, 0.16, 1.9), (0, 11.62, -3.4), "NeonC")
    congere(m, (0, 12.2, -3.3), (0.8, 0.26, 1.3), 2, detail=1)
    congere(m, (0, 0.1, 0), (2.2, 0.6, 2.2), 3, detail=1)
    for y in (3, 6):
        m.cyl(0.36, 0.7, (0, y, 0), "blanc", 8)
    return m


def balise():  # 7 de haut
    m = Modele("GlacierBalise")
    for i in range(4):
        m.cyl(0.34, 1.55, (0, 0.8 + i * 1.55, 0), "peinture" if i % 2 == 0 else "blanc", 10)
    m.cyl(0.6, 0.3, (0, 6.4, 0), "sombre", 10)
    m.cyl(0.45, 0.9, (0, 7.0, 0), "NeonA", 10)
    m.cyl(0.6, 0.24, (0, 7.55, 0), "sombre", 10)
    for a in range(3):
        m.tube([(0, 3.8, 0), (1.9 * math.cos(a * 2.09), 0, 1.9 * math.sin(a * 2.09))], 0.1, "acier", 4)
    congere(m, (0, 0, 0), (1.6, 0.5, 1.6), 6, detail=1)
    return m


def modeles():
    return [serac("GlacierSeracA", 1, [(5.2, 1.4, 2.8, 14, 0.5), (-5.6, -1, 2.6, 10, 1.2), (1, -4.6, 2.6, 7, 2), (-2.4, 4.6, 2.2, 8.5, 0.2)]),
            serac("GlacierSeracB", 2, [(-5.4, 1.8, 3.2, 16, 0.9), (4.8, -2, 2.4, 8, 0.1), (5.4, 2.8, 2, 5, 1), (0, 4.8, 2.6, 11, 1.7)]),
            falaise("GlacierFalaiseA", 1), falaise("GlacierFalaiseB", 2), lame(), arche(), cristaux(), bloc_casse("GlacierBlocA", 3), bloc_casse("GlacierBlocB", 14),
            crete("GlacierCreteA", 1), crete("GlacierCreteB", 2), montagne("GlacierMontagneA", 1), montagne("GlacierMontagneB", 4), montagne("GlacierMontagneC", 9),
            labo("marine"), labo("orange"), dome(), tour_radar(), parabole(), motoneige(), manchot(), cuve(), luge(), cabane(), tablier(), pylone(), cascade(), lampadaire(), balise()]
