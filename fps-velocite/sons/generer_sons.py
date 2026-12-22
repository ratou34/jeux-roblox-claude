"""
VÉLOCITÉ — générateur de tous les bruitages (synthèse en Python, rien d'enregistré)

Style : arène futuriste qui claque. Chaque son est construit en COUCHES, comme dans un vrai jeu :
  - une attaque (clic très court) pour la précision ;
  - un corps grave (coup de basse qui descend) pour le poids ;
  - une couche « énergie » (filtre résonant, FM) pour le côté futuriste ;
  - une couche mécanique (métal synthétisé par modes de résonance) ;
  - une queue d'arène (réverbération + échos) pour donner un lieu au son.
La plupart des sons ont plusieurs VARIANTES : le jeu en tire une au hasard, pour ne jamais
entendre deux fois exactement le même tir ou le même pas.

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


def rampe(a, b, duree, total=None, forme="exp"):
    """Glissement de a vers b en `duree`, puis on tient b jusqu'à `total`."""
    total = duree if total is None else total
    t = np.clip(t_(total) / max(duree, 1e-6), 0, 1)
    if forme == "exp":
        return a * (b / a) ** t
    return a + (b - a) * t


def ajuster(f, n):
    if np.ndim(f) == 0:
        return np.full(n, float(f))
    f = np.asarray(f, dtype=float)
    if len(f) >= n:
        return f[:n]
    return np.concatenate([f, np.full(n - len(f), f[-1])])


def osc(freq, d, forme="sin", phase=None):
    """Oscillateur. Les formes riches (dents de scie, carré) sont calculées 4× plus finement puis
    redescendues : pas de sifflements numériques (aliasing), le son reste propre."""
    n = n_(d)
    f = ajuster(freq, n)
    ph0 = rng.uniform(0, 2 * np.pi) if phase is None else phase
    if forme in ("sin", "tri"):
        ph = 2 * np.pi * np.cumsum(f) / SR + ph0
        if forme == "sin":
            return np.sin(ph)
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    f4 = np.repeat(f, 4)
    ph = 2 * np.pi * np.cumsum(f4) / (SR * 4) + ph0
    if forme == "saw":
        x = 2 * ((ph / (2 * np.pi)) % 1) - 1
    elif forme == "carre":
        x = np.sign(np.sin(ph))
    else:
        raise ValueError(forme)
    return signal.resample_poly(x, 1, 4)[:n]


def supersaw(freq, d, voix=7, ecart=0.012):
    return sum(osc(freq * (1 + ecart * (k / (voix - 1) - 0.5) * 2), d, "saw") for k in range(voix)) / voix


def fm(porteuse, rapport, indice, d):
    """Synthèse FM : timbres métalliques / électriques. indice peut évoluer dans le temps."""
    n = n_(d)
    fc = ajuster(porteuse, n)
    ind = ajuster(indice, n)
    ph_c = 2 * np.pi * np.cumsum(fc) / SR
    ph_m = 2 * np.pi * np.cumsum(fc * rapport) / SR
    return np.sin(ph_c + ind * np.sin(ph_m))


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


def lisse_aleatoire(d, vitesse, profondeur):
    """Modulation lente et irrégulière (1 ± profondeur), pour que rien ne sonne trop parfait."""
    pts = max(3, int(d * vitesse) + 2)
    v = rng.uniform(-1, 1, pts)
    x = np.interp(np.linspace(0, pts - 1, n_(d)), np.arange(pts), v)
    return 1 + profondeur * x


# --- couches réutilisées ---
def attaque(d=0.006, couleur=3000, demi_vie=0.0009):
    """Le « clic » du tout début : c'est lui qui rend un son précis et percutant."""
    return flt(bruit(d), "haut", couleur) * dec(d, demi_vie, 0.0001) * 2.2


def coup(f0, f1, glisse, d, demi_vie, force=1.6):
    """Coup de basse qui descend : le poids d'un tir, d'un pas, d'une explosion."""
    return sat(osc(rampe(f0, f1, glisse, d), d) * dec(d, demi_vie, 0.0008), force)


def metal(f0, d, demi_vie, rapports=(1.0, 2.32, 4.25, 6.63, 9.38), poids=None):
    """Pièce métallique frappée, par addition de ses modes de résonance (inharmoniques)."""
    poids = poids or [1.0, 0.6, 0.4, 0.25, 0.15]
    x = np.zeros(n_(d))
    for k, (r, p) in enumerate(zip(rapports, poids)):
        fr = f0 * r * alea(0.985, 1.015)
        if fr > SR * 0.45:
            continue
        x += p * osc(fr, d) * dec(d, demi_vie / (1 + 0.7 * k), 0.0002)
    return x / sum(poids)


def etincelles(d, densite, debut=0.0, fin=None, couleur=3500, decroit=True):
    """Petits crépitements aléatoires (plasma, débris, étincelles)."""
    fin = d if fin is None else fin
    x = np.zeros(n_(d))
    nb = int((fin - debut) * densite)
    for _ in range(nb):
        t0 = alea(debut, fin)
        amp = alea(0.3, 1.0) * ((1 - (t0 - debut) / (fin - debut + 1e-9)) if decroit else 1)
        g = attaque(0.004, couleur * alea(0.7, 1.4), alea(0.0004, 0.001)) * amp
        i = n_(t0)
        j = min(len(x), i + len(g))
        x[i:j] += g[: j - i]
    return x


def souffle(d, f0, f1, glisse, q, env):
    """Souffle filtré qui balaie (dash, jets, sauts)."""
    return flt(bruit(d), "bande", rampe(f0, f1, glisse, d), q) * courbe(d, env) * 2.5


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


def finir(x, densite=1.4, crete=0.89, equilibre=(0.55, 0.12, 0.45)):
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


def son(nom, volume=1.0, variantes=1, boucle=False, densite=1.4, equilibre=(0.55, 0.12, 0.45)):
    def deco(fn):
        liste = []
        for k in range(variantes):
            x = fn(k)
            if boucle:
                x = boucle_parfaite(flt(x, "haut", 28))
                x = x / (np.max(np.abs(x)) + 1e-9) * 0.9
            else:
                x = couper_silence(finir(x, densite, equilibre=equilibre))
            liste.append(x.astype(np.float32))
        SONS[nom] = {"variantes": liste, "boucle": boucle, "volume": volume}
        return fn
    return deco


# ===================== ARMES =====================

@son("pulsar_tir", volume=0.5, variantes=4)
def _(k):
    """Fusil à énergie automatique : sec, nerveux, court (il tire 10 fois par seconde)."""
    p = alea(0.95, 1.05)
    d = 0.42
    corps = coup(240 * p, 78, 0.06, d, 0.028, 2.2)
    zap = flt(osc(rampe(1150 * p, 230 * p, 0.11, d), d, "saw"), "bas", rampe(10000, 650, 0.12, d), 5.0)
    zap *= dec(d, 0.035)
    gresil = fm(rampe(3300 * p, 1300, 0.05, d), 1.41, rampe(7, 0.1, 0.05, d, "lin"), d) * dec(d, 0.011)
    claque = flt(bruit(d), "bande", 4600 * p, 0.9) * dec(d, 0.006)
    x = mix(attaque(0.006, 2600), corps * 1.0, zap * 0.6, gresil * 0.32, claque * 0.9)
    return arene(sat(x, 2.0), 0.45, 0.14, 6500)


@son("eventail_tir", volume=0.85, variantes=3)
def _(k):
    """Fusil à pompe plasma : gros souffle, basses énormes, puis le « pompage » mécanique."""
    p = alea(0.95, 1.05)
    d = 0.75
    boum = coup(150 * p, 50, 0.12, d, 0.085, 3.0)
    blast = flt(bruit_colore(d, 1), "bas", rampe(12000, 550, 0.28, d), 1.3) * dec(d, 0.06, 0.0008)
    plasma = fm(rampe(950 * p, 190, 0.22, d), 2.7, rampe(9, 0.5, 0.25, d, "lin"), d) * dec(d, 0.07)
    crepite = etincelles(d, 90, 0.0, 0.28, 4200)
    tir = sat(mix(attaque(0.008, 2200) * 1.2, boum * 1.25, blast * 1.0, plasma * 0.3, crepite * 0.35), 2.6)
    # pompage : un servomoteur, puis deux claquements métalliques
    servo = flt(osc(rampe(360, 820, 0.12, 0.15), 0.15, "saw"), "bas", 2600) * courbe(0.15, [(0, 0), (0.02, 1), (0.15, 0)])
    clac1 = mix(attaque(0.005, 2500), metal(1480 * p, 0.18, 0.022) * 0.9)
    clac2 = mix(attaque(0.005, 1800), metal(990 * p, 0.25, 0.03) * 1.0, coup(200, 90, 0.03, 0.1, 0.02) * 0.4)
    pompe = mix(servo * 0.22, a(0.06, clac1 * 0.55), a(0.17, clac2 * 0.6))
    x = mix(tir, a(0.42, pompe))
    return arene(x, 1.3, 0.22, 4500, echos=[(0.23, 0.18), (0.52, 0.08)])


@son("comete_tir", volume=0.8, variantes=2)
def _(k):
    """Lance-roquettes : « thoump » de lancement + jet de propulsion qui s'éloigne."""
    p = alea(0.95, 1.05)
    d = 1.0
    thoump = coup(130 * p, 52, 0.15, d, 0.065, 2.4)
    jet = souffle(d, 380, 3600, 0.35, 2.2, [(0, 0), (0.012, 1), (0.25, 0.55), (1.0, 0)])
    sifflement = flt(bruit(d), "haut", 5500) * courbe(d, [(0, 0), (0.04, 0.5), (0.6, 0.2), (1.0, 0)])
    claque = mix(attaque(0.006, 1800), metal(720 * p, 0.2, 0.03) * 0.7)
    x = sat(mix(claque, thoump * 1.2, jet * 0.75, sifflement * 0.5), 1.9)
    return arene(x, 1.1, 0.2, 4500, echos=[(0.27, 0.12)])


@son("aiguille_tir", volume=0.8, variantes=2)
def _(k):
    """Fusil à rail (sniper) : craquement énorme, « tiou » électrique qui plonge, écho dans l'arène."""
    p = alea(0.96, 1.04)
    d = 1.2
    craque = flt(bruit(0.06), "haut", 1800) * dec(0.06, 0.004, 0.0001) * 2.5
    rail = flt(osc(rampe(7200 * p, 130, 0.5, d), d, "saw"), "bas", rampe(15000, 380, 0.5, d), 8.0) * dec(d, 0.12)
    eclair = fm(rampe(2500 * p, 280, 0.3, d), 3.01, rampe(11, 0, 0.35, d, "lin"), d) * dec(d, 0.07)
    sub = coup(115 * p, 46, 0.25, d, 0.12, 2.6)
    anneau = metal(1850 * p, d, 0.1) * 0.7
    x = sat(mix(attaque(0.006, 2500) * 1.3, craque, rail * 0.55, eclair * 0.3, sub * 1.2, anneau * 0.22), 2.2)
    return arene(x, 2.0, 0.3, 4500, echos=[(0.19, 0.28), (0.43, 0.16), (0.72, 0.08)])


@son("explosion", volume=1.0, variantes=2, equilibre=(0.65, 0.08, 0.4))
def _(k):
    """Explosion de roquette : choc, grondement, débris métalliques, queue énorme."""
    d = 1.9
    sub = coup(95, 36, 0.5, d, 0.28, 2.6)
    gronde = flt(bruit_colore(d, 2), "bas", rampe(7500, 110, 1.3, d), 0.9) * dec(d, 0.32, 0.002)
    gronde *= lisse_aleatoire(d, 40, 0.45)
    debris = etincelles(d, 22, 0.05, 1.3, 3000)
    for _ in range(6):
        t0 = alea(0.08, 1.1)
        debris = mix(debris, a(t0, metal(alea(900, 2600), 0.25, 0.03) * alea(0.15, 0.4)))
    energie = fm(rampe(1900, 180, 0.8, d), 1.5, rampe(5, 0, 0.8, d, "lin"), d) * dec(d, 0.13)
    x = sat(mix(attaque(0.01, 1500) * 1.5, sub * 1.3, gronde * 1.4, debris * 0.35, energie * 0.22), 2.6)
    return arene(x, 2.2, 0.28, 3000, echos=[(0.31, 0.2), (0.68, 0.1)])


@son("roquette_vol", volume=0.45, boucle=True)
def _(k):
    d = 1.6
    rugit = flt(bruit_colore(d, 2), "bas", 1400) * lisse_aleatoire(d, 25, 0.25)
    jet = flt(bruit(d), "bande", 1300, 0.8) * lisse_aleatoire(d, 60, 0.3) * 1.5
    moteur = flt(osc(75, d, "saw"), "bas", 420) * 0.35
    return mix(rugit, jet * 0.6, moteur)


@son("rechargement", volume=0.6)
def _(k):
    """Recharge futuriste : éjection de la cellule, nouvelle cellule, montée en charge, verrouillage."""
    ejection = mix(attaque(0.005, 2500), metal(1250, 0.16, 0.025) * 0.8,
                   flt(osc(rampe(700, 300, 0.18, 0.2), 0.2, "saw"), "bas", 1800) * dec(0.2, 0.06) * 0.2)
    glisse = flt(bruit(0.14), "bande", 1500, 1.0) * courbe(0.14, [(0, 0), (0.03, 1), (0.14, 0)]) * 1.2
    insertion = mix(attaque(0.005, 1500), coup(170, 80, 0.03, 0.12, 0.02) * 0.6, metal(900, 0.22, 0.03) * 0.7)
    d = 0.58
    charge = (osc(rampe(220, 1350, 0.55, d), d) + 0.35 * osc(rampe(440, 2700, 0.55, d), d))
    charge *= courbe(d, [(0, 0), (0.1, 0.4), (0.52, 1), (0.58, 0)]) * (1 + 0.3 * np.sin(2 * np.pi * 19 * t_(d)))
    charge = mix(charge * 0.16, souffle(d, 500, 4000, 0.55, 1.5, [(0, 0), (0.5, 0.6), (0.58, 0)]) * 0.3)
    verrou = mix(attaque(0.005, 3000) * 1.2, metal(1720, 0.3, 0.03) * 0.9, metal(2310, 0.3, 0.025) * 0.5,
                 coup(240, 110, 0.03, 0.15, 0.02) * 0.4)
    pret = fm(2637, 3.5, 0.8, 0.25) * dec(0.25, 0.05) * 0.12
    return mix(ejection, a(0.28, glisse), a(0.52, insertion), a(0.62, charge), a(1.2, verrou), a(1.24, pret))


@son("changer_arme", volume=0.5)
def _(k):
    d = 0.3
    vent = souffle(d, 600, 2600, 0.18, 1.2, [(0, 0), (0.06, 1), (0.2, 0)]) * 0.5
    servo = flt(osc(rampe(480, 920, 0.07, 0.09), 0.09, "saw"), "bas", 2200) * dec(0.09, 0.03) * 0.15
    clac = mix(attaque(0.005, 2000), metal(1100, 0.2, 0.025) * 0.8, coup(190, 90, 0.03, 0.1, 0.02) * 0.3)
    return mix(vent, a(0.04, servo), a(0.12, clac))


@son("vide", volume=0.5)
def _(k):
    """Gâchette sans munitions : clic sec + petite panne électrique."""
    clic = mix(attaque(0.004, 3000), metal(2250, 0.07, 0.008) * 0.5)
    panne = flt(osc(92, 0.09, "saw"), "bas", 650) * courbe(0.09, [(0, 0), (0.005, 1), (0.09, 0)]) * 0.35
    return mix(clic, a(0.018, panne))


# ===================== IMPACTS & RETOURS DE TIR =====================

@son("impact", volume=0.4, variantes=4)
def _(k):
    """Balle d'énergie qui touche une surface."""
    d = 0.3
    claque = flt(bruit(d), "bande", alea(3000, 5200), 1.1) * dec(d, 0.006)
    gresil = fm(alea(1800, 2800), 1.73, rampe(5, 0, 0.04, d, "lin"), d) * dec(d, 0.016)
    choc = coup(alea(280, 340), 120, 0.03, d, 0.014, 1.5)
    x = mix(attaque(0.004, 3000), claque * 1.1, gresil * 0.35, choc * 0.6, etincelles(d, 40, 0.01, 0.12, 5000) * 0.3)
    return arene(x, 0.35, 0.12, 6000)


@son("touche", volume=0.55, variantes=2, equilibre=(0.55, 0.12, 0.55))
def _(k):
    """Marqueur de touche : un « tic » métallique net, pas un bip."""
    d = 0.12
    tic = metal(alea(2300, 2500), d, 0.014, rapports=(1.0, 1.47, 2.09, 2.56), poids=[1, 0.7, 0.5, 0.3])
    return mix(attaque(0.003, 2800, 0.0007) * 1.0, tic * 0.7, coup(950, 420, 0.01, d, 0.006) * 0.25)


@son("touche_tete", volume=0.6, equilibre=(0.55, 0.12, 0.65))
def _(k):
    """Tir dans la tête : « tink » cristallin + craquement."""
    d = 0.5
    cloche = fm(2093, 3.5, rampe(3, 0.2, 0.2, d, "lin"), d) * dec(d, 0.1)
    plaque = metal(2637, d, 0.08)
    craque = sat(flt(bruit(d), "bande", 2500, 0.9) * dec(d, 0.014) * 2, 2.5)
    return mix(attaque(0.004, 4000) * 1.2, cloche * 0.5, plaque * 0.35, craque * 0.6)


@son("elimination", volume=0.6, equilibre=(0.55, 0.12, 0.5))
def _(k):
    """Élimination confirmée : coup sourd + deux tintements métalliques."""
    d = 0.8
    choc = coup(160, 60, 0.09, d, 0.07, 2.4)
    t1 = fm(1046.5, 2.0, rampe(2.5, 0, 0.3, d, "lin"), d) * dec(d, 0.15)
    t2 = fm(1568, 2.0, rampe(2.5, 0, 0.3, d, "lin"), d) * dec(d, 0.2)
    brille = flt(bruit(d), "haut", 6500) * dec(d, 0.12) * 0.5
    x = mix(attaque(0.005, 2500), choc * 0.9, t1 * 0.3, a(0.07, t2 * 0.32), brille * 0.25)
    return arene(x, 0.7, 0.2, 7000)


@son("degats", volume=0.6, variantes=3)
def _(k):
    """Tu prends des dégâts : choc sourd sur le bouclier + grésillement."""
    d = 0.4
    choc = coup(alea(125, 145), 62, 0.07, d, 0.045, 2.6)
    bouclier = fm(rampe(alea(550, 700), 150, 0.2, d), 1.7, rampe(6, 0, 0.2, d, "lin"), d) * dec(d, 0.05)
    etouffe = flt(bruit_colore(d, 1), "bas", 1200) * dec(d, 0.03)
    return sat(mix(choc, bouclier * 0.35, etouffe * 0.8), 2.4)


# ===================== MOUVEMENT =====================

@son("pas", volume=0.32, variantes=6, equilibre=(0.55, 0.1, 0.4))
def _(k):
    """Botte blindée sur un sol métallique."""
    d = 0.2
    talon = attaque(0.004, alea(2500, 3500), 0.0008) * 0.5
    choc = coup(alea(115, 140), 78, 0.035, d, 0.024, 1.8)
    resonance = metal(alea(380, 540), d, 0.025) * 0.18
    frotte = flt(bruit(d), "bande", alea(2000, 3200), 0.8) * courbe(d, [(0, 0), (0.008, 1), (0.05, 0)]) * 0.4
    return mix(talon, choc * 0.8, resonance, frotte)


@son("saut", volume=0.4, variantes=3)
def _(k):
    """Impulsion des bottes + petit jet d'air."""
    d = 0.32
    pousse = coup(alea(140, 165), 68, 0.05, d, 0.025, 1.6)
    jet = souffle(d, 700, alea(2000, 2600), 0.15, 1.6, [(0, 0), (0.015, 1), (0.26, 0)])
    return mix(attaque(0.004, 2500) * 0.4, pousse * 0.6, jet * 0.6)


@son("double_saut", volume=0.55, variantes=2)
def _(k):
    """Propulseurs dorsaux : explosion d'air + petit allumage."""
    d = 0.45
    jet = flt(bruit(d), "bande", np.concatenate([rampe(450, 4200, 0.1), rampe(4200, 1200, d - 0.1)]), 2.8)
    jet *= courbe(d, [(0, 0), (0.008, 1), (0.12, 0.6), (0.42, 0)]) * 2.5
    allumage = etincelles(d, 120, 0.0, 0.08, 4500)
    choc = coup(135, 65, 0.05, d, 0.035, 2.0)
    phase = fm(rampe(300, 900, 0.1, d), 0.5, rampe(4, 0, 0.12, d, "lin"), d) * dec(d, 0.05)
    return sat(mix(attaque(0.005, 2200) * 0.6, jet * 0.7, allumage * 0.4, choc * 0.7, phase * 0.2), 1.6)


@son("atterrissage", volume=0.6, variantes=3)
def _(k):
    """Réception lourde sur un sol métallique."""
    d = 0.6
    choc = coup(alea(135, 155), 60, 0.055, d, 0.06, 2.4)
    sol = metal(alea(220, 270), d, 0.07, rapports=(1.0, 1.59, 2.14, 2.65, 3.6)) * 0.3
    gravier = flt(bruit(d), "bas", 2600) * dec(d, 0.02) * 0.8
    return mix(attaque(0.005, 2000) * 0.8, choc, sol, gravier)


@son("glissade", volume=0.35, boucle=True)
def _(k):
    """Glisser sur du métal : frottement rugueux + étincelles."""
    d = 1.8
    frottement = flt(bruit(d), "bande", 1500, 0.8) * lisse_aleatoire(d, 30, 0.3) * 2
    raclement = flt(bruit(d), "bande", 1400, 12) * lisse_aleatoire(d, 8, 0.4) * 1.5
    grave = flt(bruit_colore(d, 2), "bas", 400) * 1.2
    eti = etincelles(d, 28, 0, d, 4000, decroit=False) * 0.3
    return flt(mix(frottement, raclement * 0.4, grave, eti), "bas", 6000)


@son("course_murale", volume=0.4, boucle=True)
def _(k):
    """Course sur le mur : pas rapides magnétiques + bourdonnement des bottes."""
    pas_s = 0.16
    d = pas_s * 4 + 0.12  # + la durée du fondu de bouclage
    x = np.zeros(n_(d))
    for i in range(4):
        p = mix(attaque(0.004, 2800, 0.0007) * 0.4, coup(alea(150, 175), 80, 0.03, 0.12, 0.018, 1.4) * 0.6,
                metal(alea(500, 620), 0.12, 0.018) * 0.2)
        x = mix(x, a(0.12 + i * pas_s, p))[: n_(d)]
    bourdon = flt(osc(110, d, "saw"), "bas", 500) * 0.07 + osc(220, d) * 0.03
    air = flt(bruit(d), "bande", 3000, 0.7) * 0.12
    return x + bourdon + air


@son("saut_mural", volume=0.6, variantes=2)
def _(k):
    d = 0.4
    impulsion = mix(attaque(0.005, 2200), coup(alea(170, 200), 80, 0.04, d, 0.035, 1.8) * 0.8,
                    metal(alea(310, 360), d, 0.05) * 0.35)
    jet = souffle(d, 800, 3800, 0.14, 1.8, [(0, 0), (0.012, 1), (0.32, 0)])
    return mix(impulsion, jet * 0.7)


@son("dash", volume=0.65, variantes=2)
def _(k):
    """Dash : explosion d'air qui balaie + « phase » électrique."""
    d = 0.55
    fc = np.concatenate([rampe(300, alea(5500, 6500), 0.08), rampe(6000, 900, d - 0.08)])
    rafale = flt(bruit(d), "bande", fc, 2.5) * courbe(d, [(0, 0), (0.008, 1), (0.12, 0.7), (0.5, 0)]) * 2.5
    choc = coup(105, 60, 0.09, d, 0.05, 2.2)
    phase = fm(rampe(400, 1800, 0.1, d), 0.5, rampe(4, 0, 0.12, d, "lin"), d) * dec(d, 0.06)
    return sat(mix(attaque(0.006, 2000) * 0.8, rafale * 0.8, choc * 0.8, phase * 0.25), 1.8)


@son("grappin_tir", volume=0.55)
def _(k):
    """Grappin : lanceur, câble qui file, crochet qui s'accroche."""
    lanceur = mix(attaque(0.005, 1800), coup(165, 70, 0.04, 0.2, 0.03, 1.8) * 0.8, metal(800, 0.12, 0.02) * 0.5)
    cable = flt(bruit(0.26), "bande", rampe(1500, 5200, 0.22, 0.26), 6) * courbe(0.26, [(0, 0), (0.02, 1), (0.22, 0.6), (0.26, 0)]) * 2.5
    cable = mix(cable, flt(osc(rampe(600, 1800, 0.22, 0.26), 0.26, "saw"), "bas", 3000) * 0.1)
    accroche = mix(attaque(0.005, 2500) * 1.1, metal(1320, 0.3, 0.035) * 0.8, coup(220, 100, 0.03, 0.15, 0.02) * 0.5)
    return mix(lanceur, a(0.02, cable * 0.6), a(0.24, accroche))


@son("grappin_traction", volume=0.35, boucle=True)
def _(k):
    """Treuil du grappin : moteur + cliquet + câble tendu."""
    d = 1.0 + 0.12  # + la durée du fondu de bouclage
    t = t_(d)
    moteur = flt(osc(82, d, "saw") + osc(164.5, d, "saw") * 0.6, "bas", 900, 2.0) * 0.3
    sifflement = np.sin(2 * np.pi * 740 * t + 0.6 * np.sin(2 * np.pi * 6 * t)) * 0.06
    cliquet = np.zeros(n_(d))
    for i in range(25):
        c = metal(alea(2400, 2900), 0.03, 0.004) * alea(0.6, 1.0)
        j = n_(i / 22)
        if j < len(cliquet):
            cliquet[j:j + len(c)] += c[: len(cliquet) - j]
    cable = flt(bruit(d), "bande", 3000, 0.8) * 0.15
    return mix(moteur, sifflement, cliquet * 0.2, cable)


@son("trampoline", volume=0.65)
def _(k):
    """Plateforme de saut : propulsion d'énergie qui monte."""
    d = 0.9
    boum = coup(90, 52, 0.25, d, 0.09, 2.2)
    montee = flt(mix(osc(rampe(80, 420, 0.5, d), d, "saw") * 0.5, bruit(d) * 0.8), "bas", rampe(300, 8500, 0.45, d), 6.0)
    montee *= courbe(d, [(0, 0), (0.02, 1), (0.6, 0)])
    brille = fm(rampe(600, 2400, 0.5, d), 2.0, 1.2, d) * courbe(d, [(0, 0), (0.1, 0.4), (0.5, 0.3), (0.8, 0)])
    x = mix(attaque(0.006, 2000), boum, montee * 0.6, brille * 0.15)
    return arene(x, 0.8, 0.2, 6000)


@son("vent", volume=0.5, boucle=True)
def _(k):
    """Vent de la vitesse (monte avec ta vitesse)."""
    d = 3.0
    corps = flt(bruit_colore(d, 1), "bande", 650, 0.6) * lisse_aleatoire(d, 2.5, 0.35)
    sifflet = flt(bruit(d), "bande", 950 * lisse_aleatoire(d, 1.5, 0.15), 14) * 0.6
    souffle_aigu = flt(bruit(d), "bande", 3200, 0.7) * lisse_aleatoire(d, 4, 0.4) * 0.12
    return flt(mix(corps * 1.3, sifflet * 0.3, souffle_aigu), "bas", 4500)


@son("escalade", volume=0.5, variantes=2)
def _(k):
    """Agripper un rebord et se hisser."""
    d = 0.4
    main = mix(attaque(0.004, 2200) * 0.7, metal(alea(560, 660), 0.15, 0.02) * 0.5)
    tissu = souffle(d, 700, 2600, 0.2, 1.2, [(0, 0), (0.05, 1), (0.25, 0)]) * 0.4
    hisse = coup(145, 70, 0.04, 0.2, 0.03, 1.6) * 0.5
    return mix(main, tissu, a(0.2, hisse))


@son("frappe_sol", volume=0.9, equilibre=(0.65, 0.08, 0.4))
def _(k):
    """Frappe au sol : choc énorme, onde de choc, le sol qui résonne."""
    d = 1.4
    sub = coup(115, 38, 0.35, d, 0.18, 2.8)
    onde = flt(bruit_colore(d, 2), "bas", rampe(9000, 150, 0.6, d), 1.0) * dec(d, 0.12, 0.001) * 1.5
    sol = metal(175, d, 0.2, rapports=(1.0, 1.59, 2.14, 2.65, 3.6)) * 0.3
    debris = etincelles(d, 30, 0.03, 0.6, 3000)
    x = sat(mix(attaque(0.01, 1500) * 1.5, sub * 1.3, onde, sol, debris * 0.3), 2.4)
    return arene(x, 1.5, 0.25, 3500, echos=[(0.26, 0.15)])


@son("chute_rapide", volume=0.55)
def _(k):
    """Début de la frappe au sol : on plonge, propulseurs vers le haut."""
    d = 0.5
    jet = souffle(d, 4200, 600, 0.45, 3.0, [(0, 0), (0.03, 1), (0.5, 0)])
    sifflet = flt(osc(rampe(950, 280, 0.45, d), d, "saw"), "bas", 2200) * courbe(d, [(0, 0), (0.05, 1), (0.5, 0)]) * 0.12
    return mix(coup(130, 60, 0.05, 0.25, 0.03) * 0.5, jet * 0.8, sifflet)


# ===================== OBJETS DE L'ARÈNE =====================

@son("soin", volume=0.6, equilibre=(0.5, 0.08, 0.4))
def _(k):
    """Ramasser un soin : énergie absorbée, accord qui scintille."""
    d = 1.0
    notes = []
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        di = d - i * 0.045
        notes.append(a(i * 0.045, fm(f, 3.0, rampe(1.2, 0.1, 0.4, di, "lin"), di) * dec(di, 0.16)))
    accord = mix(*notes)
    chaleur = flt(bruit_colore(d, 1), "bas", rampe(400, 5000, 0.3, d)) * courbe(d, [(0, 0), (0.15, 1), (0.6, 0)]) * 0.5
    whoum = osc(130.8, d) * courbe(d, [(0, 0), (0.05, 1), (0.5, 0)]) * 0.5
    return arene(mix(accord * 0.3, chaleur, whoum), 0.9, 0.3, 7000)


@son("apparition", volume=0.5, equilibre=(0.5, 0.06, 0.4))
def _(k):
    """Un soin réapparaît : bourdonnement qui monte puis tintement."""
    d = 1.1
    nappe = sum(osc(f * alea(0.997, 1.003), d, "saw") for f in (110, 165, 220, 330))
    nappe = flt(nappe, "bas", rampe(200, 3500, 0.8, d), 2.0) * courbe(d, [(0, 0), (0.75, 1), (0.85, 0)]) * 0.25
    tinte = fm(1760, 3.0, rampe(2, 0, 0.3, 0.3, "lin"), 0.3) * dec(0.3, 0.08)
    return arene(mix(nappe, a(0.78, tinte * 0.4)), 0.9, 0.3, 7000)


# ===================== PARTIE & MENU =====================

@son("compte", volume=0.55, equilibre=(0.55, 0.08, 0.4))
def _(k):
    """3, 2, 1 : un « tock » grave + un tic métallique."""
    d = 0.4
    tock = coup(230, 110, 0.03, d, 0.04, 1.8)
    tic = metal(1760, d, 0.07, rapports=(1.0, 2.0, 3.01, 4.1), poids=[1, 0.4, 0.2, 0.1])
    return arene(mix(attaque(0.004, 3000) * 0.7, tock * 0.7, tic * 0.35), 0.6, 0.2, 7000)


@son("partie_debut", volume=0.75, equilibre=(0.6, 0.1, 0.4))
def _(k):
    """GO ! : énorme impact + accord de synthé tranchant."""
    d = 1.6
    sub = coup(120, 42, 0.3, d, 0.18, 2.6)
    accord = sum(supersaw(f, d) for f in (220, 261.63, 329.63, 493.88))
    accord = flt(accord, "bas", rampe(7000, 900, 0.6, d), 1.2) * dec(d, 0.32, 0.002) * 0.6
    souffle_bas = flt(bruit(d), "bas", rampe(9000, 300, 0.6, d)) * dec(d, 0.15) * 0.8
    x = sat(mix(attaque(0.01, 1500) * 1.4, sub * 1.2, accord, souffle_bas), 2.0)
    return arene(x, 1.6, 0.25, 5000)


@son("partie_fin", volume=0.75, equilibre=(0.6, 0.06, 0.4))
def _(k):
    """Fin de partie : tout « s'éteint » en descendant."""
    d = 2.2
    chute = rampe(1.0, 0.5, 1.8, d)
    accord = sum(supersaw(f * chute, d, 5) for f in (220, 277.18, 329.63, 440))
    accord = flt(accord, "bas", rampe(6000, 180, 1.8, d), 2.0) * courbe(d, [(0, 0), (0.01, 1), (1.6, 0.4), (2.2, 0)]) * 0.5
    x = sat(mix(attaque(0.01, 1500), coup(110, 40, 0.4, d, 0.2, 2.4) * 1.1, accord), 1.8)
    return arene(x, 1.6, 0.25, 4000)


@son("serie", volume=0.6)
def _(k):
    """Série d'éliminations : souffle qui monte puis double impact métallique."""
    montee = souffle(0.25, 500, 5000, 0.25, 2.0, [(0, 0), (0.23, 1), (0.25, 0)]) * 0.5
    impact = mix(attaque(0.006, 2500), coup(160, 50, 0.08, 0.5, 0.07, 2.0) * 0.8,
                 metal(1568, 0.5, 0.12) * 0.4, metal(2093, 0.5, 0.1) * 0.3)
    return arene(mix(montee, a(0.24, impact)), 0.8, 0.22, 7000)


@son("menu_clic", volume=0.45)
def _(k):
    d = 0.1
    return mix(attaque(0.004, 3000, 0.0007) * 0.6, coup(320, 150, 0.01, d, 0.008, 1.3) * 0.5,
               metal(2400, d, 0.006) * 0.2)


@son("menu_survol", volume=0.25)
def _(k):
    d = 0.05
    return mix(flt(bruit(d), "bande", 5000, 2.0) * dec(d, 0.003) * 1.5, osc(1800, d) * dec(d, 0.004) * 0.2)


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
