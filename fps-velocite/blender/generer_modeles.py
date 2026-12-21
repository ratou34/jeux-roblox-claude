"""
VÉLOCITÉ — générateur de tous les modèles 3D du jeu (Blender 4.2+ / 5.x)

Ce script fabrique, uniquement avec du code Blender :
  - les 4 armes, la roquette et les bras du joueur (vue à la première personne) ;
  - tous les modules de l'arène (dalles, murs, piliers, rampes, blocs, caisses…) ;
  - les objets de jeu (trampolines, points de grappin, soins, zones d'apparition) ;
  - la disposition complète de l'arène.

Il exporte ensuite :
  - export/VelociteModeles.fbx (+ .obj) : tous les meshes, à importer dans Roblox Studio ;
  - export/VelociteModeles.blend         : la scène Blender (catalogue + arène) ;
  - ../src/shared/Modeles3D.luau         : le « manifeste » lu par le jeu (tailles, couleurs,
    matériaux, points d'accroche, formes de secours et disposition de l'arène) ;
  - apercus/*.png                        : des rendus de chaque modèle et de l'arène.

Lancer :
    blender --background --python generer_modeles.py
    blender --background --python generer_modeles.py -- --sans-rendu   (plus rapide)

Convention : tout est écrit en coordonnées ROBLOX (1 unité = 1 stud, Y vers le haut,
l'avant est -Z) puis converti en coordonnées Blender (Z vers le haut, l'avant est +Y).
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
DOSSIER_APERCUS = os.path.join(ICI, "apercus")
FICHIER_MANIFESTE = os.path.join(RACINE, "src", "shared", "Modeles3D.luau")

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SANS_RENDU = "--sans-rendu" in ARGS
ARENE_SEULE = "--arene-seule" in ARGS  # ne refait que les deux vues de l'arène

# Roblox (x, y, z) -> Blender (x, -z, y)
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
P4 = P.to_4x4()


def rot_roblox(rx=0.0, ry=0.0, rz=0.0):
    """Même ordre que CFrame.Angles(rx, ry, rz) de Roblox (en degrés)."""
    return (
        Matrix.Rotation(math.radians(rx), 3, "X")
        @ Matrix.Rotation(math.radians(ry), 3, "Y")
        @ Matrix.Rotation(math.radians(rz), 3, "Z")
    )


def v3(t):
    return Vector((float(t[0]), float(t[1]), float(t[2])))


# ---------------------------------------------------------------------------
# Palette : couleur (0-255) + matériau Roblox
# ---------------------------------------------------------------------------
COULEURS = {
    "Blanc": ((226, 230, 238), "SmoothPlastic"),
    "Sombre": ((34, 37, 46), "Metal"),
    "Acier": ((112, 118, 134), "Metal"),
    "Gant": ((26, 27, 32), "SmoothPlastic"),
    "Manche": ((44, 52, 70), "Fabric"),
    "Orange": ((236, 112, 32), "SmoothPlastic"),
    "Beton": ((58, 62, 76), "Concrete"),
    "BetonClair": ((84, 90, 108), "Concrete"),
    "MetalArene": ((46, 51, 64), "Metal"),
    "Panneau": ((70, 77, 96), "SmoothPlastic"),
    "Caisse": ((214, 218, 226), "SmoothPlastic"),
    "NeonCyan": ((0, 225, 255), "Neon"),
    "NeonMagenta": ((255, 40, 170), "Neon"),
    "NeonOrange": ((255, 150, 20), "Neon"),
    "NeonVert": ((70, 255, 130), "Neon"),
    "NeonJaune": ((255, 220, 40), "Neon"),
}

ASSETS = {}  # nom -> Asset (ordre d'insertion conservé)


class Piece:
    """Un objet exporté (= une MeshPart dans Roblox) : une seule couleur, un seul matériau."""

    def __init__(self, asset, suffixe, couleur):
        self.asset = asset
        self.nom = f"{asset.nom}_{suffixe}"
        self.couleur, self.materiau = COULEURS[couleur]
        self.cle_couleur = couleur
        self.bm = bmesh.new()
        self.bm.verts.layers.int.new("fait")  # créée tout de suite : en créer une plus tard invalide les sommets
        self.primitives = []  # formes de secours / collisions (en studs, repère de l'asset)
        self.mesh = None
        self.taille = None
        self.centre = None

    # -- outils internes ----------------------------------------------------
    def _placer(self, verts, pos, rot):
        """Place des sommets (repère local -> repère de l'asset) et les marque comme placés."""
        m = rot_roblox(*rot)
        p = v3(pos)
        couche = self._couche()
        for v in verts:
            v.co = m @ v.co + p
            v[couche] = 1

    def _couche(self):
        return self.bm.verts.layers.int["fait"]

    def _non_places(self):
        couche = self._couche()
        return [v for v in self.bm.verts if v[couche] == 0]

    def _biseauter(self, verts, biseau, segments=2, filtre=None):
        if biseau <= 0:
            return
        ens = set(verts)
        aretes = [e for e in self.bm.edges if e.verts[0] in ens and e.verts[1] in ens]
        if filtre:
            aretes = [e for e in aretes if filtre(e)]
        bmesh.ops.bevel(
            self.bm, geom=list(ens) + aretes, offset=biseau, offset_type="OFFSET",
            segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True,
        )

    def _prim(self, forme, taille, pos, rot, collision):
        self.primitives.append({
            "forme": forme, "taille": v3(taille), "pos": v3(pos),
            "rot": rot_roblox(*rot), "collision": collision,
        })

    # -- primitives ---------------------------------------------------------
    def boite(self, taille, pos, rot=(0, 0, 0), biseau=0.0, collision=True, secours=True):
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = res["verts"]
        t = v3(taille)
        for v in verts:
            v.co = Vector((v.co.x * t.x, v.co.y * t.y, v.co.z * t.z))
        self._biseauter(verts, min(biseau, min(t) * 0.45))
        self._placer(self._non_places(), pos, rot)
        if secours:
            self._prim("Bloc", taille, pos, rot, collision)
        return self

    def cylindre(self, rayon, longueur, pos, rot=(0, 0, 0), segments=20, biseau=0.0,
                 collision=True, secours=True):
        """Axe du cylindre = X local (comme une Part « Cylinder » de Roblox)."""
        res = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segments,
            radius1=rayon, radius2=rayon, depth=longueur,
        )
        verts = res["verts"]
        for v in verts:  # axe Z -> axe X
            x, y, z = v.co
            v.co = Vector((z, x, y))
        # on ne biseaute que le bord des deux disques (arêtes à X constant)
        self._biseauter(verts, min(biseau, rayon * 0.4, longueur * 0.4), segments=1,
                        filtre=lambda e: abs(e.verts[0].co.x - e.verts[1].co.x) < 1e-6)
        self._placer(self._non_places(), pos, rot)
        if secours:
            self._prim("Cylindre", (longueur, rayon * 2, rayon * 2), pos, rot, collision)
        return self

    def sphere(self, taille, pos, rot=(0, 0, 0), collision=True, secours=True):
        res = bmesh.ops.create_uvsphere(self.bm, u_segments=20, v_segments=12, radius=0.5)
        t = v3(taille)
        verts = res["verts"]
        for v in verts:
            v.co = Vector((v.co.x * t.x, v.co.y * t.y, v.co.z * t.z))
        self._placer(verts, pos, rot)
        if secours:
            self._prim("Boule", taille, pos, rot, collision)
        return self

    def coin(self, taille, pos, rot=(0, 0, 0), collision=True):
        """Comme une WedgePart Roblox : bord haut à l'arrière (+Z), pente vers l'avant (-Z)."""
        x, y, z = (c / 2 for c in v3(taille))
        coords = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (-x, y, z), (x, y, z)]
        vs = [self.bm.verts.new(c) for c in coords]
        f = self.bm.faces.new
        f((vs[0], vs[3], vs[2], vs[1]))  # dessous
        f((vs[3], vs[4], vs[5], vs[2]))  # arrière
        f((vs[0], vs[1], vs[5], vs[4]))  # pente
        f((vs[0], vs[4], vs[3]))  # côté gauche
        f((vs[1], vs[2], vs[5]))  # côté droit
        self._placer(vs, pos, rot)
        self._prim("Coin", taille, pos, rot, collision)
        return self

    def anneau(self, rayon, epaisseur, pos, rot=(0, 0, 0), segments=28, collision=False,
               morceaux_secours=12):
        """Tore dans le plan XZ local (axe Y). Secours : des petits blocs en cercle."""
        n2 = 8
        grille = []
        for i in range(segments):
            a = 2 * math.pi * i / segments
            ligne = []
            for j in range(n2):
                b = 2 * math.pi * j / n2
                r = rayon + epaisseur / 2 * math.cos(b)
                ligne.append(self.bm.verts.new((r * math.cos(a), epaisseur / 2 * math.sin(b), r * math.sin(a))))
            grille.append(ligne)
        for i in range(segments):
            for j in range(n2):
                a, b = grille[i][j], grille[i][(j + 1) % n2]
                c, d = grille[(i + 1) % segments][(j + 1) % n2], grille[(i + 1) % segments][j]
                self.bm.faces.new((a, b, c, d))
        self._placer([v for ligne in grille for v in ligne], pos, rot)
        if morceaux_secours:
            longueur = 2 * math.pi * rayon / morceaux_secours * 1.08
            base = rot_roblox(*rot)
            for k in range(morceaux_secours):
                a = 2 * math.pi * k / morceaux_secours
                local = Vector((rayon * math.cos(a), 0, rayon * math.sin(a)))
                # le bloc est tangent au cercle
                m = base @ rot_roblox(0, -math.degrees(a), 0)
                self.primitives.append({
                    "forme": "Bloc", "taille": Vector((epaisseur, epaisseur, longueur)),
                    "pos": base @ local + v3(pos), "rot": m, "collision": collision,
                })
        return self

    # -- finalisation -------------------------------------------------------
    def construire(self):
        bm = self.bm
        bm.verts.ensure_lookup_table()
        if not bm.verts:
            raise RuntimeError(f"{self.nom} est vide")
        mn = Vector((min(v.co.x for v in bm.verts), min(v.co.y for v in bm.verts), min(v.co.z for v in bm.verts)))
        mx = Vector((max(v.co.x for v in bm.verts), max(v.co.y for v in bm.verts), max(v.co.z for v in bm.verts)))
        self.taille = mx - mn
        self.centre = (mx + mn) / 2
        for v in bm.verts:
            v.co = P @ v.co
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        # Lissage « par angle » : arêtes vives au-delà de 35°.
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            if len(e.link_faces) == 2:
                e.smooth = e.link_faces[0].normal.angle(e.link_faces[1].normal, 0) < math.radians(35)
            else:
                e.smooth = False
        me = bpy.data.meshes.new(self.nom)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(materiau_blender(self.cle_couleur))
        self.mesh = me
        return me


class Asset:
    def __init__(self, nom, solide=False):
        self.nom = nom
        self.solide = solide
        self.pieces = {}
        self.points = {}
        self.lumieres = []
        ASSETS[nom] = self

    def piece(self, suffixe, couleur):
        cle = (suffixe, couleur)
        if cle not in self.pieces:
            self.pieces[cle] = Piece(self, suffixe, couleur)
        return self.pieces[cle]

    def point(self, nom, pos):
        self.points[nom] = v3(pos)

    def lumiere(self, couleur, pos, portee, luminosite, type_="Point", face="Bottom", angle=90, ombres=False):
        """Une lumière Roblox (PointLight ou SpotLight) fixée au modèle. couleur = clé de COULEURS."""
        rgb = COULEURS[couleur][0]
        self.lumieres.append({"type": type_, "pos": v3(pos), "couleur": rgb, "portee": portee,
                              "luminosite": luminosite, "face": face, "angle": angle, "ombres": ombres})


# ---------------------------------------------------------------------------
# Matériaux Blender (pour les rendus ; Roblox utilise la couleur du manifeste)
# ---------------------------------------------------------------------------
_MATERIAUX = {}


def materiau_blender(cle):
    if cle in _MATERIAUX:
        return _MATERIAUX[cle]
    (r, g, b), mat = COULEURS[cle]
    m = bpy.data.materials.new(cle)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    lin = [pow(c / 255, 2.2) for c in (r, g, b)]
    bsdf.inputs["Base Color"].default_value = (*lin, 1)
    m.diffuse_color = (*lin, 1)
    if mat == "Neon":
        bsdf.inputs["Emission Color"].default_value = (*lin, 1)
        bsdf.inputs["Emission Strength"].default_value = 6.0
    elif mat == "Metal":
        bsdf.inputs["Metallic"].default_value = 0.75
        bsdf.inputs["Roughness"].default_value = 0.38
    elif mat in ("Concrete", "Fabric"):
        bsdf.inputs["Roughness"].default_value = 0.92
    else:
        bsdf.inputs["Roughness"].default_value = 0.3
    _MATERIAUX[cle] = m
    return m


# ===========================================================================
#                                LES ARMES
#   Origine = la main droite (poignée). Le canon pointe vers -Z, le haut vers +Y.
# ===========================================================================
def arme_pulsar():
    a = Asset("Pulsar")
    coque, metal, neon = a.piece("Coque", "Blanc"), a.piece("Metal", "Sombre"), a.piece("Neon", "NeonCyan")
    coque.boite((0.32, 0.38, 1.5), (0, 0.28, -0.35), biseau=0.05)
    coque.boite((0.28, 0.26, 0.72), (0, 0.24, -1.22), biseau=0.05)
    coque.boite((0.2, 0.28, 0.62), (0, 0.2, 0.66), biseau=0.05)
    metal.boite((0.22, 0.36, 0.08), (0, 0.18, 1.0), biseau=0.02)
    metal.boite((0.16, 0.44, 0.22), (0, -0.08, 0.02), rot=(-15, 0, 0), biseau=0.04)
    metal.boite((0.14, 0.52, 0.26), (0, -0.1, -0.56), rot=(12, 0, 0), biseau=0.03)
    metal.cylindre(0.065, 0.9, (0, 0.33, -1.95), rot=(0, 90, 0), segments=14)
    metal.cylindre(0.09, 0.14, (0, 0.33, -2.38), rot=(0, 90, 0), segments=14, biseau=0.02)
    metal.boite((0.12, 0.06, 0.9), (0, 0.5, -0.4))
    metal.boite((0.18, 0.18, 0.26), (0, 0.62, -0.18), biseau=0.03)
    metal.boite((0.2, 0.06, 0.34), (0, 0.38, -0.95))
    neon.boite((0.11, 0.09, 0.02), (0, 0.63, -0.32), collision=False)
    neon.boite((0.02, 0.05, 1.05), (0.165, 0.3, -0.42), collision=False)
    neon.boite((0.02, 0.05, 1.05), (-0.165, 0.3, -0.42), collision=False)
    neon.cylindre(0.085, 0.05, (0, 0.33, -1.62), rot=(0, 90, 0), segments=14)
    a.point("Bouche", (0, 0.33, -2.47))
    a.point("MainGauche", (0, 0.1, -1.2))
    a.point("Viseur", (0, 0.665, -0.3))


def arme_eventail():
    a = Asset("Eventail")
    metal, coque, neon = a.piece("Metal", "Sombre"), a.piece("Coque", "Orange"), a.piece("Neon", "NeonOrange")
    metal.boite((0.38, 0.44, 1.25), (0, 0.26, -0.3), biseau=0.06)
    for x in (-0.1, 0.1):
        metal.cylindre(0.095, 1.35, (x, 0.38, -1.5), rot=(0, 90, 0), segments=16)
        metal.cylindre(0.11, 0.08, (x, 0.38, -2.15), rot=(0, 90, 0), segments=16)
    coque.boite((0.36, 0.26, 0.62), (0, 0.15, -1.2), biseau=0.06)
    for z in (-1.0, -1.15, -1.3, -1.45):
        metal.boite((0.38, 0.04, 0.05), (0, 0.15, z), secours=False)
    coque.boite((0.24, 0.34, 0.7), (0, 0.16, 0.62), biseau=0.06)
    metal.boite((0.26, 0.42, 0.1), (0, 0.13, 1.0), biseau=0.03)
    metal.boite((0.17, 0.46, 0.24), (0, -0.09, 0.02), rot=(-15, 0, 0), biseau=0.04)
    metal.boite((0.1, 0.1, 0.2), (0, 0.53, -0.1))
    neon.boite((0.02, 0.07, 0.9), (0.195, 0.3, -0.35), collision=False)
    neon.boite((0.02, 0.07, 0.9), (-0.195, 0.3, -0.35), collision=False)
    neon.boite((0.06, 0.04, 0.04), (0, 0.6, -0.1))
    a.point("Bouche", (0, 0.38, -2.2))
    a.point("MainGauche", (0, 0.02, -1.2))
    a.point("Viseur", (0, 0.62, -0.1))


def arme_comete():
    a = Asset("Comete")
    metal, coque, neon = a.piece("Metal", "Sombre"), a.piece("Coque", "Blanc"), a.piece("Neon", "NeonMagenta")
    metal.cylindre(0.3, 3.0, (0, 0.46, -0.55), rot=(0, 90, 0), segments=24)
    metal.cylindre(0.38, 0.34, (0, 0.46, -2.05), rot=(0, 90, 0), segments=24, biseau=0.04)
    metal.cylindre(0.36, 0.26, (0, 0.46, 1.0), rot=(0, 90, 0), segments=24, biseau=0.04)
    coque.boite((0.5, 0.36, 1.3), (0.0, 0.62, -0.4), biseau=0.08)
    coque.boite((0.22, 0.3, 0.5), (0.3, 0.42, -0.2), biseau=0.05)
    metal.boite((0.17, 0.46, 0.24), (0, -0.04, 0.02), rot=(-12, 0, 0), biseau=0.04)
    metal.boite((0.16, 0.44, 0.2), (0, 0.06, -1.1), rot=(8, 0, 0), biseau=0.04)
    metal.boite((0.14, 0.24, 0.3), (0, 0.9, -0.6), biseau=0.03)
    for z in (-1.5, -1.25, -1.0):
        neon.cylindre(0.315, 0.05, (0, 0.46, z), rot=(0, 90, 0), segments=24)
    neon.boite((0.1, 0.07, 0.02), (0, 0.92, -0.76), collision=False)
    neon.boite((0.02, 0.06, 1.0), (0.252, 0.64, -0.4), collision=False)
    a.point("Bouche", (0, 0.46, -2.25))
    a.point("MainGauche", (0, -0.12, -1.12))
    a.point("Viseur", (0, 0.95, -0.7))


def arme_aiguille():
    a = Asset("Aiguille")
    metal, coque, neon = a.piece("Metal", "Sombre"), a.piece("Coque", "Acier"), a.piece("Neon", "NeonVert")
    coque.boite((0.28, 0.36, 1.6), (0, 0.25, -0.3), biseau=0.05)
    metal.boite((0.08, 0.1, 1.9), (0, 0.38, -1.95), biseau=0.02)
    metal.boite((0.08, 0.1, 1.9), (0, 0.16, -1.95), biseau=0.02)
    for z in (-1.3, -1.9, -2.5):
        metal.boite((0.12, 0.34, 0.08), (0, 0.27, z), biseau=0.02)
    neon.boite((0.04, 0.07, 1.85), (0, 0.27, -1.95), collision=False)
    metal.cylindre(0.12, 0.95, (0, 0.62, -0.35), rot=(0, 90, 0), segments=18)
    metal.cylindre(0.15, 0.12, (0, 0.62, -0.86), rot=(0, 90, 0), segments=18)
    metal.cylindre(0.14, 0.12, (0, 0.62, 0.15), rot=(0, 90, 0), segments=18)
    metal.boite((0.08, 0.16, 0.08), (0, 0.48, -0.1))
    metal.boite((0.08, 0.16, 0.08), (0, 0.48, -0.6))
    neon.cylindre(0.1, 0.02, (0, 0.62, -0.93), rot=(0, 90, 0), segments=18)
    coque.boite((0.2, 0.32, 0.8), (0, 0.18, 0.75), biseau=0.05)
    metal.boite((0.22, 0.4, 0.1), (0, 0.14, 1.18), biseau=0.03)
    metal.boite((0.16, 0.44, 0.22), (0, -0.08, 0.02), rot=(-15, 0, 0), biseau=0.04)
    metal.boite((0.14, 0.3, 0.34), (0, 0.0, -0.6), biseau=0.03)
    neon.boite((0.02, 0.05, 1.2), (0.145, 0.25, -0.3), collision=False)
    neon.boite((0.02, 0.05, 1.2), (-0.145, 0.25, -0.3), collision=False)
    a.point("Bouche", (0, 0.27, -2.95))
    a.point("MainGauche", (0, 0.06, -1.25))
    a.point("Viseur", (0, 0.62, -0.35))


def roquette():
    a = Asset("Roquette")
    corps, neon = a.piece("Corps", "Blanc"), a.piece("Neon", "NeonMagenta")
    metal = a.piece("Metal", "Sombre")
    corps.cylindre(0.2, 1.2, (0, 0, 0), rot=(0, 90, 0), segments=16)
    corps.sphere((0.4, 0.4, 0.7), (0, 0, -0.6))
    for ang in (0, 90, 180, 270):
        m = rot_roblox(0, 0, ang)
        off = m @ Vector((0.28, 0, 0))
        metal.boite((0.3, 0.04, 0.4), (off.x, off.y, 0.45), rot=(0, 0, ang), biseau=0.01)
    metal.cylindre(0.21, 0.1, (0, 0, -0.15), rot=(0, 90, 0), segments=16)
    neon.cylindre(0.16, 0.12, (0, 0, 0.66), rot=(0, 90, 0), segments=16)


def bras():
    # Main droite à l'origine, l'avant-bras part vers l'arrière, en bas, à droite.
    for nom, cote, direction in (("BrasDroit", 1, (0.22, -0.42, 1.0)), ("BrasGauche", -1, (-0.38, -0.36, 1.0))):
        a = Asset(nom)
        gant, manche, neon = a.piece("Gant", "Gant"), a.piece("Manche", "Manche"), a.piece("Neon", "NeonCyan")
        d = v3(direction).normalized()
        # angles qui orientent l'axe Z local le long de « d » : Rx(θ) puis Ry(φ)
        phi = math.degrees(math.asin(max(-1, min(1, d.x))))
        theta = math.degrees(math.atan2(-d.y, d.z))
        rot = (theta, phi, 0)
        poignet = Vector((0.03 * cote, -0.08, 0.2))
        gant.boite((0.3, 0.34, 0.4), (0.02 * cote, -0.04, 0.02), biseau=0.08)
        gant.boite((0.1, 0.12, 0.22), (-0.14 * cote, 0.06, -0.12), rot=(0, 20 * cote, 0), biseau=0.03)
        gant.boite((0.26, 0.1, 0.12), (0.02 * cote, 0.14, -0.14), biseau=0.03)
        centre = poignet + d * 0.72
        manche.boite((0.36, 0.36, 1.3), tuple(centre), rot=rot, biseau=0.1)
        bague = poignet + d * 0.08
        neon.boite((0.38, 0.38, 0.06), tuple(bague), rot=rot, biseau=0.02, collision=False)
        gant.boite((0.34, 0.34, 0.14), tuple(poignet + d * 0.02), rot=rot, biseau=0.04)


# ===========================================================================
#                          LES MODULES DE L'ARÈNE
#            Origine = centre de la boîte englobante du module.
# ===========================================================================
def modules_arene():
    # Dalle de sol 32 x 2 x 32
    a = Asset("Dalle", solide=True)
    a.piece("Beton", "Beton").boite((32, 2, 32), (0, 0, 0), biseau=0.25)
    p = a.piece("Panneau", "BetonClair")
    for x in (-8, 8):
        for z in (-8, 8):
            p.boite((15, 0.12, 15), (x, 1.0, z), biseau=0.05, collision=False)

    # Mur de course murale 32 x 24 x 2
    a = Asset("Mur", solide=True)
    a.piece("Structure", "MetalArene").boite((30, 24, 2), (0, 0, 0), biseau=0.1)
    cadre = a.piece("Cadre", "Sombre")
    for x in (-15.2, 15.2):
        cadre.boite((1.6, 24, 2.6), (x, 0, 0), biseau=0.2)
    cadre.boite((32, 1.2, 2.4), (0, 11.4, 0), biseau=0.15)
    pan = a.piece("Panneau", "Panneau")
    neon = a.piece("Neon", "NeonCyan")
    for z in (-1.02, 1.02):
        for x in (-7.2, 7.2):
            pan.boite((13.6, 8.5, 0.16), (x, 4.6, z), biseau=0.05, collision=False)
            pan.boite((13.6, 8.5, 0.16), (x, -5.2, z), biseau=0.05, collision=False)
        neon.boite((29, 0.35, 0.12), (0, -0.3, z * 1.02), collision=False)
        neon.boite((29, 0.2, 0.12), (0, 9.8, z * 1.02), collision=False)
    # sans ombres, la lumière traverse le mur : elle éclaire ses deux faces
    a.lumiere("NeonCyan", (0, -0.3, 0), 20, 1.1)

    # Pilier 6 x 40 x 6
    a = Asset("Pilier", solide=True)
    a.piece("Beton", "Beton").boite((5, 36, 5), (0, 0, 0), biseau=0.3)
    m = a.piece("Metal", "MetalArene")
    m.boite((6.4, 2, 6.4), (0, -19, 0), biseau=0.2)
    m.boite((6.4, 2, 6.4), (0, 19, 0), biseau=0.2)
    n = a.piece("Neon", "NeonMagenta")
    for (x, z, sx, sz) in ((2.52, 0, 0.1, 0.4), (-2.52, 0, 0.1, 0.4), (0, 2.52, 0.4, 0.1), (0, -2.52, 0.4, 0.1)):
        n.boite((sx, 32, sz), (x, 0, z), collision=False)
    a.lumiere("NeonMagenta", (0, -10, 0), 22, 1.6)
    a.lumiere("NeonMagenta", (0, 12, 0), 18, 1.2)

    # Bloc 16 x 8 x 16
    a = Asset("Bloc", solide=True)
    a.piece("Beton", "Beton").boite((16, 8, 16), (0, 0, 0), biseau=0.3)
    a.piece("Panneau", "BetonClair").boite((14.5, 0.12, 14.5), (0, 4.0, 0), biseau=0.05, collision=False)
    n = a.piece("Neon", "NeonCyan")
    for (x, z, sx, sz) in ((8.03, 0, 0.1, 15), (-8.03, 0, 0.1, 15), (0, 8.03, 15, 0.1), (0, -8.03, 15, 0.1)):
        n.boite((sx, 0.3, sz), (x, 2.6, z), collision=False)
    a.lumiere("NeonCyan", (0, 2.6, 0), 16, 1.0)

    # Rampe 16 x 8 x 32 (monte vers +Z)
    a = Asset("Rampe", solide=True)
    a.piece("Beton", "Beton").coin((16, 8, 32), (0, 0, 0))
    angle = math.degrees(math.atan2(8, 32))
    n = a.piece("Neon", "NeonOrange")
    for x in (-7.4, 7.4):
        n.boite((0.4, 0.15, 32.6), (x, 0.12, 0), rot=(-angle, 0, 0), collision=False)
    s = a.piece("Bande", "Sombre")
    for k in range(-3, 4):
        z = k * 4.2
        s.boite((12, 0.1, 1.0), (0, z * 8 / 32 + 0.06, z), rot=(-angle, 0, 0), collision=False)
    a.lumiere("NeonOrange", (0, 1.5, 0), 16, 0.9)

    # Plateforme suspendue 16 x 2 x 16
    a = Asset("Plateforme", solide=True)
    a.piece("Metal", "MetalArene").boite((16, 2, 16), (0, 0, 0), biseau=0.3)
    a.piece("Panneau", "Panneau").boite((14, 0.12, 14), (0, 1.0, 0), biseau=0.05, collision=False)
    n = a.piece("Neon", "NeonCyan")
    n.anneau(6.2, 0.35, (0, -1.05, 0))
    for x in (-7.4, 7.4):
        for z in (-7.4, 7.4):
            n.boite((0.8, 0.3, 0.8), (x, 1.05, z), collision=False)
    # projecteur sous la plateforme : un cercle de lumière au sol, avec ombres
    a.lumiere("NeonCyan", (0, -1.3, 0), 40, 2.6, type_="Spot", face="Bottom", angle=75, ombres=True)
    a.lumiere("NeonCyan", (0, 2.5, 0), 12, 0.7)

    # Caisse 6 x 6 x 6
    a = Asset("Caisse", solide=True)
    a.piece("Coque", "Caisse").boite((5.6, 5.6, 5.6), (0, 0, 0), biseau=0.15)
    c = a.piece("Cadre", "Sombre")
    for i in (-1, 1):
        for j in (-1, 1):
            c.boite((6, 0.5, 0.5), (0, 2.75 * i, 2.75 * j), biseau=0.08, collision=False)
            c.boite((0.5, 6, 0.5), (2.75 * i, 0, 2.75 * j), biseau=0.08, collision=False)
            c.boite((0.5, 0.5, 6), (2.75 * i, 2.75 * j, 0), biseau=0.08, collision=False)
    n = a.piece("Neon", "NeonOrange")
    for z in (-2.84, 2.84):
        n.boite((2.6, 0.5, 0.08), (0, 0.9, z), collision=False)
        n.boite((2.6, 0.5, 0.08), (0, -0.2, z), collision=False)
    a.lumiere("NeonOrange", (0, 0.4, 0), 9, 0.8)

    # Barrière basse 16 x 4 x 2
    a = Asset("Barriere", solide=True)
    a.piece("Beton", "BetonClair").boite((16, 3.4, 1.6), (0, -0.3, 0), biseau=0.2)
    a.piece("Metal", "Sombre").boite((16.2, 0.6, 2.0), (0, 1.7, 0), biseau=0.12)
    n = a.piece("Neon", "NeonMagenta")
    n.boite((15, 0.2, 0.08), (0, 0.6, 0.83), collision=False)
    n.boite((15, 0.2, 0.08), (0, 0.6, -0.83), collision=False)
    a.lumiere("NeonMagenta", (0, 0.6, 0), 11, 0.9)


def objets_de_jeu():
    # Trampoline 8 x 1 x 8 (axe vertical)
    a = Asset("Trampoline", solide=True)
    a.piece("Base", "MetalArene").cylindre(4, 0.8, (0, -0.1, 0), rot=(0, 0, 90), segments=32, biseau=0.15)
    n = a.piece("Neon", "NeonVert")
    n.cylindre(3.0, 0.2, (0, 0.35, 0), rot=(0, 0, 90), segments=32, collision=False)
    a.piece("Anneau", "Sombre").anneau(3.5, 0.4, (0, 0.32, 0))
    for ang in (0, 120, 240):
        mr = rot_roblox(0, ang, 0)
        pos = mr @ Vector((0, 0.5, -1.6))
        n.boite((0.5, 0.12, 1.4), tuple(pos), rot=(0, ang, 0), collision=False)
    a.lumiere("NeonVert", (0, 1.5, 0), 14, 2.2)

    # Point de grappin (boule lumineuse)
    a = Asset("PointGrappin", solide=True)
    a.piece("Neon", "NeonJaune").sphere((2.4, 2.4, 2.4), (0, 0, 0))
    cadre = a.piece("Cadre", "Acier")
    cadre.anneau(2.2, 0.3, (0, 0, 0), collision=False)
    cadre.anneau(2.2, 0.3, (0, 0, 0), rot=(90, 0, 0), collision=False)
    cadre.cylindre(0.15, 3.0, (0, 3.7, 0), rot=(0, 0, 90), segments=10, collision=False)
    cadre.boite((1.2, 0.3, 1.2), (0, 5.2, 0), biseau=0.08, collision=False)
    a.lumiere("NeonJaune", (0, 0, 0), 26, 2.5)

    # Soin : croix flottante + socle
    a = Asset("Soin")
    n = a.piece("Neon", "NeonVert")
    n.boite((2.4, 0.8, 0.8), (0, 0, 0), biseau=0.12, collision=False)
    n.boite((0.8, 2.4, 0.8), (0, 0, 0), biseau=0.12, collision=False)
    a.lumiere("NeonVert", (0, 0, 0), 12, 2.0)
    a = Asset("SoinSocle", solide=True)
    a.piece("Base", "MetalArene").cylindre(2.2, 0.6, (0, 0, 0), rot=(0, 0, 90), segments=24, biseau=0.1)
    a.piece("Neon", "NeonVert").anneau(1.7, 0.2, (0, 0.3, 0))

    # Zone d'apparition
    a = Asset("Apparition", solide=True)
    a.piece("Base", "Sombre").cylindre(4, 0.4, (0, 0, 0), rot=(0, 0, 90), segments=32, biseau=0.1)
    n = a.piece("Neon", "NeonCyan")
    n.anneau(3.3, 0.25, (0, 0.2, 0))
    n.boite((0.4, 0.1, 2.0), (0, 0.22, -1.2), collision=False)
    n.boite((1.2, 0.1, 0.4), (0, 0.22, -2.0), rot=(0, 0, 0), collision=False)
    a.lumiere("NeonCyan", (0, 1.2, 0), 11, 1.2)


# ===========================================================================
#                         DISPOSITION DE L'ARÈNE
# ===========================================================================
CARTE = []  # (nomAsset, position, rotationY en degrés, attributs)


def placer(nom, pos, ry=0.0, attributs=None):
    CARTE.append((nom, v3(pos), float(ry), attributs or {}))


def disposition_arene():
    trous = {(48, 48), (48, -48), (-48, 48), (-48, -48)}
    pas = [-112 + 32 * i for i in range(8)]
    for x in pas:
        for z in pas:
            if (x, z) not in trous:
                placer("Dalle", (x, -1, z))
    # Murs extérieurs
    for t in pas:
        placer("Mur", (t, 12, -129))
        placer("Mur", (t, 12, 129))
        placer("Mur", (129, 12, t), 90)
        placer("Mur", (-129, 12, t), 90)
    # Bastions dans les coins + rampes
    for sx in (-1, 1):
        for sz in (-1, 1):
            for dx in (-8, 8):
                for dz in (-8, 8):
                    placer("Bloc", (96 * sx + dx, 4, 96 * sz + dz))
            placer("Rampe", (64 * sx, 4, 96 * sz), 90 * sx)
            placer("Trampoline", (104 * sx, 8.5, 104 * sz), math.degrees(math.atan2(sx, sz)),
                   {"Saut": 110, "Poussee": 30})
            placer("Apparition", (88 * sx, 8.2, 88 * sz))
            # Couloir de murs au-dessus des fosses
            placer("Mur", (48 * sx, 14, 48 * sz - 10), 0)
            placer("Mur", (48 * sx, 14, 48 * sz + 10), 0)
            placer("PointGrappin", (48 * sx, 42, 48 * sz))
    # Tour centrale
    for sx in (-1, 1):
        for sz in (-1, 1):
            placer("Pilier", (12 * sx, 20, 12 * sz))
    placer("Dalle", (0, 23, 0))
    placer("PointGrappin", (0, 62, 0))
    for pos, ry in (((0, 0.5, -26), 180), ((0, 0.5, 26), 0), ((26, 0.5, 0), 90), ((-26, 0.5, 0), -90)):
        placer("Trampoline", pos, ry, {"Saut": 110, "Poussee": 26})
    # Plateformes hautes + trampolines qui y mènent
    for (x, z, ry) in ((0, -1, 0), (0, 1, 180), (1, 0, -90), (-1, 0, 90)):
        placer("Plateforme", (96 * x, 30, 96 * z))
        placer("PointGrappin", (96 * x, 54, 96 * z))
        placer("Trampoline", (66 * x, 0.5, 66 * z), ry, {"Saut": 122, "Poussee": 40})
    # Murs de course libres
    for sx in (-1, 1):
        for sz in (-1, 1):
            placer("Mur", (96 * sx, 12, 40 * sz), 90)
    # Couvertures
    for pos in ((30, 3, 72), (-34, 3, -74), (72, 3, 26), (-72, 3, -22), (20, 3, -100), (-22, 3, 102),
                (110, 3, 66), (-110, 3, -66), (36, 3, -20), (36, 9, -20), (-36, 3, 20)):
        placer("Caisse", pos)
    for pos, ry in (((0, 2, -42), 0), ((0, 2, 42), 0), ((42, 2, 0), 90), ((-42, 2, 0), 90),
                    ((80, 2, -64), 0), ((-80, 2, 64), 0)):
        placer("Barriere", pos, ry)
    # Apparitions au sol
    for pos in ((110, 0.2, 0), (-110, 0.2, 0), (0, 0.2, 110), (0, 0.2, -110)):
        placer("Apparition", pos)
    # Soins
    for pos in ((0, 24.3, 0), (80, 0.3, 0), (-80, 0.3, 0), (0, 0.3, 80), (0, 0.3, -80)):
        placer("SoinSocle", pos)
        placer("Soin", (pos[0], pos[1] + 3.2, pos[2]))


# ===========================================================================
#                          EXPORT DU MANIFESTE LUAU
# ===========================================================================
def f(x):
    s = f"{x:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def vec_luau(v):
    return f"Vector3.new({f(v.x)}, {f(v.y)}, {f(v.z)})"


def cframe_luau(pos, rot):
    if all(abs(rot[i][j] - (1 if i == j else 0)) < 1e-6 for i in range(3) for j in range(3)):
        return f"CFrame.new({f(pos.x)}, {f(pos.y)}, {f(pos.z)})"
    r = [f(rot[i][j]) for i in range(3) for j in range(3)]
    return f"CFrame.new({f(pos.x)}, {f(pos.y)}, {f(pos.z)}, {', '.join(r)})"


def ecrire_manifeste():
    L = []
    L.append("-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par blender/generer_modeles.py")
    L.append("-- Ne le modifie pas à la main : change le script Blender et relance-le.")
    L.append("--")
    L.append("-- Pour chaque modèle : ses pièces (une pièce = une MeshPart importée depuis le FBX),")
    L.append("-- leur taille et leur centre (en studs, dans le repère du modèle), leur couleur et")
    L.append("-- leur matériau, plus des « primitives » : des Parts simples qui servent de collisions")
    L.append("-- et d'apparence de secours tant que le FBX n'est pas importé dans Studio.")
    L.append("")
    L.append("export type Primitive = { forme: string, taille: Vector3, cf: CFrame, collision: boolean }")
    L.append("export type Piece = {")
    L.append("\tnom: string, taille: Vector3, centre: Vector3, couleur: Color3, materiau: string,")
    L.append("\tprimitives: { Primitive },")
    L.append("}")
    L.append("export type Lumiere = {")
    L.append("\ttype: string, position: Vector3, couleur: Color3, portee: number, luminosite: number,")
    L.append("\tface: string, angle: number, ombres: boolean,")
    L.append("}")
    L.append("export type Asset = {")
    L.append("\tsolide: boolean, pieces: { Piece }, points: { [string]: Vector3 }, lumieres: { Lumiere },")
    L.append("}")
    L.append("")
    L.append("local assets: { [string]: Asset } = {")
    for nom, a in ASSETS.items():
        L.append(f"\t{nom} = {{")
        L.append(f"\t\tsolide = {'true' if a.solide else 'false'},")
        L.append("\t\tpoints = {")
        for pn, pv in a.points.items():
            L.append(f"\t\t\t{pn} = {vec_luau(pv)},")
        L.append("\t\t},")
        L.append("\t\tlumieres = {")
        for li in a.lumieres:
            r, g, b = li["couleur"]
            L.append(
                f'\t\t\t{{ type = "{li["type"]}", position = {vec_luau(li["pos"])}, '
                f"couleur = Color3.fromRGB({r}, {g}, {b}), portee = {f(li['portee'])}, "
                f'luminosite = {f(li["luminosite"])}, face = "{li["face"]}", angle = {f(li["angle"])}, '
                f"ombres = {'true' if li['ombres'] else 'false'} }},"
            )
        L.append("\t\t},")
        L.append("\t\tpieces = {")
        for p in a.pieces.values():
            r, g, b = p.couleur
            L.append("\t\t\t{")
            L.append(f'\t\t\t\tnom = "{p.nom}",')
            L.append(f"\t\t\t\ttaille = {vec_luau(p.taille)},")
            L.append(f"\t\t\t\tcentre = {vec_luau(p.centre)},")
            L.append(f"\t\t\t\tcouleur = Color3.fromRGB({r}, {g}, {b}),")
            L.append(f'\t\t\t\tmateriau = "{p.materiau}",')
            L.append("\t\t\t\tprimitives = {")
            for pr in p.primitives:
                coll = "true" if (pr["collision"] and a.solide) else "false"
                L.append(
                    f'\t\t\t\t\t{{ forme = "{pr["forme"]}", taille = {vec_luau(pr["taille"])}, '
                    f'cf = {cframe_luau(pr["pos"], pr["rot"])}, collision = {coll} }},'
                )
            L.append("\t\t\t\t},")
            L.append("\t\t\t},")
        L.append("\t\t},")
        L.append("\t},")
    L.append("}")
    L.append("")
    L.append("-- Disposition de l'arène : { modèle, CFrame, attributs }")
    L.append("local carte: { { any } } = {")
    for nom, pos, ry, attrs in CARTE:
        txt_attrs = ", ".join(f"{k} = {f(v)}" for k, v in attrs.items())
        L.append(f'\t{{ "{nom}", {cframe_luau(pos, rot_roblox(0, ry, 0))}, {{ {txt_attrs} }} }},')
    L.append("}")
    L.append("")
    L.append("return {")
    L.append("\tassets = assets,")
    L.append("\tcarte = carte,")
    L.append("}")
    with open(FICHIER_MANIFESTE, "w", encoding="utf-8") as fh:
        fh.write("\n".join(L) + "\n")


# ===========================================================================
#                          SCÈNE, EXPORT ET RENDUS
# ===========================================================================
def vider_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def creer_scene():
    sc = bpy.context.scene
    col_cat = bpy.data.collections.new("Catalogue")
    col_arene = bpy.data.collections.new("Arene")
    sc.collection.children.link(col_cat)
    sc.collection.children.link(col_arene)

    # Catalogue : un exemplaire de chaque pièce, rangé en grille (c'est ce qui est exporté)
    objets_catalogue = {}
    x_cur = 0.0
    for nom, a in ASSETS.items():
        largeur = max(max(p.taille.x, p.taille.z) for p in a.pieces.values()) + 4
        origine = Vector((2000 + x_cur + largeur / 2, 0, 0))
        x_cur += largeur
        objets_catalogue[nom] = []
        for p in a.pieces.values():
            ob = bpy.data.objects.new(p.nom, p.mesh)
            ob.location = origine
            col_cat.objects.link(ob)
            objets_catalogue[nom].append(ob)

    # Arène : des copies liées (mêmes meshes) aux positions du manifeste
    for i, (nom, pos, ry, _attrs) in enumerate(CARTE):
        mr = rot_roblox(0, ry, 0)
        mw = Matrix.Translation(P @ pos) @ (P @ mr @ P.transposed()).to_4x4()
        for p in ASSETS[nom].pieces.values():
            ob = bpy.data.objects.new(f"Arene_{i:03d}_{p.nom}", p.mesh)
            ob.matrix_world = mw
            col_arene.objects.link(ob)
        # les mêmes lumières que dans Roblox (pour les rendus)
        for k, li in enumerate(ASSETS[nom].lumieres):
            spot = li["type"] == "Spot"
            ld = bpy.data.lights.new(f"Arene_{i:03d}_Lumiere{k}", "SPOT" if spot else "POINT")
            ld.color = tuple(c / 255 for c in li["couleur"])
            ld.energy = li["luminosite"] * li["portee"] ** 2 * (2.5 if spot else 1.2)
            ld.shadow_soft_size = 0.5
            if spot:
                ld.spot_size = math.radians(li["angle"] * 2)
                ld.spot_blend = 0.4
            lo = bpy.data.objects.new(ld.name, ld)
            lo.matrix_world = mw @ Matrix.Translation(P @ li["pos"])
            col_arene.objects.link(lo)
    return col_cat, col_arene, objets_catalogue


def exporter(col_cat):
    os.makedirs(DOSSIER_EXPORT, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in col_cat.objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = col_cat.objects[0]
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(DOSSIER_EXPORT, "VelociteModeles.fbx"),
        use_selection=True, object_types={"MESH"}, axis_forward="-Z", axis_up="Y",
        bake_space_transform=True,
        mesh_smooth_type="FACE", use_mesh_modifiers=True, path_mode="STRIP",
    )
    bpy.ops.wm.obj_export(
        filepath=os.path.join(DOSSIER_EXPORT, "VelociteModeles.obj"),
        export_selected_objects=True, forward_axis="NEGATIVE_Z", up_axis="Y",
        export_materials=True, export_uv=True, export_normals=True,
    )


def preparer_rendu():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
    except TypeError:
        pass
    sc.cycles.max_bounces = 4
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = "PNG"
    monde = bpy.data.worlds.new("Nuit")
    monde.use_nodes = True
    fond = monde.node_tree.nodes["Background"]
    fond.inputs["Color"].default_value = (0.012, 0.016, 0.04, 1)
    fond.inputs["Strength"].default_value = 1.0
    sc.world = monde
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass


def ajouter_lumiere(nom, type_, energie, pos, cible, taille=5.0, couleur=(1, 1, 1)):
    li = bpy.data.lights.new(nom, type_)
    li.energy = energie
    li.color = couleur
    if type_ == "AREA":
        li.size = taille
    ob = bpy.data.objects.new(nom, li)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    viser(ob, cible)
    return ob


def viser(ob, cible):
    d = Vector(cible) - Vector(ob.location)
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def boite_monde(objets):
    pts = [ob.matrix_world @ Vector(c) for ob in objets for c in ob.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def rendre(chemin, larg, haut):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = larg, haut
    sc.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def rendus(col_cat, col_arene, objets_catalogue):
    os.makedirs(DOSSIER_APERCUS, exist_ok=True)
    preparer_rendu()
    sc = bpy.context.scene
    cam_data = bpy.data.cameras.new("Camera")
    cam = bpy.data.objects.new("Camera", cam_data)
    sc.collection.objects.link(cam)
    sc.camera = cam

    # --- Vignettes du catalogue ---
    col_arene.hide_render = True
    sol_me = bpy.data.meshes.new("SolStudio")
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1)
    bm.to_mesh(sol_me)
    bm.free()
    mat_sol = bpy.data.materials.new("SolStudio")
    mat_sol.use_nodes = True
    mat_sol.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.022, 0.03, 1)
    mat_sol.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.5
    sol_me.materials.append(mat_sol)
    sol = bpy.data.objects.new("SolStudio", sol_me)
    sc.collection.objects.link(sol)
    lumieres = []
    sc.cycles.samples = 40
    for nom, objets in objets_catalogue.items():
        if ARENE_SEULE:
            break
        for ob in col_cat.objects:
            ob.hide_render = ob not in objets
        mn, mx = boite_monde(objets)
        centre = (mn + mx) / 2
        rayon = max((mx - mn).length / 2, 0.5)
        sol.location = Vector((centre.x, centre.y, mn.z - 0.001))
        sol.scale = Vector((rayon * 30, rayon * 30, 1))
        est_arme = nom in ("Pulsar", "Eventail", "Comete", "Aiguille", "Roquette", "BrasDroit", "BrasGauche")
        direction = Vector((1.0, 0.55, 0.42) if est_arme else (1.0, -1.25, 0.85)).normalized()
        cam_data.lens = 60
        dist = rayon / math.tan(cam_data.angle / 2) * 1.15
        cam.location = centre + direction * dist
        viser(cam, centre)
        for li in lumieres:
            bpy.data.objects.remove(li, do_unlink=True)
        lumieres = [
            ajouter_lumiere("Cle", "AREA", 120 * rayon ** 2, centre + Vector((-1.2, -1.0, 1.6)) * rayon * 3,
                            centre, taille=rayon * 2.5),
            ajouter_lumiere("Contre", "AREA", 90 * rayon ** 2, centre + Vector((1.5, 1.6, 0.8)) * rayon * 3,
                            centre, taille=rayon * 2, couleur=(0.6, 0.8, 1.0)),
            ajouter_lumiere("Remplissage", "AREA", 40 * rayon ** 2, centre + direction * rayon * 3,
                            centre, taille=rayon * 3),
        ]
        rendre(os.path.join(DOSSIER_APERCUS, f"{nom}.png"), 480, 480)
        print(f"  rendu {nom}")
    for li in lumieres:
        bpy.data.objects.remove(li, do_unlink=True)
    bpy.data.objects.remove(sol, do_unlink=True)

    # --- Vue de l'arène ---
    for ob in col_cat.objects:
        ob.hide_render = True
    col_arene.hide_render = False
    sc.cycles.samples = 96
    # clair de lune discret : ce sont les néons et projecteurs (a.lumiere) qui éclairent l'arène
    ajouter_lumiere("Lune", "SUN", 0.7, (0, 0, 100), (0.3, 0.5, 0), couleur=(0.6, 0.7, 1.0))
    cam_data.lens = 28
    for fichier, pos_r, cible_r in (
        ("Arene_vue_aerienne.png", (175, 150, 205), (0, 0, 0)),
        ("Arene_vue_joueur.png", (-60, 14, 118), (20, 12, 10)),
    ):
        cam.location = P @ v3(pos_r)
        viser(cam, P @ v3(cible_r))
        rendre(os.path.join(DOSSIER_APERCUS, fichier), 1280, 720)
        print(f"  rendu {fichier}")


def main():
    vider_scene()
    arme_pulsar()
    arme_eventail()
    arme_comete()
    arme_aiguille()
    roquette()
    bras()
    modules_arene()
    objets_de_jeu()
    disposition_arene()
    for a in ASSETS.values():
        for p in a.pieces.values():
            p.construire()
    ecrire_manifeste()
    col_cat, col_arene, objets_catalogue = creer_scene()
    exporter(col_cat)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DOSSIER_EXPORT, "VelociteModeles.blend"), compress=True)
    nb_pieces = sum(len(a.pieces) for a in ASSETS.values())
    print(f"OK : {len(ASSETS)} modèles, {nb_pieces} meshes, {len(CARTE)} éléments dans l'arène.")
    if not SANS_RENDU:
        rendus(col_cat, col_arene, objets_catalogue)
        print("Rendus terminés.")


main()
