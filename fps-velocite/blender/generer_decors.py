"""🏗️ LES DÉCORS 3D DES CARTES
Modélise les décors de chaque carte, cuit leurs textures (couleur, métal, rugosité, relief) et exporte :
  blender/export/VelociteDecors.glb     le fichier à importer dans Roblox Studio (VelociteDecors2.glb : la Base boréale)
  src/shared/Decors3D.luau              la liste des modèles, lue par le jeu

  python blender/generer_decors.py -- Neon            modélise et cuit une carte (Commun, Neon, Toits, Forge, Orbite, Temple, Navire, Glacier)
  python blender/generer_decors.py -- assembler       réunit les cartes, paquet par paquet (ajouter VelociteDecors2 : ce paquet seulement)
  options : --brouillon (petites textures, rapide)    --sans-cuire (formes seulement)
"""
import bpy, bmesh, importlib, json, math, os, sys
import numpy as np
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, ICI)
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
EXPORT = os.path.join(ICI, "export")
DOSSIER = os.path.join(EXPORT, "decors")
CARTES = ("Commun", "Neon", "Toits", "Forge", "Orbite", "Temple", "Navire", "Glacier")
PAQUETS = {"VelociteDecors": CARTES[:6], "VelociteDecors2": CARTES[6:]}  # un fichier à importer par paquet
BROUILLON = "--brouillon" in ARGS
MAX_TRI = 9500


def lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# ---------------------------------------------------------------------------
#  Le matériau : il lit les réglages de chaque face (couleur, métal, fissures…)
# ---------------------------------------------------------------------------
class Graphe:
    def __init__(self, nom):
        self.mat = bpy.data.materials.new(nom)
        self.mat.use_nodes = True
        self.nt = self.mat.node_tree
        self.nt.nodes.clear()

    def n(self, type_, **k):
        x = self.nt.nodes.new(type_)
        for a, v in k.items():
            setattr(x, a, v)
        return x

    def va(self, prise, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.nt.links.new(v, prise)
        else:
            prise.default_value = v

    def m(self, op, a, b=0.0, c=0.0, borne=False):
        x = self.n("ShaderNodeMath", operation=op, use_clamp=borne)
        for i, v in enumerate((a, b, c)):
            self.va(x.inputs[i], v)
        return x.outputs[0]

    def mix(self, f, a, b):
        return self.m("ADD", a, self.m("MULTIPLY", f, self.m("SUBTRACT", b, a)))

    def mixc(self, f, a, b, mode="MIX"):
        x = self.n("ShaderNodeMix", data_type="RGBA", blend_type=mode)
        self.va(x.inputs[0], f)
        self.va(x.inputs[6], a if isinstance(a, bpy.types.NodeSocket) else (*a, 1))
        self.va(x.inputs[7], b if isinstance(b, bpy.types.NodeSocket) else (*b, 1))
        return x.outputs[2]

    def pas(self, v, a, b):
        x = self.n("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        for i, q in enumerate((v, a, b, 0.0, 1.0)):
            self.va(x.inputs[i], q)
        return x.outputs[0]

    def sep(self, v):
        x = self.n("ShaderNodeSeparateXYZ")
        self.va(x.inputs[0], v)
        return x.outputs

    def comb(self, a, b, c):
        x = self.n("ShaderNodeCombineXYZ")
        for i, v in enumerate((a, b, c)):
            self.va(x.inputs[i], v)
        return x.outputs[0]

    def attr(self, nom):
        x = self.n("ShaderNodeAttribute", attribute_name=nom)
        return x.outputs["Vector"], x.outputs["Color"]

    def bruit(self, v, ech, det=3, rug=0.55):
        x = self.n("ShaderNodeTexNoise")
        self.va(x.inputs["Vector"], v)
        x.inputs["Scale"].default_value = ech
        x.inputs["Detail"].default_value = det
        x.inputs["Roughness"].default_value = rug
        return x.outputs[0]


def materiau_cuisson():
    g = Graphe("Cuisson")
    lp, _ = g.attr("lp")
    base = g.attr("col")[1]
    metal, rug, grain = g.sep(g.attr("p1")[0])
    fis, bri, pan = g.sep(g.attr("p2")[0])
    pla, usu, sal = g.sep(g.attr("p3")[0])
    x, y, z = g.sep(lp)
    nx, ny, nz = g.sep(g.n("ShaderNodeNewGeometry").outputs["True Normal"])
    haut = g.m("GREATER_THAN", g.m("ABSOLUTE", nz), 0.6)      # l'axe z de Blender est le y de Roblox
    cote = g.m("GREATER_THAN", g.m("ABSOLUTE", nx), 0.6)
    u = g.mix(cote, x, z)
    v = g.mix(haut, y, z)
    u = g.mix(haut, u, x)

    def briques(l, h, joint, decal=0.5):
        b = g.n("ShaderNodeTexBrick", offset=decal)
        g.va(b.inputs["Vector"], g.comb(u, v, 0.0))
        b.inputs["Scale"].default_value = 1
        b.inputs["Brick Width"].default_value = l
        b.inputs["Row Height"].default_value = h
        b.inputs["Mortar Size"].default_value = joint
        b.inputs["Mortar Smooth"].default_value = 0.3
        b.inputs["Color1"].default_value = (0, 0, 0, 1)
        b.inputs["Color2"].default_value = (1, 1, 1, 1)
        b.inputs["Mortar"].default_value = (0.5, 0.5, 0.5, 1)
        return b.outputs["Fac"], g.sep(b.outputs["Color"])[0]
    n_grand, n_moyen, n_fin = g.bruit(lp, 0.16, 3), g.bruit(lp, 0.9, 4), g.bruit(lp, 7, 3, 0.65)
    coule = g.bruit(g.comb(g.m("MULTIPLY", x, 1.6), g.m("MULTIPLY", y, 0.12), g.m("MULTIPLY", z, 1.6)), 1.0, 3)
    j1, t1 = briques(2.6, 1.3, 0.07)
    j2, t2 = briques(4.2, 2.7, 0.035)
    j3, t3 = briques(9.0, 0.85, 0.045, 0.37)
    vo = g.n("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    tordu = g.n("ShaderNodeVectorMath", operation="ADD")
    g.va(tordu.inputs[0], lp)
    g.va(tordu.inputs[1], g.comb(g.m("MULTIPLY", n_moyen, 1.6), g.m("MULTIPLY", n_moyen, 1.6), g.m("MULTIPLY", n_moyen, 1.6)))
    g.va(vo.inputs["Vector"], tordu.outputs[0])
    vo.inputs["Scale"].default_value = 0.3
    fente = g.m("SUBTRACT", 1.0, g.pas(vo.outputs[0], 0.004, 0.03))

    joints = g.m("MAXIMUM", g.m("MULTIPLY", j1, bri), g.m("MAXIMUM", g.m("MULTIPLY", j2, pan), g.m("MULTIPLY", j3, pla)))
    teinte = g.m("ADD", g.m("MULTIPLY", g.m("SUBTRACT", t1, 0.5), bri),
                 g.m("ADD", g.m("MULTIPLY", g.m("SUBTRACT", t2, 0.5), g.m("MULTIPLY", pan, 0.6)), g.m("MULTIPLY", g.m("SUBTRACT", t3, 0.5), pla)))
    fentes = g.m("MULTIPLY", fente, fis)

    def ao(d, dedans=False):
        a = g.n("ShaderNodeAmbientOcclusion", samples=6, only_local=True, inside=dedans)
        a.inputs["Distance"].default_value = d
        return a.outputs["AO"]
    creux, creux2, arete = ao(0.7), ao(4.0), g.pas(g.m("SUBTRACT", 1.0, ao(0.14, True)), 0.25, 0.75)

    val = g.m("ADD", 1.0, g.m("ADD", g.m("MULTIPLY", g.m("SUBTRACT", n_grand, 0.5), 0.5),
                              g.m("MULTIPLY", g.m("ADD", g.m("SUBTRACT", n_fin, 0.5), g.m("SUBTRACT", n_moyen, 0.5)), g.m("MULTIPLY", grain, 0.9))))
    val = g.m("ADD", val, g.m("MULTIPLY", teinte, 0.42))
    val = g.m("MULTIPLY", val, g.m("MULTIPLY", g.mix(0.62, 1.0, creux), g.mix(0.45, 1.0, creux2)))
    val = g.m("MULTIPLY", val, g.m("SUBTRACT", 1.0, g.m("MULTIPLY", g.m("MAXIMUM", joints, fentes), 0.62)))
    fois = g.n("ShaderNodeVectorMath", operation="SCALE")
    g.va(fois.inputs[0], base)
    g.va(fois.inputs["Scale"], val)
    couleur = fois.outputs[0]
    # coulures et saleté, surtout dans les creux
    crasse = g.m("MULTIPLY", sal, g.m("ADD", g.m("MULTIPLY", g.pas(coule, 0.5, 0.75), 0.55), g.m("MULTIPLY", g.m("SUBTRACT", 1.0, creux2), 0.5)), borne=True)
    couleur = g.mixc(crasse, couleur, g.mixc(0.72, couleur, (0.012, 0.010, 0.010)))
    # arêtes usées, plus claires
    use = g.m("MULTIPLY", g.m("MULTIPLY", arete, usu), g.pas(g.m("ADD", n_moyen, g.m("MULTIPLY", n_fin, 0.4)), 0.5, 0.8), borne=True)
    clair = g.n("ShaderNodeVectorMath", operation="MULTIPLY_ADD")
    g.va(clair.inputs[0], base)
    clair.inputs[1].default_value = (1.7, 1.7, 1.7)
    clair.inputs[2].default_value = (0.07, 0.07, 0.075)
    couleur = g.mixc(g.m("MULTIPLY", use, 0.85), couleur, clair.outputs[0])

    r = g.m("ADD", rug, g.m("MULTIPLY", g.m("SUBTRACT", n_moyen, 0.5), g.m("MULTIPLY", grain, 0.9)))
    r = g.m("ADD", r, g.m("ADD", g.m("MULTIPLY", crasse, 0.3), g.m("MULTIPLY", g.m("MAXIMUM", joints, fentes), 0.3)))
    r = g.m("MINIMUM", g.m("MAXIMUM", g.mix(g.m("MULTIPLY", use, 0.6), r, 0.32), 0.08), 1.0)
    me = g.mix(g.m("MULTIPLY", crasse, 0.6), metal, 0.0)
    h = g.m("ADD", g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", n_fin, 0.4), n_moyen), g.m("MULTIPLY", grain, 0.09)),
            g.m("ADD", g.m("MULTIPLY", g.m("MAXIMUM", joints, fentes), -0.12), g.m("MULTIPLY", teinte, 0.03)))
    bump = g.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.9
    bump.inputs["Distance"].default_value = 1.0
    g.va(bump.inputs["Height"], h)
    return g, {"couleur": couleur, "mr": g.comb(0.0, r, me), "normale": bump.outputs[0]}


# ---------------------------------------------------------------------------
#  Des listes de sommets aux objets Blender
# ---------------------------------------------------------------------------
def vers_mesh(nom, v, f, lisse, orienter=True):
    me = bpy.data.meshes.new(nom)
    me.from_pydata([(p[0], -p[2], p[1]) for p in v], [], f)
    me.polygons.foreach_set("use_smooth", lisse)
    if orienter:
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
    return me


def objet(nom, me):
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def seul(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def cuire(carte, groupe, modeles, palette, taille, clarte=1.0):
    """Réunit les corps des modèles, les déplie et cuit une seule série de textures pour tous."""
    V, F, L, P, Q, LP = [], [], [], [], [], []
    for i, m in enumerate(modeles):
        v, f, mats, l = m.z["Corps"]
        base = len(V)
        V += [(p[0] + 600 * i, p[1], p[2]) for p in v]   # loin les uns des autres : pas d'ombre entre eux
        LP += v
        F += [tuple(base + a for a in q) for q in f]
        L += l
        P += mats
        Q += [i] * len(f)
    me = vers_mesh(f"Tout_{carte}_{groupe}", V, F, L, groupe != "Sol")
    o = objet(me.name, me)
    # `lp` : la position dans le modèle (repère Roblox), pour que les motifs collent aux formes
    a = me.attributes.new("lp", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.array(LP, np.float32).ravel())
    q = me.attributes.new("modele", "INT", "FACE")
    q.data.foreach_set("value", Q)
    tab = {k: [] for k in ("col", "p1", "p2", "p3")}
    for nom in P:
        c, metal, rug, grain, plus = palette[nom]
        g = plus.get
        tab["col"].append((*(min(0.85, lin(x) * clarte) for x in c[:3]), 1))
        tab["p1"].append((metal, rug, grain))
        tab["p2"].append((g("fissures", 0), g("briques", 0), g("panneaux", 0)))
        tab["p3"].append((g("planches", 0), g("usure", 0.5), g("salete", 0.5)))
    for k, x in tab.items():
        t = me.attributes.new(k, "FLOAT_COLOR" if k == "col" else "FLOAT_VECTOR", "FACE")
        t.data.foreach_set("color" if k == "col" else "vector", np.array(x, np.float32).ravel())
    # dépliage
    seul(o)
    me.uv_layers.new(name="UVMap")
    if groupe == "Sol":
        uv = me.uv_layers[0].data
        k = math.ceil(math.sqrt(len(modeles)))  # plusieurs sols : une case de la texture chacun
        for poly in me.polygons:
            for li in poly.loop_indices:
                p = LP[me.loops[li].vertex_index]
                i = Q[poly.index]
                uv[li].uv = ((i % k + p[0] / 32 + 0.5) / k, (i // k + 0.5 - p[2] / 32) / k) if abs(poly.normal.z) > 0.5 and poly.center.z > 0.055 else (0.002, 0.002)
    else:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=2.2 / taille, margin_method="FRACTION", rotate_method="AXIS_ALIGNED")
        bpy.ops.object.mode_set(mode="OBJECT")
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.render.threads_mode = "FIXED"
    sc.render.threads = int(os.environ.get("FILS", "4"))
    sc.render.bake.margin = 6
    sc.render.bake.use_selected_to_active = False
    g, sorties = materiau_cuisson()
    me.materials.append(g.mat)
    images = {}
    for canal, prise in sorties.items():
        img = bpy.data.images.new(f"{carte}_{groupe}_{canal}", taille, taille, alpha=False)
        img.colorspace_settings.name = "sRGB" if canal == "couleur" else "Non-Color"
        sortie = g.n("ShaderNodeOutputMaterial")
        if canal == "normale":
            e = g.n("ShaderNodeBsdfDiffuse")
            g.nt.links.new(prise, e.inputs["Normal"])
        else:
            e = g.n("ShaderNodeEmission")
            g.nt.links.new(prise, e.inputs[0])
        g.nt.links.new(e.outputs[0], sortie.inputs[0])
        cible = g.n("ShaderNodeTexImage", image=img)
        g.nt.nodes.active = cible
        cible.select = True
        sc.cycles.samples = {"couleur": 6, "mr": 4, "normale": 2}[canal]
        bpy.ops.object.bake(type="NORMAL" if canal == "normale" else "EMIT")
        for x in (sortie, e, cible):
            g.nt.nodes.remove(x)
        img.filepath_raw = os.path.join(DOSSIER, f"{carte}_{groupe}_{canal}.png")
        img.file_format = "PNG"
        img.save()
        images[canal] = img
    return o, images


def materiau_final(nom, images):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    m.use_backface_culling = True
    nt = m.node_tree
    nt.nodes.clear()
    s, b = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(b.outputs[0], s.inputs[0])
    t = {}
    for c, i in images.items():
        t[c] = nt.nodes.new("ShaderNodeTexImage")
        t[c].image = i
    nt.links.new(t["couleur"].outputs[0], b.inputs["Base Color"])
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(t["mr"].outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], b.inputs["Roughness"])
    nt.links.new(sep.outputs[2], b.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(t["normale"].outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    return m


def bornes(v):
    a = np.array(v)
    mi, ma = a.min(0), a.max(0)
    return [round(float(x), 4) for x in (mi + ma) / 2], [round(float(max(x, 0.02)), 4) for x in ma - mi]


def tris(f):
    return sum(len(q) - 2 for q in f)


def carte(nom):
    os.makedirs(DOSSIER, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    module = importlib.import_module(f"decors_{nom.lower()}")
    modeles = module.modeles()
    seulement = next((a.split("=")[1].split(",") for a in ARGS if a.startswith("--seul=")), None)
    if seulement:
        modeles = [m for m in modeles if m.nom in seulement]
    manifeste, objets, prets = {}, [], {}
    for m in modeles:
        lourd = {z: tris(d[1]) for z, d in m.z.items()}
        print(f"  {m.nom:22s} {lourd}")
        assert all(t <= 18000 for t in lourd.values()), f"{m.nom} trop lourd"
    if "--sans-cuire" not in ARGS:
        for groupe, taille in (("Decor", 2048 if nom != "Commun" else 1024), ("Sol", 1024)):
            lot = [m for m in modeles if "Corps" in m.z and (m.nom.endswith("Sol") == (groupe == "Sol"))]
            if groupe == "Sol" and len(lot) > 1:
                taille = 2048
            if not lot:
                continue
            o, images = cuire(nom, groupe, lot, module.PALETTE, taille // 4 if BROUILLON else taille, getattr(module, "CLARTE", 1.0))
            mat = materiau_final(f"{nom}_{groupe}", images)
            for i, m in enumerate(lot):
                bm = bmesh.new()
                bm.from_mesh(o.data)
                c = bm.faces.layers.int["modele"]
                bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[c] != i], context="FACES")
                bmesh.ops.translate(bm, vec=(-600 * i, 0, 0), verts=bm.verts)
                if groupe == "Sol":  # le relief est dans la texture : une simple plaque suffit
                    bm.clear()
                    uv = bm.loops.layers.uv.verify()
                    w = {(x, y, z): bm.verts.new((x * 16, y * 16, z * 0.05)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)}
                    for q in (((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)), ((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)),
                              ((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)), ((-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1))):
                        face = bm.faces.new([w[k] for k in q])
                        for coin in face.loops:
                            k = math.ceil(math.sqrt(len(lot)))
                            coin[uv].uv = ((i % k + coin.vert.co.x / 32.06 + 0.5) / k, (i // k + coin.vert.co.y / 32.06 + 0.5) / k)
                bmesh.ops.triangulate(bm, faces=bm.faces)
                me = bpy.data.meshes.new(f"D_{m.nom}_Corps")
                bm.to_mesh(me)
                bm.free()
                for a in ("lp", "modele", "col", "p1", "p2", "p3"):
                    if a in me.attributes:
                        me.attributes.remove(me.attributes[a])
                me.materials.clear()
                me.materials.append(mat)
                prets[m.nom] = me
            bpy.data.objects.remove(o)
    simples, x = {}, 0.0
    for m in modeles:
        pieces = {}
        if "Sol" == m.nom[-3:]:
            m.z = {"Corps": ([(a, b, c) for a in (-16, 16) for b in (-0.05, 0.05) for c in (-16, 16)], [(0, 1, 2)] * 10, [], [])}
        tous = [p for z in m.z.values() for p in z[0]]
        c, t = bornes(tous)
        x += t[0] / 2 + 4
        decale = round(x - c[0], 3)  # les modèles sont rangés l'un à côté de l'autre, pour s'y retrouver
        x += t[0] / 2 + 4
        for zone, (v, f, mats, l) in sorted(m.z.items()):
            centre, taille = bornes(v)
            nom_piece = f"D_{m.nom}_{zone}"
            if zone == "Corps" and m.nom in prets:
                me = prets[m.nom]
            else:
                me = vers_mesh(nom_piece, v, f, l)
                if zone not in simples:
                    simples[zone] = bpy.data.materials.new(zone)
                me.materials.append(simples[zone])
            objets.append((nom_piece, me, decale))
            pieces[zone] = {"centre": centre, "taille": taille, "tris": tris(f)}
        manifeste[m.nom] = {"x": decale, "centre": c, "taille": t, "pieces": pieces}
    bpy.ops.object.select_all(action="DESELECT")
    for n, me, decale in objets:
        o = objet(n, me)
        o.location = (decale, 0, 0)
        me.name = n
        o.select_set(True)
    exporter(os.path.join(DOSSIER, f"{nom}.glb"))
    json.dump(manifeste, open(os.path.join(DOSSIER, f"{nom}.json"), "w"), indent=1)
    print(f"{nom} : {len(modeles)} modèles, {len(objets)} meshes, {sum(p['tris'] for m in manifeste.values() for p in m['pieces'].values())} triangles")


def exporter(chemin):
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_image_format="JPEG", export_jpeg_quality=88, export_animations=False, export_normals=True,
                              export_materials="EXPORT", export_attributes=False)


def assembler(seulement=None):
    """Réunit les cartes, paquet par paquet. seulement : ne réexporte que ce paquet (la liste, elle, est toujours complète)."""
    tout = {}
    for rang, (paquet, cartes) in enumerate(PAQUETS.items(), 1):
        for nom in cartes:
            chemin = os.path.join(DOSSIER, f"{nom}.json")
            if not os.path.exists(chemin):
                print("  manque", nom)
                continue
            for modele, d in json.load(open(chemin)).items():
                tout[modele] = {"carte": nom, "paquet": rang, **d}
        if seulement and paquet != seulement:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        for nom in cartes:
            avant = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(DOSSIER, f"{nom}.glb"))
            nouveaux = {o.name: o for o in set(bpy.data.objects) - avant}
            for modele, d in tout.items():
                if d["carte"] == nom:
                    for zone in d["pieces"]:  # une rangée par carte
                        nouveaux[f"D_{modele}_{zone}"].location.y += 260 * cartes.index(nom)
        bpy.ops.object.select_all(action="SELECT")
        exporter(os.path.join(EXPORT, f"{paquet}.glb"))
        print(f"{paquet} : {os.path.getsize(os.path.join(EXPORT, paquet + '.glb')) / 1e6:.1f} Mo")
    v = lambda t: "V(" + ", ".join(f"{a:g}" for a in t) + ")"
    L = ["--!strict", "-- 🏗️ LES DÉCORS 3D DES CARTES : la liste des modèles de blender/export/VelociteDecors.glb et VelociteDecors2.glb.",
         "-- Fichier généré par blender/generer_decors.py : ne pas modifier à la main.", "",
         "local V = Vector3.new", "",
         "export type Piece = { centre: Vector3, taille: Vector3 }",
         "export type Modele = { carte: string, paquet: number, x: number, centre: Vector3, taille: Vector3, pieces: { [string]: Piece } }", "",
         "return {"]
    for m, d in tout.items():
        L.append(f'\t{m} = {{ carte = "{d["carte"]}", paquet = {d["paquet"]}, x = {d["x"]:g}, centre = {v(d["centre"])}, taille = {v(d["taille"])}, pieces = {{')
        for z, p in d["pieces"].items():
            L.append(f'\t\t{z} = {{ centre = {v(p["centre"])}, taille = {v(p["taille"])} }},')
        L.append("\t} },")
    L.append("} :: { [string]: Modele }")
    open(os.path.join(ICI, "..", "src", "shared", "Decors3D.luau"), "w").write("\n".join(L) + "\n")
    print(f"{len(tout)} modèles, {sum(len(d['pieces']) for d in tout.values())} meshes")


if "assembler" in ARGS:
    assembler(next((a for a in ARGS if a in PAQUETS), None))
for c in CARTES:
    if c in ARGS:
        carte(c)
