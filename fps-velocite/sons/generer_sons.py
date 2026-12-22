"""
VÉLOCITÉ — fabrique tous les bruitages à partir de VRAIS ENREGISTREMENTS

Les sons viennent du dossier sources/ : de vraies armes enregistrées au stand de tir, de vrais
mécanismes, pas, chocs et métaux, tous libres de droits (CC0, voir sources/SOURCES.md).
Ici on les découpe, on les superpose et on les mixe, comme pour un vrai jeu de tir :
  - un tir = le coup de feu réel + le grave d'une arme plus grosse + son écho ;
  - la mécanique (pompe, verrou, chargeur) est jouée à part, calée sur les animations ;
  - AUCUNE note qui monte ou descend (« piou », « boing ») : que des bruits.
La plupart des sons ont plusieurs VARIANTES : le jeu en tire une au hasard.

Produit :
  - sons/VelociteAudio.ogg        : UN SEUL fichier qui contient tous les sons
                                    (une seule importation dans Roblox, un seul ID à copier) ;
  - sons/separes/*.ogg            : chaque son à part, pour les écouter ;
  - ../src/shared/SonsAtlas.luau  : où se trouve chaque variante dans le fichier.

Lancer :  python sons/generer_sons.py      (il faut numpy, scipy et soundfile)
"""

import os
import shutil

import numpy as np
import soundfile as sf
from scipy import signal

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.dirname(ICI)
SR = 44100
rng = np.random.default_rng(2026)


# ---------------------------------------------------------------------------
# Briques de base
# ---------------------------------------------------------------------------
def n_(d):
    return max(1, int(round(d * SR)))


def t_(d):
    return np.arange(n_(d)) / SR


def alea(a, b):
    return float(rng.uniform(a, b))


def bruit(d):
    return rng.standard_normal(n_(d)) * 0.35


def bruit_colore(d, pente):
    """pente 1 = bruit rose, 2 = bruit brun (plus sourd)."""
    n = n_(d)
    spectre = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = f[1]
    spectre /= f ** (pente / 2)
    x = np.fft.irfft(spectre, n)
    return x / (np.max(np.abs(x)) + 1e-9) * 0.8


def dec(d, demi_vie, attaque=0.0006):
    """Enveloppe : montée très courte puis décroissance exponentielle."""
    t = t_(d)
    e = np.exp(-t * np.log(2) / demi_vie)
    if attaque > 0:
        e *= np.clip(t / attaque, 0, 1)
    return e


def courbe(d, points):
    """Enveloppe par points [(temps, valeur), ...]."""
    ts, vs = zip(*points)
    return np.interp(t_(d), ts, vs)


def ajuster(f, n):
    if np.ndim(f) == 0:
        return np.full(n, float(f))
    f = np.asarray(f, dtype=float)
    if len(f) >= n:
        return f[:n]
    return np.concatenate([f, np.full(n - len(f), f[-1])])


# --- filtres (biquads « RBJ », avec résonance, fréquence fixe ou qui bouge) ---
def _coefs(type_, f, q):
    f = min(max(f, 20.0), SR * 0.47)
    w = 2 * np.pi * f / SR
    cw, sw = np.cos(w), np.sin(w)
    al = sw / (2 * q)
    if type_ == "bas":
        b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]
    elif type_ == "haut":
        b = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2]
    elif type_ == "bande":
        b = [al, 0.0, -al]
    else:
        raise ValueError(type_)
    a = [1 + al, -2 * cw, 1 - al]
    return np.array(b) / a[0], np.array(a) / a[0]


def flt(x, type_, freq, q=0.707, bloc=32):
    if np.ndim(freq) == 0:
        b, a = _coefs(type_, float(freq), q)
        return signal.lfilter(b, a, x)
    f = ajuster(freq, len(x))
    y = np.zeros_like(x)
    zi = np.zeros(2)
    for i in range(0, len(x), bloc):
        b, a = _coefs(type_, float(f[i]), q)
        y[i:i + bloc], zi = signal.lfilter(b, a, x[i:i + bloc], zi=zi)
    return y


def sat(x, force=2.0):
    return np.tanh(x * force) / np.tanh(force)


def mix(*pistes):
    n = max(len(p) for p in pistes)
    y = np.zeros(n)
    for p in pistes:
        y[:len(p)] += p
    return y


def a(secondes, x):
    """Place x à partir de `secondes`."""
    return np.concatenate([np.zeros(n_(secondes) if secondes > 0 else 0), x])


def arene(x, duree=1.0, humide=0.25, sombre=5000, echos=()):
    """Réverbération d'une grande arène en métal : premières réflexions + queue qui s'assombrit,
    plus des échos lointains éventuels [(retard, niveau), ...]."""
    n = n_(duree)
    ir = np.zeros(n)
    for _ in range(14):  # premières réflexions
        r = alea(0.006, 0.075)
        ir[n_(r)] += alea(-1, 1) * (1 - r / 0.09) * 0.6
    queue = bruit(duree)
    graves = flt(queue, "bas", 700) * dec(duree, duree / 5.5, 0.004)
    mediums = flt(queue, "bande", 1800, 0.5) * dec(duree, duree / 8, 0.004)
    aigus = flt(queue, "haut", sombre) * dec(duree, duree / 16, 0.004)
    ir += (graves * 1.2 + mediums + aigus * 0.5) * 0.5
    ir = flt(ir, "bas", sombre)
    w = signal.fftconvolve(x, ir)
    w /= np.sqrt(np.sum(ir ** 2)) * 6 + 1e-9
    y = mix(x, w * humide * 4)
    for retard, niveau in echos:
        e = flt(flt(x, "bas", 2500), "haut", 200) * niveau
        y = mix(y, a(retard, e))
    return y


def _bande(x, type_, f):
    """Filtre sans déphasage (aller-retour) : on peut soustraire les bandes proprement."""
    sos = signal.butter(2, f / (SR / 2), btype="low" if type_ == "bas" else "high", output="sos")
    return signal.sosfiltfilt(sos, x)


def equilibrer(x, grave_max=0.55, aigu_min=0.12, aigu_max=0.45):
    """Équilibre graves / médiums / aigus (part de l'énergie) : sans ça, les basses écrasent tout et
    le son paraît sourd sur des haut-parleurs d'ordinateur ou de téléphone."""
    for _ in range(3):
        grave = _bande(x, "bas", 150)
        aigu = _bande(x, "haut", 2000)
        reste = x - grave - aigu
        eg, ea, er = (np.sum(b ** 2) + 1e-12 for b in (grave, aigu, reste))
        total = eg + ea + er
        gg = 1.0
        if eg / total > grave_max:  # trop de graves : on les baisse
            gg = np.sqrt(grave_max * (ea + er) / ((1 - grave_max) * eg))
        eg2 = eg * gg ** 2
        total2 = eg2 + ea + er
        ga = 1.0
        if ea / total2 < aigu_min:  # trop sourd : on remonte les aigus (au plus +12 dB)
            ga = min(4.0, np.sqrt(aigu_min * (eg2 + er) / ((1 - aigu_min) * ea)))
        elif ea / total2 > aigu_max:  # trop criard
            ga = np.sqrt(aigu_max * (eg2 + er) / ((1 - aigu_max) * ea))
        x = grave * gg + reste + aigu * ga
    return x


def finir(x, densite=1.4, crete=0.89, equilibre=(0.55, 0.12, 0.45), puissance=0.0):
    """Mastering : retire le très grave inutile, équilibre, densifie (comme un compresseur), normalise."""
    x = flt(flt(x, "haut", 42), "haut", 42)  # le très grave inaudible prend de la place pour rien
    if equilibre:
        marge = n_(0.03)  # les filtres aller-retour débordent un peu avant le début : on les laisse faire
        x = equilibrer(np.concatenate([np.zeros(marge), x]), *equilibre)[marge:]
    # fondus aux extrémités (pas de clic), puis densité et niveau
    m = min(len(x) // 4, n_(0.02))
    x[-m:] *= np.linspace(1, 0, m) ** 2
    x[: n_(0.0008)] *= np.linspace(0, 1, n_(0.0008))
    x = x / (np.max(np.abs(x)) + 1e-9)
    if puissance:
        # puissance = niveau moyen visé pendant les 120 premières millisecondes
        debut = x[: n_(0.12)]
        for _ in range(12):
            if np.sqrt(np.mean(debut ** 2)) >= puissance:
                break
            x = np.tanh(x * 1.35) / np.tanh(1.35)
            debut = x[: n_(0.12)]
    if densite:
        x = sat(x, densite)
    return x / (np.max(np.abs(x)) + 1e-9) * crete


def couper_silence(x, seuil=10 ** (-62 / 20)):
    """Retire la fin quasi silencieuse (le fichier reste court)."""
    au_dessus = np.nonzero(np.abs(x) > seuil)[0]
    if len(au_dessus) == 0:
        return x
    return x[: min(len(x), au_dessus[-1] + n_(0.01))]


def boucle_parfaite(x, fondu_s=0.12):
    """Fait boucler un son sans clic (fondu à puissance constante de la fin dans le début)."""
    n = n_(fondu_s)
    debut, fin = x[:n], x[-n:]
    r = np.linspace(0, np.pi / 2, n)
    corps = x[n:-n]
    return np.concatenate([corps, fin * np.cos(r) + debut * np.sin(r)])


# ---------------------------------------------------------------------------
# Catalogue des sons
# ---------------------------------------------------------------------------
SONS = {}  # nom -> {"variantes": [signal, ...], "boucle": bool, "volume": float}


def son(nom, volume=1.0, variantes=1, boucle=False, densite=1.4, equilibre=(0.55, 0.12, 0.45), puissance=0.0):
    def deco(fn):
        liste = []
        for k in range(variantes):
            x = fn(k)
            if boucle:
                x = boucle_parfaite(flt(x, "haut", 28))
                x = x / (np.quantile(np.abs(x), 0.995) + 1e-9)  # boucle bien pleine, sans pics isolés
                x = np.tanh(x * 0.9) * 0.85
            else:
                x = couper_silence(finir(x, densite, equilibre=equilibre, puissance=puissance))
            liste.append(x.astype(np.float32))
        SONS[nom] = {"variantes": liste, "boucle": boucle, "volume": volume}
        return fn
    return deco


# ===================== VRAIS SONS =====================
_CACHE = {}


def src(nom, vitesse=1.0, debut=0.0, duree=None, gain=1.0):
    """Un enregistrement du dossier sources/. vitesse < 1 : plus lent et plus grave (arme plus grosse)."""
    if nom not in _CACHE:
        x, sr = sf.read(os.path.join(ICI, "sources", nom + ".flac"))
        assert sr == SR
        # le son commence pile sur son attaque : aucune latence dans le jeu
        if nom != "aspiration":
            depart = int(np.argmax(np.abs(x) > 0.07 * np.max(np.abs(x))))
            x = x[max(0, depart - n_(0.002)):]
        _CACHE[nom] = x
    x = _CACHE[nom][int(debut * SR):]
    if vitesse != 1.0:
        n = int(len(x) / vitesse)
        x = np.interp(np.arange(n) * vitesse, np.arange(len(x)), x)
    if duree is not None:
        x = x[: n_(duree)].copy()
        m = min(len(x) // 3, n_(0.06))
        x[-m:] *= np.linspace(1, 0, m) ** 1.5
    return x * gain


def bas(x, f, q=0.707):
    return flt(flt(x, "bas", f, q), "bas", f, q)


def haut(x, f, q=0.707):
    return flt(flt(x, "haut", f, q), "haut", f, q)


def fondu(x, demi_vie, tenue=0.0):
    """Raccourcit la fin d'un son : tenue, puis décroissance."""
    t = np.maximum(0, np.arange(len(x)) / SR - tenue)
    return x * np.exp(-t * np.log(2) / demi_vie)


def compresser(x, seuil=0.12, rapport=4.0, relache=0.09, attaque=0.004):
    """Rapproche l'écho et le corps du claquement : le tir paraît énorme sans être plus fort."""
    e = np.abs(x) / (np.max(np.abs(x)) + 1e-9)
    # suiveur d'enveloppe par blocs (assez précis et rapide)
    bloc = 16
    m = len(e) // bloc + 1
    pics = np.max(np.pad(e, (0, m * bloc - len(e))).reshape(m, bloc), axis=1)
    env = np.zeros(m)
    v = 0.0
    ca, cr = np.exp(-bloc / (attaque * SR)), np.exp(-bloc / (relache * SR))
    for i, p in enumerate(pics):
        c = ca if p > v else cr
        v = c * v + (1 - c) * p
        env[i] = v
    env = np.interp(np.arange(len(x)) / bloc, np.arange(m), env)
    gain = np.where(env > seuil, (env / seuil) ** (1 / rapport - 1), 1.0)
    return x / (np.max(np.abs(x)) + 1e-9) * gain


def nappe(noms, d, vitesse=1.0, grain=0.11, coupe=(120, 6000)):
    """Texture continue faite de centaines de petits morceaux de vrais sons (glissade, câble…)."""
    x = np.zeros(n_(d + grain))
    fen = np.hanning(n_(grain))
    for t0 in np.arange(0, d, grain / 5):
        s = src(noms[rng.integers(len(noms))], vitesse * alea(0.92, 1.08))
        k = int(alea(0, max(1, len(s) * 0.6 - len(fen))))
        g = s[k:k + len(fen)]
        g = g / (np.sqrt(np.mean(g ** 2)) + 1e-3)
        i = n_(t0) if t0 > 0 else 0
        x[i:i + len(g)] += g * fen[: len(g)] * alea(0.6, 1.0)
    x = x[: n_(d)]
    return bas(haut(x, coupe[0]), coupe[1])


def coup_de_feu(crack, corps, duree, grave=0.5, vitesse=1.0, echo=0.16, demi_vie=0.16):
    """Assemble un tir : claquement réel + corps d'une plus grosse arme + écho naturel de l'arène."""
    c = src(crack, vitesse, duree=duree)
    g = bas(src(corps, vitesse * 0.55, duree=duree), 230) * 2.6
    x = mix(compresser(c), compresser(g, 0.2, 3) * grave)
    x = fondu(x, demi_vie, 0.05)
    return arene(x, 0.9, echo, 4200)[: n_(duree)]


# ===================== ARMES =====================
TIR = dict(densite=1.5, equilibre=(0.42, 0.16, 0.4), puissance=0.34)


@son("pulsar_tir", volume=0.5, variantes=6, **TIR)
def _(k):
    # AR-15 + corps d'AK-47 : sec, court (10 tirs par seconde)
    x = coup_de_feu(f"tir_ar15_{(2, 3, 4)[k % 3]}", f"tir_ak47_{k % 4 + 1}", 0.62, 0.55, alea(0.97, 1.03), 0.1, 0.075)
    return mix(x, haut(src(f"tir_ak47_{(k + 1) % 4 + 1}", 1.04, duree=0.25), 900) * 0.5)


@son("eventail_tir", volume=0.85, variantes=4, **TIR)
def _(k):
    # deux fusils à pompe superposés
    x = coup_de_feu(f"tir_pompe_{k + 1}", f"tir_pompe_{(k + 2) % 5 + 1}", 1.25, 0.85, 0.94, 0.16, 0.17)
    return mix(x, fondu(src("tir_pompe2_1", 0.9, duree=0.6), 0.1) * 0.6)


@son("aiguille_tir", volume=0.9, variantes=3, **TIR)
def _(k):
    # Mosin-Nagant + carabine de précision : claque et résonne loin
    x = coup_de_feu(f"tir_mosin_{k + 1}", f"tir_sniper_{k % 3 + 1}", 2.0, 0.9, 0.92, 0.24, 0.3)
    return mix(x, a(0.012, haut(src("tir_ar15_4", 1.1, duree=0.3), 1500) * 0.55), a(0.16, bas(src("tir_mosin_2", 0.8, duree=1.4), 1200) * 0.16))


@son("comete_tir", volume=0.85, variantes=2, densite=1.5, equilibre=(0.5, 0.1, 0.35), puissance=0.32)
def _(k):
    # départ lourd + souffle du moteur qui s'éloigne
    depart = compresser(bas(src(f"tir_mosin_{k + 1}", 0.55, duree=0.7), 1500), 0.15, 4)
    jet = bas(src("air_2", 0.75, duree=0.95), 4200) * 0.45
    gaz = flt(bruit(1.0), "bande", 900, 0.5) * courbe(1.0, [(0, 0), (0.03, 1), (0.25, 0.5), (1, 0)]) * 0.4
    return fondu(arene(mix(depart * 1.3, jet, gaz, src("choc_4", 0.7) * 0.4), 0.9, 0.14, 3500), 0.22, 0.12)[: n_(1.3)]


@son("explosion", volume=1.0, variantes=3, densite=1.5, equilibre=(0.55, 0.08, 0.35), puissance=0.36)
def _(k):
    boum = compresser(src(f"tir_pompe_{k + 1}", 0.38, duree=1.9), 0.1, 5, 0.2)
    corps = compresser(src("explosion", (0.6, 0.55, 0.66)[k], duree=1.0), 0.15, 4) * 0.9
    ciel = a(0.08, bas(src("tonnerre", 1.1, duree=1.9), 900)) * 0.6
    debris = a(0.22, fondu(src(("gravats", "gravats_2", "roche")[k], 0.85), 0.5)) * 0.35
    x = arene(mix(fondu(boum, 0.16, 0.1), fondu(corps, 0.12, 0.05), fondu(ciel, 0.35, 0.1), debris), 1.4, 0.16, 3000)
    return fondu(x, 0.32, 0.15)[: n_(2.2)]


@son("roquette_vol", volume=0.45, boucle=True)
def _(k):
    d = 1.6
    return bas(haut(bruit(d), 180), 2600) * 1.2 + flt(bruit(d), "bande", 420, 1.2) + nappe(["air_1", "air_2"], d, 0.9) * 0.12


# ===================== RECHARGE (calée sur les animations) =====================
MECA = dict(densite=1.7, equilibre=(0.3, 0.2, 0.6))


@son("recharge_sortie", volume=0.6, variantes=2, **MECA)
def _(k):
    # bouton pressé, chargeur qui glisse hors du puits
    return mix(src("outil_11", 1.1, duree=0.12) * 0.5, a(0.035, src("chargeur_entre_2", (0.86, 0.92)[k])), a(0.09, src("tissu_glisse", 1.2, duree=0.25) * 0.25))


@son("recharge_entree", volume=0.75, variantes=2, **MECA)
def _(k):
    # le chargeur claque en place
    return mix(src("chargeur_entre_1", (0.95, 1.0)[k]), a(0.012, src("pistolet_1", 0.9, duree=0.2) * 0.7), a(0.004, bas(src("choc_1", 0.9, duree=0.2), 500) * 0.8))


@son("recharge_culasse", volume=0.7, variantes=2, **MECA)
def _(k):
    return src("culasse_fusil", (1.0, 1.06)[k])


@son("recharge_verrou", volume=0.7, variantes=2, **MECA)
def _(k):
    # verrou de sniper : lever, tirer, pousser, rabattre
    return mix(src("outil_11", 0.95, duree=0.15) * 0.6, a(0.1, src("pompe_arriere", 1.12) * 0.8), a(0.27, src("pompe_avant", 1.15) * 0.85), a(0.34, src("culasse_2", 1.0, duree=0.2) * 0.5))


@son("recharge_pompe", volume=0.75, variantes=2, **MECA)
def _(k):
    v = (1.0, 0.96)[k]
    return mix(src("pompe_arriere", v), a(0.16, src("pompe_avant", v)), a(0.17, bas(src("choc_1", 1.0, duree=0.15), 600) * 0.4))


@son("recharge_cartouche", volume=0.6, variantes=3, **MECA)
def _(k):
    return mix(src("cartouche", (0.95, 1.0, 1.06)[k]), a(0.07, src("outil_12", 1.2, duree=0.1) * 0.35))


@son("recharge_roquette", volume=0.75, **MECA)
def _(k):
    # la roquette racle le tube puis bute au fond
    racle = nappe(["metal_ferme", "outil_7"], 0.24, 0.8, 0.05, (250, 4500)) * courbe(0.24, [(0, 0), (0.05, 0.5), (0.24, 0.9)]) * 0.07
    return mix(racle, a(0.21, src("metal_claque", 0.75) * 1.0), a(0.215, bas(src("choc_5", 0.7), 400)))


@son("changer_arme", volume=0.5, variantes=2, **MECA)
def _(k):
    return mix(src("tissu_glisse", (1.3, 1.45)[k]) * 0.8, a(0.13, src(("pistolet_2", "outil_8")[k], 1.0, duree=0.22) * 0.6))


@son("vide", volume=0.55, variantes=2, **MECA)
def _(k):
    return src(("outil_11", "outil_12")[k], 1.15, duree=0.14)


# ===================== IMPACTS ET DÉGÂTS =====================
@son("impact", volume=0.42, variantes=6, densite=1.8, equilibre=(0.3, 0.2, 0.55))
def _(k):
    # balle dans le métal ou le béton
    base = src(("ferraille_1", "ferraille_2", "ferraille_5", "metal_4", "metal_5", "metal_2")[k], alea(1.05, 1.25), duree=0.3)
    return mix(fondu(base, 0.05, 0.015), fondu(src("pierre", 1.3, duree=0.2), 0.04) * 0.6, fondu(haut(src("tir_ak47_1", 1.3, duree=0.08), 2500), 0.015) * 0.4)


@son("touche", volume=0.6, variantes=3, densite=1.6, equilibre=(0.3, 0.2, 0.55), puissance=0.2)
def _(k):
    # confirmation : un « tac » sec et mat
    return mix(fondu(src(f"coup_{(3, 5, 12)[k]}", 1.3, duree=0.12), 0.022), fondu(src("outil_12", 1.35, duree=0.06), 0.012) * 0.6)


@son("touche_tete", volume=0.7, variantes=2, densite=1.6, equilibre=(0.3, 0.25, 0.6), puissance=0.22)
def _(k):
    # plus sec, avec un éclat de casque
    return mix(fondu(src("coup_5", 1.2, duree=0.14), 0.03), fondu(haut(src(("metal_2", "metal_1")[k], 1.3, duree=0.25), 1200), 0.045) * 0.8)


@son("elimination", volume=0.75, variantes=2, densite=2.0, equilibre=(0.5, 0.12, 0.4))
def _(k):
    return arene(mix(src(f"coup_{(1, 8)[k]}", 0.8, duree=0.5), bas(src("choc_6", 0.6, duree=0.5), 300), a(0.02, src("chair_1", 0.9, duree=0.3) * 0.5), fondu(src("metal_4", 0.8, duree=0.4), 0.08) * 0.35), 0.5, 0.12, 3000)[: n_(0.7)]


@son("degats", volume=0.65, variantes=3, densite=1.9, equilibre=(0.45, 0.1, 0.35))
def _(k):
    return mix(fondu(src(("chair_1", "chair_2", "chair_1")[k], (0.9, 1.0, 1.1)[k], duree=0.3), 0.07), bas(src(f"coup_{(11, 3, 12)[k]}", 0.8, duree=0.3), 700) * 0.7)


# ===================== MOUVEMENT =====================
PAS = dict(densite=1.6, equilibre=(0.45, 0.12, 0.4))


def un_pas(k, v=1.0):
    """Une vraie semelle sur un sol dur."""
    return fondu(src(f"pas_{k % 5 + 1}", v * alea(0.94, 1.06), duree=0.3), 0.07, 0.07)


@son("pas", volume=0.34, variantes=8, **PAS)
def _(k):
    return mix(un_pas(k), bas(src(f"coup_{(3, 11, 12, 8)[k % 4]}", 0.85, duree=0.14), 260) * 0.35)


@son("saut", volume=0.42, variantes=3, **PAS)
def _(k):
    # appui + tissu
    return mix(un_pas(k + 1, 0.9), a(0.03, src(f"swish_{(1, 3, 8)[k]}", 0.55) * 0.4), a(0.02, src("tissu", 1.1) * 0.5))


@son("double_saut", volume=0.55, variantes=2, densite=1.7, equilibre=(0.35, 0.15, 0.5))
def _(k):
    # bouffée d'air comprimé des bottes
    return mix(fondu(src("air_3", (0.7, 0.78)[k]), 0.08, 0.04), a(0.02, src("souffle_vif", 0.8) * 0.5), bas(src("choc_4", 0.8, duree=0.2), 350) * 0.6)


@son("atterrissage", volume=0.6, variantes=3, densite=1.8, equilibre=(0.5, 0.1, 0.35))
def _(k):
    return mix(un_pas(k, 0.8), a(0.018, un_pas(k + 2, 0.86)) * 0.8, bas(src(f"choc_{(1, 5, 6)[k]}", 0.75, duree=0.35), 420) * 0.9, a(0.02, src("tissu", 1.0) * 0.4))


@son("glissade", volume=0.38, boucle=True)
def _(k):
    # semelles et tissu qui raclent le sol
    d = 1.5
    return nappe(["tissu_glisse", "gravier", "gravats_2"], d, 0.8, 0.09, (160, 3800)) * 0.5 + bas(haut(bruit(d), 90), 500) * 0.9


@son("course_murale", volume=0.42, boucle=True)
def _(k):
    # pas rapides sur du métal ; 0,12 s de marge pour le raccord de la boucle
    d = 1.12
    x = np.zeros(n_(d + 0.4))
    for i in range(5):
        p = mix(un_pas(i, 1.05), fondu(bas(src("metal_ferme", 0.9, duree=0.25), 1200), 0.05) * 0.4)
        j = n_(0.06 + i * 0.2)
        x[j:j + len(p)] += p[: len(x) - j]
    return x[: n_(d)] + bas(haut(bruit(d), 200), 1500) * 0.05


@son("saut_mural", volume=0.6, variantes=2, **PAS)
def _(k):
    return mix(un_pas(k + 2, 0.85), fondu(bas(src("metal_ferme", 0.85, duree=0.3), 1500), 0.06) * 0.5, a(0.03, src(f"swish_{(7, 9)[k]}", 0.6) * 0.5))


@son("dash", volume=0.65, variantes=3, densite=1.7, equilibre=(0.35, 0.15, 0.5))
def _(k):
    # air déchiré, sans aucune note
    return mix(src("souffle_vif", (0.72, 0.78, 0.68)[k]), a(0.02, src(f"swish_{(7, 9, 3)[k]}", 0.5) * 0.6), fondu(src("air_3", 0.85), 0.05) * 0.5, bas(src("choc_4", 0.7, duree=0.22), 300) * 0.7)


@son("grappin_tir", volume=0.6, **MECA)
def _(k):
    # pistolet à air + câble qui file
    file_ = nappe(["cliquet"], 0.4, 1.6, 0.04, (700, 7000)) * courbe(0.4, [(0, 0), (0.03, 1), (0.4, 0)]) * 0.05
    return mix(fondu(src("air_3", 1.1), 0.05), src("choc_5", 1.1, duree=0.15) * 0.5, a(0.03, file_), src("culasse_2", 1.1, duree=0.2) * 0.4)


@son("grappin_traction", volume=0.35, boucle=True)
def _(k):
    # treuil : cliquets rapides
    d = 1.12
    x = np.zeros(n_(d + 0.2))
    for i in range(28):
        c = fondu(src("outil_11", alea(1.2, 1.35), duree=0.05), 0.01) * alea(0.6, 1)
        j = n_(0.005 + i * 0.04)
        x[j:j + len(c)] += c
    return x[: n_(d)] * 0.6 + bas(haut(bruit(d), 250), 1800) * 0.2


@son("trampoline", volume=0.65, variantes=2, densite=1.8, equilibre=(0.45, 0.12, 0.45))
def _(k):
    # vérin pneumatique : choc + décharge d'air
    return mix(src("choc_6", 0.75, duree=0.35), src("metal_claque", 0.8, duree=0.35) * 0.4, a(0.02, src("air_2", (0.9, 0.98)[k], duree=0.6) * 0.9), a(0.02, src("souffle_moyen", 0.95) * 0.5))


@son("vent", volume=0.5, boucle=True)
def _(k):
    d = 2.6
    x = bas(haut(bruit(d), 140), 900) + bas(haut(bruit(d), 700), 3200) * 0.35
    t = np.arange(len(x)) / SR
    return x * (1 + 0.18 * np.sin(2 * np.pi * t / 1.24) + 0.1 * np.sin(2 * np.pi * t / 0.62 + 1))


@son("escalade", volume=0.5, variantes=2, **PAS)
def _(k):
    # la main attrape le rebord, le corps suit
    return mix(src(f"coup_{(11, 12)[k]}", 1.0, duree=0.15) * 0.7, a(0.08, src("tissu_glisse", 1.1) * 0.7), a(0.2, un_pas(k, 0.95) * 0.7))


@son("frappe_sol", volume=0.95, variantes=2, densite=1.5, equilibre=(0.55, 0.08, 0.35), puissance=0.4)
def _(k):
    return arene(mix(compresser(src("choc_1", 0.5, duree=0.9), 0.15, 4), compresser(bas(src(f"tir_pompe_{k + 2}", 0.4, duree=0.9), 500), 0.15, 4) * 0.9, a(0.06, src(("roche", "gravats")[k], 0.85, duree=0.9) * 0.45)), 0.9, 0.16, 2500)[: n_(1.3)]


@son("chute_rapide", volume=0.55, equilibre=(0.35, 0.12, 0.45))
def _(k):
    return src("souffle_lent", 1.25)


# ===================== PARTIE ET INTERFACE =====================
@son("soin", volume=0.55, equilibre=(0.3, 0.15, 0.5))
def _(k):
    # seringue : clic, piston, souffle
    return mix(src("pistolet_1", 1.1, duree=0.15) * 0.6, a(0.1, fondu(src("air_2", 1.3, duree=0.45), 0.12, 0.1) * 0.6), a(0.3, src("outil_12", 1.1, duree=0.12) * 0.4))


@son("apparition", volume=0.55, equilibre=(0.45, 0.1, 0.4))
def _(k):
    return mix(src("aspiration", 1.2) * 0.7, a(0.42, bas(src("choc_6", 0.7, duree=0.5), 900)), a(0.42, src("tissu", 0.95) * 0.5))


@son("compte", volume=0.6, variantes=1, equilibre=(0.45, 0.12, 0.4))
def _(k):
    # métronome sourd et mécanique
    return mix(src("interrupteur", 0.85, duree=0.16), bas(src("cine_tambour", 1.6, duree=0.35), 220) * 0.9)


@son("partie_debut", volume=0.8, densite=2.0, equilibre=(0.5, 0.1, 0.35))
def _(k):
    return arene(mix(src("cine_metal", 1.1, duree=1.5), src("metal_claque", 0.7) * 0.6, compresser(bas(src("tir_mosin_1", 0.5, duree=1.0), 700)) * 0.5), 1.2, 0.2, 3000)[: n_(1.7)]


@son("partie_fin", volume=0.8, densite=2.0, equilibre=(0.5, 0.08, 0.35))
def _(k):
    return arene(mix(src("cine_choc", 1.0, duree=2.0), src("metal_ferme", 0.55) * 0.5, a(0.05, bas(src("tonnerre", 0.9, duree=1.8), 700) * 0.5)), 1.4, 0.2, 2500)[: n_(2.3)]


@son("serie", volume=0.65, densite=1.9, equilibre=(0.5, 0.1, 0.4))
def _(k):
    return arene(mix(src("cine_tambour", 1.15, duree=0.8), a(0.0, src("acier", 0.8, duree=0.3) * 0.5), a(0.14, src("cine_tambour", 1.3, duree=0.7) * 0.9)), 0.7, 0.14, 3000)[: n_(1.0)]


@son("menu_clic", volume=0.5, **MECA)
def _(k):
    return mix(src("outil_11", 1.05, duree=0.1), src("clic_bouton", 1.0) * 0.5)


@son("menu_survol", volume=0.22, **MECA)
def _(k):
    return fondu(src("outil_12", 1.5, duree=0.05), 0.01)


# ---------------------------------------------------------------------------
# Assemblage du fichier unique + manifeste Luau
# ---------------------------------------------------------------------------
def ecrire_ogg(chemin, x):
    """Écrit par petits blocs : libsndfile plante sur les longues écritures Vorbis d'un seul coup."""
    with sf.SoundFile(chemin, "w", SR, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(x), 8192):
            f.write(x[i:i + 8192])


def main():
    ecart = np.zeros(n_(0.15), dtype=np.float32)
    morceaux = [ecart]
    position = len(ecart) / SR
    dossier = os.path.join(ICI, "separes")
    shutil.rmtree(dossier, ignore_errors=True)
    os.makedirs(dossier)
    atlas = {}
    nb_variantes = 0
    for nom, info in SONS.items():
        regions = []
        for i, x in enumerate(info["variantes"]):
            assert np.all(np.isfinite(x)), nom
            regions.append((position, len(x) / SR))
            morceaux += [x, ecart]
            position += (len(x) + len(ecart)) / SR
            suffixe = f"_{i + 1}" if len(info["variantes"]) > 1 else ""
            ecrire_ogg(os.path.join(dossier, f"{nom}{suffixe}.ogg"), x)
            nb_variantes += 1
        atlas[nom] = (info["boucle"], info["volume"], regions)
    audio = np.concatenate(morceaux)
    ecrire_ogg(os.path.join(ICI, "VelociteAudio.ogg"), audio)
    duree = len(audio) / SR

    L = [
        "--!strict",
        "-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/generer_sons.py — ne pas modifier à la main.",
        "-- Position de chaque son (et de chacune de ses variantes) dans le fichier unique",
        "-- VelociteAudio.ogg, en secondes.",
        "",
        "export type Region = { debut: number, duree: number }",
        "export type Son = { boucle: boolean, volume: number, variantes: { Region } }",
        "export type Atlas = { duree: number, sons: { [string]: Son } }",
        "",
        "local atlas: Atlas = {",
        f"\tduree = {duree:.3f}, -- durée totale du fichier (sert à vérifier que c'est le bon)",
        "\tsons = {",
    ]
    for nom, (boucle, volume, regions) in atlas.items():
        v = ", ".join(f"{{ debut = {d:.4f}, duree = {l:.4f} }}" for d, l in regions)
        L.append(f"\t\t{nom} = {{ boucle = {'true' if boucle else 'false'}, volume = {volume}, variantes = {{ {v} }} }},")
    L += ["\t},", "}", "", "return atlas", ""]
    with open(os.path.join(RACINE, "src", "shared", "SonsAtlas.luau"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(L))
    print(f"OK : {len(SONS)} sons, {nb_variantes} variantes, {duree:.1f} s au total")


main()
