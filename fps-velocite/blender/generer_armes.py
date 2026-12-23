"""
VÉLOCITÉ — les 4 armes détaillées et leurs skins (Blender 4.2+ / 5.x, uniquement du code)

Ce script :
  1. MODÉLISE les 4 armes (style futuriste réaliste) : profils extrudés, biseaux, perçages
     booléens, rails, vis, lunettes… Chaque arme donne 3 meshes :
       <Arme>_Corps     tout le corps de l'arme (une texture par skin)
       <Arme>_Lumieres  les bandes lumineuses (Neon dans Roblox, couleur selon le skin)
       <Arme>_Verre     les lentilles (verre dans Roblox)
  2. DÉPLIE les UV du corps et « cuit » deux masques (creux et arêtes) qui servent à l'usure.
  3. PEINT chaque SKIN avec des matériaux procéduraux (camouflage, carbone, gravures…) puis les
     cuit en vraies textures PBR 1024×1024 : couleur, normales (relief), métal, rugosité.
  4. EXPORTE export/VelociteArmes.glb (à importer dans Roblox Studio, textures comprises) et le
     manifeste ../src/shared/Armes3D.luau (tailles, points d'accroche, skins, formes de secours).
  5. REND des aperçus de chaque arme dans chaque skin (apercus/armes/).

Lancer :
    blender --background --python generer_armes.py
    blender --background --python generer_armes.py -- --modeles-seuls   (aperçu des formes, rapide)
    blender --background --python generer_armes.py -- --sans-rendu

Convention : la géométrie est écrite en coordonnées ROBLOX (1 unité = 1 stud, Y vers le haut,
le canon vers -Z, origine = la main droite sur la poignée), puis convertie pour Blender à la fin.
"""

import math
import os
import sys

import bpy  # bpy avant bmesh (nécessaire avec le module « bpy » de PyPI)
import bmesh
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.dirname(ICI)
DOSSIER_EXPORT = os.path.join(ICI, "export")
DOSSIER_TEXTURES = os.path.join(ICI, "export", "textures_armes")
DOSSIER_APERCUS = os.path.join(ICI, "apercus", "armes")
FICHIER_MANIFESTE = os.path.join(RACINE, "src", "shared", "Armes3D.luau")

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
MODELES_SEULS = "--modeles-seuls" in ARGS
SANS_RENDU = "--sans-rendu" in ARGS
SANS_CUISSON = "--sans-cuisson" in ARGS  # réutilise les meshes dépliés et les textures déjà cuites
TEST = "--test" in ARGS  # une seule arme, pour essayer vite
SKIN_TEST = next((a.split("=")[1] for a in ARGS if a.startswith("--skin=")), None)
TEX = 1024
ECHELLE = 1.1  # armes plus grosses et plus massives
MAX_TRI_PIECE = 17500  # limite sûre d'un mesh Roblox (20 000) : les grosses pièces sont découpées
MAX_TRIANGLES = MAX_TRI_PIECE * 4  # au-delà, on allège

# Roblox (x, y, z) -> Blender (x, -z, y)
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
P4 = P.to_4x4()

# Zones du corps (chaque skin les peint différemment)
CARROSSERIE, MECANIQUE, POIGNEE, LISERE = 0, 1, 2, 3


def rot_roblox(rx=0.0, ry=0.0, rz=0.0):
    """Même ordre que CFrame.Angles(rx, ry, rz) de Roblox (en degrés)."""
    return (
        Matrix.Rotation(math.radians(rx), 3, "X")
        @ Matrix.Rotation(math.radians(ry), 3, "Y")
        @ Matrix.Rotation(math.radians(rz), 3, "Z")
    )


def v3(t):
    return Vector((float(t[0]), float(t[1]), float(t[2])))


# ===========================================================================
#                       OUTILS DE MODÉLISATION
# ===========================================================================
def scene():
    return bpy.context.scene


def lier(ob):
    scene().collection.objects.link(ob)
    return ob


def objet_depuis_bmesh(nom, bm):
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    return lier(bpy.data.objects.new(nom, me))


def appliquer(ob):
    """Applique tous les modificateurs (sans opérateur : marche en arrière-plan)."""
    if not ob.modifiers:
        return ob
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ancien = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(ancien)
    return ob


def supprimer(ob):
    me = ob.data
    bpy.data.objects.remove(ob)
    if me and me.users == 0:
        bpy.data.meshes.remove(me)


def biseau(ob, largeur, segments=2, angle=35):
    if largeur <= 0:
        return ob
    m = ob.modifiers.new("biseau", "BEVEL")
    m.width = largeur
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angle)
    m.profile = 0.6
    m.miter_outer = "MITER_ARC"
    m.use_clamp_overlap = True
    return appliquer(ob)


def soustraire(ob, *outils):
    for o in outils:
        m = ob.modifiers.new("trou", "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.solver = "EXACT"
        m.object = o
        appliquer(ob)
        supprimer(o)
    return ob


def placer(ob, pos=(0, 0, 0), rot=(0, 0, 0)):
    m = Matrix.Translation(v3(pos)) @ rot_roblox(*rot).to_4x4()
    ob.data.transform(m)
    return ob


# --- formes de base (toutes en coordonnées Roblox) ---
def boite(taille, pos=(0, 0, 0), rot=(0, 0, 0), b=0.0, seg=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=v3(taille), verts=bm.verts)
    ob = objet_depuis_bmesh("boite", bm)
    biseau(ob, b, seg)
    return placer(ob, pos, rot)


def profil(points_zy, largeur, x=0.0, b=0.0, seg=2, angle=35):
    """Silhouette vue de côté (liste de (z, y)) extrudée sur la largeur (axe X)."""
    bm = bmesh.new()
    vs = [bm.verts.new((x - largeur / 2, y, z)) for z, y in points_zy]
    f = bm.faces.new(vs)
    res = bmesh.ops.extrude_face_region(bm, geom=[f])
    nv = [g for g in res["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=nv, vec=(largeur, 0, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = objet_depuis_bmesh("profil", bm)
    return biseau(ob, b, seg, angle)


def section(points_xy, z0, z1, b=0.0, seg=2):
    """Section (liste de (x, y)) extrudée le long du canon, de z0 à z1."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z0)) for x, y in points_xy]
    f = bm.faces.new(vs)
    res = bmesh.ops.extrude_face_region(bm, geom=[f])
    nv = [g for g in res["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=nv, vec=(0, 0, z1 - z0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = objet_depuis_bmesh("section", bm)
    return biseau(ob, b, seg)


def octogone(largeur, hauteur, cy=0.0, coupe=0.3):
    w, h = largeur / 2, hauteur / 2
    cw, ch = w * coupe, h * coupe
    return [(-w + cw, cy - h), (w - cw, cy - h), (w, cy - h + ch), (w, cy + h - ch),
            (w - cw, cy + h), (-w + cw, cy + h), (-w, cy + h - ch), (-w, cy - h + ch)]


def tour(profil_zr, centre=(0, 0), segments=24, b=0.0):
    """Pièce de révolution : liste de (z, rayon) le long de l'axe (lunettes, freins de bouche…)."""
    bm = bmesh.new()
    anneaux = []
    for z, r in profil_zr:
        anneau = []
        for i in range(segments):
            a = 2 * math.pi * i / segments
            anneau.append(bm.verts.new((centre[0] + r * math.cos(a), centre[1] + r * math.sin(a), z)))
        anneaux.append(anneau)
    for a0, a1 in zip(anneaux, anneaux[1:]):
        for i in range(segments):
            j = (i + 1) % segments
            bm.faces.new((a0[i], a0[j], a1[j], a1[i]))
    bm.faces.new(list(reversed(anneaux[0])))
    bm.faces.new(anneaux[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = objet_depuis_bmesh("tour", bm)
    return biseau(ob, b, 2)


def cylindre(r, z0, z1, centre=(0, 0), segments=20, b=0.0):
    return tour([(z0, r), (z1, r)], centre, segments, b=b)


def cylindre_x(r, x0, x1, y, z, segments=16, b=0.0):
    """Cylindre couché dans l'axe X (vis, axes, boutons)."""
    ob = tour([(x0, r), (x1, r)], (0, 0), segments, b=b)
    # rotation de +90° autour de Y : l'axe Z du tour devient l'axe X
    ob.data.transform(Matrix.Translation(Vector((0, y, z))) @ rot_roblox(0, 90, 0).to_4x4())
    return ob


def tore(rayon, epaisseur, pos, segments=24, cotes=8):
    """Anneau autour de l'axe Z."""
    bm = bmesh.new()
    anneaux = []
    for i in range(segments):
        a = 2 * math.pi * i / segments
        c, s = math.cos(a), math.sin(a)
        anneau = []
        for k in range(cotes):
            b_ = 2 * math.pi * k / cotes
            rr = rayon + epaisseur * math.cos(b_)
            anneau.append(bm.verts.new((rr * c, rr * s, epaisseur * math.sin(b_))))
        anneaux.append(anneau)
    for i in range(segments):
        a0, a1 = anneaux[i], anneaux[(i + 1) % segments]
        for k in range(cotes):
            j = (k + 1) % cotes
            bm.faces.new((a0[k], a0[j], a1[j], a1[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return placer(objet_depuis_bmesh("tore", bm), pos)


def rangee(fabrique, n, pas):
    """n copies d'une forme, décalées de `pas` (vecteur) à chaque fois, réunies en un objet."""
    objets = []
    for i in range(n):
        ob = fabrique()
        ob.data.transform(Matrix.Translation(v3(pas) * i))
        objets.append(ob)
    return joindre(objets)


def joindre(objets, nom="groupe"):
    objets = [o for o in objets if o is not None]
    bm = bmesh.new()
    for o in objets:
        bm.from_mesh(o.data)
    for o in objets:
        supprimer(o)
    return objet_depuis_bmesh(nom, bm)


def rail(z0, z1, y, largeur=0.15, pas=0.075):
    """Rail Picatinny : une base + des dents régulières."""
    longueur = z0 - z1
    base = boite((largeur * 0.8, 0.035, longueur), (0, y + 0.0175, (z0 + z1) / 2), b=0.006)
    n = int(longueur / pas)
    dents = rangee(lambda: boite((largeur, 0.03, pas * 0.5), (0, y + 0.045, z0 - pas * 0.5), b=0.005, seg=1),
                   n, (0, 0, -pas))
    return joindre([base, dents])


def vis(x, y, z, r=0.014, cote=1):
    """Vis à tête hexagonale + rondelle sur un flanc (cote = +1 flanc droit, -1 flanc gauche)."""
    return vis_hex((x, y, z), (cote, 0, 0), r)


# ---------------------------------------------------------------------------
#   Outils « cyberpunk » : tubes le long d'une courbe, câbles gainés, connecteurs…
# ---------------------------------------------------------------------------
def spline(points, n=8):
    """Courbe douce (Catmull-Rom) qui passe par tous les points."""
    pts = [v3(p) for p in points]
    pts = [pts[0] + (pts[0] - pts[1])] + pts + [pts[-1] + (pts[-1] - pts[-2])]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (3 * p1 - p0 - 3 * p2 + p3) * t3))
    out.append(pts[-2])
    return out


def tube_chemin(chemin, r, cotes=8, gaine=0.0, rayons=None, bouts=True, nom="tube"):
    """Tube qui suit un chemin (liste de points). gaine > 0 : gaine annelée (un anneau sur deux plus gros).
    rayons : un rayon par point (pour les formes de révolution le long d'un axe quelconque)."""
    chemin = [v3(p) for p in chemin]
    bm = bmesh.new()
    t0 = (chemin[1] - chemin[0]).normalized()
    ref = Vector((0, 1, 0)) if abs(t0.y) < 0.9 else Vector((1, 0, 0))
    nrm = t0.cross(ref).normalized()
    anneaux = []
    for i, p in enumerate(chemin):
        if i == 0:
            t = t0
        elif i == len(chemin) - 1:
            t = (p - chemin[i - 1]).normalized()
        else:
            t = (chemin[i + 1] - chemin[i - 1]).normalized()
        nrm = (nrm - t * nrm.dot(t)).normalized()
        bi = t.cross(nrm)
        rr = rayons[i] if rayons else (r * (1 + gaine) if gaine and i % 2 == 0 else r)
        anneaux.append([bm.verts.new(p + (nrm * math.cos(2 * math.pi * k / cotes) + bi * math.sin(2 * math.pi * k / cotes)) * rr)
                        for k in range(cotes)])
    for a0, a1 in zip(anneaux, anneaux[1:]):
        for k in range(cotes):
            j = (k + 1) % cotes
            bm.faces.new((a0[k], a0[j], a1[j], a1[k]))
    if bouts:
        bm.faces.new(list(reversed(anneaux[0])))
        bm.faces.new(anneaux[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh(nom, bm)


def axe_tour(profil_dr, p0, direction, cotes=16):
    """Pièce de révolution le long d'une direction quelconque : liste de (distance, rayon)."""
    d = v3(direction).normalized()
    p0 = v3(p0)
    return tube_chemin([p0 + d * t for t, _ in profil_dr], 0, cotes, rayons=[r for _, r in profil_dr])


def vis_hex(pos, normale, r=0.013):
    """Vis à tête hexagonale avec rondelle, posée sur une surface (normale vers l'extérieur)."""
    n = v3(normale).normalized()
    p = v3(pos)
    rondelle = tube_chemin([p - n * 0.002, p + n * 0.004], r * 1.45, 12)
    tete = tube_chemin([p + n * 0.003, p + n * 0.011], r, 6)
    empreinte = tube_chemin([p + n * 0.0105, p + n * 0.0125], r * 0.45, 6)
    return joindre([rondelle, tete, empreinte])


def cable(points, r=0.012, gaine=0.18, cotes=8, n=14):
    """Câble gainé annelé qui passe par les points, avec un connecteur à chaque bout."""
    chemin = spline(points, n)
    corps = tube_chemin(chemin, r, cotes, gaine=gaine)
    bouts = []
    for a, b in ((chemin[0], chemin[1]), (chemin[-1], chemin[-2])):
        d = (b - a).normalized()
        bouts.append(axe_tour([(-0.012, r * 1.9), (0.0, r * 1.9), (0.006, r * 1.6), (0.022, r * 1.6), (0.026, r * 1.25)], a, d, 6))
    return corps, joindre(bouts)


def plaque(a, cote, xs, y, z, h, l, epais=0.01, zone=None, nvis=4):
    """Plaque rapportée sur un flanc, vissée aux coins."""
    xs = abs(xs) * cote
    zone = CARROSSERIE if zone is None else zone
    a.ajouter(boite((epais, h, l), (xs + epais / 2 * cote, y, z), b=0.003, seg=1), zone)
    coins = [(y + h / 2 - 0.016, z + l / 2 - 0.016), (y - h / 2 + 0.016, z - l / 2 + 0.016),
             (y + h / 2 - 0.016, z - l / 2 + 0.016), (y - h / 2 + 0.016, z + l / 2 - 0.016)][:nvis]
    for (yy, zz) in coins:
        a.ajouter(vis_hex((xs + epais * cote, yy, zz), (cote, 0, 0), 0.008), MECANIQUE)


SEGMENTS_7 = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd",
              "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}


def ecran(a, cote, xs, y, z, l, h, texte="30"):
    """Écran de munitions sur un flanc : cadre vissé, vitre, chiffres et jauge lumineux."""
    xs = abs(xs) * cote
    cadre = boite((0.016, h, l), (xs + 0.008 * cote, y, z), b=0.004, seg=2)
    soustraire(cadre, boite((0.02, h - 0.022, l - 0.022), (xs + 0.018 * cote, y, z), b=0.003, seg=1))
    a.ajouter(cadre, MECANIQUE)
    for (yy, zz) in ((y + h / 2 - 0.007, z + l / 2 - 0.007), (y - h / 2 + 0.007, z - l / 2 + 0.007),
                     (y + h / 2 - 0.007, z - l / 2 + 0.007), (y - h / 2 + 0.007, z + l / 2 - 0.007)):
        a.ajouter(vis_hex((xs + 0.016 * cote, yy, zz), (cote, 0, 0), 0.004), MECANIQUE)
    a.verre(boite((0.002, h - 0.022, l - 0.022), (xs + 0.013 * cote, y, z)))
    xl = xs + 0.0105 * cote
    sens = -cote  # sens de lecture le long de z (vu de dehors)
    hh = (h - 0.04)
    w = hh * 0.5
    t = w * 0.2

    def seg_box(u, v, horizontal, zc):
        if horizontal:
            return boite((0.002, t, w * 0.82), (xl, y + v, zc + u * sens))
        return boite((0.002, hh / 2 * 0.8, t), (xl, y + v, zc + u * sens))

    u0 = -l / 2 + 0.02 + w / 2
    for i, c in enumerate(texte):
        uc = u0 + i * (w + 0.012)
        for s_ in SEGMENTS_7[c]:
            pos = {"a": (0, hh / 2, True), "d": (0, -hh / 2, True), "g": (0, 0, True),
                   "b": (w / 2, hh / 4, False), "c": (w / 2, -hh / 4, False),
                   "e": (-w / 2, -hh / 4, False), "f": (-w / 2, hh / 4, False)}[s_]
            a.lum(seg_box(uc + pos[0], pos[1], pos[2], z))
    # jauge en barres qui montent
    debut = u0 + len(texte) * (w + 0.012) + 0.004
    fin = l / 2 - 0.016
    n = 7
    pas = (fin - debut) / n
    for k in range(n):
        hb = hh * (0.3 + 0.7 * (k + 1) / n)
        a.lum(boite((0.002, hb, pas * 0.6), (xl, y - hh / 2 + hb / 2, z + (debut + pas * (k + 0.5)) * sens)))


def canon_cannele(r, z0, z1, centre, n=6, prof=0.22, cotes_par_cannelure=6):
    """Canon à cannelures (rainures longitudinales), comme sur les canons de précision."""
    cotes = n * cotes_par_cannelure
    bm = bmesh.new()
    anneaux = []
    for z in (z0, z1):
        anneau = []
        for k in range(cotes):
            ang = 2 * math.pi * k / cotes
            rr = r * (1 - prof * max(0.0, math.cos(n * ang)) ** 2)
            anneau.append(bm.verts.new((centre[0] + rr * math.cos(ang), centre[1] + rr * math.sin(ang), z)))
        anneaux.append(anneau)
    for k in range(cotes):
        j = (k + 1) % cotes
        bm.faces.new((anneaux[0][k], anneaux[0][j], anneaux[1][j], anneaux[1][k]))
    bm.faces.new(list(reversed(anneaux[0])))
    bm.faces.new(anneaux[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objet_depuis_bmesh("cannele", bm)


def rail_lateral(cote, xs, y, z0, z1, largeur=0.1):
    """Petit rail sur un flanc (dents vers l'extérieur)."""
    xs = abs(xs) * cote
    ob = rail(z0, z1, 0.0, largeur, 0.06)
    ob.data.transform(Matrix.Translation(Vector((xs, y, 0))) @ rot_roblox(0, 0, -90 * cote).to_4x4())
    return ob


def ailettes(n, taille, pos0, pas, b=0.002):
    """Rangée d'ailettes de refroidissement."""
    return rangee(lambda: boite(taille, pos0, b=b, seg=1), n, pas)


def condensateur(a, p0, p1, r, lueur=True):
    """Cellule d'énergie : tube avec embouts, bagues, et fenêtres lumineuses."""
    p0, p1 = v3(p0), v3(p1)
    d = (p1 - p0)
    L = d.length
    d.normalize()
    a.ajouter(axe_tour([(0, r * 0.7), (0.004, r * 1.12), (0.03, r * 1.12), (0.034, r), (L - 0.034, r), (L - 0.03, r * 1.12),
                        (L - 0.004, r * 1.12), (L, r * 0.7)], p0, d, 16), MECANIQUE)
    nb = max(2, int(L / 0.07))
    for k in range(1, nb):
        t = L * k / nb
        a.ajouter(axe_tour([(t - 0.006, r * 1.08), (t + 0.006, r * 1.08)], p0, d, 16), LISERE)
        if lueur and k < nb:
            a.lum(axe_tour([(t + 0.012, r * 1.02), (t + L / nb - 0.012, r * 1.02)], p0, d, 16))


def mire_repliee(a, z, y, avant=False):
    """Mire de secours repliée sur le rail (style « BUIS »)."""
    a.ajouter(boite((0.09, 0.03, 0.07), (0, y + 0.015, z), b=0.006), MECANIQUE)
    oreilles = profil([(z + 0.03, y + 0.03), (z - 0.03, y + 0.03), (z - 0.045, y + 0.05), (z + 0.035, y + 0.05)], 0.075, b=0.004, seg=1)
    a.ajouter(oreilles, MECANIQUE)
    a.ajouter(cylindre_x(0.008, -0.05, 0.05, y + 0.03, z + (0.02 if avant else -0.02), 8), MECANIQUE)


def module_laser(a, cote, xs, y, z, couleur_lum=True):
    """Module laser / lampe sur un rail latéral, avec ailettes, lentille et câble du contacteur."""
    xs = abs(xs) * cote
    x = xs + (0.06 + 0.035) * cote
    corps = boite((0.07, 0.07, 0.2), (x, y, z), b=0.012, seg=2)
    a.ajouter(corps, MECANIQUE)
    a.ajouter(boite((0.04, 0.02, 0.14), (xs + 0.05 * cote, y, z), b=0.004), MECANIQUE)
    for k in range(5):
        a.ajouter(boite((0.074, 0.074, 0.008), (x, y, z + 0.05 - k * 0.02), b=0.002, seg=1), LISERE)
    a.ajouter(axe_tour([(0, 0.03), (0.02, 0.034), (0.05, 0.034), (0.055, 0.028)], (x, y, z - 0.1), (0, 0, -1), 16), MECANIQUE)
    a.verre(axe_tour([(0.05, 0.026), (0.052, 0.026)], (x, y, z - 0.1), (0, 0, -1), 16))
    a.lum(axe_tour([(0.047, 0.009), (0.049, 0.009)], (x, y, z - 0.1), (0, 0, -1), 10))
    a.ajouter(boite((0.03, 0.02, 0.03), (x + 0.036 * cote, y + 0.02, z + 0.06), b=0.004), POIGNEE)
    c, bouts = cable([(x, y - 0.02, z + 0.1), (x - 0.01 * cote, y - 0.04, z + 0.2), (x - 0.03 * cote, y - 0.06, z + 0.32)], 0.006, 0.0, 6)
    a.ajouter(c, POIGNEE)
    a.ajouter(bouts, MECANIQUE)


def prise_neurale(a, cote, xs, y, z):
    """Prise « neurale » sur un flanc : embase vissée, douille et anneau lumineux."""
    xs = abs(xs) * cote
    a.ajouter(axe_tour([(0, 0.032), (0.006, 0.032), (0.01, 0.026), (0.018, 0.024)], (xs, y, z), (cote, 0, 0), 16), MECANIQUE)
    a.lum(axe_tour([(0.0185, 0.017), (0.0195, 0.017)], (xs, y, z), (cote, 0, 0), 16))
    for k in range(4):
        ang = math.pi / 4 + k * math.pi / 2
        a.ajouter(vis_hex((xs + 0.006 * cote, y + 0.026 * math.sin(ang) * 1.3, z + 0.026 * math.cos(ang) * 1.3), (cote, 0, 0), 0.005), MECANIQUE)


def fentes(a, cote, xs, y, z0, z1, n, h=0.026, l=0.07):
    """Fentes M-LOK (inserts sombres légèrement en relief)."""
    xs = abs(xs) * cote
    pas = (z1 - z0) / max(1, n - 1)
    for k in range(n):
        a.ajouter(boite((0.004, h, l), (xs + 0.0015 * cote, y, z0 + pas * k), b=0.004, seg=2), MECANIQUE)


def chevrons(a, cote, xs, y, z, n=3, taille=0.03, zone=None):
    """Chevrons en relief (marquage)."""
    xs = abs(xs) * cote
    zone = LISERE if zone is None else zone
    for k in range(n):
        zz = z - k * taille * 0.7
        c = profil([(zz, y), (zz - taille * 0.5, y + taille * 0.5), (zz - taille * 0.5 - 0.008, y + taille * 0.5),
                    (zz - 0.008, y), (zz - taille * 0.5 - 0.008, y - taille * 0.5), (zz - taille * 0.5, y - taille * 0.5)],
                   0.004, x=xs + 0.002 * cote)
        a.ajouter(c, zone)


def grille(a, cote, xs, y, z, h, l, n, zone=MECANIQUE):
    """Grille d'aération : cadre + lamelles inclinées."""
    xs = abs(xs) * cote
    a.ajouter(boite((0.006, h, l), (xs + 0.003 * cote, y, z), b=0.002, seg=1), zone)
    for k in range(n):
        lam = boite((0.006, h * 0.8, 0.006), (xs + 0.007 * cote, y, z - l / 2 + (k + 0.5) * l / n), rot=(0, 25 * cote, 0), b=0.001, seg=1)
        a.ajouter(lam, LISERE)


def panneau(a, cote, xs, y, z, h, l, epais=0.006):
    """Panneau en relief chanfreiné, sans vis (casse les grandes surfaces)."""
    xs = abs(xs) * cote
    a.ajouter(boite((epais, h, l), (xs + epais / 2 * cote, y, z), b=0.0035, seg=2), CARROSSERIE)


def blindage(a, cote, xs, y, z, h, l, epais=0.02):
    """Plaque de blindage en deux couches, chanfreinée, rainurée et vissée."""
    xs = abs(xs) * cote
    a.ajouter(boite((epais, h, l), (xs + epais / 2 * cote, y, z), b=0.006, seg=2), CARROSSERIE)
    x2 = xs + epais * cote
    a.ajouter(boite((0.008, h * 0.62, l * 0.72), (x2 + 0.004 * cote, y + h * 0.08, z - l * 0.06), b=0.003, seg=2), CARROSSERIE)
    a.ajouter(boite((0.003, 0.006, l * 0.9), (x2 + 0.0005 * cote, y - h * 0.36, z), b=0.0, seg=1), MECANIQUE)
    for (yy, zz) in ((y + h / 2 - 0.014, z + l / 2 - 0.014), (y - h / 2 + 0.014, z - l / 2 + 0.014),
                     (y + h / 2 - 0.014, z - l / 2 + 0.014), (y - h / 2 + 0.014, z + l / 2 - 0.014)):
        a.ajouter(vis_hex((x2, yy, zz), (cote, 0, 0), 0.0075), MECANIQUE)


def nervure(a, p0, p1, largeur=0.03, hauteur=0.03, zone=None):
    """Nervure de renfort (barre chanfreinée) entre deux points."""
    zone = CARROSSERIE if zone is None else zone
    p0, p1 = v3(p0), v3(p1)
    d = p1 - p0
    ob = boite((largeur, hauteur, d.length), (0, 0, 0), b=0.006, seg=2)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    ob.data.transform(Matrix.Translation((p0 + p1) / 2) @ rot)
    a.ajouter(ob, zone)


def lames_bouche(a, centre, z0, z1, r, n=4, decal=45):
    """Lames radiales sur un frein de bouche."""
    for k in range(n):
        ang = decal + k * 360 / n
        x, y = centre[0] + r * math.cos(math.radians(ang)), centre[1] + r * math.sin(math.radians(ang))
        lame = boite((0.04, 0.014, abs(z1 - z0)), (0, 0, (z0 + z1) / 2), b=0.004, seg=1)
        lame.data.transform(Matrix.Translation(Vector((x, y, 0))) @ rot_roblox(0, 0, ang).to_4x4())
        a.ajouter(lame, MECANIQUE)


def leds(a, positions, taille=0.012):
    for p in positions:
        a.lum(boite((taille, taille * 0.5, taille), p))


def stries(a, xs, cote, y, z, h, l, n, zone=POIGNEE):
    """Rainures en relief (prises antidérapantes)."""
    xs = abs(xs) * cote
    for k in range(n):
        a.ajouter(boite((0.006, h, l / (2 * n)), (xs + 0.003 * cote, y, z - l / 2 + (k + 0.5) * l / n), b=0.0015, seg=1), zone)


# ===========================================================================
#                       UNE ARME = des composants classés par zone
# ===========================================================================
ARMES = {}


class Arme:
    def __init__(self, nom, affichage):
        self.nom = nom
        self.affichage = affichage
        self.composants = {"Corps": [], "Lumieres": [], "Verre": []}
        self.secours = []  # formes simples (si les meshes ne sont pas importés) : (forme, taille, pos, rot, zone)
        self.points = {}
        self.objets = {}
        self.infos = {}
        self.nb_blocs = 0
        self.groupe = None  # pièce mobile en cours (« Chargeur », « Pompe », « Culasse », « Ogive »), ou None
        self.groupe_des_blocs = {}
        ARMES[nom] = self

    def ajouter(self, ob, zone=CARROSSERIE, piece="Corps"):
        me = ob.data
        att = me.attributes.get("zone") or me.attributes.new("zone", "FLOAT", "FACE")
        for d in att.data:
            d.value = float(zone)
        # numéro de bloc : sert à découper proprement les grosses pièces pour Roblox
        bloc = me.attributes.get("bloc") or me.attributes.new("bloc", "INT", "FACE")
        self.nb_blocs += 1
        for d in bloc.data:
            d.value = self.nb_blocs
        if self.groupe:
            self.groupe_des_blocs[self.nb_blocs] = self.groupe
        self.composants[piece].append(ob)
        return ob

    def lum(self, ob):
        return self.ajouter(ob, 0, "Lumieres")

    def verre(self, ob):
        return self.ajouter(ob, 0, "Verre")

    def secours_boite(self, taille, pos, rot=(0, 0, 0), zone=CARROSSERIE):
        self.secours.append(("Bloc", v3(taille), v3(pos), rot, zone))

    def secours_cyl(self, r, z0, z1, centre, zone=MECANIQUE):
        self.secours.append(("Cylindre", Vector((abs(z1 - z0), 2 * r, 2 * r)), Vector((centre[0], centre[1], (z0 + z1) / 2)), (0, 90, 0), zone))

    def point(self, nom, pos):
        self.points[nom] = v3(pos)


def bandes(ob_points, *_):
    return ob_points


# ===========================================================================
#                                LE PULSAR
#              Fusil d'assaut à énergie (automatique, 10 tirs/s)
# ===========================================================================
def pulsar():
    a = Arme("Pulsar", "PULSAR")
    AXE = 0.34  # hauteur de l'axe du canon

    # --- boîtier supérieur, avec fenêtre d'éjection et rainures de panneau
    sup = profil([(0.32, 0.45), (0.25, 0.52), (-0.70, 0.52), (-0.74, 0.48), (-0.74, 0.20), (0.32, 0.20)],
                 0.27, b=0.014, seg=2)
    soustraire(sup,
               boite((0.06, 0.1, 0.3), (0.14, 0.37, -0.16), b=0.01),
               boite((0.012, 0.012, 0.8), (0.137, 0.27, -0.25)),
               boite((0.012, 0.012, 0.8), (-0.137, 0.27, -0.25)),
               boite((0.3, 0.012, 0.012), (0, 0.45, 0.05)),
               boite((0.012, 0.08, 0.012), (-0.137, 0.36, -0.62)))
    a.ajouter(sup, CARROSSERIE)
    a.secours_boite((0.27, 0.32, 1.06), (0, 0.36, -0.21))

    # --- boîtier inférieur + puits du chargeur
    inf = profil([(0.28, 0.21), (-0.64, 0.21), (-0.64, 0.05), (-0.52, 0.0), (-0.22, 0.0), (-0.16, 0.06),
                  (0.10, 0.06), (0.22, 0.03), (0.28, 0.07)], 0.25, b=0.012, seg=2)
    soustraire(inf, boite((0.3, 0.01, 0.2), (0, 0.13, 0.12)))
    a.ajouter(inf, CARROSSERIE)
    a.secours_boite((0.25, 0.2, 0.92), (0, 0.11, -0.18))

    # --- poignée pistolet (zone poignée) avec crans pour les doigts
    poignee = profil([(-0.07, 0.10), (-0.09, 0.02), (-0.065, -0.03), (-0.085, -0.08), (-0.06, -0.13),
                      (-0.075, -0.18), (-0.045, -0.25), (-0.03, -0.32), (0.10, -0.34), (0.13, -0.30),
                      (0.12, -0.10), (0.11, 0.02), (0.15, 0.10)], 0.17, b=0.025, seg=3, angle=25)
    soustraire(poignee, *[boite((0.2, 0.008, 0.1), (0, -0.06 - 0.06 * i, 0.06)) for i in range(4)])
    a.ajouter(poignee, POIGNEE)
    a.ajouter(boite((0.18, 0.03, 0.14), (0, -0.345, 0.035), rot=(-8, 0, 0), b=0.01), MECANIQUE)
    a.secours_boite((0.17, 0.44, 0.2), (0, -0.11, 0.03), rot=(-12, 0, 0), zone=POIGNEE)

    # --- pontet + détente
    a.ajouter(profil([(-0.07, 0.045), (-0.07, 0.015), (-0.25, 0.015), (-0.29, 0.035), (-0.29, 0.07),
                      (-0.255, 0.07), (-0.255, 0.045)], 0.06, b=0.008), CARROSSERIE)
    a.ajouter(profil([(-0.115, 0.075), (-0.125, 0.05), (-0.15, 0.03), (-0.155, 0.045), (-0.14, 0.06), (-0.135, 0.075)],
                     0.03, b=0.004, seg=1), MECANIQUE)

    # --- chargeur (cellule d'énergie) courbé, rainuré, avec fenêtre lumineuse
    charg = profil([(-0.25, 0.03), (-0.49, 0.03), (-0.51, -0.12), (-0.545, -0.30), (-0.57, -0.44),
                    (-0.355, -0.46), (-0.33, -0.30), (-0.29, -0.12)], 0.18, b=0.018, seg=2)
    soustraire(charg, *[boite((0.25, 0.012, 0.4), (0, -0.06 - 0.07 * i, -0.40 - 0.035 * i), rot=(0, 0, 0)) for i in range(5)])
    a.groupe = "Chargeur"
    a.ajouter(charg, MECANIQUE)
    a.ajouter(profil([(-0.34, -0.43), (-0.585, -0.41), (-0.59, -0.48), (-0.345, -0.50)], 0.2, b=0.012), POIGNEE)
    for cote in (1, -1):
        a.lum(profil([(-0.33, -0.05), (-0.44, -0.05), (-0.48, -0.30), (-0.37, -0.30)], 0.006, x=0.092 * cote))
    a.groupe = None
    a.secours_boite((0.18, 0.48, 0.25), (0, -0.2, -0.41), rot=(-8, 0, 0), zone=MECANIQUE)

    # --- garde-main octogonal creux, ajouré (on voit la bobine lumineuse à travers)
    gm = section(octogone(0.28, 0.34, AXE), -0.70, -1.80, b=0.012)
    interieur = section(octogone(0.22, 0.27, AXE), -0.60, -1.90)
    trous = [boite((0.5, 0.06, 0.12), (0, AXE + 0.02, -0.86 - 0.16 * i), b=0.025, seg=3) for i in range(6)]
    trous += [boite((0.09, 0.5, 0.1), (0, AXE - 0.1, -0.9 - 0.2 * i), b=0.02, seg=2) for i in range(4)]
    soustraire(gm, interieur, *trous)
    a.ajouter(gm, CARROSSERIE)
    a.secours_boite((0.28, 0.34, 1.1), (0, AXE, -1.25))
    # bobines lumineuses autour du canon (visibles par les ajours)
    for i in range(6):
        a.lum(tore(0.075, 0.014, (0, AXE, -0.86 - 0.16 * i), segments=20, cotes=6))

    # --- canon, frein de bouche ajouré
    a.ajouter(canon_cannele(0.048, -0.60, -2.10, (0, AXE), 6), MECANIQUE)
    frein = tour([(-2.06, 0.07), (-2.09, 0.085), (-2.36, 0.085), (-2.40, 0.072), (-2.42, 0.06)], (0, AXE), 20)
    soustraire(frein, *[boite((0.3, 0.05, 0.05), (0, AXE, -2.15 - 0.07 * i), b=0.012) for i in range(3)])
    a.ajouter(frein, MECANIQUE)
    a.secours_cyl(0.06, -1.8, -2.42, (0, AXE))
    a.point("Bouche", (0, AXE, -2.43))

    # --- rail supérieur continu
    a.ajouter(rail(0.26, -1.76, 0.52), MECANIQUE)

    # --- viseur holographique
    a.ajouter(boite((0.13, 0.05, 0.26), (0, 0.585, -0.26), b=0.01), MECANIQUE)
    capot = boite((0.17, 0.18, 0.22), (0, 0.69, -0.28), b=0.02, seg=3)
    soustraire(capot, boite((0.13, 0.13, 0.5), (0, 0.695, -0.28), b=0.012))
    a.ajouter(capot, LISERE)
    a.verre(boite((0.13, 0.13, 0.008), (0, 0.695, -0.32)))
    a.lum(boite((0.012, 0.012, 0.004), (0, 0.695, -0.326)))
    a.secours_boite((0.17, 0.18, 0.22), (0, 0.69, -0.28), zone=LISERE)
    a.point("Viseur", (0, 0.695, -0.30))

    # --- crosse squelette + tube + plaque de couche
    a.ajouter(cylindre(0.06, 0.30, 0.95, (0, 0.33), segments=18), MECANIQUE)
    crosse = profil([(0.45, 0.47), (1.04, 0.47), (1.12, 0.40), (1.12, -0.06), (1.04, -0.11), (0.95, -0.03),
                     (0.62, 0.21), (0.45, 0.22)], 0.2, b=0.02, seg=2)
    evid = profil([(0.68, 0.40), (0.97, 0.40), (0.98, 0.10), (0.92, 0.06)], 0.4, b=0.0)
    soustraire(crosse, evid)
    a.ajouter(crosse, CARROSSERIE)
    a.ajouter(boite((0.22, 0.6, 0.07), (0, 0.19, 1.15), b=0.025, seg=3), POIGNEE)
    a.secours_boite((0.2, 0.55, 0.7), (0, 0.22, 0.8))

    # --- détails : levier d'armement, sélecteur, arrêtoir, vis, voyant
    a.ajouter(boite((0.22, 0.04, 0.08), (0, 0.5, 0.29), b=0.01), MECANIQUE)
    for cote in (1, -1):
        a.ajouter(cylindre_x(0.03, 0.125 * cote, 0.145 * cote, 0.13, 0.04, 14), MECANIQUE)
        for (y, z) in ((0.28, 0.2), (0.28, -0.6), (0.11, -0.55), (0.11, 0.18)):
            a.ajouter(vis(0.135 * cote, y, z, cote=cote), MECANIQUE)
    a.ajouter(boite((0.05, 0.06, 0.1), (0.14, 0.16, -0.3), b=0.01), MECANIQUE)
    for cote in (1, -1):
        a.lum(boite((0.005, 0.022, 0.55), (0.1375 * cote, 0.42, -0.28)))
    a.lum(boite((0.04, 0.012, 0.04), (0, 0.525, 0.17)))
    a.point("MainGauche", (0, 0.14, -1.25))


# ===========================================================================
#                               L'ÉVENTAIL
#                    Fusil à pompe plasma (gros, trapu)
# ===========================================================================
def eventail():
    a = Arme("Eventail", "ÉVENTAIL")
    AXE = 0.40
    TUBE = 0.22

    # --- boîtier massif à pans coupés
    boit = profil([(0.24, 0.52), (-0.80, 0.52), (-0.84, 0.46), (-0.84, 0.12), (-0.62, 0.06), (-0.10, 0.06),
                   (0.18, 0.12), (0.24, 0.20)], 0.34, b=0.02, seg=2)
    soustraire(boit,
               boite((0.08, 0.13, 0.34), (0.17, 0.36, -0.32), b=0.015),  # fenêtre d'éjection
               boite((0.014, 0.3, 0.014), (0.172, 0.3, 0.05)),
               boite((0.014, 0.3, 0.014), (-0.172, 0.3, 0.05)),
               boite((0.014, 0.014, 0.9), (-0.172, 0.18, -0.38)),
               boite((0.4, 0.014, 0.014), (0, 0.5, -0.65)))
    a.ajouter(boit, CARROSSERIE)
    a.secours_boite((0.34, 0.46, 1.08), (0, 0.29, -0.3))

    # --- canon épais + carénage ajouré + bouche plasma
    a.ajouter(cylindre(0.075, -0.8, -2.0, (0, AXE), 20), MECANIQUE)
    caren = section(octogone(0.26, 0.24, AXE + 0.01, 0.35), -0.84, -1.95, b=0.012)
    soustraire(caren, section(octogone(0.2, 0.19, AXE + 0.01, 0.35), -0.7, -2.05),
               *[cylindre_x(0.045, -0.3, 0.3, AXE + 0.02, -0.98 - 0.17 * i, 14) for i in range(6)],
               *[boite((0.07, 0.3, 0.1), (0, AXE + 0.12, -1.0 - 0.18 * i), b=0.02) for i in range(5)])
    a.ajouter(caren, CARROSSERIE)
    bouche = tour([(-1.93, 0.13), (-1.97, 0.14), (-2.16, 0.14), (-2.2, 0.125), (-2.22, 0.1)], (0, AXE), 24)
    soustraire(bouche, *[boite((0.4, 0.06, 0.04), (0, AXE, -2.0 - 0.06 * i), rot=(0, 0, 45 * k), b=0.01)
                         for i in range(3) for k in range(2)])
    a.ajouter(bouche, MECANIQUE)
    a.lum(tour([(-2.205, 0.085), (-2.215, 0.085)], (0, AXE), 24))
    for i in range(5):
        a.lum(tore(0.09, 0.012, (0, AXE, -1.0 - 0.18 * i), 20, 6))
    a.secours_cyl(0.14, -1.93, -2.22, (0, AXE))
    a.secours_boite((0.26, 0.24, 1.1), (0, AXE + 0.01, -1.4))
    a.point("Bouche", (0, AXE, -2.23))

    # --- tube magasin + pompe striée (où va la main gauche)
    a.ajouter(cylindre(0.07, -0.8, -1.88, (0, TUBE), 18), MECANIQUE)
    a.ajouter(tour([(-1.86, 0.075), (-1.9, 0.07), (-1.92, 0.05)], (0, TUBE), 18), MECANIQUE)
    pompe = section(octogone(0.22, 0.2, TUBE - 0.01, 0.4), -1.02, -1.58, b=0.02, seg=3)
    soustraire(pompe, *[boite((0.3, 0.3, 0.025), (0, TUBE - 0.1, -1.08 - 0.06 * i)) for i in range(9)])
    a.groupe = "Pompe"
    a.ajouter(pompe, POIGNEE)
    a.groupe = None
    a.secours_boite((0.22, 0.2, 0.56), (0, TUBE - 0.01, -1.3), zone=POIGNEE)
    a.point("MainGauche", (0, TUBE - 0.1, -1.3))

    # --- porte-cartouches latéral (cellules lumineuses)
    a.ajouter(boite((0.05, 0.16, 0.42), (-0.19, 0.3, -0.35), b=0.012), MECANIQUE)
    for i in range(4):
        a.ajouter(cylindre_x(0.03, -0.24, -0.21, 0.3, -0.2 - 0.1 * i, 12), LISERE)
        a.lum(cylindre_x(0.018, -0.246, -0.239, 0.3, -0.2 - 0.1 * i, 10))

    # --- poignée, pontet, détente
    poignee = profil([(-0.07, 0.12), (-0.09, 0.03), (-0.065, -0.03), (-0.085, -0.09), (-0.06, -0.14),
                      (-0.07, -0.2), (-0.04, -0.27), (-0.03, -0.33), (0.10, -0.35), (0.14, -0.30),
                      (0.12, -0.10), (0.12, 0.04), (0.17, 0.14)], 0.18, b=0.025, seg=3, angle=25)
    a.ajouter(poignee, POIGNEE)
    a.ajouter(profil([(-0.07, 0.07), (-0.07, 0.035), (-0.27, 0.035), (-0.31, 0.06), (-0.31, 0.09),
                      (-0.275, 0.09), (-0.275, 0.07)], 0.07, b=0.008), CARROSSERIE)
    a.ajouter(profil([(-0.12, 0.09), (-0.13, 0.065), (-0.155, 0.05), (-0.16, 0.065), (-0.145, 0.08)], 0.03, b=0.004, seg=1), MECANIQUE)
    a.secours_boite((0.18, 0.46, 0.2), (0, -0.1, 0.04), rot=(-12, 0, 0), zone=POIGNEE)

    # --- crosse pleine avec appui-joue
    crosse = profil([(0.20, 0.50), (0.42, 0.52), (1.05, 0.46), (1.12, 0.40), (1.12, -0.02), (1.04, -0.08),
                     (0.80, 0.08), (0.30, 0.16), (0.20, 0.20)], 0.22, b=0.025, seg=2)
    soustraire(crosse, profil([(0.55, 0.36), (0.88, 0.36), (0.9, 0.16), (0.62, 0.22)], 0.4))
    a.ajouter(crosse, CARROSSERIE)
    a.ajouter(boite((0.17, 0.04, 0.4), (0, 0.53, 0.72), b=0.015), POIGNEE)
    a.ajouter(boite((0.24, 0.56, 0.08), (0, 0.2, 1.15), b=0.03, seg=3), POIGNEE)
    a.secours_boite((0.22, 0.5, 0.92), (0, 0.24, 0.66))

    # --- mire (point rouge compact) + rail court
    a.ajouter(rail(0.1, -0.6, 0.52, 0.15), MECANIQUE)
    base = boite((0.12, 0.05, 0.2), (0, 0.585, -0.28), b=0.01)
    a.ajouter(base, MECANIQUE)
    capot = profil([(-0.18, 0.61), (-0.38, 0.61), (-0.38, 0.76), (-0.33, 0.79), (-0.20, 0.79)], 0.14, b=0.015, seg=2)
    soustraire(capot, boite((0.1, 0.12, 0.5), (0, 0.705, -0.28), b=0.01))
    a.ajouter(capot, LISERE)
    a.verre(boite((0.1, 0.12, 0.008), (0, 0.705, -0.30)))
    a.lum(boite((0.012, 0.012, 0.004), (0, 0.705, -0.306)))
    a.secours_boite((0.14, 0.18, 0.2), (0, 0.7, -0.28), zone=LISERE)
    a.point("Viseur", (0, 0.705, -0.28))

    # --- détails
    for cote in (1, -1):
        for (y, z) in ((0.42, 0.12), (0.42, -0.72), (0.16, -0.7), (0.16, 0.1)):
            a.ajouter(vis(0.17 * cote, y, z, cote=cote), MECANIQUE)
        a.lum(boite((0.005, 0.03, 0.5), (0.1705 * cote, 0.3, -0.35) if cote < 0 else (0.1705, 0.2, -0.6)))
    a.ajouter(cylindre_x(0.035, 0.16, 0.19, 0.12, -0.05, 14), MECANIQUE)


# ===========================================================================
#                               LA COMÈTE
#                      Lance-roquettes porté sur l'épaule
# ===========================================================================
def comete():
    a = Arme("Comete", "COMÈTE")
    AXE = 0.46

    # --- tube principal avec cerclages, bouche évasée, venturi arrière
    a.ajouter(cylindre(0.27, 0.95, -1.95, (0, AXE), 32), CARROSSERIE)
    for z in (0.7, -0.2, -0.95, -1.7):
        a.ajouter(tour([(z + 0.06, 0.285), (z + 0.04, 0.295), (z - 0.04, 0.295), (z - 0.06, 0.285)], (0, AXE), 32), MECANIQUE)
    bouche = tour([(-1.9, 0.29), (-1.95, 0.33), (-2.18, 0.35), (-2.22, 0.33), (-2.24, 0.30)], (0, AXE), 32)
    soustraire(bouche, cylindre(0.25, -1.8, -2.4, (0, AXE), 28))
    a.ajouter(bouche, MECANIQUE)
    venturi = tour([(0.9, 0.29), (1.0, 0.31), (1.22, 0.38), (1.26, 0.37)], (0, AXE), 32)
    soustraire(venturi, tour([(0.85, 0.22), (1.0, 0.25), (1.3, 0.34)], (0, AXE), 28))
    a.ajouter(venturi, MECANIQUE)
    a.lum(tour([(-1.85, 0.252), (-1.88, 0.252)], (0, AXE), 28))
    a.secours_cyl(0.3, 1.25, -2.24, (0, AXE), CARROSSERIE)
    a.point("Bouche", (0, AXE, -2.25))

    # --- boîtier de visée sur le dessus, ajouré, avec voyants
    boit = profil([(0.35, 0.70), (0.30, 0.82), (-1.05, 0.82), (-1.15, 0.72), (-1.15, 0.62), (0.35, 0.62)],
                  0.36, b=0.02, seg=2)
    soustraire(boit, *[boite((0.5, 0.04, 0.12), (0, 0.72, -0.1 - 0.18 * i), b=0.015) for i in range(5)])
    a.ajouter(boit, LISERE)
    for i in range(5):
        a.lum(boite((0.37, 0.02, 0.1), (0, 0.72, -0.1 - 0.18 * i)))
    a.secours_boite((0.36, 0.2, 1.5), (0, 0.72, -0.4), zone=LISERE)

    # --- lunette de visée à gauche (on vise à travers)
    LY, LX = 0.93, 0.0
    lunette = tour([(0.05, 0.07), (0.0, 0.075), (-0.35, 0.075), (-0.42, 0.095), (-0.55, 0.095), (-0.57, 0.085)],
                   (LX, LY), 22)
    soustraire(lunette, cylindre(0.06, 0.2, -0.7, (LX, LY), 20))
    a.ajouter(lunette, MECANIQUE)
    for z in (-0.05, -0.38):
        a.ajouter(boite((0.08, 0.12, 0.06), (LX, LY - 0.09, z), b=0.01), MECANIQUE)
    a.verre(cylindre(0.062, -0.5, -0.505, (LX, LY), 20))
    a.lum(boite((0.01, 0.01, 0.004), (LX, LY, -0.51)))
    a.point("Viseur", (LX, LY, -0.3))
    a.secours_cyl(0.09, 0.05, -0.57, (LX, LY), MECANIQUE)

    # --- poignée arrière, poignée avant, épaulière
    poignee = profil([(-0.07, 0.24), (-0.09, 0.15), (-0.065, 0.09), (-0.085, 0.03), (-0.06, -0.03),
                      (-0.07, -0.09), (-0.04, -0.16), (-0.03, -0.22), (0.10, -0.24), (0.14, -0.19),
                      (0.12, 0.02), (0.12, 0.16), (0.17, 0.24)], 0.18, b=0.025, seg=3, angle=25)
    a.ajouter(poignee, POIGNEE)
    a.ajouter(profil([(-0.08, 0.2), (-0.08, 0.17), (-0.28, 0.17), (-0.31, 0.2), (-0.31, 0.22)], 0.07, b=0.008), CARROSSERIE)
    a.ajouter(boite((0.2, 0.06, 0.5), (0, 0.2, -0.1), b=0.015), MECANIQUE)
    avant = profil([(-1.0, 0.22), (-1.18, 0.22), (-1.2, 0.0), (-1.16, -0.12), (-1.04, -0.12), (-1.01, 0.0)],
                   0.15, b=0.025, seg=3)
    a.ajouter(avant, POIGNEE)
    a.ajouter(boite((0.2, 0.06, 0.3), (0, 0.21, -1.1), b=0.015), MECANIQUE)
    a.ajouter(profil([(0.35, 0.22), (0.75, 0.22), (0.78, 0.16), (0.38, 0.16)], 0.3, b=0.02), POIGNEE)
    a.secours_boite((0.18, 0.46, 0.2), (0, 0.0, 0.03), rot=(-10, 0, 0), zone=POIGNEE)
    a.secours_boite((0.15, 0.34, 0.18), (0, 0.05, -1.1), zone=POIGNEE)
    a.point("MainGauche", (0, -0.05, -1.1))

    # --- détails : capot latéral, vis, câble
    for cote in (1, -1):
        a.ajouter(boite((0.06, 0.22, 0.7), (0.28 * cote, AXE - 0.02, -0.4), b=0.02), CARROSSERIE)
        for z in (-0.12, -0.68):
            for y in (AXE + 0.06, AXE - 0.1):
                a.ajouter(vis(0.31 * cote, y, z, cote=cote), MECANIQUE)
        a.lum(boite((0.005, 0.03, 0.5), (0.311 * cote, AXE - 0.02, -0.4)))


# ===========================================================================
#                               L'AIGUILLE
#                Fusil à rail (sniper) : deux rails et des bobines
# ===========================================================================
def aiguille():
    a = Arme("Aiguille", "AIGUILLE")
    AXE = 0.30

    # --- corps long et fin, à pans coupés
    corps = profil([(0.32, 0.44), (0.20, 0.50), (-1.05, 0.50), (-1.12, 0.44), (-1.12, 0.14), (-0.70, 0.10),
                    (-0.20, 0.10), (-0.12, 0.06), (0.14, 0.06), (0.26, 0.12), (0.32, 0.18)], 0.26, b=0.016, seg=2)
    soustraire(corps,
               *[boite((0.4, 0.07, 0.07), (0, 0.38, -0.55 - 0.11 * i), b=0.015) for i in range(4)],
               boite((0.014, 0.014, 1.2), (0.13, 0.22, -0.45)),
               boite((0.014, 0.014, 1.2), (-0.13, 0.22, -0.45)))
    a.ajouter(corps, CARROSSERIE)
    for i in range(4):
        a.lum(boite((0.24, 0.06, 0.06), (0, 0.38, -0.55 - 0.11 * i)))
    a.secours_boite((0.26, 0.4, 1.44), (0, 0.3, -0.4))

    # --- les deux rails + bobines + aiguille centrale
    for y in (AXE + 0.11, AXE - 0.11):
        a.ajouter(profil([(-1.1, y + 0.04), (-2.86, y + 0.04), (-2.92, y), (-2.86, y - 0.04), (-1.1, y - 0.04)],
                         0.1, b=0.012), MECANIQUE)
    a.ajouter(cylindre(0.03, -1.1, -2.9, (0, AXE), 12), MECANIQUE)
    for i, z in enumerate((-1.35, -1.75, -2.15, -2.55)):
        bague = boite((0.16, 0.36, 0.08), (0, AXE, z), b=0.02, seg=2)
        soustraire(bague, cylindre(0.06, z + 0.1, z - 0.1, (0, AXE), 16))
        a.ajouter(bague, LISERE)
        a.lum(tore(0.05, 0.01, (0, AXE, z - 0.08), 16, 6))
        a.lum(tore(0.05, 0.01, (0, AXE, z + 0.08), 16, 6))
    a.lum(boite((0.03, 0.03, 1.7), (0, AXE, -2.0)))
    a.secours_boite((0.1, 0.32, 1.8), (0, AXE, -2.0), zone=MECANIQUE)
    a.point("Bouche", (0, AXE, -2.95))

    # --- grosse lunette (objectif, tube, oculaire, tourelles) sur colliers
    LY = 0.66
    lunette = tour([(0.30, 0.085), (0.24, 0.09), (0.14, 0.07), (-0.62, 0.07), (-0.72, 0.1), (-0.92, 0.11),
                    (-0.95, 0.1)], (0, LY), 24)
    soustraire(lunette, cylindre(0.08, -0.85, -1.0, (0, LY), 22), cylindre(0.065, 0.36, 0.25, (0, LY), 20))
    a.ajouter(lunette, MECANIQUE)
    a.ajouter(tour([(LY + 0.07, 0.04), (LY + 0.14, 0.04), (LY + 0.15, 0.035)], (0, -0.25), 16), LISERE)
    # tourelle supérieure (tournée vers le haut : axe Z -> Y)
    tour_haut = a.composants["Corps"][-1]
    tour_haut.data.transform(Matrix.Translation(Vector((0, 0, -0.25))) @ rot_roblox(-90, 0, 0).to_4x4()
                             @ Matrix.Translation(Vector((0, 0.25, 0))))
    a.ajouter(cylindre_x(0.04, 0.06, 0.13, LY, -0.25, 16), LISERE)
    for z in (-0.05, -0.55):
        collier = boite((0.1, 0.17, 0.07), (0, LY - 0.09, z), b=0.012)
        a.ajouter(collier, MECANIQUE)
    a.verre(cylindre(0.082, -0.88, -0.885, (0, LY), 22))
    a.verre(cylindre(0.066, 0.27, 0.265, (0, LY), 20))
    a.point("Viseur", (0, LY, -0.3))
    a.secours_cyl(0.1, 0.3, -0.95, (0, LY), MECANIQUE)
    a.ajouter(rail(0.2, -0.85, 0.50, 0.14), MECANIQUE)

    a.groupe = "Chargeur"
    # --- chargeur, poignée, pontet, détente
    a.ajouter(profil([(-0.3, 0.12), (-0.62, 0.12), (-0.64, -0.2), (-0.33, -0.2)], 0.17, b=0.016), MECANIQUE)
    a.ajouter(boite((0.19, 0.04, 0.34), (0, -0.215, -0.485), b=0.01), POIGNEE)
    a.groupe = None
    poignee = profil([(-0.07, 0.08), (-0.09, 0.0), (-0.065, -0.05), (-0.085, -0.1), (-0.06, -0.15),
                      (-0.07, -0.21), (-0.04, -0.28), (-0.03, -0.34), (0.10, -0.36), (0.14, -0.31),
                      (0.12, -0.10), (0.12, 0.02), (0.17, 0.08)], 0.17, b=0.025, seg=3, angle=25)
    a.ajouter(poignee, POIGNEE)
    a.ajouter(profil([(-0.07, 0.07), (-0.07, 0.035), (-0.25, 0.035), (-0.28, 0.06), (-0.28, 0.09),
                      (-0.25, 0.09), (-0.25, 0.07)], 0.06, b=0.008), CARROSSERIE)
    a.ajouter(profil([(-0.115, 0.085), (-0.125, 0.06), (-0.15, 0.045), (-0.155, 0.06), (-0.14, 0.075)], 0.03, b=0.004, seg=1), MECANIQUE)
    a.secours_boite((0.17, 0.44, 0.2), (0, -0.12, 0.04), rot=(-12, 0, 0), zone=POIGNEE)
    a.secours_boite((0.17, 0.32, 0.32), (0, -0.04, -0.47), zone=MECANIQUE)

    # --- crosse réglable avec appui-joue et trou de pouce
    crosse = profil([(0.30, 0.44), (0.55, 0.44), (1.18, 0.42), (1.24, 0.36), (1.24, -0.12), (1.16, -0.16),
                     (0.98, -0.02), (0.60, 0.10), (0.30, 0.16)], 0.2, b=0.022, seg=2)
    soustraire(crosse, profil([(0.52, 0.34), (0.94, 0.34), (0.96, 0.10), (0.6, 0.2)], 0.4))
    a.ajouter(crosse, CARROSSERIE)
    a.ajouter(boite((0.16, 0.06, 0.45), (0, 0.48, 0.82), b=0.02), POIGNEE)
    a.ajouter(boite((0.22, 0.62, 0.07), (0, 0.13, 1.27), b=0.025, seg=3), POIGNEE)
    a.secours_boite((0.2, 0.55, 0.95), (0, 0.15, 0.78))

    # --- bipied replié sous l'avant
    for cote in (1, -1):
        a.ajouter(cylindre(0.018, -0.95, -1.55, (0.06 * cote, 0.07), 10), MECANIQUE)
        a.ajouter(boite((0.05, 0.03, 0.06), (0.06 * cote, 0.07, -1.57), b=0.008), POIGNEE)
    a.ajouter(boite((0.18, 0.07, 0.08), (0, 0.1, -0.95), b=0.012), MECANIQUE)

    # --- détails
    a.groupe = "Culasse"
    a.ajouter(cylindre_x(0.03, 0.13, 0.16, 0.42, 0.2, 14), MECANIQUE)  # levier d'armement
    a.ajouter(boite((0.06, 0.04, 0.12), (0.17, 0.42, 0.2), b=0.012), MECANIQUE)
    a.groupe = None
    for cote in (1, -1):
        for (y, z) in ((0.42, -0.1), (0.42, -0.95), (0.16, -0.95), (0.16, 0.1)):
            a.ajouter(vis(0.13 * cote, y, z, cote=cote), MECANIQUE)
        a.lum(boite((0.005, 0.025, 0.8), (0.1305 * cote, 0.30, -0.45)))
    a.point("MainGauche", (0, 0.08, -1.25))


# ===========================================================================
#            COUCHE DE DÉTAILS « CYBERPUNK » (réalistes et futuristes)
# ===========================================================================
def details_pulsar(a):
    AXE = 0.34
    # culasse visible dans la fenêtre d'éjection + charnière du volet
    a.groupe = "Culasse"
    a.ajouter(boite((0.04, 0.075, 0.27), (0.108, 0.37, -0.16), b=0.008), MECANIQUE)
    a.ajouter(cylindre(0.012, -0.05, -0.27, (0.13, 0.37), 12), LISERE)
    a.groupe = None
    a.ajouter(cylindre(0.007, -0.0, -0.33, (0.142, 0.31), 8), MECANIQUE)
    # assistance de fermeture + déflecteur d'étuis
    a.ajouter(axe_tour([(0, 0.024), (0.03, 0.024), (0.034, 0.02), (0.05, 0.02), (0.052, 0.015)], (0.13, 0.43, 0.1), (1, 0, 0), 14), MECANIQUE)
    a.ajouter(profil([(0.04, 0.36), (0.0, 0.43), (0.04, 0.47), (0.08, 0.44)], 0.03, x=0.148, b=0.004), CARROSSERIE)
    # plaques vissées sur le boîtier inférieur
    for cote in (1, -1):
        plaque(a, cote, 0.125, 0.115, -0.37, 0.085, 0.2)
        stries(a, 0.085, cote, -0.13, 0.03, 0.12, 0.12, 4)
    # écran de munitions côté gauche
    ecran(a, -1, 0.135, 0.405, 0.12, 0.17, 0.1, "30")
    # câbles d'énergie : de la cellule vers le garde-main (côté droit)
    a.groupe = "Chargeur"
    c, b_ = cable([(0.092, -0.11, -0.37), (0.125, -0.06, -0.5), (0.14, 0.05, -0.6), (0.145, 0.17, -0.68), (0.14, 0.22, -0.78)], 0.017)
    a.ajouter(c, POIGNEE)
    a.ajouter(b_, MECANIQUE)
    c, b_ = cable([(0.092, -0.2, -0.40), (0.118, -0.14, -0.52), (0.128, -0.02, -0.6), (0.13, 0.1, -0.645)], 0.008, 0.0, 6)
    a.ajouter(c, LISERE)
    a.ajouter(b_, MECANIQUE)
    a.groupe = None
    # prise neurale sur la crosse, câble vers le boîtier (côté gauche)
    prise_neurale(a, -1, -0.1, 0.26, 0.62)
    c, b_ = cable([(-0.118, 0.26, 0.62), (-0.14, 0.3, 0.5), (-0.145, 0.36, 0.4), (-0.138, 0.4, 0.33)], 0.011)
    a.ajouter(c, POIGNEE)
    a.ajouter(b_, MECANIQUE)
    # cellules d'énergie sous le garde-main, devant la main
    for cote in (1, -1):
        condensateur(a, (0.05 * cote, 0.145, -1.36), (0.05 * cote, 0.145, -1.76), 0.024)
    for z in (-1.4, -1.72):
        a.ajouter(boite((0.16, 0.03, 0.03), (0, 0.17, z), b=0.006), MECANIQUE)
    # butée de main inclinée
    a.ajouter(profil([(-0.98, 0.18), (-1.14, 0.18), (-1.12, 0.12), (-1.05, 0.095)], 0.07, b=0.008), MECANIQUE)
    # rail latéral + module laser (côté droit)
    a.ajouter(rail_lateral(1, 0.14, AXE - 0.075, -1.34, -1.76), MECANIQUE)
    module_laser(a, 1, 0.14, AXE - 0.075, -1.56)
    # bloc d'emprunt de gaz à ailettes sur le canon nu
    a.ajouter(boite((0.13, 0.15, 0.1), (0, AXE - 0.01, -1.9), b=0.012), MECANIQUE)
    a.ajouter(ailettes(6, (0.17, 0.006, 0.09), (0, AXE - 0.075, -1.9), (0, 0.026, 0)), LISERE)
    for cote in (1, -1):
        a.ajouter(vis(0.065 * cote, AXE + 0.03, -1.9, 0.008, cote), MECANIQUE)
    a.ajouter(axe_tour([(0, 0.06), (0.012, 0.064), (0.03, 0.064), (0.04, 0.056)], (0, AXE, -2.03), (0, 0, -1), 6), LISERE)
    # mires repliées
    mire_repliee(a, 0.16, 0.58)
    mire_repliee(a, -1.68, 0.58, True)
    # viseur holo : pile, boutons, molette de fixation
    a.ajouter(axe_tour([(0, 0.022), (0.1, 0.022), (0.106, 0.018)], (0.098, 0.655, -0.22), (0, 0, -1), 14), MECANIQUE)
    a.ajouter(axe_tour([(0, 0.026), (0.006, 0.026), (0.014, 0.022)], (0.098, 0.655, -0.33), (0, 0, -1), 6), LISERE)
    for k in range(2):
        a.ajouter(boite((0.02, 0.014, 0.012), (0.03 - 0.06 * k, 0.785, -0.2), b=0.003), POIGNEE)
    a.ajouter(axe_tour([(0, 0.022), (0.02, 0.022), (0.024, 0.016)], (-0.065, 0.585, -0.26), (-1, 0, 0), 12), MECANIQUE)
    # crosse : semelle striée, appui-joue vissé, attache de sangle
    a.ajouter(ailettes(7, (0.23, 0.012, 0.016), (0, -0.06, 1.193), (0, 0.075, 0)), POIGNEE)
    a.ajouter(boite((0.16, 0.035, 0.36), (0, 0.488, 0.76), b=0.012), POIGNEE)
    for z in (0.64, 0.88):
        a.ajouter(vis_hex((0, 0.505, z), (0, 1, 0), 0.009), MECANIQUE)
    a.ajouter(axe_tour([(0, 0.022), (0.006, 0.022), (0.01, 0.016)], (0.1, 0.02, 1.02), (1, 0, 0), 14), MECANIQUE)
    a.ajouter(tore(0.02, 0.004, (0.115, 0.02, 1.02), 12, 5), MECANIQUE)
    # chargeur : languette et vis de la semelle
    a.groupe = "Chargeur"
    a.ajouter(tore(0.025, 0.006, (0, -0.52, -0.6), 14, 6), POIGNEE)
    for cote in (1, -1):
        a.ajouter(vis(0.1 * cote, -0.455, -0.4, 0.007, cote), MECANIQUE)
    a.groupe = None
    # voyants sur le dessus
    leds(a, [(0.07 - 0.035 * k, 0.524, 0.05) for k in range(4)])
    # surfaces travaillées : fentes M-LOK, panneaux, grilles, chevrons
    fentes(a, 1, 0.14, AXE - 0.075, -0.82, -1.26, 5)
    fentes(a, -1, 0.14, AXE - 0.075, -0.82, -1.72, 9)
    for cote in (1, -1):
        panneau(a, cote, 0.135, 0.28, -0.47, 0.1, 0.36)
        grille(a, cote, 0.135, 0.46, -0.62, 0.05, 0.16, 6)
        chevrons(a, cote, 0.125, 0.16, -0.05, 3, 0.03)
    # cache-flamme : bague moletée
    a.ajouter(tour([(-2.06, 0.072), (-2.075, 0.08), (-2.09, 0.072)], (0, AXE), 24), LISERE)
    # --- MASSE ET RELIEF : nervures, patin, blindages, lames
    for cote in (1, -1):
        nervure(a, (0.128 * cote, AXE + 0.158, -0.74), (0.128 * cote, AXE + 0.158, -1.78), 0.035, 0.03)
        nervure(a, (0.15 * cote, AXE - 0.13, -0.74), (0.15 * cote, AXE - 0.13, -1.3), 0.03, 0.035)
        a.ajouter(boite((0.03, 0.022, 0.34), (0.15 * cote, 0.442, -0.16), b=0.006), CARROSSERIE)  # sourcil
        a.ajouter(boite((0.04, 0.06, 0.1), (0.115 * cote, 0.555, 0.24), b=0.01), CARROSSERIE)  # oreilles du rail
    a.ajouter(boite((0.2, 0.022, 0.22), (0, 0.16, -0.84), b=0.007), MECANIQUE)
    for x in (-0.07, 0.07):
        a.ajouter(vis_hex((x, 0.149, -0.84), (0, -1, 0), 0.008), MECANIQUE)
    blindage(a, 1, 0.1, 0.33, 0.55, 0.12, 0.15)
    blindage(a, -1, 0.1, 0.08, 1.02, 0.2, 0.1)
    a.ajouter(tour([(-1.79, 0.1), (-1.8, 0.11), (-1.84, 0.11), (-1.85, 0.1)], (0, AXE), 24), MECANIQUE)
    lames_bouche(a, (0, AXE), -2.14, -2.34, 0.09)



def details_eventail(a):
    AXE, TUBE = 0.40, 0.22
    # dissipateur à ailettes à l'avant du boîtier (côté droit)
    a.ajouter(boite((0.02, 0.2, 0.26), (0.18, 0.34, -0.66), b=0.004), MECANIQUE)
    a.ajouter(ailettes(9, (0.035, 0.18, 0.012), (0.205, 0.34, -0.55), (0, 0, -0.027)), LISERE)
    # cartouche plasma visible dans la fenêtre + culasse
    a.groupe = "Culasse"
    a.ajouter(boite((0.05, 0.1, 0.3), (0.135, 0.36, -0.32), b=0.01), MECANIQUE)
    a.lum(cylindre(0.03, -0.24, -0.38, (0.15, 0.37), 14))
    a.ajouter(tour([(-0.22, 0.034), (-0.24, 0.034)], (0.15, 0.37), 14), LISERE)
    a.groupe = None
    # écran côté droit à l'arrière
    ecran(a, 1, 0.17, 0.38, 0.06, 0.16, 0.1, "08")
    # plaques
    plaque(a, -1, 0.17, 0.17, -0.68, 0.1, 0.2)
    plaque(a, 1, 0.17, 0.15, -0.1, 0.1, 0.26)
    # barres d'action de la pompe
    a.groupe = "Pompe"
    for cote in (1, -1):
        a.ajouter(cylindre(0.011, -0.84, -1.04, (0.085 * cote, TUBE + 0.05), 8), MECANIQUE)
    a.groupe = None
    # câble gainé le long du carénage (côté gauche), avec attaches
    c, b_ = cable([(-0.17, 0.33, -0.78), (-0.155, 0.335, -1.1), (-0.145, 0.335, -1.5), (-0.14, 0.33, -1.9)], 0.012)
    a.ajouter(c, POIGNEE)
    a.ajouter(b_, MECANIQUE)
    for z in (-1.05, -1.4, -1.75):
        a.ajouter(boite((0.03, 0.035, 0.025), (-0.148, 0.335, z), b=0.004), MECANIQUE)
    # dents de brèche sur la bouche
    for k in range(6):
        ang = k * 60 + 30
        x, y = 0.13 * math.cos(math.radians(ang)), AXE + 0.13 * math.sin(math.radians(ang))
        dent = profil([(-2.2, -0.018), (-2.27, -0.006), (-2.27, 0.006), (-2.2, 0.018)], 0.025, b=0.002, seg=1)
        dent.data.transform(Matrix.Translation(Vector((x, y, 0))) @ rot_roblox(0, 0, ang - 90).to_4x4())
        a.ajouter(dent, MECANIQUE)
    # cellule d'énergie sous le canon, devant la pompe
    condensateur(a, (0, TUBE, -1.6), (0, TUBE, -1.84), 0.072, lueur=True)
    # prise neurale + câble de crosse (côté gauche)
    prise_neurale(a, -1, -0.11, 0.3, 0.55)
    c, b_ = cable([(-0.128, 0.3, 0.55), (-0.15, 0.36, 0.4), (-0.18, 0.4, 0.24), (-0.175, 0.42, 0.15)], 0.011)
    a.ajouter(c, POIGNEE)
    a.ajouter(b_, MECANIQUE)
    # point rouge : pile et boutons
    a.ajouter(axe_tour([(0, 0.02), (0.09, 0.02), (0.095, 0.016)], (0.085, 0.66, -0.22), (0, 0, -1), 14), MECANIQUE)
    for k in range(2):
        a.ajouter(boite((0.018, 0.012, 0.012), (0.025 - 0.05 * k, 0.795, -0.24), b=0.003), POIGNEE)
    # crosse : semelle striée, attache, vis
    a.ajouter(ailettes(7, (0.25, 0.012, 0.016), (0, -0.04, 1.193), (0, 0.072, 0)), POIGNEE)
    a.ajouter(axe_tour([(0, 0.022), (0.006, 0.022), (0.01, 0.016)], (0.11, 0.05, 0.95), (1, 0, 0), 14), MECANIQUE)
    for z in (0.58, 0.86):
        a.ajouter(vis_hex((0, 0.55, z), (0, 1, 0), 0.009), MECANIQUE)
    stries(a, 0.09, 1, -0.14, 0.04, 0.12, 0.13, 4)
    stries(a, 0.09, -1, -0.14, 0.04, 0.12, 0.13, 4)
    leds(a, [(0.08 - 0.04 * k, 0.524, 0.18) for k in range(5)])
    for cote in (1, -1):
        panneau(a, cote, 0.17, 0.44, -0.62, 0.08, 0.3)
        chevrons(a, cote, 0.17, 0.12, -0.35, 4, 0.032)
        grille(a, cote, 0.13, AXE + 0.07, -1.85, 0.06, 0.14, 5)
    fentes(a, 1, 0.13, AXE - 0.02, -0.95, -1.8, 8, 0.024, 0.06)
    # --- MASSE ET RELIEF
    for cote in (1, -1):
        nervure(a, (0.115 * cote, AXE + 0.125, -0.86), (0.115 * cote, AXE + 0.125, -1.92), 0.035, 0.03)
        a.ajouter(boite((0.035, 0.025, 0.36), (0.18 * cote, 0.44, -0.32), b=0.006), CARROSSERIE)
    blindage(a, -1, 0.17, 0.45, -0.25, 0.09, 0.28)
    blindage(a, 1, 0.11, 0.3, 0.52, 0.12, 0.16)
    a.ajouter(boite((0.26, 0.025, 0.4), (0, 0.055, -0.55), b=0.008), MECANIQUE)
    for z in (-0.4, -0.7):
        a.ajouter(vis_hex((0, 0.043, z), (0, -1, 0), 0.009), MECANIQUE)
    a.ajouter(tour([(-0.83, 0.15), (-0.84, 0.165), (-0.9, 0.165), (-0.91, 0.15)], (0, AXE), 28), MECANIQUE)
    lames_bouche(a, (0, AXE), -1.99, -2.15, 0.15, 4, 0)


def details_comete(a):
    AXE = 0.46
    # ogive de la roquette visible dans la bouche
    a.groupe = "Ogive"
    a.ajouter(tour([(-1.94, 0.2), (-2.0, 0.19), (-2.08, 0.13), (-2.13, 0.06), (-2.145, 0.02)], (0, AXE), 24), MECANIQUE)
    a.lum(tour([(-1.965, 0.197), (-1.975, 0.197)], (0, AXE), 24))
    a.groupe = None
    # ailettes radiales autour du venturi
    for k in range(8):
        ang = k * 45
        x, y = 0.3 * math.cos(math.radians(ang)), AXE + 0.3 * math.sin(math.radians(ang))
        f = boite((0.06, 0.016, 0.2), (0, 0, 0.88), b=0.003, seg=1)
        f.data.transform(Matrix.Translation(Vector((x, y, 0))) @ rot_roblox(0, 0, ang).to_4x4())
        a.ajouter(f, LISERE)
    # vis radiales sur les cerclages
    for z in (0.7, -0.2, -0.95, -1.7):
        for k in range(8):
            ang = math.radians(k * 45 + 22.5)
            n = (math.cos(ang), math.sin(ang), 0)
            a.ajouter(vis_hex((0.295 * n[0], AXE + 0.295 * n[1], z), n, 0.011), MECANIQUE)
    # gros câbles gainés du boîtier vers les capots latéraux
    for cote in (1, -1):
        c, b_ = cable([(0.17 * cote, 0.66, -1.05), (0.27 * cote, 0.62, -1.1), (0.33 * cote, 0.52, -0.96), (0.32 * cote, 0.47, -0.78)], 0.018, 0.2, 10)
        a.ajouter(c, POIGNEE)
        a.ajouter(b_, MECANIQUE)
    # écran sur le capot droit
    ecran(a, 1, 0.31, AXE + 0.06, -0.4, 0.24, 0.09, "01")
    # cellule d'énergie sur le côté gauche
    condensateur(a, (-0.33, AXE + 0.08, 0.12), (-0.33, AXE + 0.08, 0.62), 0.05)
    for z in (0.2, 0.55):
        a.ajouter(boite((0.08, 0.04, 0.04), (-0.3, AXE + 0.03, z), b=0.006), MECANIQUE)
    # antenne de ciblage
    a.ajouter(axe_tour([(0, 0.016), (0.01, 0.016), (0.012, 0.006), (0.26, 0.004)], (-0.14, 0.82, 0.2), (0, 1, 0.15), 8), MECANIQUE)
    a.lum(axe_tour([(0.26, 0.009), (0.275, 0.009)], (-0.14, 0.82, 0.2), (0, 1, 0.15), 8))
    # lunette : tourelles, molettes, cache-objectif
    a.ajouter(axe_tour([(0, 0.035), (0.04, 0.035), (0.045, 0.03)], (0, 0.93 + 0.075, -0.2), (0, 1, 0), 14), LISERE)
    a.ajouter(axe_tour([(0, 0.035), (0.04, 0.035), (0.045, 0.03)], (0.075, 0.93, -0.2), (1, 0, 0), 14), LISERE)
    a.ajouter(tore(0.09, 0.013, (0, 0.93, -0.575), 24, 8), MECANIQUE)
    # contacteur de la poignée avant + câble
    a.ajouter(boite((0.04, 0.05, 0.03), (0.08, 0.15, -1.19), b=0.006), MECANIQUE)
    c, b_ = cable([(0.08, 0.15, -1.2), (0.12, 0.2, -1.25), (0.2, 0.26, -1.25), (0.24, 0.3, -1.2)], 0.007, 0.0, 6)
    a.ajouter(c, POIGNEE)
    a.ajouter(b_, MECANIQUE)
    # anneaux de sangle
    a.ajouter(tore(0.03, 0.006, (0.3, AXE - 0.1, 0.8), 14, 5), MECANIQUE)
    a.ajouter(tore(0.03, 0.006, (0.3, AXE - 0.1, -1.55), 14, 5), MECANIQUE)
    # plaques et voyants sur le boîtier
    for cote in (1, -1):
        plaque(a, cote, 0.18, 0.72, 0.18, 0.08, 0.2)
    leds(a, [(0.1 - 0.05 * k, 0.824, 0.2) for k in range(5)])
    for cote in (1, -1):
        chevrons(a, cote, 0.31, AXE - 0.08, -0.2, 4, 0.04)
        grille(a, cote, 0.18, 0.72, -0.85, 0.08, 0.22, 7)
    # --- MASSE ET RELIEF : boucliers latéraux à l'avant, renforts
    for cote in (1, -1):
        blindage(a, cote, 0.27, AXE, -1.38, 0.18, 0.4, 0.03)
        nervure(a, (0.17 * cote, 0.64, 0.3), (0.17 * cote, 0.64, -1.1), 0.03, 0.03, MECANIQUE)
    blindage(a, 1, 0.27, AXE + 0.02, 0.55, 0.16, 0.24, 0.025)
    a.ajouter(tour([(1.1, 0.4), (1.12, 0.41), (1.2, 0.41), (1.22, 0.4)], (0, AXE), 32), MECANIQUE)
    # bandes antidérapantes en relief autour du tube (zones de prise)
    for z in (0.45, -1.35):
        for k in range(6):
            a.ajouter(tour([(z - 0.02 * k - 0.006, 0.276), (z - 0.02 * k, 0.279), (z - 0.02 * k + 0.006, 0.276)], (0, AXE), 32), POIGNEE)


def details_aiguille(a):
    AXE = 0.30
    # cellules d'énergie sur le flanc gauche + câbles vers la première bobine
    for y in (0.2, 0.3):
        condensateur(a, (-0.16, y, -0.15), (-0.16, y, -0.85), 0.026)
    for z in (-0.25, -0.75):
        a.ajouter(boite((0.04, 0.16, 0.03), (-0.145, 0.25, z), b=0.005), MECANIQUE)
    for k, y in enumerate((0.2, 0.3)):
        c, b_ = cable([(-0.16, y, -0.86), (-0.15, y - 0.02, -1.0), (-0.1, y - 0.02, -1.18), (-0.085, AXE - 0.05 + 0.1 * k, -1.31)], 0.011)
        a.ajouter(c, POIGNEE)
        a.ajouter(b_, MECANIQUE)
    # ailettes de refroidissement sur le rail supérieur, entre les bobines
    for z0 in (-1.43, -1.83, -2.23):
        a.ajouter(ailettes(5, (0.09, 0.035, 0.01), (0, AXE + 0.165, z0), (0, 0, -0.06)), LISERE)
    # cadre de bouche + couronne lumineuse
    cadre = boite((0.16, 0.36, 0.06), (0, AXE, -2.86), b=0.02, seg=2)
    soustraire(cadre, cylindre(0.05, -2.8, -2.92, (0, AXE), 16))
    a.ajouter(cadre, LISERE)
    a.lum(tore(0.05, 0.01, (0, AXE, -2.895), 16, 6))
    # écran côté droit
    ecran(a, 1, 0.13, 0.27, 0.12, 0.17, 0.09, "05")
    # plaques
    for cote in (1, -1):
        plaque(a, cote, 0.13, 0.2, -0.95, 0.09, 0.16)
    # culasse : bouton moleté et carter
    a.groupe = "Culasse"
    a.ajouter(axe_tour([(0, 0.032), (0.03, 0.034), (0.045, 0.03), (0.05, 0.02)], (0.2, 0.42, 0.2), (1, 0, 0), 12), POIGNEE)
    a.groupe = None
    a.ajouter(boite((0.03, 0.1, 0.3), (0.145, 0.4, 0.05), b=0.008), MECANIQUE)
    # lunette : tourelle de parallaxe, caches à charnière, télémètre
    a.ajouter(axe_tour([(0, 0.04), (0.05, 0.04), (0.055, 0.035)], (0.07, 0.66, -0.25), (1, 0, 0), 16), LISERE)
    a.ajouter(axe_tour([(0, 0.04), (0.05, 0.04), (0.055, 0.035)], (-0.07, 0.66, -0.25), (-1, 0, 0), 16), LISERE)
    for z, r in ((-0.96, 0.115), (0.31, 0.09)):
        a.ajouter(tore(r - 0.012, 0.013, (0, 0.66, z), 24, 8), MECANIQUE)
        a.ajouter(cylindre_x(0.012, -0.02, 0.02, 0.66 + r + 0.008, z, 8), MECANIQUE)
    a.ajouter(boite((0.07, 0.05, 0.16), (0, 0.77, -0.55), b=0.01), MECANIQUE)
    a.verre(axe_tour([(0, 0.016), (0.003, 0.016)], (0, 0.77, -0.632), (0, 0, -1), 12))
    a.lum(axe_tour([(0.002, 0.006), (0.004, 0.006)], (0, 0.77, -0.632), (0, 0, -1), 8))
    # crosse : semelle striée, appui-joue vissé, monopode
    a.ajouter(ailettes(8, (0.23, 0.012, 0.016), (0, -0.12, 1.313), (0, 0.07, 0)), POIGNEE)
    for z in (0.66, 0.98):
        a.ajouter(vis_hex((0, 0.51, z), (0, 1, 0), 0.009), MECANIQUE)
    a.ajouter(axe_tour([(0, 0.018), (0.12, 0.018), (0.13, 0.026), (0.15, 0.026)], (0, -0.05, 1.05), (0, -1, 0), 10), MECANIQUE)
    a.ajouter(axe_tour([(0, 0.04), (0.02, 0.04)], (0, -0.1, 1.05), (0, -1, 0), 16), POIGNEE)
    stries(a, 0.085, 1, -0.14, 0.04, 0.12, 0.13, 4)
    stries(a, 0.085, -1, -0.14, 0.04, 0.12, 0.13, 4)
    leds(a, [(0.06 - 0.04 * k, 0.504, 0.12) for k in range(4)])
    for cote in (1, -1):
        panneau(a, cote, 0.13, 0.43, -0.75, 0.07, 0.5)
        grille(a, cote, 0.13, 0.2, -0.35, 0.07, 0.2, 7)
        chevrons(a, cote, 0.13, 0.13, 0.0, 3, 0.03)
        fentes(a, cote, 0.05, AXE + 0.11, -1.2, -1.28, 2, 0.03, 0.05)
    # --- MASSE ET RELIEF : boucliers sur les rails, blindages, nervures
    for cote in (1, -1):
        for z0, z1 in ((-1.4, -1.7), (-1.8, -2.1), (-2.2, -2.5)):
            for y in (AXE + 0.11, AXE - 0.11):
                a.ajouter(boite((0.012, 0.07, abs(z1 - z0) - 0.02), (0.056 * cote, y, (z0 + z1) / 2), b=0.004), CARROSSERIE)
        nervure(a, (0.125 * cote, 0.49, 0.25), (0.125 * cote, 0.49, -1.08), 0.03, 0.025)
        blindage(a, cote, 0.1, 0.3, 0.42, 0.14, 0.17)
    blindage(a, 1, 0.13, 0.19, -0.68, 0.09, 0.28)
    a.ajouter(boite((0.2, 0.025, 0.36), (0, 0.095, -0.8), b=0.008), MECANIQUE)


DETAILS = {"Pulsar": details_pulsar, "Eventail": details_eventail, "Comete": details_comete, "Aiguille": details_aiguille}


# ===========================================================================
#                 FINITION : fusion, lissage, UV, contrôle des triangles
# ===========================================================================
def finir_piece(arme, piece):
    objets = arme.composants[piece]
    if not objets:
        return None
    ob = joindre(objets, f"{arme.nom}_{piece}")
    ob.name = ob.data.name = f"{arme.nom}_{piece}"
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0002)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4], quad_method="BEAUTY", ngon_method="BEAUTY")
    # lissage par angle : arêtes vives au-delà de 32°, le reste lissé
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2:
            e.smooth = e.calc_face_angle(0) < math.radians(32)
        else:
            e.smooth = False
    bm.to_mesh(ob.data)
    bm.free()
    nb = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if nb > MAX_TRIANGLES:
        m = ob.modifiers.new("allege", "DECIMATE")
        m.ratio = MAX_TRIANGLES / nb * 0.98
        m.use_collapse_triangulate = True
        appliquer(ob)
        nb = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    arme.infos[piece] = nb
    arme.objets[piece] = ob
    return ob


FACTEUR_TEXELS = {CARROSSERIE: 1.0, LISERE: 0.75, POIGNEE: 0.55, MECANIQUE: 0.42}


def repartir_texels(ob):
    """Donne plus de pixels de texture aux grandes surfaces peintes (là où se voient les motifs)
    et moins aux petites pièces sombres (vis, rails, câbles) : on réduit leurs îlots UV
    avant de tout ranger dans l'image."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    zone = bm.faces.layers.float.get("zone")
    bm.faces.ensure_lookup_table()
    vu = set()

    def meme_uv(e):
        if len(e.link_faces) != 2:
            return False
        f1, f2 = e.link_faces
        l1 = [l for l in f1.loops if l.edge == e][0]
        l2 = [l for l in f2.loops if l.edge == e][0]
        # les deux côtés de l'arête ont-ils les mêmes UV ?
        a1, b1 = l1[uv].uv, l1.link_loop_next[uv].uv
        a2, b2 = l2[uv].uv, l2.link_loop_next[uv].uv
        return (a1 - b2).length < 1e-5 and (b1 - a2).length < 1e-5

    for f0 in bm.faces:
        if f0.index in vu:
            continue
        ilot, pile = [], [f0]
        vu.add(f0.index)
        while pile:
            f = pile.pop()
            ilot.append(f)
            for e in f.edges:
                if meme_uv(e):
                    for g_ in e.link_faces:
                        if g_.index not in vu:
                            vu.add(g_.index)
                            pile.append(g_)
        aire = sum(f.calc_area() for f in ilot)
        zones = {}
        for f in ilot:
            z = int(round(f[zone])) if zone else 0
            zones[z] = zones.get(z, 0) + f.calc_area()
        z = max(zones, key=zones.get)
        facteur = FACTEUR_TEXELS.get(z, 1.0)
        if aire < 0.0015:  # toute petite pièce
            facteur *= 0.6
        if facteur >= 0.999:
            continue
        loops = [l for f in ilot for l in f.loops]
        c = sum((l[uv].uv for l in loops), Vector((0, 0))) / len(loops)
        for l in loops:
            l[uv].uv = c + (l[uv].uv - c) * facteur
    bm.to_mesh(ob.data)
    bm.free()


def deplier_uv(ob, marge=0.006):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=marge, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    repartir_texels(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    try:
        bpy.ops.uv.pack_islands(margin=marge, rotate=True)
    except Exception:
        pass
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(False)


def boite_englobante(ob):
    xs = [v.co.x for v in ob.data.vertices]
    ys = [v.co.y for v in ob.data.vertices]
    zs = [v.co.z for v in ob.data.vertices]
    mn, mx = Vector((min(xs), min(ys), min(zs))), Vector((max(xs), max(ys), max(zs)))
    return (mn + mx) / 2, mx - mn


# ===========================================================================
#                       APERÇU DES FORMES (couleurs par zone)
# ===========================================================================
COULEURS_ZONES = [(0.32, 0.34, 0.38), (0.08, 0.08, 0.09), (0.03, 0.03, 0.035), (0.75, 0.3, 0.05)]


def materiau_zones():
    m = bpy.data.materials.new("ApercuZones")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    att = nt.nodes.new("ShaderNodeAttribute")
    att.attribute_name = "zone"
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    el = ramp.color_ramp.elements
    el[0].position, el[0].color = 0.0, (*COULEURS_ZONES[0], 1)
    el[1].position, el[1].color = 0.25, (*COULEURS_ZONES[1], 1)
    for pos, c in ((0.5, COULEURS_ZONES[2]), (0.75, COULEURS_ZONES[3])):
        e = el.new(pos)
        e.color = (*c, 1)
    div = nt.nodes.new("ShaderNodeMath")
    div.operation = "DIVIDE"
    div.inputs[1].default_value = 4.0
    nt.links.new(att.outputs["Fac"], div.inputs[0])
    nt.links.new(div.outputs[0], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Metallic"].default_value = 0.6
    bsdf.inputs["Roughness"].default_value = 0.35
    return m


def materiau_simple(nom, couleur, emission=0.0, transmission=0.0):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*couleur, 1)
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*couleur, 1)
        bsdf.inputs["Emission Strength"].default_value = emission
    if transmission:
        bsdf.inputs["Transmission Weight"].default_value = transmission
        bsdf.inputs["Roughness"].default_value = 0.05
    return m


def preparer_rendu(echantillons=48):
    sc = scene()
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = echantillons
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 6
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    monde = bpy.data.worlds.new("Studio")
    monde.use_nodes = True
    # la caméra voit un fond sombre, mais les reflets voient un studio clair
    # (sinon le métal poli reflète du noir et paraît sale)
    nt = monde.node_tree
    fond = nt.nodes["Background"]
    fond.inputs["Color"].default_value = (0.03, 0.035, 0.05, 1)
    fond.inputs["Strength"].default_value = 0.6
    studio_bg = nt.nodes.new("ShaderNodeBackground")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    rampe = nt.nodes.new("ShaderNodeValToRGB")
    r = rampe.color_ramp
    r.elements[0].position, r.elements[0].color = 0.0, (0.02, 0.02, 0.025, 1)
    r.elements[1].position, r.elements[1].color = 1.0, (1.4, 1.4, 1.45, 1)
    e = r.elements.new(0.52)
    e.color = (0.25, 0.27, 0.32, 1)
    map_ = nt.nodes.new("ShaderNodeMapRange")
    nt.links.new(sep.outputs[2], map_.inputs["Value"])
    map_.inputs["From Min"].default_value = -1.0
    map_.inputs["From Max"].default_value = 1.0
    nt.links.new(map_.outputs["Result"], rampe.inputs["Fac"])
    nt.links.new(rampe.outputs["Color"], studio_bg.inputs["Color"])
    studio_bg.inputs["Strength"].default_value = 1.0
    chemin = nt.nodes.new("ShaderNodeLightPath")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(chemin.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(studio_bg.outputs[0], mix.inputs[1])
    nt.links.new(fond.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], nt.nodes["World Output"].inputs["Surface"])
    sc.world = monde
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass


def lumiere(nom, type_, energie, pos, cible, taille=1.0, couleur=(1, 1, 1)):
    li = bpy.data.lights.new(nom, type_)
    li.energy = energie
    li.color = couleur
    if type_ == "AREA":
        li.size = taille
    ob = lier(bpy.data.objects.new(nom, li))
    ob.location = pos
    d = Vector(cible) - Vector(pos)
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


def studio(cible, distance=5.0):
    """Éclairage studio autour d'un point (coordonnées Blender)."""
    c = Vector(cible)
    for o in [o for o in scene().objects if o.type in ("LIGHT", "CAMERA")]:
        bpy.data.objects.remove(o)
    lumiere("Cle", "AREA", 260, c + Vector((2.5, -3.5, 3.0)), c, 3.0, (1.0, 0.96, 0.9))
    lumiere("Remplissage", "AREA", 90, c + Vector((-3.5, -2.0, 1.0)), c, 4.0, (0.75, 0.85, 1.0))
    lumiere("Contre", "AREA", 220, c + Vector((-1.0, 3.5, 2.5)), c, 2.0, (0.6, 0.9, 1.0))
    lumiere("Dessous", "AREA", 40, c + Vector((0.5, -1.0, -2.5)), c, 3.0, (1.0, 0.6, 0.9))


def camera(pos, cible, focale=50):
    cam = bpy.data.cameras.new("Camera")
    cam.lens = focale
    ob = lier(bpy.data.objects.new("Camera", cam))
    ob.location = pos
    d = Vector(cible) - Vector(pos)
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    scene().camera = ob
    return ob


def rendre(chemin, larg, haut):
    sc = scene()
    sc.render.resolution_x, sc.render.resolution_y = larg, haut
    sc.render.resolution_percentage = 100
    sc.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def montrer_seulement(objets):
    for o in scene().objects:
        if o.type == "MESH":
            o.hide_render = o not in objets


def vue_arme(arme, chemin, larg=1400, haut=700, angle="trois_quarts"):
    """Rend une arme (ses objets sont en coordonnées Blender, à l'origine)."""
    objets = [o for o in arme.objets.values() if o]
    montrer_seulement(objets)
    pts = [o.matrix_world @ Vector(c) for o in objets for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (mn + mx) / 2
    longueur = (mx - mn).length
    studio(centre)
    if angle == "trois_quarts":
        direction = Vector((1.0, -0.55, 0.32)).normalized()
    elif angle == "cote":
        direction = Vector((1.0, 0.0, 0.05)).normalized()
    else:
        direction = Vector((-0.8, -0.9, 0.35)).normalized()
    recul = {"cote": 1.45, "autre": 1.2}.get(angle, 1.55)
    camera(centre + direction * longueur * recul, centre, 50)
    rendre(chemin, larg, haut)


# ===========================================================================
#            PETIT LANGAGE POUR FABRIQUER DES MATÉRIAUX PROCÉDURAUX
# ===========================================================================
Socket = bpy.types.NodeSocket


class Graphe:
    """Construit un arbre de nœuds de shader avec des appels Python lisibles."""

    def __init__(self, mat):
        self.nt = mat.node_tree
        self.nt.nodes.clear()
        self._coords = None

    def n(self, type_, **props):
        node = self.nt.nodes.new(type_)
        for k, v in props.items():
            setattr(node, k, v)
        return node

    def brancher(self, entree, valeur):
        if isinstance(valeur, Socket):
            self.nt.links.new(valeur, entree)
        elif isinstance(valeur, (tuple, list)):
            v = list(valeur)
            if entree.type == "RGBA" and len(v) == 3:
                v.append(1.0)
            entree.default_value = v
        else:
            entree.default_value = valeur

    @staticmethod
    def entree_id(node, ident):
        for s in node.inputs:
            if s.identifier == ident:
                return s
        raise KeyError(ident)

    @staticmethod
    def sortie_id(node, ident):
        for s in node.outputs:
            if s.identifier == ident:
                return s
        raise KeyError(ident)

    # --- calcul ---
    def m(self, op, a, b=0.0, c=0.0, clamp=False):
        node = self.n("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.brancher(node.inputs[0], a)
        self.brancher(node.inputs[1], b)
        if len(node.inputs) > 2:
            self.brancher(node.inputs[2], c)
        return node.outputs[0]

    def plus(self, a, b):
        return self.m("ADD", a, b)

    def fois(self, a, b):
        return self.m("MULTIPLY", a, b)

    def borne(self, a, lo=0.0, hi=1.0):
        node = self.n("ShaderNodeClamp")
        self.brancher(node.inputs["Value"], a)
        node.inputs["Min"].default_value = lo
        node.inputs["Max"].default_value = hi
        return node.outputs[0]

    def lisse(self, a, e0, e1):
        """smoothstep(e0, e1, a)"""
        node = self.n("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        self.brancher(node.inputs["Value"], a)
        node.inputs["From Min"].default_value = e0
        node.inputs["From Max"].default_value = e1
        return node.outputs["Result"]

    def melange(self, f, a, b):
        """Mélange a -> b selon f (nombres)."""
        return self.m("MULTIPLY_ADD", self.m("SUBTRACT", b, a), f, a)

    def melange_couleur(self, f, a, b, mode="MIX"):
        node = self.n("ShaderNodeMix", data_type="RGBA", blend_type=mode)
        self.brancher(self.entree_id(node, "Factor_Float"), f)
        self.brancher(self.entree_id(node, "A_Color"), a)
        self.brancher(self.entree_id(node, "B_Color"), b)
        return self.sortie_id(node, "Result_Color")

    def rampe(self, f, arrets, constante=False):
        node = self.n("ShaderNodeValToRGB")
        r = node.color_ramp
        r.interpolation = "CONSTANT" if constante else "LINEAR"
        while len(r.elements) > 1:
            r.elements.remove(r.elements[-1])
        r.elements[0].position = arrets[0][0]
        r.elements[0].color = (*arrets[0][1], 1)
        for pos, c in arrets[1:]:
            e = r.elements.new(pos)
            e.color = (*c, 1)
        self.brancher(node.inputs["Fac"], f)
        return node.outputs["Color"]

    def gris(self, couleur):
        node = self.n("ShaderNodeRGBToBW")
        self.brancher(node.inputs[0], couleur)
        return node.outputs[0]

    # --- vecteurs ---
    def coords(self):
        if not self._coords:
            tc = self.n("ShaderNodeTexCoord")
            self._coords = tc
        return self._coords

    def objet(self):
        return self.coords().outputs["Object"]

    def normale(self):
        return self.coords().outputs["Normal"]

    def vec(self, op, a, b=(0, 0, 0)):
        node = self.n("ShaderNodeVectorMath", operation=op)
        self.brancher(node.inputs[0], a)
        self.brancher(node.inputs[1], b)
        return node.outputs[0] if op not in ("DOT_PRODUCT", "LENGTH", "DISTANCE") else node.outputs[1]

    def echelle(self, v, s):
        return self.vec("MULTIPLY", v, s if isinstance(s, (tuple, list)) else (s, s, s))

    def separer(self, v):
        node = self.n("ShaderNodeSeparateXYZ")
        self.brancher(node.inputs[0], v)
        return node.outputs[0], node.outputs[1], node.outputs[2]

    def combiner(self, x, y, z=0.0):
        node = self.n("ShaderNodeCombineXYZ")
        self.brancher(node.inputs[0], x)
        self.brancher(node.inputs[1], y)
        self.brancher(node.inputs[2], z)
        return node.outputs[0]

    def accrocher(self, v, pas):
        node = self.n("ShaderNodeVectorMath", operation="SNAP")
        self.brancher(node.inputs[0], v)
        node.inputs[1].default_value = (pas, pas, pas)
        return node.outputs[0]

    # --- textures procédurales ---
    def bruit(self, v, echelle=5.0, detail=4.0, rugosite=0.5, distorsion=0.0):
        node = self.n("ShaderNodeTexNoise")
        self.brancher(node.inputs["Vector"], v)
        node.inputs["Scale"].default_value = echelle
        node.inputs["Detail"].default_value = detail
        node.inputs["Roughness"].default_value = rugosite
        node.inputs["Distortion"].default_value = distorsion
        return node.outputs["Fac"]

    def voronoi(self, v, echelle=5.0, mode="F1", aleatoire=1.0):
        node = self.n("ShaderNodeTexVoronoi", feature=mode)
        self.brancher(node.inputs["Vector"], v)
        node.inputs["Scale"].default_value = echelle
        node.inputs["Randomness"].default_value = aleatoire
        return node.outputs["Distance"], (node.outputs["Color"] if mode != "DISTANCE_TO_EDGE" else None)

    def vague(self, v, echelle=5.0, type_="BANDS", direction="X", distorsion=0.0, detail=2.0, profil="SIN", anneaux="SPHERICAL"):
        node = self.n("ShaderNodeTexWave", wave_type=type_, wave_profile=profil)
        if type_ == "BANDS":
            node.bands_direction = direction
        else:
            node.rings_direction = anneaux
        self.brancher(node.inputs["Vector"], v)
        node.inputs["Scale"].default_value = echelle
        node.inputs["Distortion"].default_value = distorsion
        node.inputs["Detail"].default_value = detail
        return node.outputs["Fac"]

    def triplanaire(self, motif, echelle=1.0):
        """Applique un motif 2D sur les 3 plans et les fond selon l'orientation de la surface
        (pas d'étirement, quelle que soit la forme de l'arme). motif(v) -> liste de nombres."""
        x, y, z = self.separer(self.echelle(self.objet(), echelle))
        nx, ny, nz = self.separer(self.normale())
        poids = [self.m("POWER", self.m("ABSOLUTE", c), 4.0) for c in (nx, ny, nz)]
        somme = self.plus(self.plus(poids[0], poids[1]), poids[2])
        poids = [self.m("DIVIDE", p, somme) for p in poids]
        res = [motif(self.combiner(y, z)), motif(self.combiner(x, z)), motif(self.combiner(x, y))]
        sortie = []
        for k in range(len(res[0])):
            acc = self.fois(res[0][k], poids[0])
            acc = self.m("MULTIPLY_ADD", res[1][k], poids[1], acc)
            acc = self.m("MULTIPLY_ADD", res[2][k], poids[2], acc)
            sortie.append(acc)
        return sortie

    def zone(self):
        node = self.n("ShaderNodeAttribute", attribute_name="zone")
        return node.outputs["Fac"]

    def image(self, img, non_couleur=True):
        node = self.n("ShaderNodeTexImage", image=img)
        if non_couleur:
            img.colorspace_settings.name = "Non-Color"
        return node


# ===========================================================================
#                                  LES SKINS
#  Chaque skin peint les 4 zones du corps : carrosserie, mécanique, poignée, liserés.
#  Une couche = (couleur, métal, rugosité, relief).
# ===========================================================================
def couche(couleur, metal, rugosite, relief=0.0):
    return {"couleur": couleur, "metal": metal, "rugosite": rugosite, "relief": relief}


def metal_brosse(g, couleur, rug=0.32, variation=0.06):
    """Métal brossé : stries fines dans la longueur de l'arme."""
    stries = g.bruit(g.echelle(g.objet(), (90, 3, 90)), 1.0, 6, 0.6)
    grain = g.bruit(g.objet(), 260, 2, 0.5)
    c = g.melange_couleur(g.m("MULTIPLY_ADD", stries, variation * 2, 1 - variation), couleur, (1, 1, 1), "MULTIPLY")
    c = g.melange_couleur(g.fois(stries, variation * 2), c, (0, 0, 0), "MIX")
    rug_ = g.m("MULTIPLY_ADD", stries, 0.12, rug - 0.06)
    return couche(c, 1.0, rug_, g.fois(stries, 0.06))


def granule(g, couleur, rug=0.62, echelle=110):
    """Polymère granuleux des poignées (« stippling »)."""
    d, _ = g.voronoi(g.objet(), echelle, "F1")
    bosse = g.lisse(g.m("SUBTRACT", 1.0, d), 0.25, 0.95)
    c = g.melange_couleur(g.fois(bosse, 0.35), couleur, tuple(min(1, x * 1.8 + 0.01) for x in couleur))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", bosse, -0.12, rug), g.fois(bosse, 0.9))


def anodise(g, couleur, rug=0.36, grain=0.04, metal=0.85):
    n = g.bruit(g.objet(), 140, 3, 0.55)
    taches = g.bruit(g.objet(), 4, 3, 0.5)
    c = g.melange_couleur(g.m("MULTIPLY_ADD", n, grain, g.fois(taches, grain)), couleur, (1, 1, 1), "SCREEN")
    return couche(c, metal, g.m("MULTIPLY_ADD", taches, 0.1, rug - 0.05), g.fois(n, 0.02))


def carbone(g):
    """Tissage carbone sergé 2×2 sous vernis brillant."""
    def motif(v):
        u, w, _ = g.separer(g.echelle(v, 34))
        fu, fw = g.m("FRACT", u), g.m("FRACT", w)
        a, b = g.m("FLOOR", u), g.m("FLOOR", w)
        sel = g.m("LESS_THAN", g.m("FLOORED_MODULO", g.plus(a, b), 4.0), 2.0)
        bosse_h = g.m("SINE", g.fois(fw, math.pi))
        bosse_v = g.m("SINE", g.fois(fu, math.pi))
        bosse = g.melange(sel, bosse_v, bosse_h)
        fibres = g.melange(sel, g.vague(v, 600, "BANDS", "Y", 0, 0), g.vague(v, 600, "BANDS", "X", 0, 0))
        return [bosse, sel, fibres]
    bosse, sel, fibres = g.triplanaire(motif, 1.0)
    clair = g.m("MULTIPLY_ADD", sel, 0.035, 0.022)
    lum = g.fois(clair, g.m("MULTIPLY_ADD", bosse, 0.55, 0.6))
    lum = g.m("MULTIPLY_ADD", fibres, 0.006, lum)
    c = g.melange_couleur(1.0, (0, 0, 0), g.combiner(lum, lum, g.fois(lum, 1.12)))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", sel, 0.06, 0.16), g.fois(bosse, 0.5))


def camo_digital(g, couleurs):
    p = g.objet()
    n1 = g.bruit(g.accrocher(p, 0.045), 2.2, 2, 0.5)
    n2 = g.bruit(g.accrocher(p, 0.0225), 5.0, 1, 0.5)
    v = g.m("MULTIPLY_ADD", n1, 0.72, g.fois(n2, 0.28))
    c = g.rampe(v, [(0.0, couleurs[0]), (0.43, couleurs[1]), (0.52, couleurs[2]), (0.6, couleurs[3]),
                    (0.64, couleurs[4]), (0.72, couleurs[1])], constante=True)
    grain = g.bruit(p, 300, 2, 0.5)
    c = g.melange_couleur(g.fois(grain, 0.08), c, (0, 0, 0))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", grain, 0.1, 0.52), 0.0)


def or_grave(g, couleur=(1.0, 0.58, 0.13)):
    """Or poli gravé de volutes larges et nettes, fond des gravures patiné."""
    def motif(v):
        return [g.vague(v, 1.7, "BANDS", "DIAGONAL", 9.0, 1.0)]
    r = g.triplanaire(motif, 1.0)[0]
    ecart = g.m("ABSOLUTE", g.m("SUBTRACT", r, 0.5))
    gravure = g.m("SUBTRACT", 1.0, g.lisse(ecart, 0.05, 0.13))
    lisere = g.fois(g.lisse(ecart, 0.13, 0.2), g.m("SUBTRACT", 1.0, g.lisse(ecart, 0.22, 0.3)))
    c = g.melange_couleur(g.fois(gravure, 0.8), couleur, tuple(x * 0.16 for x in couleur))
    c = g.melange_couleur(g.fois(lisere, 0.35), c, (1.0, 0.86, 0.5))
    return couche(c, 1.0, g.m("MULTIPLY_ADD", gravure, 0.3, 0.2), g.fois(gravure, -0.6))


def bois_noyer(g):
    p = g.echelle(g.objet(), (5, 1.2, 5))
    veines = g.vague(p, 1.4, "RINGS", distorsion=3.5, detail=3.0, anneaux="Z")
    fibres = g.bruit(g.echelle(g.objet(), (6, 120, 6)), 1.0, 4, 0.6)
    v = g.m("MULTIPLY_ADD", fibres, 0.25, g.fois(veines, 0.75))
    c = g.rampe(v, [(0.0, (0.05, 0.022, 0.008)), (0.45, (0.16, 0.075, 0.03)), (0.75, (0.28, 0.14, 0.055)),
                    (1.0, (0.12, 0.055, 0.02))])
    return couche(c, 0.0, g.m("MULTIPLY_ADD", veines, 0.12, 0.38), g.fois(fibres, 0.25))


def ecailles(g):
    """Écailles de dragon qui se chevauchent : rangées décalées, bord relevé, arête centrale."""
    R = 0.72

    def motif(v):
        u, w, _ = g.separer(g.echelle(v, (10.0, 11.5, 1.0)))
        rang = g.m("FLOOR", w)
        fw = g.m("FRACT", w)

        def disque(k):
            r = g.plus(rang, float(k))
            uu = g.m("MULTIPLY_ADD", g.m("FLOORED_MODULO", r, 2.0), 0.5, u)
            fu = g.m("SUBTRACT", g.m("FRACT", uu), 0.5)
            dv = g.m("SUBTRACT", fw, float(k))
            d = g.m("DIVIDE", g.m("SQRT", g.m("MULTIPLY_ADD", fu, fu, g.fois(dv, dv))), R)
            graine = g.m("MULTIPLY_ADD", r, 57.31, g.m("FLOOR", uu))
            return d, fu, graine
        d0, f0, g0 = disque(0)
        d1, f1, g1 = disque(1)
        dessous = g.m("GREATER_THAN", d0, 1.0)
        d, fu, graine = g.melange(dessous, d0, d1), g.melange(dessous, f0, f1), g.melange(dessous, g0, g1)
        hasard = g.n("ShaderNodeTexWhiteNoise", noise_dimensions="1D")
        g.brancher(hasard.inputs["W"], graine)
        # ombre portée par l'écaille du dessus sur celle du dessous
        ombre = g.fois(dessous, g.m("SUBTRACT", 1.0, g.lisse(d0, 1.0, 1.25)))
        arete = g.m("SUBTRACT", 1.0, g.lisse(g.m("ABSOLUTE", fu), 0.0, 0.07))
        return [d, hasard.outputs["Value"], ombre, arete]
    d, hasard, ombre, arete = g.triplanaire(motif, 1.0)
    bord = g.lisse(d, 0.8, 0.97)
    base = g.melange_couleur(hasard, (0.10, 0.004, 0.003), (0.36, 0.014, 0.008))
    c = g.melange_couleur(g.fois(g.m("SUBTRACT", 1.0, g.lisse(d, 0.0, 0.7)), 0.55), base, (0.02, 0.002, 0.002))
    c = g.melange_couleur(g.fois(bord, 0.6), c, (0.85, 0.2, 0.04))
    c = g.melange_couleur(g.fois(arete, 0.35), c, (0.7, 0.1, 0.03))
    c = g.melange_couleur(g.fois(ombre, 0.92), c, (0.008, 0.001, 0.001))
    relief = g.m("MULTIPLY_ADD", d, 0.9, g.m("MULTIPLY_ADD", arete, 0.25, g.fois(ombre, -0.9)))
    return couche(c, 0.6, g.m("MULTIPLY_ADD", ombre, 0.4, 0.27), relief)


def cuir(g, couleur=(0.03, 0.02, 0.016)):
    grain = g.bruit(g.objet(), 70, 5, 0.6)
    pli, _ = g.voronoi(g.objet(), 22, "DISTANCE_TO_EDGE")
    creux = g.m("SUBTRACT", 1.0, g.lisse(pli, 0.0, 0.04))
    c = g.melange_couleur(g.fois(grain, 0.5), couleur, tuple(x * 2.2 for x in couleur))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", grain, 0.15, 0.55), g.plus(g.fois(grain, 0.5), g.fois(creux, -0.6)))


def martele(g, couleur):
    d, _ = g.voronoi(g.objet(), 34, "F1")
    creux = g.lisse(d, 0.0, 0.6)
    c = g.melange_couleur(g.fois(creux, 0.25), tuple(x * 1.6 for x in couleur), couleur)
    return couche(c, 1.0, g.m("MULTIPLY_ADD", creux, 0.15, 0.3), g.fois(creux, 0.5))


def uni(couleur, metal, rug, relief=0.0):
    return couche(couleur, metal, rug, relief)

# ---------------------------------------------------------------------------
#  SKIN DÉMONIAQUE : acier calciné fendu de lave, os, et un cercle rituel gravé
#  (pentagramme inversé, double anneau de runes, rayons) qui brûle sur les flancs.
# ---------------------------------------------------------------------------
# Où poser les cercles sur chaque arme (coordonnées Roblox : hauteur y, position z, rayon)
# et la rangée de runes le long du canon (hauteur y, de z0 à z1, hauteur des runes).
RITUELS = {
    "Pulsar": {"cercles": [(0.29, -0.32, 0.27), (0.25, 0.84, 0.16)], "runes": (0.47, -0.72, -1.78, 0.055)},
    "Eventail": {"cercles": [(0.29, -0.3, 0.27), (0.24, 0.7, 0.16)], "runes": (0.47, -0.95, -1.9, 0.06)},
    "Comete": {"cercles": [(0.46, -1.45, 0.25), (0.46, 0.72, 0.23)], "runes": (0.26, 0.25, -1.05, 0.06)},
    "Aiguille": {"cercles": [(0.3, -0.45, 0.25), (0.18, 0.84, 0.16)], "runes": (0.53, 0.1, -0.95, 0.055)},
}


def os_grave(g):
    """Os poreux jauni, fissuré, avec des stries."""
    p = g.objet()
    pores, _ = g.voronoi(p, 160, "F1")
    pore = g.m("SUBTRACT", 1.0, g.lisse(pores, 0.0, 0.25))
    fissure, _ = g.voronoi(g.vec("ADD", p, g.echelle(g.combiner(g.bruit(p, 8, 3), g.bruit(p, 9, 3), 0.0), 0.05)), 9, "DISTANCE_TO_EDGE")
    fente = g.m("SUBTRACT", 1.0, g.lisse(fissure, 0.0, 0.012))
    tache = g.bruit(p, 5, 4, 0.6)
    c = g.melange_couleur(tache, (0.33, 0.27, 0.17), (0.17, 0.11, 0.06))
    c = g.melange_couleur(g.fois(pore, 0.5), c, (0.12, 0.08, 0.05))
    c = g.melange_couleur(fente, c, (0.05, 0.02, 0.015))
    return couche(c, 0.0, g.m("MULTIPLY_ADD", pore, 0.15, 0.55),
                  g.plus(g.fois(pore, -0.35), g.fois(fente, -0.8)))


def acier_calcine(g):
    """Acier noirci par le feu, reflets de trempe bleu-violet-bronze, fendu de lave."""
    p = g.objet()
    def motif(v):
        dist = g.vec("ADD", v, g.echelle(g.combiner(g.bruit(v, 6, 4), g.bruit(g.vec("ADD", v, (3.1, 1.7, 0)), 6, 4), 0.0), 0.06))
        bord, _ = g.voronoi(dist, 7, "DISTANCE_TO_EDGE", 0.9)
        fin, _ = g.voronoi(dist, 19, "DISTANCE_TO_EDGE", 1.0)
        return [bord, fin]
    bord, fin = g.triplanaire(motif, 1.0)
    fente = g.m("SUBTRACT", 1.0, g.lisse(bord, 0.0, 0.006))
    fente_fine = g.fois(g.m("SUBTRACT", 1.0, g.lisse(fin, 0.0, 0.003)), g.lisse(g.bruit(p, 3, 2), 0.45, 0.6))
    lave = g.borne(g.plus(fente, g.fois(fente_fine, 0.7)))
    halo = g.m("SUBTRACT", 1.0, g.lisse(bord, 0.0, 0.03))
    trempe = g.bruit(p, 2.5, 3, 0.5, 1.5)
    teinte = g.rampe(trempe, [(0.3, (0.018, 0.012, 0.012)), (0.5, (0.04, 0.012, 0.02)), (0.62, (0.025, 0.02, 0.035)),
                              (0.75, (0.07, 0.03, 0.012)), (0.9, (0.015, 0.01, 0.01))])
    grain = g.bruit(p, 90, 4, 0.6)
    c = g.melange_couleur(g.fois(grain, 0.25), teinte, (0.0, 0.0, 0.0))
    c = g.melange_couleur(g.fois(halo, 0.85), c, (0.22, 0.02, 0.0))
    lave_c = g.rampe(g.bruit(p, 30, 2), [(0.3, (1.0, 0.12, 0.0)), (0.7, (1.0, 0.5, 0.05))])
    c = g.melange_couleur(lave, c, lave_c)
    return couche(c, g.m("MULTIPLY_ADD", lave, -0.75, 0.75), g.m("MULTIPLY_ADD", lave, 0.4, g.m("MULTIPLY_ADD", grain, 0.15, 0.42)),
                  g.plus(g.fois(lave, -0.7), g.fois(grain, 0.12)))


def segment(g, px, py, a, b):
    """Distance du point (px, py) au segment a-b (tout en nœuds « Math »)."""
    bax, bay = b[0] - a[0], b[1] - a[1]
    pax, pay = g.m("SUBTRACT", px, a[0]), g.m("SUBTRACT", py, a[1])
    h = g.borne(g.fois(g.plus(g.fois(pax, bax), g.fois(pay, bay)), 1.0 / (bax * bax + bay * bay + 1e-9)))
    dx = g.m("MULTIPLY_ADD", h, -bax, pax)
    dy = g.m("MULTIPLY_ADD", h, -bay, pay)
    return g.m("SQRT", g.m("MULTIPLY_ADD", dx, dx, g.fois(dy, dy)))


def anneau(g, rayon_pt, r):
    return g.m("ABSOLUTE", g.m("SUBTRACT", rayon_pt, r))


def plus_petit(g, valeurs):
    acc = valeurs[0]
    for v in valeurs[1:]:
        acc = g.m("MINIMUM", acc, v)
    return acc


def rune(g, u, v, graine):
    """Une rune inventée, différente pour chaque case : un trait vertical + des branches
    tirées au hasard. u, v dans [0, 1]. Renvoie une distance (en unités de la case)."""
    bruit = g.n("ShaderNodeTexWhiteNoise", noise_dimensions="1D")
    g.brancher(bruit.inputs["W"], graine)
    r0 = bruit.outputs["Value"]
    r1, r2, r3 = g.separer(bruit.outputs["Color"])
    traits = [
        (None, (0.5, 0.12), (0.5, 0.88)),
        ((r1, 0.45), (0.5, 0.88), (0.2, 0.62)),
        ((r2, 0.4), (0.5, 0.88), (0.8, 0.62)),
        ((r3, 0.5), (0.5, 0.52), (0.8, 0.26)),
        ((r0, 0.55), (0.5, 0.52), (0.2, 0.26)),
        ((r2, -0.35), (0.24, 0.4), (0.76, 0.4)),
        ((r0, -0.3), (0.5, 0.12), (0.8, 0.0)),
    ]
    ds = []
    for cond, a, b in traits:
        d = segment(g, u, v, a, b)
        if cond:
            r, seuil = cond
            actif = g.m("GREATER_THAN", r, seuil) if seuil > 0 else g.m("LESS_THAN", r, -seuil)
            d = g.m("MULTIPLY_ADD", g.m("SUBTRACT", 1.0, actif), 9.0, d)
        ds.append(d)
    # petit œil (anneau) sur certaines runes
    oeil = anneau(g, g.m("SQRT", g.m("MULTIPLY_ADD", g.m("SUBTRACT", u, 0.5), g.m("SUBTRACT", u, 0.5),
                                       g.m("POWER", g.m("SUBTRACT", v, 0.66), 2.0))), 0.13)
    ds.append(g.m("MULTIPLY_ADD", g.m("SUBTRACT", 1.0, g.m("LESS_THAN", r3, 0.28)), 9.0, oeil))
    return plus_petit(g, ds)


def cercle_rituel(g, py, pz, cy, cz, R):
    """Cercle rituel complet centré en (cy, cz) dans le plan du flanc. Renvoie (trait, halo)."""
    dy, dz = g.m("SUBTRACT", py, cy), g.m("SUBTRACT", pz, cz)
    rayon = g.m("SQRT", g.m("MULTIPLY_ADD", dy, dy, g.fois(dz, dz)))
    w = R * 0.022
    d_lignes = [anneau(g, rayon, R), anneau(g, rayon, R * 0.935), anneau(g, rayon, R * 0.75),
                anneau(g, rayon, R * 0.2), anneau(g, rayon, R * 0.06)]
    # pentagramme inversé (pointe en bas), sommets sur l'anneau intérieur
    pts = [(cy + R * 0.75 * math.cos(math.radians(-90 + 72 * k)), cz + R * 0.75 * math.sin(math.radians(-90 + 72 * k))) for k in range(5)]
    for k in range(5):
        d_lignes.append(segment(g, py, pz, pts[k], pts[(k + 2) % 5]))
    # petits cercles aux pointes de l'étoile, dehors
    for k in range(5):
        a = math.radians(-90 + 72 * k)
        c = (cy + R * 1.12 * math.cos(a), cz + R * 1.12 * math.sin(a))
        d = g.m("SQRT", g.m("MULTIPLY_ADD", g.m("SUBTRACT", py, c[0]), g.m("SUBTRACT", py, c[0]),
                             g.m("POWER", g.m("SUBTRACT", pz, c[1]), 2.0)))
        d_lignes.append(anneau(g, d, R * 0.08))
    # rayons entre les petits cercles
    for k in range(5):
        a = math.radians(-90 + 72 * k + 36)
        d_lignes.append(segment(g, py, pz, (cy + R * 1.03 * math.cos(a), cz + R * 1.03 * math.sin(a)),
                                (cy + R * 1.2 * math.cos(a), cz + R * 1.2 * math.sin(a))))
    d = plus_petit(g, d_lignes)
    trait = g.m("SUBTRACT", 1.0, g.lisse(d, w * 0.55, w))
    halo = g.m("SUBTRACT", 1.0, g.lisse(d, w, w * 7))
    # couronne de runes entre les deux anneaux
    angle = g.m("ARCTAN2", dz, dy)
    N = 22
    case = g.fois(g.plus(angle, math.pi), N / (2 * math.pi))
    u = g.m("FRACT", case)
    v = g.fois(g.m("SUBTRACT", rayon, R * 0.765), 1.0 / (R * 0.155))
    d_r = rune(g, u, v, g.plus(g.m("FLOOR", case), round(cy * 37 + cz * 11, 2)))
    dans = g.fois(g.m("GREATER_THAN", v, 0.0), g.m("LESS_THAN", v, 1.0))
    trait_r = g.fois(g.m("SUBTRACT", 1.0, g.lisse(d_r, 0.045, 0.075)), dans)
    halo_r = g.fois(g.m("SUBTRACT", 1.0, g.lisse(d_r, 0.07, 0.3)), dans)
    return g.m("MAXIMUM", trait, trait_r), g.m("MAXIMUM", halo, g.fois(halo_r, 0.7))


def rangee_runes(g, py, pz, y, z0, z1, h):
    """Rangée de runes le long de l'arme (dans le repère Blender : py = -z Roblox, pz = y Roblox)."""
    a, b = sorted((-z0, -z1))
    largeur = h * 0.78
    case = g.fois(g.m("SUBTRACT", py, a), 1.0 / largeur)
    u = g.m("FRACT", case)
    v = g.fois(g.m("SUBTRACT", pz, y - h / 2), 1.0 / h)
    dans = g.fois(g.fois(g.m("GREATER_THAN", v, 0.0), g.m("LESS_THAN", v, 1.0)),
                  g.fois(g.m("GREATER_THAN", py, a), g.m("LESS_THAN", py, b)))
    d = rune(g, u, v, g.plus(g.m("FLOOR", case), 500.0))
    # deux filets au-dessus et au-dessous de la rangée
    filets = g.m("MINIMUM", g.m("ABSOLUTE", g.m("SUBTRACT", v, -0.12)), g.m("ABSOLUTE", g.m("SUBTRACT", v, 1.12)))
    filets_ok = g.fois(g.m("GREATER_THAN", py, a), g.m("LESS_THAN", py, b))
    trait = g.m("MAXIMUM", g.fois(g.m("SUBTRACT", 1.0, g.lisse(d, 0.05, 0.08)), dans),
                g.fois(g.m("SUBTRACT", 1.0, g.lisse(filets, 0.025, 0.045)), filets_ok))
    halo = g.fois(g.m("SUBTRACT", 1.0, g.lisse(d, 0.08, 0.35)), dans)
    return trait, halo


def surcouche_demon(g, arme, sorties):
    """Grave les cercles rituels et les runes, qui brûlent par-dessus tout le reste."""
    rituel = RITUELS.get(arme.nom)
    if not rituel:
        return sorties
    x, py, pz = g.separer(g.objet())
    nx, _, _ = g.separer(g.normale())
    flanc = g.lisse(g.m("ABSOLUTE", nx), 0.45, 0.75)  # seulement sur les côtés
    traits, halos = [], []
    E = ECHELLE
    for (cy, cz, R) in rituel["cercles"]:
        t, h = cercle_rituel(g, py, pz, -cz * E, cy * E, R * E)
        traits.append(t)
        halos.append(h)
    if rituel.get("runes"):
        t, h = rangee_runes(g, py, pz, *[v * E for v in rituel["runes"]])
        traits.append(t)
        halos.append(h)
    trait = g.fois(plus_grand(g, traits), flanc)
    halo = g.fois(plus_grand(g, halos), flanc)
    scintille = g.bruit(g.objet(), 40, 2)
    braise = g.rampe(g.m("MULTIPLY_ADD", scintille, 0.6, g.fois(trait, 0.3)), [(0.2, (1.0, 0.07, 0.0)), (0.6, (1.0, 0.32, 0.02)), (0.9, (1.0, 0.75, 0.3))])
    couleur = g.melange_couleur(g.fois(halo, 0.9), sorties["couleur"], (0.16, 0.0, 0.0))
    couleur = g.melange_couleur(trait, couleur, braise)
    return {
        "couleur": couleur,
        "metal": g.melange(g.borne(g.plus(trait, g.fois(halo, 0.4))), sorties["metal"], 0.0),
        "rugosite": g.melange(trait, sorties["rugosite"], 0.85),
        "relief": g.m("MULTIPLY_ADD", trait, -0.9, sorties["relief"]),
    }


def plus_grand(g, valeurs):
    acc = valeurs[0]
    for v in valeurs[1:]:
        acc = g.m("MAXIMUM", acc, v)
    return acc



SKINS = [
    {
        "id": "Standard", "marquage": (0.85, 0.85, 0.82), "nom": "Usine", "rarete": "Commun", "couleur_rarete": (170, 176, 190),
        "neon": (0, 225, 255), "verre": (120, 220, 255), "usure": 0.55, "salete": 0.55,
        "zones": lambda g: [anodise(g, (0.075, 0.08, 0.09)), metal_brosse(g, (0.05, 0.05, 0.055), 0.45, 0.04),
                            granule(g, (0.018, 0.018, 0.02)), anodise(g, (0.0, 0.32, 0.45), 0.3)],
        "secours": [((62, 66, 76), "Metal"), ((30, 31, 36), "Metal"), ((22, 22, 26), "SmoothPlastic"), ((0, 140, 180), "Metal")],
        "description": "Aluminium anodisé gris acier, poignée granuleuse.",
    },
    {
        "id": "Carbone", "marquage": (1.0, 0.35, 0.03), "nom": "Fibre de carbone", "rarete": "Rare", "couleur_rarete": (60, 150, 255),
        "neon": (255, 120, 20), "verre": (255, 180, 120), "usure": 0.3, "salete": 0.35,
        "zones": lambda g: [carbone(g), metal_brosse(g, (0.55, 0.55, 0.57), 0.28), granule(g, (0.02, 0.02, 0.022)),
                            anodise(g, (0.85, 0.22, 0.01), 0.28)],
        "secours": [((24, 25, 28), "SmoothPlastic"), ((150, 150, 156), "Metal"), ((22, 22, 26), "SmoothPlastic"), ((230, 90, 20), "Metal")],
        "description": "Tissage carbone sous vernis, titane brossé, liserés orange.",
    },
    {
        "id": "Neon", "marquage": (1.0, 0.05, 0.6), "nom": "Néon digital", "rarete": "Épique", "couleur_rarete": (190, 70, 255),
        "neon": (255, 40, 190), "verre": (255, 140, 230), "usure": 0.85, "salete": 0.45,
        "zones": lambda g: [camo_digital(g, [(0.03, 0.03, 0.035), (0.1, 0.1, 0.11), (0.22, 0.22, 0.24),
                                             (0.008, 0.008, 0.01), (0.55, 0.02, 0.3)]),
                            anodise(g, (0.012, 0.012, 0.014), 0.3, 0.02), granule(g, (0.06, 0.06, 0.065)),
                            anodise(g, (0.75, 0.02, 0.45), 0.3)],
        "secours": [((40, 40, 46), "SmoothPlastic"), ((16, 16, 18), "Metal"), ((40, 40, 44), "SmoothPlastic"), ((220, 30, 160), "Metal")],
        "description": "Camouflage urbain pixelisé, peinture écaillée sur les arêtes, touches magenta.",
    },
    {
        "id": "Or", "panneaux": 0.0, "marquage": (0.02, 0.02, 0.02), "nom": "Or royal", "rarete": "Légendaire", "couleur_rarete": (255, 190, 40),
        "neon": (255, 200, 90), "verre": (255, 220, 150), "usure": 0.15, "salete": 0.6,
        "zones": lambda g: [or_grave(g), uni((0.02, 0.02, 0.022), 1.0, 0.12), bois_noyer(g),
                            uni((0.82, 0.83, 0.86), 1.0, 0.1)],
        "secours": [((230, 175, 70), "Foil"), ((18, 18, 20), "Metal"), ((90, 50, 25), "Wood"), ((220, 222, 228), "Foil")],
        "description": "Or poli gravé de rinceaux, chrome noir, crosse en noyer, platine.",
    },
    {
        "id": "Dragon", "panneaux": 0.0, "marquage": (1.0, 0.65, 0.2), "nom": "Dragon", "rarete": "Mythique", "couleur_rarete": (255, 60, 60),
        "neon": (255, 70, 10), "verre": (255, 120, 60), "usure": 0.3, "salete": 0.5,
        "zones": lambda g: [ecailles(g), martele(g, (0.025, 0.022, 0.022)), cuir(g),
                            or_grave(g, (1.0, 0.55, 0.13))],
        "secours": [((120, 12, 8), "Metal"), ((24, 20, 20), "Metal"), ((30, 22, 18), "Fabric"), ((230, 150, 50), "Foil")],
        "description": "Écailles de dragon rouge sang, acier martelé, cuir noir, liserés d'or gravé.",
    },
]


def panneaux_tech(g):
    """Détails gravés dans la texture : lignes de panneaux, rivets aux coins, petits marquages.
    Renvoie (lignes, rivets, marquages), des masques entre 0 et 1."""
    def motif(v):
        w = g.echelle(v, 1.0)
        # grandes cellules, subdivisées au hasard en deux dans un sens ou dans l'autre
        grand = g.echelle(w, 4.2)
        cell = g.vec("FLOOR", grand)
        bruit = g.n("ShaderNodeTexWhiteNoise", noise_dimensions="3D")
        g.brancher(bruit.inputs["Vector"], cell)
        h1, h2, h3 = g.separer(bruit.outputs["Color"])
        u, v_, _ = g.separer(g.vec("FRACTION", grand))
        coupe = g.m("MULTIPLY_ADD", h2, 0.5, 0.25)
        d_bords = plus_petit(g, [u, v_, g.m("SUBTRACT", 1.0, u), g.m("SUBTRACT", 1.0, v_)])
        d_coupe = g.melange(g.m("GREATER_THAN", h1, 0.5), g.m("ABSOLUTE", g.m("SUBTRACT", u, coupe)),
                            g.m("ABSOLUTE", g.m("SUBTRACT", v_, coupe)))
        d_coupe = g.m("MULTIPLY_ADD", g.m("LESS_THAN", h3, 0.35), 9.0, d_coupe)
        d = g.m("MINIMUM", d_bords, d_coupe)
        lignes = g.m("SUBTRACT", 1.0, g.lisse(d, 0.004, 0.011))
        # rivets près des coins
        cu, cv = g.m("SUBTRACT", u, 0.07), g.m("SUBTRACT", v_, 0.07)
        cu2, cv2 = g.m("SUBTRACT", u, 0.93), g.m("SUBTRACT", v_, 0.93)
        coins = plus_petit(g, [g.m("SQRT", g.m("MULTIPLY_ADD", a_, a_, g.fois(b_, b_))) for a_, b_ in
                               ((cu, cv), (cu2, cv), (cu, cv2), (cu2, cv2))])
        rivets = g.fois(g.m("SUBTRACT", 1.0, g.lisse(coins, 0.018, 0.028)), g.m("GREATER_THAN", h2, 0.45))
        # marquages : petites rangées de tirets (comme du texte technique)
        tu = g.m("FRACT", g.fois(u, 22.0))
        dans = g.fois(g.fois(g.m("GREATER_THAN", v_, 0.12), g.m("LESS_THAN", v_, 0.17)),
                      g.fois(g.m("GREATER_THAN", u, 0.12), g.m("LESS_THAN", u, 0.55)))
        tirets = g.fois(g.fois(g.m("GREATER_THAN", tu, 0.25), dans), g.m("GREATER_THAN", h3, 0.6))
        return [lignes, rivets, tirets]
    return g.triplanaire(motif, 1.0)


# Les skins supplémentaires (fichier à part, avec les mêmes outils)
with open(os.path.join(ICI, "skins_plus.py"), encoding="utf-8") as _f:
    exec(compile(_f.read(), "skins_plus.py", "exec"))
with open(os.path.join(ICI, "ornements.py"), encoding="utf-8") as _f:
    exec(compile(_f.read(), "ornements.py", "exec"))
with open(os.path.join(ICI, "infernal.py"), encoding="utf-8") as _f:
    exec(compile(_f.read(), "infernal.py", "exec"))
with open(os.path.join(ICI, "collection.py"), encoding="utf-8") as _f:
    exec(compile(_f.read(), "collection.py", "exec"))
with open(os.path.join(ICI, "collection2.py"), encoding="utf-8") as _f:
    exec(compile(_f.read(), "collection2.py", "exec"))
CUIRE_ORNEMENTS = next((a.split("=")[1] for a in ARGS if a.startswith("--cuire-ornements=")), None)
APERCU_ORNEMENTS = next((a.split("=")[1] for a in ARGS if a.startswith("--ornements=")), None)
PAQUET = next((int(a.split("=")[1]) for a in ARGS if a.startswith("--paquet=")), 1)
TOUS_LES_SKINS = SKINS + SKINS_PLUS
SANS_MATERIAUX = PAQUET != 1 or CUIRE_ORNEMENTS is not None or "--exporter-paquets" in ARGS
if PAQUET != 1:
    SKINS = [s for s in SKINS_PLUS if s["paquet"] == PAQUET]


def materiau_skin(arme, skin, masques):
    """Le matériau procédural complet d'un skin pour une arme. Renvoie (matériau, sorties)."""
    m = bpy.data.materials.new(f"Proc_{arme.nom}_{skin['id']}")
    m.use_nodes = True
    g = Graphe(m)
    couches = skin["zones"](g)
    zone = g.zone()
    masques_zone = [g.m("COMPARE", zone, float(k), 0.5) for k in range(4)]

    def fondre(cle, couleur=False):
        acc = couches[0][cle]
        for k in range(1, 4):
            if couleur:
                acc = g.melange_couleur(masques_zone[k], acc, couches[k][cle])
            else:
                acc = g.melange(masques_zone[k], acc, couches[k][cle])
        return acc

    couleur, metal, rug, relief = fondre("couleur", True), fondre("metal"), fondre("rugosite"), fondre("relief")

    # lignes de panneaux gravées, rivets et marquages (sur la carrosserie et les liserés)
    lignes, rivets, marques = panneaux_tech(g)
    peint_zone = g.plus(masques_zone[0], g.fois(masques_zone[1], 0.6))
    force = skin.get("panneaux", 1.0)
    lignes = g.fois(g.fois(lignes, peint_zone), force)
    rivets = g.fois(g.fois(rivets, peint_zone), force)
    marques = g.fois(g.fois(marques, masques_zone[0]), 1.0 if force > 0.4 else 0.0)
    couleur = g.melange_couleur(g.fois(lignes, 0.55), couleur, (0.008, 0.008, 0.009))
    couleur = g.melange_couleur(g.fois(rivets, 0.5), couleur, (0.6, 0.6, 0.62), "SCREEN")
    couleur = g.melange_couleur(g.fois(marques, 0.7), couleur, skin.get("marquage", (0.75, 0.75, 0.75)))
    metal = g.melange(rivets, metal, 1.0)
    rug = g.melange(g.fois(lignes, 0.6), rug, 0.6)
    relief = g.m("MULTIPLY_ADD", lignes, -0.35, g.m("MULTIPLY_ADD", rivets, 0.45, relief))

    # usure : arêtes (masque cuit) + bruit -> éclats jusqu'au métal nu ; saleté dans les creux
    img = g.image(masques)
    sep = g.n("ShaderNodeSeparateColor")
    g.brancher(sep.inputs[0], img.outputs["Color"])
    creux, arete = sep.outputs[0], sep.outputs[1]
    eclats = g.bruit(g.objet(), 18, 5, 0.65)
    usure = g.lisse(g.m("MULTIPLY_ADD", arete, 1.4 * skin["usure"], g.fois(g.m("SUBTRACT", eclats, 0.5), 0.9)), 0.55, 0.75)
    peint = g.plus(masques_zone[0], masques_zone[3])  # les zones peintes s'écaillent jusqu'au métal
    usure_peinture = g.fois(usure, peint)
    usure_metal = g.fois(g.fois(usure, 0.6), g.m("SUBTRACT", 1.0, peint))
    couleur = g.melange_couleur(usure_peinture, couleur, (0.55, 0.55, 0.57))
    couleur = g.melange_couleur(g.fois(usure_metal, 0.5), couleur, (0.7, 0.7, 0.72), "SCREEN")
    metal = g.melange(usure_peinture, metal, 1.0)
    rug = g.melange(usure_peinture, rug, 0.3)
    relief = g.m("MULTIPLY_ADD", usure_peinture, -0.25, relief)
    salete_tex = g.bruit(g.objet(), 6, 4, 0.6)
    salete = g.fois(g.borne(g.m("SUBTRACT", 1.0, creux)), g.fois(skin["salete"], g.m("MULTIPLY_ADD", salete_tex, 0.8, 0.6)))
    couleur = g.melange_couleur(g.borne(salete), couleur, (0.02, 0.016, 0.012))
    rug = g.borne(g.m("MULTIPLY_ADD", salete, 0.35, rug), 0.04, 1.0)

    if skin.get("surcouche"):
        r = skin["surcouche"](g, arme, {"couleur": couleur, "metal": metal, "rugosite": rug, "relief": relief})
        couleur, metal, rug, relief = r["couleur"], r["metal"], r["rugosite"], r["relief"]

    bump = g.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.45
    bump.inputs["Distance"].default_value = 0.004
    g.brancher(bump.inputs["Height"], relief)
    sorties = {"couleur": couleur, "metal": metal, "rugosite": rug, "normale": bump.outputs["Normal"]}
    return m, g, sorties


# ===========================================================================
#                                  CUISSON
# ===========================================================================
def preparer_cuisson(echantillons):
    sc = scene()
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = echantillons
    sc.render.bake.margin = 8
    sc.render.bake.use_clear = True
    sc.render.bake.use_selected_to_active = False
    sc.render.bake.target = "IMAGE_TEXTURES"


def nouvelle_image(nom, non_couleur):
    img = bpy.data.images.new(nom, TEX, TEX, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color" if non_couleur else "sRGB"
    return img


def cuire(ob, mat, g, sortie, img, type_="EMIT"):
    """Cuit `sortie` (une prise du graphe) dans l'image, sur l'UV de l'objet."""
    nt = mat.node_tree
    for n in [n for n in nt.nodes if n.type in ("OUTPUT_MATERIAL", "EMISSION", "BSDF_PRINCIPLED") and n.get("cuisson")]:
        nt.nodes.remove(n)
    sortie_mat = g.n("ShaderNodeOutputMaterial")
    sortie_mat["cuisson"] = True
    if type_ == "EMIT":
        em = g.n("ShaderNodeEmission")
        em["cuisson"] = True
        g.brancher(em.inputs["Color"], sortie)
        nt.links.new(em.outputs[0], sortie_mat.inputs["Surface"])
    else:
        bsdf = g.n("ShaderNodeBsdfPrincipled")
        bsdf["cuisson"] = True
        nt.links.new(sortie, bsdf.inputs["Normal"])
        nt.links.new(bsdf.outputs[0], sortie_mat.inputs["Surface"])
    cible = g.n("ShaderNodeTexImage", image=img)
    for n in nt.nodes:
        n.select = False
    cible.select = True
    nt.nodes.active = cible
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    if type_ == "EMIT":
        bpy.ops.object.bake(type="EMIT")
    else:
        bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT")
    nt.nodes.remove(cible)


def sauver(img, nom):
    os.makedirs(DOSSIER_TEXTURES, exist_ok=True)
    img.filepath_raw = os.path.join(DOSSIER_TEXTURES, f"{nom}.png")
    img.file_format = "PNG"
    img.save()


def cuire_masques(arme):
    """Masque des creux (R) et des arêtes (G), une fois par arme."""
    ob = arme.objets["Corps"]
    m = bpy.data.materials.new(f"Masques_{arme.nom}")
    m.use_nodes = True
    g = Graphe(m)
    ao = g.n("ShaderNodeAmbientOcclusion", samples=32, only_local=True)
    ao.inputs["Distance"].default_value = 0.07
    ar = g.n("ShaderNodeAmbientOcclusion", samples=32, only_local=True, inside=True)
    ar.inputs["Distance"].default_value = 0.014
    arete = g.lisse(g.m("SUBTRACT", 1.0, ar.outputs["AO"]), 0.05, 0.6)
    comb = g.n("ShaderNodeCombineColor")
    g.brancher(comb.inputs[0], ao.outputs["AO"])
    g.brancher(comb.inputs[1], arete)
    g.brancher(comb.inputs[2], 0.0)
    img = nouvelle_image(f"{arme.nom}_masques", True)
    preparer_cuisson(64)
    cuire(ob, m, g, comb.outputs[0], img)
    sauver(img, f"{arme.nom}_masques")
    return img


def combiner_metal_rugosite(arme, skin, images):
    import numpy as np
    n = TEX * TEX * 4
    m, r = np.empty(n, np.float32), np.empty(n, np.float32)
    images["metal"].pixels.foreach_get(m)
    images["rugosite"].pixels.foreach_get(r)
    out = np.ones(n, np.float32)
    out[0::4] = 0.0
    out[1::4] = r[0::4]
    out[2::4] = m[0::4]
    img = nouvelle_image(f"{arme.nom}_{skin['id']}_metal_rugosite", True)
    img.pixels.foreach_set(out)
    sauver(img, img.name)
    return img


def materiau_final(arme, skin, images):
    """Matériau PBR avec les textures cuites (c'est lui qui part dans le .glb)."""
    m = bpy.data.materials.new(f"{arme.nom}_{skin['id']}")
    m.use_nodes = True
    m.use_backface_culling = True
    nt = m.node_tree
    nt.nodes.clear()
    sortie = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs[0], sortie.inputs["Surface"])
    tc = nt.nodes.new("ShaderNodeTexImage")
    tc.image = images["couleur"]
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    # glTF range métal (B) et rugosité (G) dans une seule image
    tmr = nt.nodes.new("ShaderNodeTexImage")
    tmr.image = images["metal_rugosite"]
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tmr.outputs["Color"], sep.inputs[0])
    nt.links.new(sep.outputs[1], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs[2], bsdf.inputs["Metallic"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = images["normale"]
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def cuire_skins(arme):
    ob = arme.objets["Corps"]
    fichier = os.path.join(DOSSIER_TEXTURES, f"{arme.nom}_masques.png")
    if PAQUET != 1 and os.path.exists(fichier):
        masques = bpy.data.images.load(fichier)
        masques.colorspace_settings.name = "Non-Color"
    else:
        masques = cuire_masques(arme)
    arme.materiaux = {}
    for skin in SKINS:
        mat, g, sorties = materiau_skin(arme, skin, masques)
        images = {}
        for canal, non_couleur in (("couleur", False), ("metal", True), ("rugosite", True)):
            img = nouvelle_image(f"{arme.nom}_{skin['id']}_{canal}", non_couleur)
            preparer_cuisson(8)
            cuire(ob, mat, g, sorties[canal], img)
            sauver(img, img.name)
            images[canal] = img
        img = nouvelle_image(f"{arme.nom}_{skin['id']}_normale", True)
        preparer_cuisson(12)
        cuire(ob, mat, g, sorties["normale"], img, "NORMAL")
        sauver(img, img.name)
        images["normale"] = img
        images["metal_rugosite"] = combiner_metal_rugosite(arme, skin, images)
        arme.materiaux[skin["id"]] = materiau_final(arme, skin, images)
        print(f"    skin {skin['id']} cuit")


# ===========================================================================
#                          EXPORT .glb + MANIFESTE
# ===========================================================================
def porteur_skin(arme, skin, x):
    """Petit carré qui « porte » la texture d'un skin : dans Roblox, on recopie son
    SurfaceAppearance sur le corps de l'arme quand on choisit ce skin."""
    bm = bmesh.new()
    vs = [bm.verts.new(c) for c in ((-0.1, 0, -0.1), (0.1, 0, -0.1), (0.1, 0, 0.1), (-0.1, 0, 0.1))]
    f = bm.faces.new(vs)
    uv = bm.loops.layers.uv.new("UVMap")
    for loop, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop[uv].uv = c
    ob = objet_depuis_bmesh(f"Skin_{arme.nom}_{skin['id']}", bm)
    ob.name = ob.data.name = f"Skin_{arme.nom}_{skin['id']}"
    ob.location = (x, 0, -3)
    ob.data.materials.append(arme.materiaux[skin["id"]])
    return ob


def boite_roblox(ob):
    """Boîte englobante d'un objet (coordonnées Blender) exprimée en coordonnées Roblox."""
    pts = [Vector((v.co.x, v.co.z, -v.co.y)) for v in ob.data.vertices]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return (mn + mx) / 2, mx - mn


def decouper(ob, nom_arme, piece, mobiles=None):
    """Découpe une pièce trop lourde en morceaux de moins de MAX_TRI_PIECE triangles
    (par blocs entiers, pour ne pas couper une forme en deux). Les UV restent les mêmes :
    tous les morceaux partagent les mêmes textures."""
    me = ob.data
    tris = [len(p.vertices) - 2 for p in me.polygons]
    blocs = [d.value for d in me.attributes["bloc"].data] if "bloc" in me.attributes else [0] * len(tris)
    par_bloc = {}
    for b, t in zip(blocs, tris):
        par_bloc[b] = par_bloc.get(b, 0) + t
    mobiles = mobiles or {}
    groupes, courant, total = [], [], 0
    for b in sorted(par_bloc):
        if b in mobiles:
            continue
        if courant and total + par_bloc[b] > MAX_TRI_PIECE:
            groupes.append(set(courant))
            courant, total = [], 0
        courant.append(b)
        total += par_bloc[b]
    if courant:
        groupes.append(set(courant))
    noms = [piece if k == 0 else f"{piece}{k + 1}" for k in range(len(groupes))]
    for mobile in sorted(set(mobiles.values())):  # chargeur, pompe… : une pièce à part, pour l'animer
        blocs_mobiles = {b for b in par_bloc if mobiles.get(b) == mobile}
        if blocs_mobiles:
            groupes.append(blocs_mobiles)
            noms.append(piece + mobile)
    morceaux = []
    for nom, groupe in zip(noms, groupes):
        bm = bmesh.new()
        bm.from_mesh(me)
        couche = bm.faces.layers.int.get("bloc")
        if couche is not None:
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[couche] not in groupe], context="FACES")
        nouveau = bpy.data.meshes.new(f"{nom_arme}_{nom}")
        bm.to_mesh(nouveau)
        bm.free()
        for m in me.materials:
            nouveau.materials.append(m)
        o = lier(bpy.data.objects.new(f"{nom_arme}_{nom}", nouveau))
        morceaux.append((nom, o))
    return morceaux


def type_piece(nom):
    for t in ("Corps", "Lumieres", "Verre"):
        if nom.startswith(t):
            return t
    return "Corps"


def exporter_glb():
    os.makedirs(DOSSIER_EXPORT, exist_ok=True)
    a_exporter = []
    temporaires = []
    ml = materiau_simple("Lumiere", (1.0, 1.0, 1.0), emission=4)
    mv = materiau_simple("Verre", (0.6, 0.85, 1.0), transmission=0.8)
    for i, arme in enumerate(ARMES.values()):
        arme.boites = {}
        for piece, ob in list(arme.objets.items()):
            if not ob:
                continue
            ob.data.materials.clear()
            ob.data.materials.append({"Corps": arme.materiaux["Standard"], "Lumieres": ml, "Verre": mv}[piece])
            ob.name = f"_{ob.name}"
            for nom, morceau in decouper(ob, arme.nom, piece, arme.groupe_des_blocs):
                arme.boites[nom] = boite_roblox(morceau)
                morceau.location = (i * 4.0, 0, 0)
                a_exporter.append(morceau)
                temporaires.append(morceau)
            ob.name = ob.name[1:]
        for k, skin in enumerate(SKINS[1:]):
            a_exporter.append(porteur_skin(arme, skin, i * 4.0 + k * 0.4))
    bpy.ops.object.select_all(action="DESELECT")
    for ob in a_exporter:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = a_exporter[0]
    options = dict(filepath=os.path.join(DOSSIER_EXPORT, "VelociteArmes.glb"), export_format="GLB",
                   use_selection=True, export_apply=True, export_yup=True, export_texcoords=True,
                   export_normals=True, export_materials="EXPORT", export_image_format="JPEG",
                   export_jpeg_quality=92)
    try:
        bpy.ops.export_scene.gltf(**options)
    except TypeError:
        options.pop("export_jpeg_quality")
        bpy.ops.export_scene.gltf(**options)
    for ob in temporaires:
        supprimer(ob)
    taille = os.path.getsize(os.path.join(DOSSIER_EXPORT, "VelociteArmes.glb")) / 1e6
    print(f"  export/VelociteArmes.glb : {taille:.1f} Mo")


def f_(x):
    return f"{x:.4f}".rstrip("0").rstrip(".") if abs(x) > 1e-9 else "0"


def vec_luau(v):
    return f"Vector3.new({f_(v[0])}, {f_(v[1])}, {f_(v[2])})"


def c3(c):
    return f"Color3.fromRGB({c[0]}, {c[1]}, {c[2]})"


# Boîtes (centre, taille) de la première version de VelociteArmes.glb, encore importée chez certains :
# le jeu les reconnaît (pas de chargeur ni de pompe séparés).
ANCIENNES_BOITES = {
    'Pulsar': {'Corps': ((0.0674, 0.133, -0.6705), (0.4944, 1.4764, 3.9831)), 'Corps2': ((0.0, 0.0659, -0.6985), (0.3685, 1.1552, 3.751)), 'Lumieres': ((0.0536, 0.2205, -0.6111), (0.4296, 1.1011, 2.6235)), 'Verre': ((0.0616, 0.5495, -0.8349), (0.451, 0.5731, 2.0966))},
    'Eventail': {'Corps': ((-0.0096, 0.2494, -0.5879), (0.5088, 1.2635, 3.8181)), 'Lumieres': ((-0.0355, 0.4717, -0.9064), (0.4703, 0.6209, 3.0602)), 'Verre': ((0.0737, 0.6083, -0.0963), (0.2574, 0.4664, 0.4763))},
    'Comete': {'Corps': ((0.0, 0.462, -0.539), (0.902, 1.4469, 3.85)), 'Corps2': ((0.0, 0.506, -0.572), (0.6138, 0.6138, 2.0592)), 'Lumieres': ((-0.0327, 0.7157, -0.7519), (0.7728, 0.9738, 2.8413)), 'Verre': ((0.1441, 0.8129, -0.44), (0.4246, 0.5566, 0.2398))},
    'Aiguille': {'Corps': ((0.0335, 0.2488, -0.8772), (0.483, 1.2844, 4.6607)), 'Corps2': ((0.0165, 0.2472, -0.263), (0.3245, 0.3128, 1.6301)), 'Lumieres': ((-0.0248, 0.5222, -1.4939), (0.3608, 0.6628, 3.4003)), 'Verre': ((0.0341, 0.5621, -0.3382), (0.2486, 0.605, 1.2705))},
}


def ecrire_manifeste():
    L = [
        "--!strict",
        "-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par blender/generer_armes.py — ne pas modifier à la main.",
        "-- Les armes détaillées : tailles des meshes, points d'accroche, skins et formes de secours.",
        "",
        "export type Piece = { nom: string, taille: Vector3, centre: Vector3 }",
        "export type Secours = { forme: string, taille: Vector3, cf: CFrame, zone: number }",
        "export type Arme = {",
        "\taffichage: string,",
        "\tpieces: { [string]: Piece },",
        "\tanciennes: { [string]: Piece }, -- boîtes de la première version du .glb (sans pièces mobiles)",
        "\tpoints: { [string]: Vector3 },",
        "\tsecours: { Secours },",
        "\ttriangles: number,",
        "}",
        "export type Skin = {",
        "\tid: string,",
        "\tnom: string,",
        "\trarete: string,",
        "\tcouleurRarete: Color3,",
        "\tneon: Color3,",
        "\tverre: Color3,",
        "\tdescription: string,",
        "\tpaquet: number, -- 1 = VelociteArmes.glb, sinon VelociteSkins<n>.glb",
        "\tsecours: { { couleur: Color3, materiau: string } },",
        "}",
        "",
        "local armes: { [string]: Arme } = {",
    ]
    for arme in ARMES.values():
        L.append(f"\t{arme.nom} = {{")
        L.append(f'\t\taffichage = "{arme.affichage}",')
        L.append(f"\t\ttriangles = {arme.infos.get('Corps', 0) + arme.infos.get('Lumieres', 0) + arme.infos.get('Verre', 0)},")
        L.append("\t\tpieces = {")
        for piece, (centre, taille) in arme.boites.items():
            L.append(f'\t\t\t{piece} = {{ nom = "{arme.nom}_{piece}", taille = {vec_luau(taille)}, centre = {vec_luau(centre)} }},')
        L.append("\t\t},")
        L.append("\t\tanciennes = {")
        for piece, (centre, taille) in ANCIENNES_BOITES.get(arme.nom, {}).items():
            L.append(f'\t\t\t{piece} = {{ nom = "{arme.nom}_{piece}", taille = {vec_luau(taille)}, centre = {vec_luau(centre)} }},')
        L.append("\t\t},")
        L.append("\t\tpoints = {")
        for nom, p in arme.points.items():
            L.append(f"\t\t\t{nom} = {vec_luau(p)},")
        L.append("\t\t},")
        L.append("\t\tsecours = {")
        for forme, taille, pos, rot, zone in arme.secours:
            angles = ", ".join(f"math.rad({f_(r)})" for r in rot)
            L.append(f'\t\t\t{{ forme = "{forme}", taille = {vec_luau(taille)}, '
                     f"cf = CFrame.new({f_(pos[0])}, {f_(pos[1])}, {f_(pos[2])}) * CFrame.Angles({angles}), zone = {zone} }},")
        L.append("\t\t},")
        L.append("\t},")
    L.append("}")
    L.append("")
    L.append("local skins: { Skin } = {")
    for s in TOUS_LES_SKINS:
        sec = ", ".join(f'{{ couleur = {c3(c)}, materiau = "{mat}" }}' for c, mat in s["secours"])
        L.append(f'\t{{ id = "{s["id"]}", nom = "{s["nom"]}", rarete = "{s["rarete"]}", couleurRarete = {c3(s["couleur_rarete"])}, '
                 f'neon = {c3(s["neon"])}, verre = {c3(s["verre"])},')
        L.append(f'\t\tdescription = "{s["description"]}", paquet = {s.get("paquet", 1)},')
        L.append(f"\t\tsecours = {{ {sec} }} }},")
    L.append("}")
    L += ["", "return {", "\tarmes = armes,", "\tskins = skins,", "\tordre = { \"Pulsar\", \"Eventail\", \"Comete\", \"Aiguille\" },", "}", ""]
    with open(FICHIER_MANIFESTE, "w", encoding="utf-8") as fh:
        fh.write("\n".join(L))


# ===========================================================================
#                               APERÇUS
# ===========================================================================
def planche(chemins, colonnes, sortie):
    """Assemble plusieurs rendus en une seule image (planche contact)."""
    import numpy as np
    imgs = [bpy.data.images.load(c) for c in chemins]
    w, h = imgs[0].size
    lignes = (len(imgs) + colonnes - 1) // colonnes
    grand = np.zeros((lignes * h, colonnes * w, 4), dtype=np.float32)
    for k, im in enumerate(imgs):
        px = np.empty(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(px)
        px = px.reshape(h, w, 4)
        r, c = lignes - 1 - k // colonnes, k % colonnes
        grand[r * h:(r + 1) * h, c * w:(c + 1) * w] = px
    out = bpy.data.images.new("planche", colonnes * w, lignes * h, alpha=True)
    out.pixels.foreach_set(grand.ravel())
    out.filepath_raw = sortie
    out.file_format = "PNG"
    out.save()


def apercus():
    preparer_rendu(40)
    ml = bpy.data.materials.get("Lumiere")
    mv = bpy.data.materials.get("Verre")
    chemins = []
    for arme in ARMES.values():
        corps = arme.objets["Corps"]
        for skin in SKINS:
            corps.data.materials.clear()
            corps.data.materials.append(arme.materiaux[skin["id"]])
            neon = tuple((c / 255) ** 2.2 for c in skin["neon"])
            ml_skin = materiau_simple(f"Lum_{skin['id']}", neon, emission=14)
            if arme.objets.get("Lumieres"):
                arme.objets["Lumieres"].data.materials.clear()
                arme.objets["Lumieres"].data.materials.append(ml_skin)
            if arme.objets.get("Verre"):
                arme.objets["Verre"].data.materials.clear()
                arme.objets["Verre"].data.materials.append(mv)
            chemin = os.path.join(DOSSIER_APERCUS, f"{arme.nom}_{skin['id']}.png")
            vue_arme(arme, chemin, 760, 380)
            chemins.append(chemin)
    planche(chemins, len(SKINS), os.path.join(DOSSIER_APERCUS, "Planche_skins.png" if PAQUET == 1 else f"Planche_skins{PAQUET}.png"))
    # gros plans pour voir les détails
    preparer_rendu(64)
    for nom_arme, skin_id in (("Pulsar", "Infernal"), ("Eventail", "Infernal"), ("Comete", "Infernal"), ("Aiguille", "Infernal"),
                              ("Pulsar", "Or"), ("Aiguille", "Dragon"), ("Eventail", "Carbone"), ("Comete", "Neon"),
                              ("Pulsar", "Celeste"), ("Pulsar", "Sakura"), ("Pulsar", "Abysses"), ("Eventail", "Vapeur"), ("Aiguille", "Cosmos"),
                              ("Pulsar", "Toxique"), ("Eventail", "Graffiti"), ("Aiguille", "Givre"), ("Pulsar", "Circuit")):
        if nom_arme not in ARMES or not any(s["id"] == skin_id for s in SKINS):
            continue
        arme = ARMES[nom_arme]
        skin = next(s for s in SKINS if s["id"] == skin_id)
        arme.objets["Corps"].data.materials.clear()
        arme.objets["Corps"].data.materials.append(arme.materiaux[skin_id])
        if arme.objets.get("Lumieres"):
            arme.objets["Lumieres"].data.materials.clear()
            arme.objets["Lumieres"].data.materials.append(materiau_simple("L", tuple((c / 255) ** 2.2 for c in skin["neon"]), emission=14))
        vue_arme(arme, os.path.join(DOSSIER_APERCUS, f"Detail_{nom_arme}_{skin_id}.png"), 1600, 800, "autre")
        if skin_id == "Infernal":
            vue_arme(arme, os.path.join(DOSSIER_APERCUS, f"Detail_{nom_arme}_{skin_id}_cote.png"), 1600, 700, "cote")


# ===========================================================================
#                                 PRINCIPAL
# ===========================================================================
def construire_armes():
    for fabrique in (pulsar, eventail, comete, aiguille):
        fabrique()
    for arme in ARMES.values():
        DETAILS[arme.nom](arme)
        # tout grossir (meshes, points, formes de secours)
        S = Matrix.Scale(ECHELLE, 4)
        for objets in arme.composants.values():
            for ob in objets:
                ob.data.transform(S)
        arme.points = {k: v * ECHELLE for k, v in arme.points.items()}
        arme.secours = [(f, t * ECHELLE, p * ECHELLE, r, z) for (f, t, p, r, z) in arme.secours]
    for arme in ARMES.values():
        arme.boites = {}
        for piece in ("Corps", "Lumieres", "Verre"):
            ob = finir_piece(arme, piece)
            if ob:
                ob.data.transform(P4)  # coordonnées Roblox -> Blender
        print(f"  {arme.nom:9s} : " + ", ".join(f"{k} {v} triangles" for k, v in arme.infos.items()))


def recharger_cuisson():
    """Reprend les meshes et matériaux du dernier rendu complet (VelociteArmes.blend + textures_armes)."""
    with bpy.data.libraries.load(os.path.join(DOSSIER_EXPORT, "VelociteArmes.blend")) as (source, cible):
        cible.objects = [n for n in source.objects if not n.startswith("Skin_")]
        cible.materials = [] if SANS_MATERIAUX else [f"{arme.nom}_{s['id']}" for arme in ARMES.values() for s in SKINS]
    charges = list(cible.objects)
    materiaux = {m.name.split(".")[0]: m for m in cible.materials}
    for arme in ARMES.values():
        for piece, ob in list(arme.objets.items()):
            if not ob:
                continue
            nouveau = next(o for o in charges if o.name.split(".")[0] == f"{arme.nom}_{piece}")
            nb = {len(set(d.value for d in o.data.attributes["bloc"].data)) for o in (ob, nouveau)}
            assert len(nb) == 1, f"{arme.nom}_{piece} a changé de forme : il faut tout recuire"
            supprimer(ob)
            lier(nouveau)
            arme.objets[piece] = nouveau
        arme.materiaux = {} if SANS_MATERIAUX else {s["id"]: materiaux[f"{arme.nom}_{s['id']}"] for s in SKINS}


def apercu_ornements(demandes):
    """Vérifie les sculptures : « --ornements=Pulsar:Demon,Eventail:Givre » (sans cuisson, matière simple)."""
    preparer_rendu(20 if len(demandes) < 2 else 8)
    mz = materiau_simple("Gris", (0.05, 0.05, 0.055))
    for demande in demandes:
        nom, sid = demande.split(":")
        arme = ARMES[nom]
        skin = next(s for s in TOUS_LES_SKINS if s["id"] == sid)
        for o in arme.objets.values():
            if o:
                o.data.materials.clear()
                o.data.materials.append(mz)
        obs = fabriquer_ornement(nom, sid)
        fond, arete, _creux, _met, _rug = ORNEMENTS[sid][1]
        mo = materiau_simple("Orne", tuple(0.5 * a_ + 0.5 * b_ for a_, b_ in zip(fond, arete)))
        mo.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.45
        ml = materiau_simple("Lum", tuple((c / 255) ** 2.2 for c in skin["neon"]), emission=8)
        obs["Orne"].data.materials.clear(); obs["Orne"].data.materials.append(mo)
        if "OrneLum" in obs:
            obs["OrneLum"].data.materials.clear(); obs["OrneLum"].data.materials.append(ml)
        if "OrneVerre" in obs:
            obs["OrneVerre"].data.materials.clear(); obs["OrneVerre"].data.materials.append(materiau_glace(skin))
        if sid in COULEURS_COLLECTION:  # les quatre matières, en couleurs simples
            obs["Orne"].data.materials.clear()
            for k, (sombre, clair, _a, met, rug) in enumerate(COULEURS_COLLECTION[sid]):
                mk = materiau_simple(f"Mat{k}", tuple((a_ + b_) / 2 for a_, b_ in zip(sombre, clair)))
                mk.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = met
                mk.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = max(0.25, rug)
                obs["Orne"].data.materials.append(mk)
            for p_, d_ in zip(obs["Orne"].data.polygons, obs["Orne"].data.attributes["mat"].data):
                p_.material_index = d_.value
        print(f"  {demande} : " + ", ".join(f"{k} {len(o.data.polygons)}" for k, o in obs.items()), flush=True)
        avant = dict(arme.objets)
        arme.objets.update(obs)
        for vue, larg in ((("cote", 1100),) if len(demandes) > 1 else (("cote", 1400), ("autre", 1400))):
            vue_arme(arme, os.path.join(DOSSIER_APERCUS, f"forme_orne_{nom}_{sid}_{vue}.png"), larg, larg * 31 // 70, vue)
        arme.objets = avant
        for o in obs.values():
            supprimer(o)


def paquet_de_skins():
    """Cuit et exporte un paquet de skins supplémentaires : seulement les textures (portées par
    des petits carrés), les armes elles-mêmes sont dans VelociteArmes.glb."""
    recharger_cuisson()
    if TEST:
        for nom in [n for n in ARMES if n != "Pulsar"]:
            del ARMES[nom]
    if SKIN_TEST:
        SKINS[:] = [s for s in SKINS if s["id"] in SKIN_TEST.split(",")]
    for nom in [n for n in ARMES if SEULE_ARME and n != SEULE_ARME]:  # « --arme=Pulsar » : quatre cuissons en même temps
        del ARMES[nom]
    for arme in ARMES.values():
        print(f"  {arme.nom}", flush=True)
        cuire_skins(arme)
    if "--cuire-seulement" in ARGS:
        print("OK")
        return
    porteurs = [porteur_skin(arme, skin, i * 4.0 + k * 0.4) for i, arme in enumerate(ARMES.values()) for k, skin in enumerate(SKINS)]
    bpy.ops.object.select_all(action="DESELECT")
    for ob in porteurs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = porteurs[0]
    if not TEST:
        chemin = os.path.join(DOSSIER_EXPORT, f"VelociteSkins{PAQUET}.glb")
        bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                                  export_image_format="JPEG", export_jpeg_quality=92)
        print(f"  {chemin} : {os.path.getsize(chemin) / 1e6:.1f} Mo")
    for ob in porteurs:
        supprimer(ob)
    if not SANS_RENDU:
        materiau_simple("Verre", (0.6, 0.85, 1.0), transmission=0.8)
        apercus()
    print("OK")

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(DOSSIER_APERCUS, exist_ok=True)
    print("Modélisation des armes…")
    construire_armes()
    if MODELES_SEULS:
        preparer_rendu(24)
        mz = materiau_zones()
        ml = materiau_simple("Lumiere", (0.0, 0.85, 1.0), emission=12)
        mv = materiau_simple("Verre", (0.6, 0.9, 1.0), transmission=0.9)
        for arme in ARMES.values():
            for piece, ob in arme.objets.items():
                if ob:
                    ob.data.materials.clear()
                    ob.data.materials.append({"Corps": mz, "Lumieres": ml, "Verre": mv}[piece])
            vue_arme(arme, os.path.join(DOSSIER_APERCUS, f"forme_{arme.nom}.png"), 1200, 560)
            vue_arme(arme, os.path.join(DOSSIER_APERCUS, f"forme_{arme.nom}_cote.png"), 1200, 560, "autre")
        return
    if APERCU_ORNEMENTS:
        apercu_ornements(APERCU_ORNEMENTS.split(","))
        return
    if CUIRE_ORNEMENTS:
        cuire_ornements(CUIRE_ORNEMENTS.split(","))
        print("OK")
        return
    if "--exporter-paquets" in ARGS:
        exporter_paquets(tuple(int(n) for n in next((a.split("=")[1] for a in ARGS if a.startswith("--numeros=")), "2,3,4,5,6,7").split(",")))
        print("OK")
        return
    if PAQUET != 1:
        paquet_de_skins()
        return
    if SANS_CUISSON:
        recharger_cuisson()
        exporter_glb()
        ecrire_manifeste()
        print("OK")
        return
    print("Dépliage UV et cuisson des skins…")
    if TEST:
        for nom in [n for n in ARMES if n != "Pulsar"]:
            del ARMES[nom]
    if SKIN_TEST:
        SKINS[:] = [s for s in SKINS if s["id"] in ["Standard"] + SKIN_TEST.split(",")]
    for arme in ARMES.values():
        deplier_uv(arme.objets["Corps"])
        print(f"  {arme.nom}")
        cuire_skins(arme)
    print("Export…")
    exporter_glb()
    ecrire_manifeste()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DOSSIER_EXPORT, "VelociteArmes.blend"))
    if not SANS_RENDU:
        print("Aperçus…")
        apercus()
    print("OK")


main()
