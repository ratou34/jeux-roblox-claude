# ===========================================================================
#  LA COLLECTION, SUITE : cinq skins sculptés, mêmes outils que collection.py
#    fichier 8 : Shogun, Phoenix, Géode, Pixel Arcade, Fenrir
# ===========================================================================


# ===========================================================================
#  11. SHOGUN : masque d'oni en laque rouge, casque à croissant d'or, deux katanas croisés
# ===========================================================================
class Shogun(Theme):
    # des lamelles d'armure de samouraï, qui se chevauchent comme des tuiles
    plaques = [[(-0.03, 0.62), (0.08, 1.05), (0.9, 1.05), (1.14, 0.72), (1.02, 0.24), (1.14, -0.24), (1.02, -0.72), (0.9, -1.08), (0.08, -1.05), (-0.03, -0.62)]]
    lueur = (0.008, -0.007)

    @classmethod
    def katana(T, e, a, lg, x):
        """Une épée qui traverse l'emblème, pointe vers l'angle a."""
        p, d = v3(pos_(a, -lg * 0.62, x)), v3(dir_(a))
        n = Vector((1, 0, 0))
        e.c(tube_chemin([p, p + d * lg * 0.36], 0.062, 6), ACCENT)
        for k in range(4):  # la tresse de la poignée
            q = p + d * lg * (0.05 + 0.08 * k)
            e.c(facettes([q + d * 0.07 + n * 0.05, q + n.cross(d) * 0.06 + n * 0.05, q - d * 0.07 + n * 0.05, q - n.cross(d) * 0.06 + n * 0.05], q + n * 0.085), BORD)
        e.c(transformer(disque([(-0.03, 0.17), (0.03, 0.17), (0.04, 0.02)], 10), Matrix.Translation(p + d * lg * 0.38) @ d.to_track_quat("X", "Y").to_matrix().to_4x4()), BORD)
        e.c(griffe(p + d * lg * 0.39, d, n, lg * 0.86, 0.115, 0.05, -0.16, 0.0, 7, 0.1, 0.012), BORD)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        T.katana(e, 17, 2.5, 0.2)
        T.katana(e, 163, 2.5, 0.27)
        # le couvre-nuque : trois rangs de lamelles de chaque côté
        for q in (1, -1):
            for k in range(3):
                a = -4 - 25 * k
                a = a if q == 1 else 180 - a
                e.c(lame(pos_(a, 0.36, 0.17 - 0.03 * k), dir_(a, 0.02), (1, 0, 0), 0.56 - 0.04 * k, 0.33, 0.09, 0.8, 0.12 * q), PANNEAU)
                e.c(lame(pos_(a, 0.8 - 0.04 * k, 0.21 - 0.03 * k), dir_(a, 0.02), (1, 0, 0), 0.08, 0.28, 0.07, 0.95), BORD)
                e.l(lame(pos_(a, 0.55, 0.225 - 0.03 * k), dir_(a, 0.02), (1, 0, 0), 0.2, 0.035, 0.03, 0.95))
        # le casque : une coque à côtes et sa visière
        e.c(sculpter([ellipsoide((0.12, 0.34, 0), (0.42, 0.42, 0.5))], [boite((1.6, 1, 2), (0, -0.32, 0))], 0.045, 700, 1), PANNEAU)
        for k in range(-2, 3):
            pts = [(0.12 + 0.44 * math.cos(b) * math.cos(k * 0.42), 0.34 + 0.44 * math.sin(b), 0.52 * math.cos(b) * math.sin(k * 0.42)) for b in (0.1, 0.45, 0.8, 1.2, 1.5)]
            e.c(tube_chemin(pts, 0.026, 5), BORD)
        e.c(tube_chemin(spline([(0.3, 0.16, -0.5), (0.55, 0.3, -0.27), (0.62, 0.33, 0), (0.55, 0.3, 0.27), (0.3, 0.16, 0.5)], 3), 0.055, 6), BORD)
        # les deux grandes cornes d'or du casque
        for q in (1, -1):
            e.c(corne([(0.44, 0.5, 0.05 * q), (0.46, 0.62, 0.36 * q), (0.42, 0.88, 0.62 * q), (0.36, 1.24, 0.6 * q)], 0.105, 0.006, 1, 0, 7), BORD)
        e.c(disque([(0.4, 0.15), (0.52, 0.13), (0.55, 0.02)], 10, 0.52, 0), BORD)
        e.l(disque([(0.52, 0.075), (0.585, 0.06), (0.6, 0.01)], 10, 0.52, 0))
        # le masque d'oni
        aj = [ellipsoide((0.14, -0.06, 0), (0.36, 0.38, 0.4)), ellipsoide((0.28, -0.36, 0), (0.24, 0.2, 0.3)), capsule((0.48, 0.12, 0), (0.6, -0.1, 0), 0.06, 0.09)]
        re = [ellipsoide((0.56, -0.37, 0), (0.24, 0.085, 0.23))]
        for q in (1, -1):
            aj += [capsule((0.53, 0.06, 0.06 * q), (0.4, 0.24, 0.36 * q), 0.085, 0.06), capsule((0.5, -0.13, 0.2 * q), (0.34, -0.02, 0.38 * q), 0.1, 0.06),
                   capsule((0.5, -0.2, 0.05 * q), (0.42, -0.3, 0.27 * q), 0.05, 0.04), capsule((0.36, -0.52, 0.0), (0.24, -0.42, 0.3 * q), 0.09, 0.07)]
            re += [ellipsoide((0.54, 0.03, 0.19 * q), (0.16, 0.055, 0.105), (26 * q, 0, 0))]
        e.c(sculpter(aj, re, 0.026, 2300, 1), SCULPT)
        for q in (1, -1):
            e.l(ellipsoide((0.41, 0.03, 0.19 * q), (0.07, 0.042, 0.09), (26 * q, 0, 0), 8, 5))
            e.c(corne([(0.4, 0.2, 0.26 * q), (0.56, 0.36, 0.4 * q), (0.56, 0.62, 0.42 * q)], 0.075, 0.005, 4, 0.15, 6), BORD)
            e.c(corne([(0.53, -0.42, 0.17 * q), (0.62, -0.32, 0.19 * q), (0.62, -0.2, 0.2 * q)], 0.04, 0.003, 1, 0, 5), BORD)  # crocs
            for k in range(3):  # la moustache
                e.c(griffe((0.52, -0.21 - 0.01 * k, 0.07 * q), (0, -0.25 - 0.35 * k, q), (1, 0, 0), 0.5 - 0.08 * k, 0.07, 0.035, -0.5 * q, 0.05, 5, 0.6), ACCENT)
        for k in range(-2, 3):
            e.c(boite((0.08, 0.06, 0.055), (0.5 - abs(k) * 0.02, -0.33, 0.062 * k), b=0.008, seg=1), BORD)
        for k in range(-2, 3):  # la barbe
            e.c(griffe((0.36, -0.55, 0.075 * k), (0, -1, 0.16 * k), (1, 0, 0), 0.5 - 0.07 * abs(k), 0.13, 0.05, 0.1 * k, 0.05, 5, 0.5), ACCENT)

    @classmethod
    def fleur_(T, f, x, z, y, r, mat=None):
        for k in range(5):
            p = pos_(90 + 72 * k, r * 0.56, x, y, z)
            d, c = v3(dir_(90 + 72 * k)), v3(dir_(180 + 72 * k))
            p = v3(p)
            ob = facettes([p - d * r * 0.42, p - c * r * 0.33, p + d * r * 0.4 - c * r * 0.16, p + d * r * 0.26, p + d * r * 0.4 + c * r * 0.16, p + c * r * 0.33], p + Vector((r * 0.16, 0, 0)))
            f.l(ob) if mat is None else f.c(ob, mat)
        f.c(ellipsoide((x + r * 0.1, y, z), (r * 0.16, r * 0.17, r * 0.17), u=7, v=4), BORD)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "crosse":  # la place du médaillon
            return
        if sorte == "petit":
            z, y = u(0.5, 0)
            T.fleur_(f, x, z, y, h * 0.62)
            return
        if i % 2:
            z, y = u(0.54, 0.05)
            T.fleur_(f, x, z, y, h * 0.62)
            z, y = u(0.2, -0.6)
            T.fleur_(f, x, z, y, h * 0.24, ACCENT)
        else:  # les lacets de l'armure
            for k in range(4):
                for b in (0.5, -0.35):
                    z, y = u(0.2 + 0.2 * k, b)
                    f.c(boite((0.016, h * 0.42, e * 0.05), (x, y, z), b=0.003, seg=1), ACCENT if k % 2 else BORD)
            ligne(f, x, [u(0.12, 0.08), u(0.88, 0.08)], h * 0.07)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        T.fleur_(f, x, z, y, r * 0.95)
        anneau_plat(f, x, z, y, r * 1.12, r * 0.13, 18, BORD)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d = v3(d).normalized()
        f.c(griffe(p, d, n, 0.175 * g, 0.05 * g, 0.022, -0.35, 0.0, 6, 0.12), BORD)
        f.c(boite((0.034, 0.012, 0.055), v3(p) + d * 0.02 * g, b=0.004, seg=1), SCULPT)

    @classmethod
    def dessous(T, f, p, d, g, i):  # glands de soie
        p = v3(p)
        f.c(ellipsoide(p + Vector((0, -0.012, 0)), (0.014, 0.016, 0.014), u=7, v=4), BORD)
        f.c(tube_chemin([p + Vector((0, -0.02 - 0.09 * g * k, 0.02 * k)) for k in (0, 0.25, 1)], 0.014, 6, rayons=[0.008, 0.013, 0.019]), SCULPT)

    @classmethod
    def serre(T, f, p, i):
        q = v3(p) + Vector((0.004, -0.01, -0.05))
        f.c(facettes([q + Vector((0, 0, 0.055)), q + Vector((0, 0.026, 0)), q - Vector((0, 0, 0.055)), q - Vector((0, 0.026, 0))], q + Vector((0.014, 0, 0))), BORD)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(boite((0.03, 0.026, L * 0.98), (x + 0.014, y, z), (7, 0, 0), b=0.006, seg=1), SCULPT)
        f.c(facettes([(x + 0.028, y, z + 0.03), (x + 0.028, y + 0.02, z), (x + 0.028, y, z - 0.03), (x + 0.028, y - 0.02, z)], (x + 0.04, y, z)), BORD)

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tour([(z + 0.05, r * 1.0), (z + 0.05, r * 1.3), (z + 0.03, r * 1.36), (z + 0.0, r * 1.3), (z - 0.02, r * 1.0)], (0, y), 12), BORD)  # garde de katana
        f.l(tore(r * 1.12, 0.009, (0, y, z - 0.03), 20, 4))
        for k in range(4):
            a = (k + 0.5) / 4 * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            f.c(griffe((d.x * r * 1.1, y + d.y * r * 1.1, z + 0.02), (d.x * 0.12, d.y * 0.12, -1), d, 0.24 + r * 0.25, 0.06 + r * 0.12, 0.024, 0.18, 0.02, 6, 0.1), BORD)


# ===========================================================================
#  12. PHOENIX : l'oiseau de feu ouvre ses ailes sur l'arme
# ===========================================================================
class Phoenix(Theme):
    plaques = [[(-0.04, 0.3), (0.14, 0.95), (0.5, 1.12), (0.92, 1.0), (1.3, 0.62), (1.02, 0.42), (1.26, 0.0), (0.98, -0.16), (1.12, -0.62), (0.78, -0.66), (0.62, -1.08), (0.2, -0.8)]]
    lueur = (0.016, -0.011)

    @classmethod
    def plume(T, e, p, a, lg, larg, courbe, mat, coeur=True, ep=0.07, rel=0.06):
        e.c(griffe(p, dir_(a), (1, 0, 0), lg, larg, ep, courbe, rel, 7, 0.75), mat)
        if coeur:  # la braise qui court au milieu de la plume
            q = v3(p) + Vector((ep * 0.72, 0, 0)) + v3(dir_(a)) * lg * 0.05
            e.l(griffe(q, dir_(a), (1, 0, 0), lg * 0.74, larg * 0.24, ep * 0.55, courbe * 0.74, rel * 0.6, 6, 0.4))

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        for q in (1, -1):
            c = lambda a: a if q == 1 else 180 - a
            # grandes plumes, puis une rangée plus courte par-dessus
            for k in range(6):
                a = 30 - 13 * k
                T.plume(e, pos_(c(a), 0.3, 0.05 + 0.02 * k, 0.1), c(a), 1.75 - 0.19 * k, 0.3, 0.42 * q, PANNEAU if k % 2 else SCULPT, True, 0.08)
            for k in range(4):
                a = 24 - 17 * k
                T.plume(e, pos_(c(a), 0.24, 0.23 + 0.015 * k, 0.1), c(a), 0.95 - 0.12 * k, 0.27, 0.35 * q, ACCENT, False, 0.07)
            # l'os de l'aile
            e.c(corne([(0.22, 0.02, 0.14 * q), (0.3, 0.34, 0.42 * q), (0.26, 0.5, 0.82 * q), (0.2, 0.42, 1.12 * q)], 0.105, 0.01, 1, 0, 7), BORD)
        # la queue
        for k, a in enumerate((-112, -90, -68)):
            T.plume(e, pos_(a, 0.32, 0.06), a, (0.8, 1.05, 0.8)[k], 0.24, 0.35 * (k - 1), SCULPT if k % 2 else ACCENT, True)
        for k in range(3):  # poitrail de petites plumes
            for j in range(-1 - k % 2, 2):
                zz = 0.17 * j + 0.085 * (k % 2)
                e.c(facettes([(0.3, -0.08 - 0.14 * k, zz + 0.1), (0.34, -0.2 - 0.14 * k, zz + 0.07), (0.3, -0.33 - 0.14 * k, zz), (0.34, -0.2 - 0.14 * k, zz - 0.07), (0.3, -0.08 - 0.14 * k, zz - 0.1)], (0.42, -0.17 - 0.14 * k, zz)), BORD if (j + k) % 2 else ACCENT)
        e.c(ellipsoide((0.12, -0.2, 0), (0.26, 0.42, 0.3), u=12, v=8), PANNEAU)
        # la tête, tournée vers l'avant
        aj = [ellipsoide((0.34, 0.24, 0), (0.28, 0.26, 0.24)), capsule((0.2, 0.0, 0), (0.32, 0.2, 0), 0.24, 0.2), ellipsoide((0.52, 0.2, 0), (0.18, 0.15, 0.15))]
        re = []
        for q in (1, -1):
            aj.append(capsule((0.62, 0.28, 0.06 * q), (0.36, 0.42, 0.21 * q), 0.055, 0.045))
            re.append(ellipsoide((0.56, 0.22, 0.17 * q), (0.12, 0.05, 0.07), (34 * q, 0, 0)))
        e.c(sculpter(aj, re, 0.027, 1500, 1), SCULPT)
        for q in (1, -1):
            e.l(ellipsoide((0.5, 0.22, 0.152 * q), (0.075, 0.042, 0.06), (34 * q, 0, 0), 8, 5))
        e.c(corne([(0.58, 0.18, 0), (0.82, 0.16, 0), (0.94, 0.02, 0), (0.93, -0.12, 0)], 0.12, 0.004, 1, 0, 8), BORD)  # bec
        e.c(corne([(0.56, 0.08, 0), (0.72, 0.04, 0), (0.8, -0.04, 0)], 0.07, 0.004, 1, 0, 6), BORD)
        for k in range(-1, 2):  # l'aigrette de flammes
            T.plume(e, (0.34 - 0.03 * abs(k), 0.42, 0.07 * k), 90 - 26 * k, 0.72 - 0.12 * abs(k), 0.19, -0.5 * k, SCULPT if k % 2 else BORD, k % 2 == 0, 0.055, 0.1)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "crosse":  # la place du médaillon
            return
        z, y = u(0.18, -0.1)
        n = 2 if sorte == "petit" else 4
        for k in range(n):  # des flammèches couchées par la vitesse
            z, y = u(0.14 + 0.13 * k, (0.5, -0.05, -0.5, 0.2)[k])
            lg = min(e * (0.52 - 0.06 * k), h * 1.5)
            if (k + i) % 2 == 0:
                f.l(griffe((x, y, z), (0, 0.12, 1), (1, 0, 0), lg, h * 0.24, 0.014, -0.35, 0.0, 6, 0.9))
            else:
                f.c(griffe((x, y, z), (0, 0.12, 1), (1, 0, 0), lg, h * 0.3, 0.02, -0.35, 0.0, 6, 0.9), ACCENT)

    @classmethod
    def medaillon(T, f, z, y, x, r):
        for k in range(6):
            a = 60 * k
            f.l(griffe(pos_(a, r * 0.3, x, y, z), dir_(a), (1, 0, 0), r * 0.8, r * 0.3, 0.016, 0.9, 0.0, 5, 0.8)) if k % 2 else f.c(griffe(pos_(a, r * 0.3, x, y, z), dir_(a), (1, 0, 0), r * 0.85, r * 0.34, 0.02, 0.9, 0.0, 5, 0.8), BORD)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, n = v3(d).normalized(), v3(n)
        f.c(griffe(p, d, n, 0.2 * g, 0.075 * g, 0.026, 0.55, 0.0, 6, 0.8), (SCULPT, BORD, ACCENT)[i % 3])
        f.l(griffe(v3(p) + n.normalized() * 0.018 + d * 0.012, d, n, 0.13 * g, 0.022 * g, 0.012, 0.4, 0.0, 5, 0.5))
        f.c(griffe(v3(p) + Vector((0, 0, -0.03)), d, n, 0.12 * g, 0.055 * g, 0.022, 0.45, 0.0, 5, 0.8), ACCENT if i % 3 else SCULPT)

    @classmethod
    def dessous(T, f, p, d, g, i):
        f.c(griffe(p, (0, -0.75, 1), (1, 0, 0), 0.17 * g, 0.06, 0.02, 0.35, 0.0, 6, 0.8), SCULPT if i % 2 else ACCENT)

    @classmethod
    def serre(T, f, p, i):  # les serres de l'oiseau
        f.c(corne([(p[0] - 0.004, p[1] + 0.008, p[2] + 0.02), (p[0] + 0.022, p[1] - 0.012, p[2] - 0.04), (p[0] + 0.004, p[1] - 0.045, p[2] - 0.1)], 0.018, 0.003, 2, 0.12, 6), BORD)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        f.c(griffe((x + 0.006, y + 0.012, z - L * 0.52), (0, -0.14, 1), (1, 0, 0), L * 1.06, 0.045, 0.02, 0.2, 0.0, 6, 0.6), BORD if i % 2 else SCULPT)

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tore(r * 1.05, 0.022, (0, y, z + 0.03), 16, 6), BORD)
        for i in range(8):
            a = (i + 0.5) / 8 * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            p = (d.x * r, y + d.y * r, z + 0.03)
            f.c(griffe(p, (d.x * 0.3, d.y * 0.3, -1), d, 0.2 + r * 0.4, 0.07 + r * 0.2, 0.02, 0.35, 0.03, 6, 0.8), SCULPT if i % 2 else ACCENT)
            if i % 2 == 0:
                f.l(griffe((d.x * (r + 0.018), y + d.y * (r + 0.018), z + 0.01), (d.x * 0.3, d.y * 0.3, -1), d, 0.13 + r * 0.25, 0.02 + r * 0.05, 0.012, 0.25, 0.02, 5, 0.5))


# ===========================================================================
#  13. GÉODE : une roche brute fendue en deux, pleine d'améthystes, recollée à l'or
# ===========================================================================
class Geode(Theme):
    plaques = [[(0.0, 0.4), (0.2, 1.06), (0.66, 0.92), (0.96, 1.1), (1.12, 0.3), (0.94, -0.28), (1.06, -0.98), (0.56, -1.1), (0.26, -0.84), (0.03, -0.98)],
               [(0.0, 0.8), (0.4, 1.1), (0.84, 0.86), (1.1, 0.52), (0.98, -0.1), (1.1, -0.7), (0.72, -1.1), (0.34, -0.9), (0.06, -0.5)]]
    lueur = None
    taillee = False

    @classmethod
    def rocher(T, contour, x0, x1, graine, bosse=0.09):
        """Anneau de pierre taillée à grands éclats. contour : [(rayon dehors, rayon dedans)] par angle."""
        al = _rd.Random(graine)
        bm, rangs = bmesh.new(), []
        n = len(contour)
        for i, (r1, r0) in enumerate(contour):
            a = 360 * i / n
            rang = []
            for x, r in ((x0, r1 * 0.98), (x0 + (x1 - x0) * 0.5, r1), (x1, r1 * 0.86), (x1 * 0.94, r0), (x0 + 0.03, r0 * 0.86)):
                p = pos_(a, r + al.uniform(-bosse, bosse) * (0.35 if r == r0 else 1), x + al.uniform(-0.5, 0.5) * bosse)
                rang.append(bm.verts.new(p))
            rangs.append(rang)
        for i in range(n):
            A, B = rangs[i], rangs[(i + 1) % n]
            for k in range(4):
                if (i + k) % 2:
                    bm.faces.new((A[k], A[k + 1], B[k])); bm.faces.new((A[k + 1], B[k + 1], B[k]))
                else:
                    bm.faces.new((A[k], A[k + 1], B[k + 1])); bm.faces.new((A[k], B[k + 1], B[k]))
            bm.faces.new((A[4], A[0], B[0], B[4]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return objet_depuis_bmesh("rocher", bm)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        al = _rd.Random(4)
        # une fente en amande, allongée le long de l'arme
        n = 18
        larg = lambda a: 0.9 + 0.36 * abs(math.cos(math.radians(a))) ** 1.5
        contour = [(larg(360 * i / n) * al.uniform(0.92, 1.12), larg(360 * i / n) * al.uniform(0.72, 0.78)) for i in range(n)]
        e.c(T.rocher(contour, 0.0, 0.42, 7, 0.07), SCULPT)
        ov = lambda r, xx: [(p[0], p[1], p[2] * (1.0 + 0.0 * r)) for p in [pos_(360 * k / 24, r * larg(360 * k / 24), xx) for k in range(25)]]
        # les anneaux d'agate et le filet d'or
        e.c(tube_chemin(ov(0.7, 0.4), 0.036, 5, bouts=False), BORD)
        e.l(tube_chemin(ov(0.62, 0.33), 0.026, 4, bouts=False))
        e.c(tube_chemin(ov(0.56, 0.27), 0.05, 5, bouts=False), PANNEAU)
        e.c(disque([(0.02, 0.9), (0.1, 0.84), (0.14, 0.02)], 16), PANNEAU)
        # les cristaux : les grands au milieu, les petits au bord, un peu penchés vers dehors
        for k, (a, r, lg, gr, genre) in enumerate(((20, 0.12, 0.98, 0.16, 0), (150, 0.2, 0.8, 0.14, 1), (265, 0.18, 0.86, 0.14, 2), (75, 0.32, 0.64, 0.115, 2), (205, 0.4, 0.6, 0.11, 0),
                                                   (330, 0.4, 0.66, 0.12, 1), (0, 0.6, 0.6, 0.115, 2), (180, 0.64, 0.56, 0.11, 2), (300, 0.42, 0.46, 0.09, 0), (110, 0.42, 0.46, 0.09, 0), (238, 0.46, 0.4, 0.085, 1), (45, 0.5, 0.46, 0.09, 1))):
            p = pos_(a, r, 0.1)
            cristal_vivant(e_f(e), p, (1, math.sin(math.radians(a)) * r * 1.3, math.cos(math.radians(a)) * r * 1.4), lg, gr, k * 5 + 2, genre)
        for k in range(14):  # le tapis de petits cristaux
            a = 360 * k / 14 + 9
            p = pos_(a, 0.5 * larg(a), 0.16)
            d = (0.8, -math.sin(math.radians(a)) * 0.5, -math.cos(math.radians(a)) * 0.5)
            ob = cristal_taille(p, d, 0.2 + 0.05 * (k % 3), 0.05, k, 5)
            e.l(ob) if k % 4 == 0 else e.c(ob, ACCENT)
        # des éclats qui dépassent de la roche
        for k, a in enumerate((12, 40, 142, 168, 194, 222, 318, 346)):
            cristal_vivant(e_f(e), pos_(a, larg(a) * 0.86, 0.14), dir_(a, 0.35), 0.62 - 0.1 * (k % 3), 0.105, k * 11, (2, 1, 0)[k % 3])
        # les fissures réparées à l'or
        for k, a in enumerate((70, 118, 250, 285)):
            r = larg(a)
            pts = [pos_(a + da, r * q, xx) for da, q, xx in ((0, 0.72, 0.43), (5, 0.84, 0.4), (-4, 0.94, 0.3), (2, 1.05, 0.12))]
            e.c(tube_chemin(pts, 0.028, 5), BORD)

    @classmethod
    def couture(T, f, x, pts, larg):
        """Une fissure réparée à l'or."""
        for a, b in zip(pts, pts[1:]):
            f.c(tube_chemin([(x, a[1], a[0]), (x, b[1], b[0])], larg, 5), BORD)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "crosse":  # la place du médaillon
            return
        al = _rd.Random(i * 7 + len(sorte))
        if sorte != "petit":
            pts = [u(0.06, al.uniform(-0.3, 0.3)), u(0.26, 0.3), u(0.42, -0.15), u(0.68, 0.12), u(0.94, al.uniform(-0.4, 0.4))]
            T.couture(f, x - 0.002, pts, h * 0.055)
            T.couture(f, x - 0.002, [pts[2], u(0.5, -0.72)], h * 0.045)
        # un nid de cristaux
        c = u(0.42 if i % 2 else 0.62, 0.3 if sorte == "petit" else -0.42 if i % 2 else 0.5)
        for k in range(3 if sorte == "petit" else 6):
            a = 60 * k + 20 * i
            r = h * (0.0 if k == 0 else 0.26)
            p = pos_(a, r, x - 0.012, c[1], c[0])
            cristal_vivant(f, p, (1.0, 0.7 * math.sin(math.radians(a)) * (k > 0), 0.9 * math.cos(math.radians(a)) * (k > 0)), h * (0.75 if k == 0 else 0.5), h * 0.13, i * 9 + k, (0, 2, 1)[k % 3])

    @classmethod
    def medaillon(T, f, z, y, x, r):
        anneau_plat(f, x, z, y, r, r * 0.2, 14, BORD)
        anneau_plat(f, x - 0.002, z, y, r * 0.76, r * 0.13, 14)
        for k in range(6):
            a = 60 * k
            q = r * 0.4 if k else 0
            cristal_vivant(f, pos_(a, q, x - 0.01, y, z), (1, 0.6 * math.sin(math.radians(a)) * (k > 0), 0.6 * math.cos(math.radians(a)) * (k > 0)), r * (1.0 if k == 0 else 0.62), r * 0.2, k + 3, (0, 2, 1)[k % 3])

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, n = v3(d).normalized(), v3(n)
        cote = n.cross(d).normalized()
        cristal_vivant(f, p, d, 0.17 * g, 0.03 * g, i * 7 + 1, (0, 2, 1)[i % 3])
        cristal_vivant(f, v3(p) + cote * 0.03, d + cote * 0.7, 0.1 * g, 0.021 * g, i * 7 + 3, 2)
        f.c(cristal_taille(v3(p) - cote * 0.028, d - cote * 0.8, 0.07 * g, 0.018 * g, i, 5), BORD if i % 2 else ACCENT)

    @classmethod
    def dessous(T, f, p, d, g, i):
        cristal_vivant(f, p, d, 0.12 * g, 0.022, i * 3 + 5, 2 if i % 2 else 1)

    @classmethod
    def serre(T, f, p, i):
        q = v3(p) + Vector((-0.002, -0.012, -0.045))
        f.c(facettes([q + Vector((0, 0.004, 0.06)), q + Vector((0, 0.03, 0.012)), q + Vector((0, 0.014, -0.055)), q + Vector((0, -0.02, -0.05)), q + Vector((0, -0.028, 0.016))], q + Vector((0.022, 0, 0))), SCULPT)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        T.couture(f, x + 0.018, [(z + L * 0.5, y + 0.008), (z + L * 0.16, y - 0.012), (z - L * 0.14, y + 0.014), (z - L * 0.5, y - 0.004)], 0.009)

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tour([(z + 0.06, r * 1.0), (z + 0.05, r * 1.26), (z - 0.01, r * 1.34), (z - 0.05, r * 1.18), (z - 0.05, r * 1.0)], (0, y), 9), SCULPT)
        f.c(tore(r * 1.12, 0.012, (0, y, z - 0.05), 18, 5), BORD)
        for i in range(9):
            a = i / 9 * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            cristal_vivant(f, (d.x * r * 1.16, y + d.y * r * 1.16, z - 0.02), (d.x * 0.45, d.y * 0.45, -1), (0.15 if i % 3 else 0.22) + r * 0.3, 0.02 + r * 0.06, i * 5, (0, 2, 1)[i % 3])


# ===========================================================================
#  14. PIXEL ARCADE : un fantôme en pixels sort de l'écran, boutons et manette de borne d'arcade
# ===========================================================================
class PixelArcade(Theme):
    # des plaques en escalier, comme dessinées sur une grille
    plaques = [[(0.0, 0.5), (0.12, 0.5), (0.12, 1.0), (0.76, 1.0), (0.76, 0.75), (0.94, 0.75), (0.94, -0.5), (0.8, -0.5), (0.8, -1.0), (0.24, -1.0), (0.24, -0.75), (0.0, -0.75)],
               [(0.0, 0.75), (0.24, 0.75), (0.24, 1.0), (0.94, 1.0), (0.94, -0.25), (0.8, -0.25), (0.8, -0.75), (0.62, -0.75), (0.62, -1.0), (0.1, -1.0), (0.1, -0.5), (0.0, -0.5)]]
    lueur = (0.0, -0.007)
    # # corps, o ombre, * yeux et gueule allumés, + couronne d'or
    FANTOME = ("...+...+...",
               "...++.++...",
               "...+++++...",
               "...#####...",
               ".#########.",
               ".##**#**##.",
               "###**#**###",
               "###########",
               "####***####",
               "###########",
               "oo#oo#oo#oo",
               "o..oo.oo..o")

    @classmethod
    def pixels(T, dessin, pas, poser):
        """Regroupe les cases voisines d'une même ligne : bien moins de triangles."""
        H, W = len(dessin), len(dessin[0])
        for j, lig in enumerate(dessin):
            i = 0
            while i < W:
                k = i
                while k < W and lig[k] == lig[i]:
                    k += 1
                if lig[i] != ".":
                    poser(lig[i], ((i + k) / 2 - W / 2) * pas, (H / 2 - j - 0.5) * pas, (k - i) * pas)
                i = k

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        # l'écran de la borne : cadre, vitre, balayage
        cadre = [(-1.2, 0.72), (-1.04, 0.72), (-1.04, 0.96), (1.04, 0.96), (1.04, 0.72), (1.2, 0.72), (1.2, -0.72), (1.04, -0.72), (1.04, -0.96), (-1.04, -0.96), (-1.04, -0.72), (-1.2, -0.72)]
        e.c(armure(cadre, 0.0, 0.26, bord=0.08, creux=0.5), PANNEAU)
        for k in range(5):
            yy = 0.62 - 0.31 * k
            for q in (1, -1):
                e.l(boite((0.03, 0.03, 0.32), (0.16, yy, 0.82 * q)))
        pas = 0.142

        def poser(c, zz, yy, w):
            prof, mat = {"#": (0.5, SCULPT), "o": (0.44, ACCENT), "*": (0.4, None), "+": (0.56, BORD)}[c]
            ob = boite((prof, pas * 0.985, w * 0.992), (0.12 + prof / 2, yy, zz))
            e.l(ob) if mat is None else e.c(ob, mat)
        T.pixels(T.FANTOME, pas, poser)
        for q in (1, -1):  # pupilles qui louchent vers l'avant, joues, reflet
            e.c(boite((0.08, pas * 0.98, pas * 0.98), (0.54, pas * 0.5 - pas * 0.5, (1.0 * q - 0.5) * pas)), PANNEAU)
            e.c(boite((0.05, pas * 0.9, pas * 1.4), (0.64, -pas * 1.5, 3.6 * q * pas)), ACCENT)
        e.c(boite((0.05, pas * 0.9, pas * 1.6), (0.64, pas * 1.5, 2.6 * pas)), BORD)
        # des pixels qui s'échappent
        al = _rd.Random(12)
        for k in range(16):
            q = 1 if k % 2 else -1
            s = al.choice((0.09, 0.12, 0.16))
            p = (al.uniform(0.1, 0.42), al.uniform(-0.9, 1.05), (0.98 + 0.075 * (k // 2) * al.uniform(0.6, 1.1)) * q)
            ob = boite((s, s, s), p)
            e.l(ob) if k % 3 == 0 else e.c(ob, (SCULPT, BORD, ACCENT)[k % 3])

    COEUR = (".#.#.", "#####", "#####", ".###.", "..#..")
    MANETTE = (".#.", "###", ".#.")

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "crosse":  # la place du médaillon
            return
        def dessine(dessin, a, b, haut, mat):
            z0, y0 = u(a, b)
            pas = haut / len(dessin)

            def poser(c, zz, yy, w):
                ob = boite((0.022, pas * 0.98, w * 0.98), (x, y0 + yy, z0 + zz))
                f.l(ob) if mat is None else f.c(ob, mat)
            T.pixels(dessin, pas, poser)
        if sorte == "petit":
            dessine(T.COEUR, 0.47, 0.0, h * 1.0, None)
        elif i % 2:  # croix directionnelle et boutons
            dessine(T.MANETTE, 0.28, 0.0, h * 0.95, BORD)
            for k, (a, b) in enumerate(((0.62, 0.3), (0.76, 0.0), (0.62, -0.32), (0.5, 0.0))):
                z, y = u(a, b)
                R = h * 0.17
                f.c(transformer(disque([(0, 1.2), (0.012 / R, 1.15), (0.012 / R, 0.9)], 8), Matrix.Translation(Vector((x - 0.004, y, z))) @ Matrix.Diagonal((R, R, R, 1))), PANNEAU)
                ob = transformer(disque([(0, 0.85), (0.026 / R, 0.8), (0.03 / R, 0.02)], 8), Matrix.Translation(Vector((x - 0.004, y, z))) @ Matrix.Diagonal((R, R, R, 1)))
                f.l(ob) if k % 2 == 0 else f.c(ob, SCULPT if k == 1 else ACCENT)
        else:  # trois vies
            for k in range(3):
                dessine(T.COEUR, 0.22 + 0.25 * k, 0.1, min(h * 0.72, e * 0.2), None if k < 2 else ACCENT)
            ligne(f, x, [u(0.3, -0.72), u(0.72, -0.72)], h * 0.09, BORD)

    @classmethod
    def medaillon(T, f, z, y, x, r):  # une pièce d'or
        f.c(transformer(disque([(0, 1.0), (0.02 / r, 0.96), (0.02 / r, 0.78), (0.012 / r, 0.74), (0.012 / r, 0.02)], 8, tourne=22.5), Matrix.Translation(Vector((x, y, z))) @ Matrix.Diagonal((r, r, r, 1))), BORD)
        f.l(boite((0.03, r * 0.95, r * 0.26), (x, y, z)))

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, p = v3(d).normalized(), v3(p)
        c = v3(n).cross(d).normalized()
        if i % 3 == 1:  # une manette de borne
            b = p + d * 0.105 * g
            f.c(tube_chemin([p, b], 0.009, 5), BORD)
            f.c(ellipsoide(b, (0.032 * g,) * 3, u=8, v=6), SCULPT)
            return
        for k in range(4 if i % 3 == 0 else 3):  # un escalier de cubes qui rapetissent
            s = (0.05, 0.04, 0.03, 0.02)[k] * g
            q = p + d * (0.012 + 0.034 * k) * g + c * (0.012 * (k % 2))
            ob = boite((s, s, s), q)
            f.l(ob) if (k + i) % 3 == 2 else f.c(ob, (SCULPT, ACCENT, PANNEAU, BORD)[(i + k) % 4])

    @classmethod
    def dessous(T, f, p, d, g, i):
        for k in range(3):
            s = (0.04, 0.03, 0.02)[k] * g
            ob = boite((s, s, s), (p[0], p[1] - 0.012 - 0.036 * k * g, p[2] + 0.02 * ((i + k) % 3 - 1)))
            f.l(ob) if (k + i) % 3 == 0 else f.c(ob, (ACCENT, SCULPT)[k % 2])

    @classmethod
    def serre(T, f, p, i):
        f.c(boite((0.02, 0.03, 0.11), (p[0] + 0.004, p[1], p[2] - 0.05), (10, 0, 0)), (SCULPT, ACCENT, BORD)[i % 3])

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        for k in range(4):
            ob = boite((0.026, 0.026, L * 0.2), (x + 0.012, y - 0.01 * (k % 2), z + L * (0.375 - 0.25 * k)))
            f.l(ob) if (k + i) % 4 == 0 else f.c(ob, (SCULPT, BORD, ACCENT)[(k + i) % 3])

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tour([(z + 0.06, r * 1.0), (z + 0.06, r * 1.26), (z - 0.05, r * 1.26), (z - 0.05, r * 1.0)], (0, y), 8), PANNEAU)
        for i in range(12):  # une couronne de cubes, en créneaux
            a = i / 12 * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            s = 0.03 + r * 0.16
            lg = (0.12 if i % 2 else 0.05) + r * 0.2
            ob = boite((s, s, lg), (d.x * r * 1.16, y + d.y * r * 1.16, z - 0.03 - lg / 2))
            f.l(ob) if i % 3 == 0 else f.c(ob, (SCULPT, BORD, ACCENT)[i % 3])


# ===========================================================================
#  15. FENRIR : le loup géant brise sa chaîne devant un bouclier viking
# ===========================================================================
class Fenrir(Theme):
    plaques = [[(-0.02, 0.0), (0.1, 0.92), (0.44, 1.08), (0.96, 0.98), (1.18, 0.42), (0.98, 0.0), (1.18, -0.42), (0.96, -0.98), (0.44, -1.08), (0.1, -0.92)]]
    lueur = None
    RUNES = (((0, -1, 0, 1), (0, 1, 0.7, 0.55), (0, 0.45, 0.7, 0.0)), ((-0.5, -1, -0.5, 1), (0.5, -1, 0.5, 1), (-0.5, 0.45, 0.5, -0.1)), ((0, -1, 0, 1), (0, 1, 0.65, 0.4), (0, 1, -0.65, 0.4)),
             ((-0.4, -1, -0.4, 1), (-0.4, 1, 0.5, 0.45), (0.5, 0.45, -0.4, 0.0), (-0.4, 0.0, 0.55, -1)), ((0.35, 1, -0.35, 0.3), (-0.35, 0.3, 0.35, -0.3), (0.35, -0.3, -0.35, -1)), ((-0.5, -1, 0.5, 1), (0.5, -1, -0.5, 1)))

    @classmethod
    def rune_(T, f, k, x, z, y, h, trait):
        for z0, y0, z1, y1 in T.RUNES[k % len(T.RUNES)]:
            ligne(f, x, [(z + z0 * h * 0.5, y + y0 * h * 0.5), (z + z1 * h * 0.5, y + y1 * h * 0.5)], trait)

    @classmethod
    def embleme(T, f, z, y, x, t):
        e = Embleme(f, z, y, x, t)
        g_ = e_f(e)
        # deux haches croisées derrière le bouclier
        for q in (1, -1):
            a = 32 if q == 1 else 148
            p, d = v3(pos_(a, -1.35, -0.02)), v3(dir_(a))
            c = Vector((1, 0, 0)).cross(d).normalized() * q
            e.c(tube_chemin([p, p + d * 2.75], 0.05, 6), ACCENT)
            b = p + d * 2.42
            fer = [b - d * 0.1, b + c * 0.2 - d * 0.1, b + c * 0.52 - d * 0.34, b + c * 0.6, b + c * 0.5 + d * 0.27, b + c * 0.2 + d * 0.12, b + d * 0.12, b - c * 0.16]
            e.c(armure([(v.z, v.y) for v in fer], -0.02, 0.13, bord=0.04, creux=0.3), BORD)
        # le bouclier rond : planches, cercle de fer et clous
        e.c(disque([(0.0, 0.98), (0.1, 0.98), (0.17, 0.86), (0.18, 0.3), (0.16, 0.02)], 22), ACCENT)
        for k in range(-3, 4):
            w = math.sqrt(0.84 ** 2 - (0.24 * k) ** 2)
            e.c(boite((0.025, 2 * w, 0.018), (0.18, 0, 0.24 * k + 0.0)), PANNEAU)
        e.c(disque([(0.05, 1.04), (0.16, 1.04), (0.23, 0.98), (0.23, 0.89), (0.17, 0.85)], 22), BORD)
        for k in range(10):
            a = 36 * k + 18
            e.c(ellipsoide(pos_(a, 0.94, 0.23), (0.045, 0.045, 0.045), u=6, v=4), PANNEAU)
        for k in range(6):
            a = (28, 152, 208, 332, 4, 176)[k]
            p = pos_(a, 0.72, 0.2)
            T.rune_(g_, k, p[0], p[2], p[1], 0.26, 0.032)
        # la crinière : deux couronnes de mèches
        for n, r, lg, w, xx, dec, mat in ((15, 0.3, 0.6, 0.32, 0.2, 0, PANNEAU), (13, 0.26, 0.42, 0.28, 0.33, 14, SCULPT)):
            for k in range(n):
                a = 360 * k / n + dec
                haut = 40 < a % 360 < 140
                bas = 1.4 if 215 < a % 360 < 325 else 0.62 if haut else 1.0
                e.c(griffe(pos_(a, r, xx, 0.02), dir_(a, 0.0), (1, 0, 0), lg * bas * (1.08 if k % 2 else 0.9), w, 0.09, 0.35 if k % 2 else -0.2, 0.1, 5, 0.7), mat)
        # la tête : front large, museau vers l'avant, gueule ouverte
        aj = [ellipsoide((0.4, 0.14, 0), (0.28, 0.3, 0.34)), capsule((0.5, 0.05, 0), (0.98, -0.07, 0), 0.19, 0.115), ellipsoide((1.02, -0.03, 0), (0.1, 0.085, 0.1))]
        re = [boite((0.3, 0.05, 0.02), (0.62, 0.34, 0))]
        for q in (1, -1):
            aj += [capsule((0.68, 0.2, 0.08 * q), (0.5, 0.34, 0.27 * q), 0.07, 0.06), ellipsoide((0.5, -0.06, 0.24 * q), (0.18, 0.16, 0.13)), capsule((0.62, -0.11, 0.12 * q), (0.98, -0.13, 0.08 * q), 0.07, 0.05)]
            re += [ellipsoide((0.69, 0.13, 0.215 * q), (0.12, 0.045, 0.08), (32 * q, 0, 0)), ellipsoide((1.1, -0.03, 0.055 * q), (0.05, 0.03, 0.028))]
            # les oreilles
            e.c(armure([(0.06 * q, 0.34), (0.5 * q, 0.16), (0.5 * q, 0.98)] if q == 1 else [(0.5 * q, 0.98), (0.5 * q, 0.16), (0.06 * q, 0.34)], 0.4, 0.16, bord=0.045, creux=0.7), SCULPT)
        e.c(sculpter(aj, re, 0.028, 2300, 1), SCULPT)
        e.c(sculpter([capsule((0.44, -0.3, 0), (0.86, -0.4, 0), 0.13, 0.075)], [ellipsoide((0.72, -0.27, 0), (0.3, 0.09, 0.075))], 0.03, 500, 1), SCULPT)  # mâchoire
        e.c(ellipsoide((1.09, 0.02, 0), (0.06, 0.055, 0.075), u=8, v=5), PANNEAU)  # truffe
        e.l(ellipsoide((0.5, -0.2, 0), (0.14, 0.07, 0.12), u=8, v=5))  # la lueur au fond de la gueule
        for q in (1, -1):
            e.l(ellipsoide((0.64, 0.13, 0.205 * q), (0.075, 0.036, 0.07), (32 * q, 0, 0), 8, 5))
            for k, (xx, lg) in enumerate(((0.98, 0.19), (0.88, 0.09), (0.79, 0.1), (0.7, 0.09))):
                e.c(pointe((xx, -0.15, 0.09 * q), (0.05, -1, 0), (1, 0, 0), lg, 0.055, 0.055), BORD)
            for xx, lg in ((0.84, 0.16), (0.74, 0.08), (0.65, 0.08)):
                e.c(pointe((xx, -0.36, 0.06 * q), (0.05, 1, 0.1 * q), (1, 0, 0), lg, 0.05, 0.05), BORD)
        # la chaîne qu'il a brisée
        for q in (1, -1):
            a, b = v3((0.32, -0.42, 0.3 * q)), v3((0.26, -0.72, 1.02 * q))
            n = 6
            ch = [a.lerp(b, k / n) + Vector((0, -0.16 * math.sin(math.pi * k / n), 0)) for k in range(n + 1)]
            for k in range(n):
                e.c(maillon((ch[k] + ch[k + 1]) / 2, ch[k + 1] - ch[k], k % 2, 0.085), BORD)

    @classmethod
    def decor(T, f, sorte, i, u, e, h, x):
        if sorte == "crosse":  # la place du médaillon
            return
        if sorte == "petit":
            z, y = u(0.5, 0)
            T.rune_(f, i, x, z, y, h * 1.1, h * 0.13)
            return
        if i % 2:  # une rangée de runes
            for k in range(3):
                z, y = u(0.24 + 0.24 * k, 0.0)
                T.rune_(f, k + i, x, z, y, min(h * 0.95, e * 0.3), h * 0.09)
            for b in (0.78, -0.78):
                ligne(f, x, [u(0.16, b), u(0.84, b)], h * 0.06, BORD)
        else:  # un entrelacs de fer
            for s in (1, -1):
                pts = [u(0.1 + 0.78 * k / 12, 0.42 * s * math.sin(math.pi * 2.5 * k / 12)) for k in range(13)]
                f.c(tube_chemin([(x + 0.004 * (1 if (k // 2) % 2 == (s > 0) else -0.6), b, a) for k, (a, b) in enumerate(pts)], h * 0.075, 5), BORD if s > 0 else SCULPT)
            for a in (0.255, 0.567):
                z, y = u(a, 0)
                f.l(etoile_plate((x, y, z), h * 0.16, h * 0.1, 4, 0.014))

    @classmethod
    def medaillon(T, f, z, y, x, r):
        anneau_plat(f, x, z, y, r * 1.05, r * 0.18, 16, BORD)
        T.rune_(f, 2, x, z, y, r * 1.35, r * 0.17)

    @classmethod
    def pic(T, f, p, d, n, g, i):
        d, n = v3(d).normalized(), v3(n)
        if i % 3 == 2:
            f.c(pointe(p, d, n, 0.15 * g, 0.07 * g, 0.035), BORD)
            return
        for k in range(3):  # une touffe de fourrure
            q = v3(p) + Vector((0, 0, 0.03 * (k - 1)))
            f.c(griffe(q, d + Vector((0, 0, 0.35 * (k - 0.4))), n, (0.13, 0.17, 0.12)[k] * g, 0.055 * g, 0.022, 0.3, 0.0, 5, 0.6), PANNEAU if (k + i) % 2 else SCULPT)

    @classmethod
    def dessous(T, f, p, d, g, i):  # un croc pendu
        f.c(ellipsoide((p[0], p[1] - 0.006, p[2]), (0.016, 0.012, 0.016), u=7, v=4), BORD)
        f.c(corne([(p[0], p[1] - 0.012, p[2]), (p[0], p[1] - 0.07 * g, p[2] + 0.008), (p[0], p[1] - 0.125 * g, p[2] + 0.034)], 0.016, 0.002, 1, 0, 6), SCULPT)

    @classmethod
    def serre(T, f, p, i):  # lanière de cuir
        f.c(tube_chemin([(p[0] - 0.002, p[1] + 0.01, p[2] + 0.014), (p[0] + 0.01, p[1] - 0.004, p[2] - 0.05), (p[0] - 0.002, p[1] - 0.022, p[2] - 0.11)], 0.013, 6), ACCENT)

    @classmethod
    def sangle(T, f, x, y, z, L, i):
        a, b = Vector((x + 0.016, y + 0.006, z + L * 0.52)), Vector((x + 0.016, y - 0.006, z - L * 0.52))
        n = 5
        for k in range(n):
            f.c(maillon(a.lerp(b, (k + 0.5) / n), b - a, k % 2, L / n * 0.52), BORD)

    @classmethod
    def bouche(T, f, z, y, r):
        f.c(tour([(z + 0.06, r * 1.0), (z + 0.06, r * 1.26), (z + 0.0, r * 1.32), (z - 0.03, r * 1.2), (z - 0.03, r * 1.0)], (0, y), 14), BORD)
        f.l(tore(r * 1.24, 0.008, (0, y, z + 0.03), 20, 4))
        for i in range(8):  # des crocs tout autour
            a = (i + 0.5) / 8 * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            lg = (0.2 if i % 2 else 0.12) + r * 0.3
            b = Vector((d.x * r * 1.12, y + d.y * r * 1.12, z))
            f.c(corne([b, b + d * lg * 0.16 + Vector((0, 0, -lg * 0.5)), b + d * lg * 0.04 + Vector((0, 0, -lg))], 0.022 + r * 0.07, 0.003, 1, 0, 6), SCULPT if i % 2 else BORD)


# ===========================================================================
#  Les peintures
# ===========================================================================
def base_lamelles(g, laque_a, laque_b, lacet, bord_c):
    """Armure de samouraï : rangs de lamelles laquées, lacées de soie."""
    def motif(v):
        x, y, (h1, h2, _h3), _hv = cellules(g, v, (9.0, 6.0, 1.0), 4.0)
        ax, ay = g.m("ABSOLUTE", x), g.m("ABSOLUTE", y)
        joint = dedans(g, g.m("SUBTRACT", 0.5, ax), 0.035, 0.02)
        bas = dedans(g, g.m("SUBTRACT", g.plus(y, 0.5), 0.0), 0.09, 0.02)
        fil = g.fois(dedans(g, ax, 0.13, 0.03), dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", ay, 0.24)), 0.13, 0.02))
        return [joint, bas, fil, g.plus(y, 0.5), h1]
    joint, bas, fil, haut, h = g.triplanaire(motif, 1.0)
    p = g.objet()
    c = g.melange_couleur(g.lisse(g.plus(haut, g.fois(h, 0.4)), 0.1, 1.2), laque_a, laque_b)
    c = g.melange_couleur(joint, c, tuple(q * 0.15 for q in laque_a))
    c = g.melange_couleur(bas, c, bord_c)
    c = g.melange_couleur(fil, c, lacet)
    use = g.lisse(g.bruit(p, 9, 5, 0.7), 0.63, 0.7)
    c = g.melange_couleur(g.fois(use, 0.5), c, (0.05, 0.02, 0.015))
    return couche(c, g.fois(bas, 0.95), g.plus(g.m("MULTIPLY_ADD", fil, 0.5, 0.12), g.fois(use, 0.3)), g.plus(g.plus(g.fois(joint, -0.9), g.fois(haut, 0.7)), g.fois(fil, 0.4)))


def base_plumes(g, bas_c, milieu, pointe_c, braise):
    """Plumes qui se recouvrent : du rouge sombre au jaune, avec leur tige."""
    def motif(v):
        x, y, _ = g.separer(g.echelle(v, (4.2, 8.0, 1)))
        # deux couches de plumes couchées, en quinconce ; la plume la plus « en avant » gagne
        res = []
        for k in (0.0, 0.5):
            fx = g.m("FRACT", g.plus(x, k))
            fy = g.m("SUBTRACT", g.m("FRACT", g.plus(y, k)), 0.5)
            larg = g.fois(g.m("SQRT", g.m("MAXIMUM", g.m("SUBTRACT", 1.0, fx), 0.0)), 0.52)
            res.append((fx, g.m("ABSOLUTE", fy), g.m("GREATER_THAN", larg, g.m("ABSOLUTE", fy))))
        (a, ya, da), (b, yb, db) = res
        q = g.fois(da, g.m("SUBTRACT", 1.0, g.fois(db, g.m("GREATER_THAN", a, b))))
        t = g.melange(q, b, a)
        yy = g.melange(q, yb, ya)
        tige = g.fois(dedans(g, yy, 0.03, 0.015), g.m("LESS_THAN", t, 0.8))
        barbes = g.m("SINE", g.fois(g.m("SUBTRACT", t, g.fois(yy, 1.2)), 70.0))
        return [t, tige, barbes]
    t, tige, barbes = g.triplanaire(motif, 1.0)
    p = g.objet()
    c = g.rampe(g.plus(t, g.fois(g.m("SUBTRACT", g.bruit(p, 3, 3), 0.5), 0.5)), [(0.05, bas_c), (0.55, milieu), (0.95, pointe_c)])
    c = g.melange_couleur(g.fois(g.lisse(barbes, 0.0, 0.9), 0.28), c, bas_c)
    c = g.melange_couleur(tige, c, braise)
    return couche(c, 0.25, g.m("MULTIPLY_ADD", t, -0.12, 0.36), g.plus(g.plus(g.fois(t, 0.9), g.fois(barbes, 0.1)), g.fois(tige, 0.35)))


def base_roche(g, sombre, clair, or_c, lueur_c):
    """Basalte brut, fendu et recollé à l'or, avec des poches d'améthyste."""
    p = g.objet()
    q = g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 4, 4), g.bruit(g.vec("ADD", p, (3, 1, 0)), 4, 4), g.bruit(g.vec("ADD", p, (0, 5, 2)), 4, 4)), 0.2))
    eclat, teinte = g.voronoi(q, 7, "F1")
    h1, _, _ = g.separer(teinte)
    grain = g.bruit(p, 45, 5, 0.7)
    c = g.melange_couleur(g.m("MULTIPLY_ADD", h1, 0.55, g.fois(grain, 0.5)), sombre, clair)
    fente, _ = g.voronoi(q, 2.6, "DISTANCE_TO_EDGE")
    garde = g.lisse(g.bruit(p, 1.8, 2), 0.4, 0.5)
    or_ = g.fois(dedans(g, fente, 0.014, 0.006), garde)
    poche = g.lisse(g.bruit(g.vec("ADD", p, (7, 3, 1)), 2.7, 4, 0.6), 0.6, 0.625)
    lisere = g.fois(dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", poche, 0.5)), 0.42, 0.05), 1.0)
    dc, cc = g.voronoi(p, 26, "F1")
    k1, k2, _ = g.separer(cc)
    gemme = g.rampe(g.m("MULTIPLY_ADD", k1, 0.8, g.fois(dc, 0.5)), [(0.1, (0.07, 0.008, 0.16)), (0.5, (0.24, 0.05, 0.5)), (0.85, (0.62, 0.3, 0.92)), (1.0, lueur_c)])
    c = g.melange_couleur(poche, c, gemme)
    c = g.melange_couleur(lisere, c, or_c)
    c = g.melange_couleur(or_, c, or_c)
    metal = g.m("MAXIMUM", or_, lisere)
    rug = g.melange(poche, g.m("MULTIPLY_ADD", grain, 0.25, 0.6), 0.1)
    return couche(c, metal, g.melange(metal, rug, 0.2), g.plus(g.plus(g.fois(h1, 0.6), g.fois(grain, 0.35)), g.plus(g.fois(metal, 0.5), g.fois(poche, -0.7))))


def base_pixels(g, couleurs, ech=15.0):
    """Mosaïque de gros pixels : surtout sombres, avec des nappes de couleur."""
    def motif(v):
        w = g.echelle(v, (ech, ech, 1))
        x, y, (h1, _h2, _h3), hv = cellules(g, v, (ech, ech, 1.0), 9.0)
        case = g.echelle(g.vec("FLOOR", w), (1 / ech, 1 / ech, 1))
        nappe = g.bruit(case, 2.3, 2, 0.5)
        d = g.m("SUBTRACT", 0.5, g.m("MAXIMUM", g.m("ABSOLUTE", x), g.m("ABSOLUTE", y)))
        return [g.m("MULTIPLY_ADD", h1, 0.3, nappe), dedans(g, d, 0.05, 0.02), hv]
    n, joint, h = g.triplanaire(motif, 1.0)
    c = g.rampe(n, couleurs)
    c = g.melange_couleur(g.fois(h, 0.25), c, (0, 0, 0))
    c = g.melange_couleur(g.fois(joint, 0.75), c, (0.004, 0.004, 0.012))
    return couche(c, 0.1, g.m("MULTIPLY_ADD", h, 0.2, 0.16), g.plus(g.fois(joint, -0.9), g.fois(h, 0.5)))


def base_planches(g, sombre, clair, fer):
    """Planches de chêne noirci, cerclées de fer."""
    def motif(v):
        x, y, (h1, _h2, _h3), _hv = cellules(g, v, (1.6, 7.0, 1.0), 6.0)
        return [dedans(g, g.m("SUBTRACT", 0.5, g.m("ABSOLUTE", y)), 0.045, 0.02), h1, dedans(g, g.m("SUBTRACT", 0.5, g.m("ABSOLUTE", x)), 0.055, 0.008)]
    joint, h, cercle = g.triplanaire(motif, 1.0)
    p = g.objet()
    fil = g.bruit(g.echelle(p, (24, 3.5, 24)), 1.0, 6, 0.68, 0.6)
    noeud = g.vague(g.echelle(p, (5, 1.2, 5)), 1.6, "RINGS", distorsion=4.0, detail=3.0, anneaux="Z")
    c = g.melange_couleur(g.plus(g.fois(fil, 0.6), g.plus(g.fois(h, 0.3), g.fois(noeud, 0.2))), sombre, clair)
    c = g.melange_couleur(joint, c, (0.008, 0.006, 0.006))
    usf = g.bruit(p, 12, 5, 0.7)
    c = g.melange_couleur(cercle, c, g.melange_couleur(usf, tuple(q * 0.4 for q in fer), fer))
    return couche(c, g.fois(cercle, 0.95), g.melange(cercle, g.m("MULTIPLY_ADD", fil, 0.2, 0.5), 0.34), g.plus(g.plus(g.fois(joint, -1.0), g.fois(fil, 0.4)), g.fois(cercle, 0.7)))


# --- les grandes gravures ---
def grav_cerisier(g, u, v, r, th):
    a = _plie(g, th, 5)
    q = g.m("COSINE", g.fois(a, 2.5))
    forme = g.m("SUBTRACT", g.plus(0.5, g.fois(g.m("POWER", g.m("MAXIMUM", q, 0.0), 0.6), 0.42)), g.fois(g.m("POWER", g.m("MAXIMUM", q, 0.0), 30.0), 0.13))
    d = g.m("ABSOLUTE", g.m("SUBTRACT", r, forme))
    b, _, _ = _branche(g, r, a, 0.24, 0.5)
    return g.m("MINIMUM", g.m("MINIMUM", d, b), g.m("MINIMUM", _cercle(g, r, 0.17), _cercle(g, r, 1.05)))


def grav_flammes(g, u, v, r, th):
    """Huit flammes qui tournent."""
    t2 = g.plus(th, g.fois(r, 1.1))
    a = _plie(g, t2, 8)
    larg = g.fois(g.m("SUBTRACT", 1.0, g.fois(g.m("SUBTRACT", r, 0.42), 1.8)), 0.17)
    d = g.m("ABSOLUTE", g.m("SUBTRACT", g.fois(r, a), larg))
    d = g.plus(d, g.fois(g.m("LESS_THAN", r, 0.42), 1.0))
    d = g.plus(d, g.fois(g.m("GREATER_THAN", r, 0.98), 1.0))
    return g.m("MINIMUM", d, g.m("MINIMUM", _cercle(g, r, 0.4), _cercle(g, r, 0.2)))


def grav_facettes(g, u, v, r, th):
    """Une pierre taillée vue de dessus."""
    a, b = _plie(g, th, 8), _plie(g, g.plus(th, math.pi / 8), 8)
    x, x2 = g.fois(r, g.m("COSINE", a)), g.fois(r, g.m("COSINE", b))
    d = g.m("MINIMUM", _cercle(g, x, 0.92), _cercle(g, x2, 0.48))
    d = g.m("MINIMUM", d, g.plus(_cercle(g, x, 0.62), g.fois(g.m("LESS_THAN", r, 0.5), 1.0)))
    e, _, _ = _branche(g, r, b, 0.5, 0.98)
    return g.m("MINIMUM", d, e)


def grav_pixels(g, u, v, r, th):
    """Un cœur en gros pixels."""
    pas = 0.27
    i, j = g.m("FLOOR", g.fois(g.m("ABSOLUTE", v), 1 / pas)), g.m("FLOOR", g.fois(g.m("SUBTRACT", u, -0.06), 1 / pas))
    fx = g.m("SUBTRACT", g.m("FRACT", g.fois(g.m("ABSOLUTE", v), 1 / pas)), 0.5)
    fy = g.m("SUBTRACT", g.m("FRACT", g.fois(g.m("SUBTRACT", u, -0.06), 1 / pas)), 0.5)
    # colonne i : le cœur va de la ligne bas(i) à haut(i)
    bas = g.m("SUBTRACT", i, 3.0)
    haut = g.m("SUBTRACT", 1.0, g.plus(g.fois(g.m("LESS_THAN", i, 0.5), 1.0), g.fois(g.m("GREATER_THAN", i, 2.5), 1.0)))
    dans = g.fois(g.fois(g.m("GREATER_THAN", j, g.m("SUBTRACT", bas, 0.5)), g.m("LESS_THAN", j, g.plus(haut, 0.5))), g.m("LESS_THAN", i, 3.5))
    case = g.m("MAXIMUM", g.m("ABSOLUTE", fx), g.m("ABSOLUTE", fy))
    dd = g.fois(g.m("SUBTRACT", case, 0.38), pas)
    d = g.plus(g.m("MAXIMUM", dd, 0.0), g.fois(g.m("SUBTRACT", 1.0, dans), 5.0))
    return g.m("MINIMUM", d, _cercle(g, g.m("MAXIMUM", g.m("ABSOLUTE", u), g.m("ABSOLUTE", v)), 0.98))


def grav_boussole(g, u, v, r, th):
    """Huit bâtons runiques autour d'un cercle."""
    a = _plie(g, th, 8)
    d, x, y = _branche(g, r, a, 0.2, 1.0)
    for x0, lg in ((0.5, 0.11), (0.66, 0.13)):
        d = g.m("MINIMUM", d, g.m("MAXIMUM", g.m("ABSOLUTE", g.m("SUBTRACT", x, x0)), g.m("SUBTRACT", y, lg)))
    # la fourche du bout
    dx = g.m("SUBTRACT", x, 0.8)
    f_ = g.m("MAXIMUM", g.m("ABSOLUTE", g.fois(g.m("SUBTRACT", dx, y), 0.707)), g.m("SUBTRACT", y, 0.17))
    return g.m("MINIMUM", g.m("MINIMUM", d, f_), g.m("MINIMUM", _cercle(g, r, 0.36), _cercle(g, r, 0.2)))


# ===========================================================================
#  Les fiches
# ===========================================================================
_LEGENDE = {"rarete": "Mythique", "couleur_rarete": (255, 60, 60)}

_ajouter(Shogun, "Shogun", "Shogun", 8, _ULTIME, (255, 110, 160), (255, 170, 200),
         lambda g: [base_lamelles(g, (0.3, 0.006, 0.012), (0.62, 0.02, 0.025), (0.92, 0.86, 0.74), (1.0, 0.66, 0.2)), metal_brosse(g, (0.055, 0.05, 0.055), 0.26), tresse(g, (0.012, 0.01, 0.014), (0.5, 0.02, 0.03)), metal_brosse(g, (1.0, 0.68, 0.22), 0.18)],
         gravure(grav_cerisier, (1.0, 0.72, 0.82), (0.5, 0.05, 0.16)),
         [((150, 22, 30), "SmoothPlastic"), ((44, 40, 44), "Metal"), ((30, 24, 28), "Fabric"), ((250, 190, 70), "Foil")],
         "Le masque d'un démon des légendes, en laque rouge et or, devant deux sabres croisés.",
         {"m": [((0.2, 0.004, 0.01), (0.52, 0.016, 0.022), (0.95, 0.4, 0.28), 0.05, 0.1), ((0.38, 0.008, 0.014), (0.78, 0.035, 0.03), (1.0, 0.5, 0.36), 0.0, 0.12),
                ((0.6, 0.56, 0.5), (0.93, 0.9, 0.84), (1.0, 0.98, 0.95), 0.0, 0.6), ((0.82, 0.46, 0.09), (1.0, 0.71, 0.24), (1.0, 0.93, 0.64), 1.0, 0.16)],
          "creux": (0.1, 0.0, 0.01), "creux_large": 0.42}, usure=0.08)

_ajouter(Phoenix, "Phoenix", "Phoenix", 8, _ULTIME, (255, 176, 40), (255, 214, 120),
         lambda g: [base_plumes(g, (0.13, 0.006, 0.012), (0.78, 0.07, 0.012), (1.0, 0.5, 0.05), (1.0, 0.86, 0.42)), metal_brosse(g, (0.32, 0.09, 0.04), 0.26), cuir(g, (0.07, 0.012, 0.012)), metal_brosse(g, (1.0, 0.62, 0.16), 0.17)],
         gravure(grav_flammes, (1.0, 0.95, 0.62), (0.85, 0.24, 0.02)),
         [((206, 60, 22), "SmoothPlastic"), ((120, 58, 38), "Metal"), ((56, 22, 22), "Fabric"), ((255, 176, 60), "Foil")],
         "L'oiseau de feu renaît de ses cendres : ses ailes s'ouvrent sur toute l'arme, plume par plume.",
         {"m": [((0.24, 0.012, 0.012), (0.6, 0.05, 0.015), (1.0, 0.5, 0.16), 0.1, 0.3), ((0.75, 0.09, 0.012), (1.0, 0.26, 0.02), (1.0, 0.72, 0.28), 0.1, 0.26),
                ((0.92, 0.32, 0.02), (1.0, 0.58, 0.07), (1.0, 0.9, 0.5), 0.1, 0.24), ((0.86, 0.5, 0.12), (1.0, 0.76, 0.3), (1.0, 0.96, 0.72), 1.0, 0.15)],
          "creux": (0.2, 0.012, 0.0), "creux_large": 0.42}, usure=0.05)

_ajouter(Geode, "Geode", "Géode", 8, _ULTIME, (205, 95, 255), (214, 150, 255),
         lambda g: [base_roche(g, (0.018, 0.018, 0.022), (0.085, 0.08, 0.09), (1.0, 0.68, 0.24), (0.9, 0.66, 1.0)), metal_brosse(g, (0.075, 0.07, 0.085), 0.3), cuir(g, (0.035, 0.022, 0.05)), metal_brosse(g, (1.0, 0.7, 0.26), 0.18)],
         gravure(grav_facettes, (0.92, 0.72, 1.0), (0.26, 0.05, 0.5)),
         [((56, 54, 62), "Slate"), ((62, 60, 70), "Metal"), ((40, 30, 52), "Fabric"), ((250, 194, 84), "Foil")],
         "Une roche fendue en deux, pleine d'améthystes, puis recollée avec de l'or.",
         {"m": [((0.03, 0.03, 0.036), (0.11, 0.105, 0.12), (0.4, 0.38, 0.42), 0.0, 0.7), ((0.06, 0.055, 0.06), (0.19, 0.175, 0.18), (0.52, 0.48, 0.48), 0.0, 0.78),
                ((0.16, 0.03, 0.36), (0.5, 0.2, 0.82), (0.93, 0.78, 1.0), 0.05, 0.07), ((0.84, 0.5, 0.12), (1.0, 0.75, 0.28), (1.0, 0.95, 0.68), 1.0, 0.16)],
          "creux": (0.05, 0.005, 0.12), "gros": 7}, usure=0.05, salete=0.1)

_ajouter(PixelArcade, "PixelArcade", "Pixel Arcade", 8, _LEGENDE, (70, 255, 150), (120, 255, 190),
         lambda g: [base_pixels(g, [(0.42, (0.012, 0.01, 0.045)), (0.6, (0.03, 0.02, 0.13)), (0.72, (0.12, 0.03, 0.42)), (0.82, (0.75, 0.04, 0.42)), (0.92, (0.05, 0.75, 0.62))]), metal_brosse(g, (0.05, 0.045, 0.1), 0.3), granule(g, (0.018, 0.014, 0.045)), base_pixels(g, [(0.4, (0.95, 0.55, 0.06)), (0.7, (1.0, 0.8, 0.2))], 24.0)],
         gravure(grav_pixels, (0.62, 1.0, 0.76), (0.02, 0.42, 0.26)),
         [((36, 28, 84), "SmoothPlastic"), ((52, 48, 82), "Metal"), ((28, 24, 52), "SmoothPlastic"), ((255, 200, 60), "SmoothPlastic")],
         "Un fantôme couronné sort de l'écran d'une vieille borne d'arcade, pixel par pixel.",
         {"m": [((0.012, 0.012, 0.05), (0.035, 0.028, 0.13), (0.4, 0.34, 0.9), 0.1, 0.24), ((0.72, 0.02, 0.36), (0.98, 0.1, 0.52), (1.0, 0.6, 0.82), 0.0, 0.18),
                ((0.02, 0.5, 0.66), (0.07, 0.78, 0.92), (0.7, 1.0, 1.0), 0.0, 0.18), ((0.95, 0.58, 0.05), (1.0, 0.82, 0.2), (1.0, 0.97, 0.7), 0.1, 0.18)],
          "creux": (0.05, 0.0, 0.14), "creux_large": 0.36, "usure": 0.4}, usure=0.0, salete=0.05)

_ajouter(Fenrir, "Fenrir", "Fenrir", 8, _ULTIME, (150, 205, 255), (190, 225, 255),
         lambda g: [base_planches(g, (0.03, 0.017, 0.011), (0.155, 0.085, 0.048), (0.3, 0.33, 0.37)), martele(g, (0.1, 0.11, 0.125)), cuir(g, (0.09, 0.045, 0.024)), metal_brosse(g, (0.5, 0.54, 0.6), 0.24)],
         gravure(grav_boussole, (0.86, 0.95, 1.0), (0.08, 0.22, 0.46)),
         [((70, 48, 36), "Wood"), ((78, 82, 90), "Metal"), ((78, 52, 36), "Fabric"), ((150, 160, 174), "Metal")],
         "Le loup géant des légendes du Nord a brisé sa chaîne : bois noirci, fer forgé et runes gelées.",
         {"m": [((0.03, 0.034, 0.042), (0.105, 0.115, 0.135), (0.4, 0.45, 0.52), 0.0, 0.62), ((0.13, 0.145, 0.175), (0.34, 0.37, 0.43), (0.86, 0.9, 0.97), 0.0, 0.58),
                ((0.075, 0.04, 0.022), (0.2, 0.11, 0.06), (0.5, 0.34, 0.22), 0.0, 0.55), ((0.2, 0.22, 0.25), (0.46, 0.5, 0.55), (0.9, 0.94, 0.98), 1.0, 0.26)],
          "creux": (0.02, 0.05, 0.11), "gros": 14}, usure=0.35, salete=0.4)
