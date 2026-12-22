# ===========================================================================
#  LES SKINS SUPPLÉMENTAIRES (chargés par generer_armes.py, qui leur prête ses outils)
#  paquet 2 et 3 : chacun est exporté dans son propre fichier VelociteSkins<n>.glb, à importer
#  en plus de VelociteArmes.glb.
# ===========================================================================


# --- outils de motifs ---
def cellules(g, v, echelle, graine=0.0):
    """Quadrillage : position dans la case (de -0,5 à 0,5) et trois hasards par case."""
    w = g.vec("ADD", g.echelle(v, echelle if isinstance(echelle, tuple) else (echelle, echelle, 1.0)), (graine, graine * 1.7, 0))
    case = g.vec("FLOOR", w)
    f = g.vec("SUBTRACT", g.vec("FRACTION", w), (0.5, 0.5, 0))
    x, y, _ = g.separer(f)
    h = g.n("ShaderNodeTexWhiteNoise", noise_dimensions="3D")
    g.brancher(h.inputs["Vector"], g.vec("ADD", case, (0.5, 0.5, graine)))
    return x, y, g.separer(h.outputs["Color"]), h.outputs["Value"]


def longueur(g, x, y):
    return g.m("SQRT", g.m("MULTIPLY_ADD", x, x, g.fois(y, y)))


def dedans(g, d, bord=0.0, flou=0.02):
    """1 à l'intérieur (d < bord), 0 dehors."""
    return g.m("SUBTRACT", 1.0, g.lisse(d, bord - flou, bord + flou))


def tourner(g, x, y, angle):
    c, s = g.m("COSINE", angle), g.m("SINE", angle)
    return (g.m("SUBTRACT", g.fois(x, c), g.fois(y, s)), g.plus(g.fois(x, s), g.fois(y, c)))


def coulures(g, echelle=9.0, longueur_=1.6, seuil=0.52):
    """Traînées qui coulent vers le bas (acide, peinture)."""
    p = g.objet()
    n = g.bruit(g.echelle(p, (echelle, echelle, longueur_)), 1.0, 3, 0.5, 0.4)
    fin = g.bruit(p, 7, 3)
    return g.lisse(g.m("MULTIPLY_ADD", fin, 0.25, g.fois(n, 0.8)), seuil, seuil + 0.05)


def tresse(g, fond, fil, echelle=11.0):
    """Tressage en losanges d'une poignée de katana."""
    def motif(v):
        x, y, _ = g.separer(g.echelle(v, (echelle, echelle, 1)))
        a, b = g.m("FRACT", g.plus(x, y)), g.m("FRACT", g.m("SUBTRACT", x, y))
        ba = g.m("SUBTRACT", 1.0, g.fois(g.m("ABSOLUTE", g.m("SUBTRACT", a, 0.5)), 2.0))
        bb = g.m("SUBTRACT", 1.0, g.fois(g.m("ABSOLUTE", g.m("SUBTRACT", b, 0.5)), 2.0))
        return [g.m("MAXIMUM", ba, bb), g.m("SINE", g.fois(g.m("SUBTRACT", x, y), 60.0))]
    h, fibre = g.triplanaire(motif, 1.0)
    tissu = g.lisse(h, 0.42, 0.55)
    c = g.melange_couleur(tissu, fond, fil)
    c = g.melange_couleur(g.fois(tissu, g.m("MULTIPLY_ADD", fibre, 0.12, 0.12)), c, (0, 0, 0))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", tissu, 0.4, 0.3), g.m("MULTIPLY_ADD", h, 0.9, g.fois(fibre, 0.1)))


def tissu_toile(g, couleur, echelle=60.0):
    def motif(v):
        x, y, _ = g.separer(g.echelle(v, (echelle, echelle, 1)))
        return [g.fois(g.m("SINE", g.fois(x, 6.283)), g.m("SINE", g.fois(y, 6.283)))]
    t = g.triplanaire(motif, 1.0)[0]
    c = g.melange_couleur(g.m("MULTIPLY_ADD", t, 0.2, 0.2), couleur, tuple(x * 0.35 for x in couleur))
    return couche(c, 0.0, 0.85, g.fois(t, 0.5))


# --- 1. Désert : grandes taches de sable, peinture très usée ---
def camo_taches(g, couleurs, seuils=(0.44, 0.52, 0.59), distorsion=0.7, echelle=2.6):
    p = g.objet()
    v = g.bruit(p, echelle, 4, 0.55, distorsion)
    c = g.rampe(v, [(0.0, couleurs[0]), (seuils[0], couleurs[1]), (seuils[1], couleurs[2]), (seuils[2], couleurs[3])], constante=True)
    ombre = g.lisse(g.m("PINGPONG", g.fois(v, 12.0), 0.5), 0.0, 0.08)
    c = g.melange_couleur(g.fois(g.m("SUBTRACT", 1.0, ombre), 0.12), c, (0, 0, 0))
    poussiere = g.bruit(p, 120, 3, 0.6)
    c = g.melange_couleur(g.fois(poussiere, 0.16), c, (0.62, 0.5, 0.34))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", poussiere, 0.2, 0.6), g.fois(poussiere, 0.05))


# --- 2. Forêt : rayures de tigre vertes et noires ---
def camo_tigre(g):
    p = g.objet()
    n = g.bruit(p, 3.0, 4, 0.55)
    bandes_ = g.vague(g.vec("ADD", p, g.echelle(g.combiner(n, n, n), 0.55)), 4.2, "BANDS", "DIAGONAL", 3.2, 3)
    fond = g.rampe(g.bruit(p, 2.0, 3), [(0.3, (0.055, 0.075, 0.028)), (0.6, (0.12, 0.13, 0.05)), (0.8, (0.035, 0.05, 0.02))])
    rayure = g.lisse(bandes_, 0.6, 0.68)
    brun = g.fois(g.lisse(bandes_, 0.1, 0.16), g.m("SUBTRACT", 1.0, g.lisse(bandes_, 0.24, 0.3)))
    c = g.melange_couleur(rayure, fond, (0.012, 0.014, 0.01))
    c = g.melange_couleur(brun, c, (0.09, 0.05, 0.025))
    grain = g.bruit(p, 150, 3)
    return couche(c, 0.0, g.m("MULTIPLY_ADD", grain, 0.15, 0.55), g.fois(grain, 0.05))


# --- 3. Toxique : métal rouillé rongé par un acide vert qui coule et bouillonne ---
def metal_ronge(g):
    p = g.objet()
    rouille = g.bruit(p, 5, 6, 0.65, 0.4)
    fine = g.bruit(p, 45, 4, 0.6)
    c = g.rampe(g.m("MULTIPLY_ADD", fine, 0.3, g.fois(rouille, 0.75)),
                [(0.3, (0.05, 0.055, 0.05)), (0.46, (0.11, 0.1, 0.075)), (0.55, (0.2, 0.075, 0.02)), (0.7, (0.09, 0.03, 0.012))])
    m = g.m("SUBTRACT", 1.0, g.lisse(rouille, 0.4, 0.55))
    piqure, _ = g.voronoi(p, 38, "F1")
    trou = g.fois(dedans(g, piqure, 0.22, 0.06), g.lisse(rouille, 0.45, 0.6))
    c = g.melange_couleur(g.fois(trou, 0.8), c, (0.015, 0.008, 0.004))
    return couche(c, g.fois(m, 0.8), g.m("MULTIPLY_ADD", rouille, 0.45, 0.35), g.plus(g.fois(fine, 0.35), g.fois(trou, -0.8)))


def surcouche_acide(g, arme, s):
    p = g.objet()
    masse = coulures(g, 8.0, 1.3, 0.6)
    bulle, hasard = g.voronoi(p, 24, "F1")
    bulles = g.fois(dedans(g, bulle, 0.3, 0.05), g.lisse(g.bruit(p, 6, 2), 0.57, 0.64))
    acide = g.borne(g.plus(masse, bulles))
    halo = coulures(g, 8.0, 1.3, 0.53)
    creme = g.rampe(g.bruit(p, 14, 3), [(0.3, (0.1, 0.55, 0.01)), (0.6, (0.42, 1.0, 0.03)), (0.8, (0.85, 1.0, 0.25))])
    c = g.melange_couleur(g.fois(halo, 0.7), s["couleur"], (0.05, 0.12, 0.012))
    c = g.melange_couleur(acide, c, creme)
    reflet = g.fois(dedans(g, bulle, 0.1, 0.04), bulles)
    c = g.melange_couleur(reflet, c, (0.95, 1.0, 0.75))
    return {"couleur": c, "metal": g.melange(acide, s["metal"], 0.0), "rugosite": g.melange(acide, s["rugosite"], 0.12),
            "relief": g.plus(s["relief"], g.plus(g.fois(masse, 0.9), g.fois(bulles, 1.2)))}


# --- 4. Graffiti : apprêt noir, bombes de peinture, traits, éclaboussures et coulures ---
def graffiti(g):
    p = g.objet()
    grain = g.bruit(p, 170, 3)
    c = g.melange_couleur(grain, (0.02, 0.02, 0.024), (0.05, 0.05, 0.058))
    couleurs_ = [(0.95, 0.05, 0.28), (0.02, 0.55, 0.95), (1.0, 0.62, 0.02), (0.1, 0.85, 0.3), (0.55, 0.08, 0.95), (0.95, 0.95, 0.92)]
    relief = 0.0
    for k, col in enumerate(couleurs_):
        q = g.vec("ADD", p, (k * 7.3, k * 3.1, k * 5.7))
        tache = g.bruit(q, 2.4, 3, 0.5, 0.8)
        brume = g.bruit(q, 220, 1)
        masque = g.lisse(g.m("MULTIPLY_ADD", brume, 0.14, tache), 0.62, 0.7)
        coule = g.bruit(g.echelle(q, (13, 13, 1.1)), 1.0, 2, 0.5)
        masque = g.m("MAXIMUM", masque, g.fois(g.lisse(coule, 0.68, 0.71), g.lisse(tache, 0.5, 0.58)))
        c = g.melange_couleur(masque, c, col)
        relief = g.m("MULTIPLY_ADD", masque, 0.12, relief)
    # grands traits de bombe blancs et noirs
    for k, col in enumerate(((0.96, 0.96, 0.94), (0.01, 0.01, 0.012), (1.0, 0.85, 0.05))):
        n = g.bruit(g.vec("ADD", p, (k * 4.4 + 1, 2.0, k * 2.2)), 1.9, 1, 0.4, 0.6)
        trait = dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", n, 0.5)), 0.011, 0.004)
        coupe = g.lisse(g.bruit(g.vec("ADD", p, (9, k * 5.0, 1)), 1.6, 1), 0.47, 0.52)
        c = g.melange_couleur(g.fois(trait, coupe), c, col)
    gouttes, _ = g.voronoi(p, 42, "F1")
    eclab = g.fois(dedans(g, gouttes, 0.17, 0.03), g.lisse(g.bruit(p, 5, 2), 0.56, 0.62))
    c = g.melange_couleur(eclab, c, (0.95, 0.95, 0.92))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", grain, 0.2, 0.42), g.plus(relief, g.fois(grain, 0.04)))


# --- 5. Givre : glace bleue fendue, cristaux et neige accrochée ---
def glace(g):
    p = g.objet()
    fond = g.rampe(g.bruit(p, 2.2, 4, 0.55, 0.8), [(0.25, (0.01, 0.07, 0.2)), (0.5, (0.05, 0.28, 0.52)), (0.75, (0.4, 0.75, 0.92))])
    tordu = g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 5, 3), g.bruit(p, 6, 3), 0.0), 0.1))
    bord, _ = g.voronoi(tordu, 5.5, "DISTANCE_TO_EDGE")
    bord2, _ = g.voronoi(tordu, 15, "DISTANCE_TO_EDGE")
    fissure = dedans(g, bord, 0.012, 0.01)
    fine = g.fois(dedans(g, bord2, 0.008, 0.008), 0.6)
    profond = dedans(g, bord, 0.05, 0.05)
    c = g.melange_couleur(g.fois(profond, 0.5), fond, (0.55, 0.88, 1.0))
    c = g.melange_couleur(g.borne(g.plus(fissure, fine)), c, (0.92, 0.98, 1.0))
    bulles, _ = g.voronoi(p, 60, "F1")
    c = g.melange_couleur(g.fois(dedans(g, bulles, 0.12, 0.04), 0.5), c, (0.85, 0.96, 1.0))
    return couche(c, 0.05, g.m("MULTIPLY_ADD", g.borne(g.plus(fissure, fine)), 0.45, 0.1), g.plus(g.fois(fissure, -0.8), g.fois(fine, -0.4)))


def surcouche_givre(g, arme, s):
    # givre en aiguilles sur les arêtes et neige sur le dessus
    p = g.objet()
    _, _, nz = g.separer(g.normale())
    aig, _ = g.voronoi(g.echelle(p, (1, 1.8, 1)), 30, "F1")
    grain = g.bruit(p, 90, 4, 0.7)
    dessus = g.lisse(g.plus(nz, g.fois(g.m("SUBTRACT", g.bruit(p, 7, 4), 0.5), 1.6)), 0.55, 0.95)
    plaques = g.lisse(g.plus(g.bruit(p, 3.4, 5, 0.65), g.fois(aig, -0.16)), 0.52, 0.62)
    neige = g.borne(g.plus(dessus, g.fois(plaques, 0.75)))
    blanc = g.melange_couleur(grain, (0.6, 0.78, 0.9), (0.96, 0.98, 1.0))
    return {"couleur": g.melange_couleur(neige, s["couleur"], blanc), "metal": g.melange(neige, s["metal"], 0.0),
            "rugosite": g.melange(neige, s["rugosite"], 0.8), "relief": g.plus(s["relief"], g.fois(neige, g.m("MULTIPLY_ADD", grain, 0.9, 0.5)))}


# --- 6. Circuit : pistes électroniques lumineuses ---
def circuit(g):
    p = g.objet()

    def motif(v):
        sortie = []
        for ech, graine in ((13.0, 0.0), (27.0, 4.0)):
            x, y, (h1, h2, h3), _ = cellules(g, v, ech, graine)
            ax, ay = g.m("ABSOLUTE", x), g.m("ABSOLUTE", y)
            w = 0.055
            horiz, verti = dedans(g, ay, w, 0.02), dedans(g, ax, w, 0.02)
            tuile = g.melange(g.m("GREATER_THAN", h1, 0.5), horiz, verti)
            r = longueur(g, x, y)
            pastille = g.fois(dedans(g, r, 0.2, 0.02), g.m("GREATER_THAN", h2, 0.8))
            trou = g.fois(dedans(g, r, 0.08, 0.02), g.m("GREATER_THAN", h2, 0.8))
            sortie += [g.fois(g.m("MAXIMUM", tuile, pastille), g.m("SUBTRACT", 1.0, trou))]
        x, y, (h1, h2, h3), _ = cellules(g, v, 4.0, 9.0)
        # puces : rectangles noirs avec des pattes
        puce = g.fois(g.fois(dedans(g, g.m("ABSOLUTE", x), 0.3, 0.01), dedans(g, g.m("ABSOLUTE", y), 0.2, 0.01)), g.m("GREATER_THAN", h1, 0.66))
        return sortie + [puce]
    # un seul plan par face (celui qu'elle regarde) : trois fois moins de calculs que le triplanaire,
    # sinon Cycles manque de place et rend la texture toute noire
    x, y, z = g.separer(p)
    nx, ny, nz = (g.m("ABSOLUTE", c) for c in g.separer(g.normale()))
    sur_x = g.fois(g.m("GREATER_THAN", nx, ny), g.m("GREATER_THAN", nx, nz))
    sur_z = g.fois(g.m("GREATER_THAN", nz, nx), g.m("GREATER_THAN", nz, ny))
    gros, fin, puce = motif(g.combiner(g.melange(sur_x, x, y), g.melange(sur_z, z, y)))
    pattes = 0.0
    fond = g.rampe(g.bruit(p, 3, 3), [(0.3, (0.004, 0.02, 0.022)), (0.7, (0.01, 0.05, 0.045))])
    flux = g.m("SINE", g.fois(g.bruit(p, 1.6, 2), 22.0))
    lum = g.rampe(g.m("MULTIPLY_ADD", flux, 0.5, 0.5), [(0.0, (0.0, 0.32, 0.22)), (0.6, (0.05, 0.95, 0.6)), (1.0, (0.75, 1.0, 0.9))])
    c = g.melange_couleur(g.fois(fin, 0.75), fond, (0.0, 0.22, 0.17))
    c = g.melange_couleur(gros, c, lum)
    c = g.melange_couleur(pattes, c, (0.75, 0.6, 0.3))
    c = g.melange_couleur(puce, c, (0.012, 0.012, 0.014))
    return couche(c, g.fois(pattes, 0.9), g.m("MULTIPLY_ADD", gros, 0.3, 0.3),
                  g.plus(g.plus(g.fois(gros, 0.5), g.fois(fin, 0.25)), g.fois(puce, 0.9)))


# --- 7. Sakura : laque blanche, fleurs de cerisier, réparée à l'or ---
def laque_sakura(g):
    p = g.objet()
    tordu = g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 3, 3), g.bruit(p, 4, 3), 0.0), 0.25))
    fele, _ = g.voronoi(tordu, 2.6, "DISTANCE_TO_EDGE")
    or_ = g.fois(dedans(g, fele, 0.012, 0.005), g.lisse(g.bruit(p, 1.8, 2), 0.42, 0.5))

    def motif(v):
        res = []
        for ech, graine, R in ((5.0, 0.0, 0.3), (8.5, 3.0, 0.3)):
            x, y, (h1, h2, h3), hv = cellules(g, v, ech, graine)
            x = g.plus(x, g.fois(g.m("SUBTRACT", h1, 0.5), 0.35))
            y = g.plus(y, g.fois(g.m("SUBTRACT", h2, 0.5), 0.35))
            r = longueur(g, x, y)
            th = g.plus(g.m("ARCTAN2", y, x), g.fois(h3, 6.28))
            pet = g.m("ABSOLUTE", g.m("COSINE", g.fois(th, 2.5)))
            encoche = g.fois(g.m("POWER", pet, 14.0), 0.14)  # petite entaille au bout des pétales
            forme = g.fois(g.m("SUBTRACT", g.m("MULTIPLY_ADD", g.m("POWER", pet, 0.55), 0.62, 0.38), encoche), R)
            la = g.m("GREATER_THAN", hv, 0.42)
            fleur = g.fois(dedans(g, g.m("SUBTRACT", r, forme), 0.0, 0.012), la)
            coeur_ = g.fois(dedans(g, r, R * 0.2, 0.012), la)
            res += [fleur, coeur_, g.fois(g.m("DIVIDE", r, R), fleur)]
        return res
    f1, c1, r1, f2, c2, r2 = g.triplanaire(motif, 1.0)
    branche_n = g.bruit(g.vec("ADD", p, (5, 1, 2)), 1.7, 3, 0.55, 0.5)
    branche = dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", branche_n, 0.5)), 0.013, 0.006)
    c = g.rampe(g.bruit(p, 1.6, 3), [(0.3, (0.82, 0.78, 0.77)), (0.7, (0.93, 0.9, 0.88))])
    c = g.melange_couleur(branche, c, (0.06, 0.025, 0.02))
    c = g.melange_couleur(f2, c, g.rampe(r2, [(0.0, (0.85, 0.12, 0.28)), (0.5, (0.95, 0.42, 0.55)), (1.0, (1.0, 0.72, 0.78))]))
    c = g.melange_couleur(f1, c, g.rampe(r1, [(0.0, (0.7, 0.03, 0.18)), (0.5, (0.93, 0.28, 0.45)), (1.0, (1.0, 0.62, 0.72))]))
    c = g.melange_couleur(g.m("MAXIMUM", c1, c2), c, (1.0, 0.72, 0.15))
    c = g.melange_couleur(or_, c, (1.0, 0.62, 0.16))
    return couche(c, or_, g.m("MULTIPLY_ADD", or_, 0.1, 0.12), g.plus(g.fois(or_, 0.5), g.plus(g.fois(f1, 0.22), g.fois(f2, 0.15))))


# --- 8. Vapeur : laiton riveté, engrenages, cuivre vert-de-gris ---
def laiton_engrenages(g):
    p = g.objet()

    def motif(v):
        x, y, (h1, h2, h3), hv = cellules(g, v, 4.4, 2.0)
        r = longueur(g, x, y)
        th = g.plus(g.m("ARCTAN2", y, x), g.fois(h1, 6.28))
        dents = g.fois(g.lisse(g.m("COSINE", g.fois(th, 12.0)), -0.25, 0.25), 0.055)
        R = g.m("MULTIPLY_ADD", h2, 0.1, 0.27)
        la = g.m("GREATER_THAN", hv, 0.35)
        roue = g.fois(dedans(g, g.m("SUBTRACT", r, g.plus(R, dents)), 0.0, 0.008), la)
        evide = g.fois(dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", r, g.fois(R, 0.62))), 0.055, 0.008), g.m("GREATER_THAN", g.m("COSINE", g.fois(th, 5.0)), -0.35))
        axe = dedans(g, r, 0.05, 0.008)
        roue = g.fois(roue, g.m("SUBTRACT", 1.0, g.fois(evide, 0.85)))
        # plaques et rivets autour
        d = g.m("SUBTRACT", 0.5, g.m("MAXIMUM", g.m("ABSOLUTE", x), g.m("ABSOLUTE", y)))
        joint = dedans(g, d, 0.014, 0.006)
        u, w = g.m("SUBTRACT", g.m("ABSOLUTE", x), 0.44), g.m("SUBTRACT", g.m("ABSOLUTE", y), 0.44)
        rivet = dedans(g, longueur(g, u, w), 0.026, 0.008)
        return [roue, g.fois(axe, la), joint, rivet]
    roue, axe, joint, rivet = g.triplanaire(motif, 1.0)
    brosse = g.bruit(g.echelle(p, (70, 4, 70)), 1.0, 4)
    base = g.rampe(g.bruit(p, 4, 4, 0.6), [(0.3, (0.5, 0.27, 0.07)), (0.6, (0.8, 0.48, 0.14)), (0.8, (0.6, 0.33, 0.09))])
    base = g.melange_couleur(g.fois(brosse, 0.25), base, (0.2, 0.1, 0.03))
    c = g.melange_couleur(roue, base, (0.3, 0.12, 0.05))
    c = g.melange_couleur(axe, c, (0.8, 0.62, 0.3))
    c = g.melange_couleur(joint, c, (0.03, 0.015, 0.006))
    c = g.melange_couleur(rivet, c, (0.85, 0.62, 0.28))
    patine = g.lisse(g.bruit(p, 6, 5, 0.65), 0.6, 0.7)
    c = g.melange_couleur(g.fois(patine, 0.65), c, (0.1, 0.36, 0.29))
    return couche(c, g.m("MULTIPLY_ADD", patine, -0.7, 1.0), g.m("MULTIPLY_ADD", patine, 0.4, g.m("MULTIPLY_ADD", brosse, 0.15, 0.24)),
                  g.plus(g.plus(g.fois(roue, 0.75), g.fois(axe, 0.4)), g.plus(g.fois(joint, -0.8), g.fois(rivet, 0.7))))


# --- 9. Cosmos : nébuleuse, étoiles et constellations ---
def nebuleuse(g):
    p = g.objet()
    flux = g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 1.6, 4), g.bruit(g.vec("ADD", p, (4, 2, 7)), 1.6, 4), g.bruit(g.vec("ADD", p, (1, 8, 3)), 1.6, 4)), 0.9))
    n1, n2 = g.bruit(flux, 1.8, 6, 0.6), g.bruit(g.vec("ADD", flux, (6, 3, 1)), 2.4, 6, 0.62)
    c = g.rampe(n1, [(0.3, (0.004, 0.004, 0.018)), (0.45, (0.02, 0.012, 0.09)), (0.56, (0.16, 0.03, 0.32)), (0.66, (0.62, 0.08, 0.5)), (0.78, (1.0, 0.5, 0.55))])
    bleu = g.rampe(n2, [(0.45, (0, 0, 0)), (0.6, (0.0, 0.1, 0.32)), (0.74, (0.05, 0.62, 0.85))])
    c = g.melange_couleur(0.9, c, bleu, "ADD")
    etoiles = 0.0
    for ech, taille in ((26, 0.085), (55, 0.1), (110, 0.13)):
        d, col = g.voronoi(p, ech, "F1")
        h, _, _ = g.separer(col)
        etoiles = g.m("MAXIMUM", etoiles, g.fois(dedans(g, d, taille, taille * 0.6), g.m("GREATER_THAN", h, 0.45)))
    lien, _ = g.voronoi(p, 4.2, "DISTANCE_TO_EDGE")
    trait = g.fois(dedans(g, lien, 0.006, 0.004), g.lisse(g.bruit(p, 1.5, 2), 0.5, 0.56))
    c = g.melange_couleur(g.fois(trait, 0.7), c, (0.6, 0.85, 1.0))
    c = g.melange_couleur(etoiles, c, (1.0, 0.98, 0.92))
    return couche(c, 0.35, 0.16, 0.0)


# --- 10. Abysses : peau de créature des profondeurs, ventouses et points lumineux ---
def peau_abysses(g):
    p = g.objet()
    fond = g.rampe(g.bruit(p, 2.4, 4, 0.55, 0.6), [(0.3, (0.002, 0.012, 0.03)), (0.55, (0.004, 0.06, 0.085)), (0.75, (0.02, 0.17, 0.17))])

    def motif(v):
        x, y, (h1, h2, h3), hv = cellules(g, v, (9.0, 9.0, 1.0), 1.0)
        r = longueur(g, x, y)
        R = g.m("MULTIPLY_ADD", h1, 0.16, 0.24)
        zone_ = g.lisse(g.bruit(v, 1.7, 2), 0.5, 0.58)
        anneau_ = g.fois(dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", r, R)), 0.05, 0.03), zone_)
        creux = g.fois(dedans(g, r, g_min(g, R), 0.05), zone_)
        x2, y2, (k1, k2, _k), kv = cellules(g, v, 14.0, 5.0)
        point_ = g.fois(dedans(g, longueur(g, x2, y2), 0.13, 0.05), g.fois(g.m("GREATER_THAN", kv, 0.72), g.m("SUBTRACT", 1.0, zone_)))
        halo = g.fois(dedans(g, longueur(g, x2, y2), 0.3, 0.2), g.fois(g.m("GREATER_THAN", kv, 0.72), g.m("SUBTRACT", 1.0, zone_)))
        return [anneau_, creux, point_, halo]

    def g_min(g_, R):
        return 0.2
    anneau_, creux, point_, halo = g.triplanaire(motif, 1.0)
    ride, _ = g.voronoi(g.echelle(p, (1, 0.5, 1)), 34, "DISTANCE_TO_EDGE")
    rides = dedans(g, ride, 0.05, 0.05)
    c = g.melange_couleur(g.fois(rides, 0.5), fond, (0.0, 0.004, 0.012))
    c = g.melange_couleur(anneau_, c, (0.55, 0.16, 0.3))
    c = g.melange_couleur(creux, c, (0.05, 0.008, 0.03))
    c = g.melange_couleur(g.fois(halo, 0.7), c, (0.0, 0.35, 0.4))
    c = g.melange_couleur(point_, c, (0.35, 1.0, 0.85))
    return couche(c, 0.1, g.m("MULTIPLY_ADD", rides, 0.3, 0.14), g.plus(g.plus(g.fois(anneau_, 1.0), g.fois(creux, -0.7)), g.plus(g.fois(rides, -0.4), g.fois(point_, 0.5))))


# --- 11. Céleste : marbre blanc veiné d'or, plumes, et un soleil gravé qui rayonne ---
def marbre_plumes(g):
    p = g.objet()
    tordu = g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 2, 5), g.bruit(p, 2.5, 5), g.bruit(p, 1.7, 5)), 0.7))
    v = g.bruit(tordu, 2.4, 6, 0.6)
    veine = dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", v, 0.5)), 0.012, 0.014)
    grise = dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", g.bruit(g.vec("ADD", tordu, (3, 3, 3)), 1.9, 5, 0.6), 0.5)), 0.03, 0.05)

    def motif(w):
        # plumes : longues écailles pointues en rangées décalées
        x, y, _ = g.separer(g.echelle(w, (6.5, 15.0, 1)))
        rang = g.m("FLOOR", x)
        fx = g.m("FRACT", x)
        yy = g.m("MULTIPLY_ADD", g.m("FLOORED_MODULO", rang, 2.0), 0.5, y)
        fy = g.m("SUBTRACT", g.m("FRACT", yy), 0.5)
        largeur = g.fois(g.m("SQRT", g.borne(g.m("SUBTRACT", 1.0, fx))), 0.5)
        dans = dedans(g, g.m("SUBTRACT", g.m("ABSOLUTE", fy), largeur), -0.03, 0.03)
        tige = dedans(g, g.m("ABSOLUTE", fy), 0.025, 0.02)
        barbes = g.m("SINE", g.fois(g.m("MULTIPLY_ADD", g.m("ABSOLUTE", fy), 1.6, fx), 70.0))
        return [dans, tige, barbes, fx]
    dans, tige, barbes, fx = g.triplanaire(motif, 1.0)
    zone_ = g.lisse(g.bruit(p, 1.3, 2), 0.47, 0.53)
    c = g.melange_couleur(g.fois(grise, 0.35), (0.86, 0.85, 0.83), (0.5, 0.52, 0.58))
    plume = g.melange_couleur(fx, (0.96, 0.95, 0.92), (0.84, 0.85, 0.89))
    plume = g.melange_couleur(g.m("SUBTRACT", 1.0, dans), plume, (0.62, 0.64, 0.7))
    plume = g.melange_couleur(g.fois(g.borne(barbes), 0.12), plume, (0.55, 0.57, 0.65))
    plume = g.melange_couleur(tige, plume, (1.0, 0.68, 0.22))
    c = g.melange_couleur(zone_, c, plume)
    or_ = g.fois(veine, g.m("SUBTRACT", 1.0, zone_))
    c = g.melange_couleur(or_, c, (1.0, 0.63, 0.18))
    met = g.m("MAXIMUM", or_, g.fois(tige, zone_))
    return couche(c, met, g.m("MULTIPLY_ADD", met, 0.05, 0.2), g.plus(g.fois(or_, 0.3), g.fois(zone_, g.plus(g.fois(dans, 0.5), g.fois(barbes, 0.12)))))


def surcouche_soleil(g, arme, s):
    """Un soleil d'or : disque, couronne de rayons longs et courts, étoile à huit branches."""
    rituel = RITUELS[arme.nom]
    _, py, pz = g.separer(g.objet())
    nx, _, _ = g.separer(g.normale())
    flanc = g.lisse(g.m("ABSOLUTE", nx), 0.45, 0.75)
    trait, lueur = 0.0, 0.0
    E = ECHELLE
    for (cy, cz, R) in rituel["cercles"]:
        R = R * E
        dy, dz = g.m("SUBTRACT", py, -cz * E), g.m("SUBTRACT", pz, cy * E)
        r = longueur(g, dy, dz)
        th = g.m("ARCTAN2", dz, dy)
        w = R * 0.022
        for f in (0.98, 0.9, 0.5, 0.44, 0.12):
            trait = g.m("MAXIMUM", trait, dedans(g, g.m("ABSOLUTE", g.m("SUBTRACT", r, R * f)), w, w * 0.5))
        # rayons en pointe : 8 longs, 8 courts, entre les anneaux et dehors
        for n, phase, r0, r1, larg in ((8, 0.0, 0.5, 0.9, 0.2), (8, math.pi / 8, 0.5, 0.78, 0.13), (16, 0.0, 1.0, 1.28, 0.09)):
            a_ = g.m("ABSOLUTE", g.m("SUBTRACT", g.m("FLOORED_MODULO", g.plus(th, phase + math.pi / n), 2 * math.pi / n), math.pi / n))
            k = g.borne(g.fois(g.m("SUBTRACT", R * r1, r), 1.0 / (R * (r1 - r0))))
            dansr = g.fois(g.m("GREATER_THAN", r, R * r0), g.m("LESS_THAN", r, R * r1))
            trait = g.m("MAXIMUM", trait, g.fois(dansr, dedans(g, g.m("SUBTRACT", a_, g.fois(k, larg)), 0.0, 0.02)))
        # perles dans la couronne
        n = 24
        b_ = g.fois(g.m("SUBTRACT", g.m("FLOORED_MODULO", th, 2 * math.pi / n), math.pi / n), R * 0.94)
        perle = dedans(g, longueur(g, b_, g.m("SUBTRACT", r, R * 0.94)), R * 0.02, R * 0.008)
        trait = g.m("MAXIMUM", trait, perle)
        lueur = g.m("MAXIMUM", lueur, dedans(g, r, R * 1.15, R * 0.25))
    trait, lueur = g.fois(trait, flanc), g.fois(lueur, flanc)
    c = g.melange_couleur(g.fois(lueur, 0.4), s["couleur"], (1.0, 0.93, 0.72))
    c = g.melange_couleur(trait, c, (1.0, 0.62, 0.15))
    return {"couleur": c, "metal": g.melange(trait, s["metal"], 1.0), "rugosite": g.melange(trait, s["rugosite"], 0.16),
            "relief": g.plus(s["relief"], g.fois(trait, 0.8))}


SKINS_PLUS = [
    {"id": "Desert", "nom": "Tempête de sable", "rarete": "Commun", "couleur_rarete": (170, 176, 190), "paquet": 2, "marquage": (0.9, 0.85, 0.7),
     "neon": (255, 190, 90), "verre": (255, 220, 160), "usure": 0.95, "salete": 0.7,
     "zones": lambda g: [camo_taches(g, [(0.2, 0.12, 0.06), (0.42, 0.3, 0.17), (0.6, 0.46, 0.28), (0.3, 0.2, 0.11)]),
                         anodise(g, (0.07, 0.055, 0.04), 0.5), tissu_toile(g, (0.36, 0.26, 0.15)), anodise(g, (0.3, 0.16, 0.05), 0.4)],
     "secours": [((170, 135, 90), "Sand"), ((66, 56, 46), "Metal"), ((150, 120, 80), "Fabric"), ((140, 95, 45), "Metal")],
     "description": "Peinture sable rongée par le vent, toile de désert autour de la poignée."},
    {"id": "Foret", "nom": "Tigre des forêts", "rarete": "Commun", "couleur_rarete": (170, 176, 190), "paquet": 2, "marquage": (0.7, 0.75, 0.55),
     "neon": (150, 255, 90), "verre": (190, 255, 150), "usure": 0.75, "salete": 0.8,
     "zones": lambda g: [camo_tigre(g), anodise(g, (0.02, 0.024, 0.018), 0.5), tissu_toile(g, (0.06, 0.08, 0.035)), anodise(g, (0.16, 0.09, 0.03), 0.45)],
     "secours": [((70, 82, 48), "Fabric"), ((30, 34, 28), "Metal"), ((52, 62, 38), "Fabric"), ((96, 70, 38), "Metal")],
     "description": "Rayures de tigre vert sombre, pour disparaître avant d'attaquer."},
    {"id": "Toxique", "nom": "Fuite toxique", "rarete": "Rare", "couleur_rarete": (60, 150, 255), "paquet": 2, "panneaux": 0.6, "marquage": (1.0, 0.8, 0.05),
     "neon": (150, 255, 20), "verre": (200, 255, 120), "usure": 0.6, "salete": 0.6, "surcouche": surcouche_acide,
     "zones": lambda g: [metal_ronge(g), metal_ronge(g), granule(g, (0.02, 0.022, 0.018)), anodise(g, (0.75, 0.5, 0.01), 0.45)],
     "secours": [((92, 84, 62), "CorrodedMetal"), ((70, 58, 46), "CorrodedMetal"), ((28, 30, 26), "SmoothPlastic"), ((150, 230, 30), "Neon")],
     "description": "Métal rouillé rongé par un acide vert qui coule et bouillonne encore."},
    {"id": "Graffiti", "nom": "Mur de rue", "rarete": "Rare", "couleur_rarete": (60, 150, 255), "paquet": 2, "panneaux": 0.3,
     "neon": (255, 60, 120), "verre": (255, 170, 200), "usure": 0.5, "salete": 0.3,
     "zones": lambda g: [graffiti(g), anodise(g, (0.02, 0.02, 0.022), 0.4), granule(g, (0.03, 0.03, 0.034)), anodise(g, (1.0, 0.55, 0.0), 0.35)],
     "secours": [((235, 50, 100), "SmoothPlastic"), ((34, 34, 38), "Metal"), ((40, 40, 46), "SmoothPlastic"), ((255, 170, 20), "Metal")],
     "description": "Bombes de peinture, coulures et éclaboussures : aucune arme n'est pareille."},
    {"id": "Givre", "nom": "Givre éternel", "rarete": "Épique", "couleur_rarete": (190, 70, 255), "paquet": 2, "panneaux": 0.0,
     "neon": (130, 225, 255), "verre": (200, 240, 255), "usure": 0.0, "salete": 0.1, "surcouche": surcouche_givre,
     "zones": lambda g: [glace(g), metal_brosse(g, (0.3, 0.42, 0.52), 0.3), cuir(g, (0.16, 0.2, 0.26)), metal_brosse(g, (0.7, 0.82, 0.9), 0.18)],
     "secours": [((120, 190, 230), "Ice"), ((110, 135, 155), "Metal"), ((90, 105, 125), "Fabric"), ((205, 225, 240), "Foil")],
     "description": "Glace bleue fendue, givre sur les arêtes et neige qui ne fond jamais."},
    {"id": "Circuit", "nom": "Circuit vivant", "rarete": "Épique", "couleur_rarete": (190, 70, 255), "paquet": 2, "panneaux": 0.0,
     "neon": (40, 255, 170), "verre": (150, 255, 220), "usure": 0.2, "salete": 0.2,
     "zones": lambda g: [circuit(g), anodise(g, (0.02, 0.026, 0.028), 0.3), granule(g, (0.012, 0.03, 0.028)), metal_brosse(g, (0.8, 0.55, 0.2), 0.25)],
     "secours": [((10, 60, 54), "SmoothPlastic"), ((34, 40, 42), "Metal"), ((20, 44, 40), "SmoothPlastic"), ((40, 235, 160), "Neon")],
     "description": "Des pistes électroniques lumineuses courent sur toute l'arme."},
    {"id": "Sakura", "nom": "Fleur de cerisier", "rarete": "Légendaire", "couleur_rarete": (255, 190, 40), "paquet": 3, "panneaux": 0.0,
     "neon": (255, 130, 170), "verre": (255, 200, 215), "usure": 0.0, "salete": 0.2,
     "zones": lambda g: [laque_sakura(g), uni((0.03, 0.012, 0.014), 0.3, 0.14), tresse(g, (0.75, 0.7, 0.62), (0.32, 0.015, 0.03)), or_grave(g)],
     "secours": [((240, 225, 225), "SmoothPlastic"), ((40, 24, 26), "SmoothPlastic"), ((130, 20, 34), "Fabric"), ((235, 170, 60), "Foil")],
     "description": "Laque blanche couverte de fleurs, réparée à l'or, poignée tressée de katana."},
    {"id": "Vapeur", "nom": "Machine à vapeur", "rarete": "Légendaire", "couleur_rarete": (255, 190, 40), "paquet": 3, "panneaux": 0.0,
     "neon": (255, 160, 50), "verre": (255, 205, 130), "usure": 0.2, "salete": 0.8,
     "zones": lambda g: [laiton_engrenages(g), metal_brosse(g, (0.16, 0.13, 0.11), 0.42), cuir(g, (0.16, 0.07, 0.03)), metal_brosse(g, (0.85, 0.36, 0.17), 0.2)],
     "secours": [((185, 130, 60), "Metal"), ((70, 60, 54), "Metal"), ((95, 55, 32), "Fabric"), ((205, 110, 65), "Foil")],
     "description": "Laiton riveté, engrenages en relief et cuivre verdi par le temps."},
    {"id": "Cosmos", "nom": "Cosmos", "rarete": "Mythique", "couleur_rarete": (255, 60, 60), "paquet": 3, "panneaux": 0.0,
     "neon": (170, 110, 255), "verre": (205, 175, 255), "usure": 0.0, "salete": 0.15,
     "zones": lambda g: [nebuleuse(g), uni((0.05, 0.045, 0.08), 1.0, 0.12), granule(g, (0.015, 0.012, 0.035)), uni((0.5, 0.32, 0.95), 1.0, 0.14)],
     "secours": [((52, 30, 96), "SmoothPlastic"), ((40, 38, 60), "Metal"), ((24, 20, 42), "SmoothPlastic"), ((150, 110, 255), "Neon")],
     "description": "Une nébuleuse entière sous vernis, avec ses étoiles et ses constellations."},
    {"id": "Abysses", "nom": "Abysses", "rarete": "Mythique", "couleur_rarete": (255, 60, 60), "paquet": 3, "panneaux": 0.0,
     "neon": (30, 255, 215), "verre": (140, 255, 235), "usure": 0.0, "salete": 0.6,
     "zones": lambda g: [peau_abysses(g), metal_ronge(g), uni((0.008, 0.02, 0.026), 0.0, 0.16), uni((0.55, 0.8, 0.78), 0.8, 0.14)],
     "secours": [((8, 62, 78), "SmoothPlastic"), ((60, 58, 50), "CorrodedMetal"), ((12, 26, 32), "SmoothPlastic"), ((40, 240, 205), "Neon")],
     "description": "Peau de créature des profondeurs, ventouses et points qui brillent dans le noir."},
    {"id": "Celeste", "nom": "Céleste", "rarete": "Ultime", "couleur_rarete": (255, 20, 60), "paquet": 3, "panneaux": 0.0,
     "neon": (255, 235, 170), "verre": (255, 245, 210), "usure": 0.0, "salete": 0.25, "surcouche": surcouche_soleil,
     "zones": lambda g: [marbre_plumes(g), uni((0.75, 0.77, 0.82), 1.0, 0.14), tresse(g, (0.95, 0.72, 0.3), (0.85, 0.84, 0.8), 13.0), or_grave(g)],
     "secours": [((240, 238, 232), "Marble"), ((205, 208, 218), "Foil"), ((225, 220, 208), "Fabric"), ((255, 200, 80), "Foil")],
     "description": "Marbre, plumes blanches et un soleil d'or qui rayonne : l'opposé d'Infernal Wrath."},
]
