"""
VÉLOCITÉ — générateur de tous les sons et de la musique (synthèse en Python, rien d'enregistré)

Produit :
  - sons/VelociteAudio.ogg        : UN SEUL fichier qui contient tous les bruitages + les musiques
                                    (une seule importation dans Roblox, un seul ID à copier) ;
  - sons/separes/*.ogg            : chaque son à part, pour les écouter ;
  - ../src/shared/SonsAtlas.luau  : où se trouve chaque son dans le fichier (début, durée, boucle).

Le jeu joue chaque son en lisant seulement sa « région » du fichier (Sound.PlaybackRegion).

Lancer :  python sons/generer_sons.py      (il faut numpy, scipy et soundfile)
"""

import os

import numpy as np
import soundfile as sf
from scipy import signal

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.dirname(ICI)
SR = 44100
rng = np.random.default_rng(7)


# ---------------------------------------------------------------------------
# Briques de base
# ---------------------------------------------------------------------------
def t_(duree):
    return np.arange(int(duree * SR)) / SR


def bruit(duree):
    return rng.uniform(-1, 1, int(duree * SR))


def env_exp(duree, demi_vie, attaque=0.002):
    t = t_(duree)
    e = np.exp(-t * np.log(2) / demi_vie)
    if attaque > 0:
        e *= np.clip(t / attaque, 0, 1)
    return e


def env_adsr(duree, a, d, s, r):
    t = t_(duree)
    e = np.ones_like(t) * s
    e[t < a] = t[t < a] / a
    m = (t >= a) & (t < a + d)
    e[m] = 1 - (1 - s) * (t[m] - a) / d
    rel = t > duree - r
    e[rel] *= np.clip((duree - t[rel]) / r, 0, 1)
    return e


def osc(freq, duree, forme="sin", phase=0.0):
    """freq peut être un nombre ou un tableau (glissando)."""
    n = int(duree * SR)
    if np.ndim(freq):
        f = np.asarray(freq, dtype=float)[:n]
        if len(f) < n:  # glissando plus court que le son : on tient la dernière note
            f = np.concatenate([f, np.full(n - len(f), f[-1])])
    else:
        f = np.full(n, float(freq))
    ph = 2 * np.pi * np.cumsum(f) / SR + phase
    if forme == "sin":
        return np.sin(ph)
    if forme == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if forme == "carre":
        return np.sign(np.sin(ph))
    if forme == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    raise ValueError(forme)


def glisse(f0, f1, duree, courbe="exp"):
    t = t_(duree) / duree
    if courbe == "exp":
        return f0 * (f1 / f0) ** t
    return f0 + (f1 - f0) * t


def filtre(x, type_, freq, ordre=2):
    nyq = SR / 2
    if type_ == "bande":
        lo, hi = freq
        sos = signal.butter(ordre, [lo / nyq, min(hi / nyq, 0.99)], btype="band", output="sos")
    else:
        sos = signal.butter(ordre, min(freq / nyq, 0.99), btype="low" if type_ == "bas" else "high", output="sos")
    return signal.sosfilt(sos, x)


def filtre_variable(x, freqs, type_="bas", bloc=256):
    """Filtre dont la fréquence change dans le temps (par blocs)."""
    y = np.zeros_like(x)
    zi = None
    for i in range(0, len(x), bloc):
        f = float(freqs[min(i, len(freqs) - 1)])
        sos = signal.butter(2, min(max(f, 30) / (SR / 2), 0.99), btype="low" if type_ == "bas" else "high", output="sos")
        if zi is None:
            zi = signal.sosfilt_zi(sos) * 0
        y[i:i + bloc], zi = signal.sosfilt(sos, x[i:i + bloc], zi=zi)
    return y


def sature(x, force=2.0):
    return np.tanh(x * force) / np.tanh(force)


def mix(*pistes):
    n = max(len(p) for p in pistes)
    y = np.zeros(n)
    for p in pistes:
        y[:len(p)] += p
    return y


def decale(x, secondes):
    return np.concatenate([np.zeros(int(secondes * SR)), x])


def reverbe(x, duree=0.8, humide=0.25, sombre=4000):
    ir = bruit(duree) * env_exp(duree, duree / 5, 0)
    ir = filtre(ir, "bas", sombre)
    w = signal.fftconvolve(x, ir)[: len(x) + int(duree * SR)]
    w /= max(np.max(np.abs(w)), 1e-9)
    sec = np.concatenate([x, np.zeros(len(w) - len(x))])
    return sec * (1 - humide) + w * humide * np.max(np.abs(x))


def ecrire_ogg(chemin, x):
    """Écrit par petits blocs : libsndfile plante sur les longues écritures Vorbis d'un seul coup."""
    with sf.SoundFile(chemin, "w", SR, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(x), 8192):
            f.write(x[i:i + 8192])


def normalise(x, crete=0.85):
    m = np.max(np.abs(x))
    return x * (crete / m) if m > 0 else x


def fondu(x, entree=0.002, sortie=0.01):
    x = x.copy()
    a, b = int(entree * SR), int(sortie * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def boucle_parfaite(x, fondu_s=0.08):
    """Fait boucler un son sans clic : la fin est fondue dans le début."""
    n = int(fondu_s * SR)
    debut, fin = x[:n], x[-n:]
    rampe = np.linspace(0, 1, n)
    corps = x[n:-n] if len(x) > 2 * n else x
    jonction = fin * (1 - rampe) + debut * rampe
    return np.concatenate([corps, jonction])


# ---------------------------------------------------------------------------
# Bruitages
# ---------------------------------------------------------------------------
SONS = {}  # nom -> (signal, boucle, volume)


def son(nom, boucle=False, volume=1.0):
    def deco(fn):
        x = fn()
        x = boucle_parfaite(x) if boucle else fondu(x)
        SONS[nom] = (normalise(x), boucle, volume)
        return fn
    return deco


def clic(duree=0.012, couleur=3000):
    return filtre(bruit(duree), "haut", couleur) * env_exp(duree, duree / 4, 0.0005)


@son("pulsar_tir", volume=0.55)
def _():
    d = 0.22
    corps = osc(glisse(1400, 180, d), d, "saw") * env_exp(d, 0.025)
    corps = filtre(corps, "bas", 5000)
    souffle = filtre(bruit(d), "bande", (1500, 9000)) * env_exp(d, 0.018)
    grave = osc(glisse(160, 60, d), d) * env_exp(d, 0.04)
    return sature(mix(corps * 0.6, souffle * 0.8, grave * 0.9, clic(0.01, 2000)), 1.8)


@son("eventail_tir", volume=0.8)
def _():
    d = 0.7
    boum = osc(glisse(140, 38, d), d) * env_exp(d, 0.09)
    eclat = filtre(bruit(d), "bas", 3500) * env_exp(d, 0.06)
    craque = filtre(bruit(0.05), "haut", 2500) * env_exp(0.05, 0.008)
    x = sature(mix(boum * 1.2, eclat * 0.9, craque * 0.7), 2.5)
    pompe = decale(mix(clic(0.02, 1500), decale(clic(0.03, 900), 0.09)), 0.38) * 0.5
    return reverbe(mix(x, pompe), 0.6, 0.18)


@son("comete_tir", volume=0.75)
def _():
    d = 0.8
    souffle = filtre_variable(bruit(d), glisse(600, 4000, d), "bas") * env_adsr(d, 0.02, 0.2, 0.5, 0.4)
    coup = osc(glisse(120, 45, 0.3), 0.3) * env_exp(0.3, 0.06)
    return sature(mix(souffle * 0.8, coup * 1.1), 1.5)


@son("aiguille_tir", volume=0.75)
def _():
    d = 1.0
    zap = osc(glisse(3200, 220, 0.35), 0.35, "saw") * env_exp(0.35, 0.07)
    zap = filtre(zap, "bas", 7000)
    anneau = (osc(1320, d) + 0.5 * osc(1980, d)) * env_exp(d, 0.18) * 0.35
    craque = filtre(bruit(0.08), "haut", 1800) * env_exp(0.08, 0.012)
    grave = osc(glisse(90, 40, 0.4), 0.4) * env_exp(0.4, 0.08)
    return reverbe(sature(mix(zap, anneau, craque, grave), 1.6), 0.9, 0.22)


@son("explosion", volume=1.0)
def _():
    d = 1.8
    grondement = filtre_variable(bruit(d), glisse(3500, 120, d), "bas") * env_exp(d, 0.28, 0.004)
    sub = osc(glisse(75, 28, d), d) * env_exp(d, 0.35)
    craque = filtre(bruit(0.15), "haut", 1200) * env_exp(0.15, 0.03)
    return reverbe(sature(mix(grondement * 1.1, sub * 1.3, craque * 0.6), 2.2), 1.2, 0.2, 2500)


@son("roquette_vol", boucle=True, volume=0.45)
def _():
    d = 1.2
    t = t_(d)
    x = filtre(bruit(d), "bande", (500, 1800)) * (0.8 + 0.2 * np.sin(2 * np.pi * 12 * t))
    return x + 0.25 * osc(95, d, "saw") * 0.5


@son("rechargement", volume=0.6)
def _():
    def metal(f):
        return mix(clic(0.015, 1800) * 0.8, (osc(f, 0.12) + osc(f * 1.5, 0.12)) * env_exp(0.12, 0.02) * 0.3)
    x = mix(metal(1400), decale(filtre(bruit(0.15), "bande", (400, 2000)) * env_exp(0.15, 0.04) * 0.4, 0.15),
            decale(metal(1100), 0.55), decale(metal(1800), 0.85))
    return x


@son("changer_arme", volume=0.5)
def _():
    return mix(clic(0.015, 1500), decale(clic(0.02, 900) * 0.8, 0.07),
               decale(filtre(bruit(0.12), "bande", (300, 1500)) * env_exp(0.12, 0.03) * 0.4, 0.02))


@son("vide", volume=0.5)
def _():
    return mix(clic(0.012, 2500), decale(clic(0.01, 4000) * 0.5, 0.03))


@son("impact", volume=0.35)
def _():
    d = 0.14
    return mix(filtre(bruit(d), "bande", (1500, 6000)) * env_exp(d, 0.015),
               osc(glisse(2400, 900, d), d) * env_exp(d, 0.01) * 0.3)


@son("touche", volume=0.5)
def _():
    d = 0.09
    return mix(osc(2600, d, "tri") * env_exp(d, 0.012), clic(0.006, 5000) * 0.5)


@son("touche_tete", volume=0.55)
def _():
    d = 0.35
    return (osc(1760, d) + 0.6 * osc(2640, d) + 0.3 * osc(3520, d)) * env_exp(d, 0.06)


@son("elimination", volume=0.6)
def _():
    notes = [659.25, 987.77, 1318.5]
    x = mix(*[decale(osc(f, 0.45, "tri") * env_exp(0.45, 0.12) * 0.6, i * 0.07) for i, f in enumerate(notes)])
    return reverbe(x, 0.5, 0.25)


@son("degats", volume=0.6)
def _():
    d = 0.3
    return mix(osc(glisse(110, 55, d), d) * env_exp(d, 0.05), filtre(bruit(d), "bas", 900) * env_exp(d, 0.03) * 0.7)


@son("saut", volume=0.35)
def _():
    d = 0.22
    return filtre_variable(bruit(d), glisse(500, 2500, d), "bas") * env_adsr(d, 0.02, 0.05, 0.6, 0.12)


@son("double_saut", volume=0.5)
def _():
    d = 0.35
    souffle = filtre_variable(bruit(d), glisse(700, 5000, d), "bas") * env_adsr(d, 0.01, 0.08, 0.5, 0.2)
    bip = osc(glisse(500, 1300, 0.18), 0.18, "tri") * env_exp(0.18, 0.05) * 0.4
    return mix(souffle, bip)


@son("atterrissage", volume=0.55)
def _():
    d = 0.25
    return mix(osc(glisse(120, 50, d), d) * env_exp(d, 0.04), filtre(bruit(d), "bas", 1200) * env_exp(d, 0.025) * 0.8)


@son("glissade", boucle=True, volume=0.35)
def _():
    d = 1.4
    t = t_(d)
    x = filtre(bruit(d), "bande", (900, 4500)) * (0.85 + 0.15 * np.sin(2 * np.pi * 7 * t))
    gratte = filtre(bruit(d), "haut", 5000) * (rng.uniform(0, 1, len(t)) > 0.996) * 2
    return x + gratte


@son("course_murale", boucle=True, volume=0.4)
def _():
    pas = 0.17
    d = pas * 4
    x = np.zeros(int(d * SR))
    for i in range(4):
        p = mix(clic(0.02, 800 + 300 * (i % 2)), (osc(420 + 60 * (i % 2), 0.1) * env_exp(0.1, 0.02)) * 0.4)
        debut = int(i * pas * SR)
        x[debut:debut + len(p)] += p[: len(x) - debut]
    return x + filtre(bruit(d), "bande", (2000, 6000)) * 0.08


@son("saut_mural", volume=0.55)
def _():
    d = 0.35
    coup = mix(clic(0.03, 700), osc(glisse(300, 120, 0.12), 0.12) * env_exp(0.12, 0.03) * 0.6)
    souffle = filtre_variable(bruit(d), glisse(900, 4000, d), "bas") * env_adsr(d, 0.01, 0.1, 0.4, 0.2) * 0.8
    return mix(coup, souffle)


@son("dash", volume=0.6)
def _():
    d = 0.45
    fc = np.concatenate([glisse(400, 5000, 0.15), glisse(5000, 700, d - 0.15)])
    return sature(filtre_variable(bruit(d), fc, "bas") * env_adsr(d, 0.01, 0.15, 0.5, 0.25), 1.4)


@son("grappin_tir", volume=0.55)
def _():
    d = 0.35
    zip_ = osc(glisse(300, 2600, 0.25), 0.25, "saw") * env_exp(0.25, 0.08) * 0.4
    zip_ = filtre(zip_, "bas", 6000)
    accroche = decale(mix(clic(0.03, 1200), (osc(900, 0.1) * env_exp(0.1, 0.02)) * 0.5), 0.22)
    return mix(zip_, accroche)


@son("grappin_traction", boucle=True, volume=0.35)
def _():
    d = 0.8
    t = t_(d)
    x = osc(220, d, "saw") * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t))
    return filtre(x, "bas", 1800) * 0.5 + filtre(bruit(d), "bande", (1500, 5000)) * 0.15


@son("trampoline", volume=0.6)
def _():
    d = 0.7
    t = t_(d)
    f = glisse(160, 720, d) * (1 + 0.03 * np.sin(2 * np.pi * 18 * t))
    boing = osc(f, d, "tri") * env_exp(d, 0.18)
    coup = osc(glisse(90, 40, 0.15), 0.15) * env_exp(0.15, 0.04)
    return reverbe(mix(boing * 0.7, coup), 0.5, 0.2)


@son("vent", boucle=True, volume=0.5)
def _():
    d = 3.0
    t = t_(d)
    mod = 0.7 + 0.3 * np.sin(2 * np.pi * t / d) * np.sin(2 * np.pi * 2 * t / d + 1)
    return filtre(bruit(d), "bande", (250, 1600)) * mod + filtre(bruit(d), "bande", (2500, 6000)) * 0.15


@son("escalade", volume=0.5)
def _():
    d = 0.3
    tissu = filtre(bruit(d), "bande", (800, 3500)) * env_adsr(d, 0.03, 0.1, 0.4, 0.15)
    pose = decale(mix(clic(0.02, 600), osc(glisse(200, 90, 0.1), 0.1) * env_exp(0.1, 0.03) * 0.5), 0.2)
    return mix(tissu, pose)


@son("frappe_sol", volume=0.85)
def _():
    d = 0.9
    sub = osc(glisse(90, 30, d), d) * env_exp(d, 0.15)
    choc = filtre_variable(bruit(d), glisse(5000, 200, d), "bas") * env_exp(d, 0.1)
    return reverbe(sature(mix(sub * 1.3, choc), 2.0), 0.7, 0.2)


@son("chute_rapide", volume=0.5)
def _():
    d = 0.35
    return filtre_variable(bruit(d), glisse(4000, 500, d), "bas") * env_adsr(d, 0.01, 0.1, 0.6, 0.15)


@son("soin", volume=0.55)
def _():
    notes = [523.25, 659.25, 783.99, 1046.5]
    return reverbe(mix(*[decale(osc(f, 0.3) * env_exp(0.3, 0.08) * 0.5, i * 0.06) for i, f in enumerate(notes)]), 0.6, 0.3)


@son("apparition", volume=0.5)
def _():
    d = 0.9
    t = t_(d)
    nappe = sum(osc(f * (1 + 0.002 * k), d, "saw") for k, f in enumerate([220, 330, 440, 660]))
    nappe = filtre_variable(nappe, glisse(300, 6000, d), "bas") * env_adsr(d, 0.3, 0.2, 0.6, 0.3)
    return reverbe(nappe * 0.3, 0.8, 0.3)


@son("compte", volume=0.5)
def _():
    d = 0.15
    return osc(880, d, "carre") * env_exp(d, 0.04) * 0.4


@son("partie_debut", volume=0.7)
def _():
    d = 1.6
    accord = sum(osc(f, d, "saw") for f in (220, 277.18, 329.63, 440))
    accord = filtre(accord, "bas", 3500) * env_adsr(d, 0.005, 0.3, 0.4, 0.8) * 0.35
    montee = filtre_variable(bruit(0.6), glisse(300, 8000, 0.6), "bas") * env_adsr(0.6, 0.5, 0.05, 0.5, 0.05) * 0.5
    return reverbe(mix(montee, decale(accord, 0.55)), 1.0, 0.25)


@son("partie_fin", volume=0.7)
def _():
    accords = [(261.63, 329.63, 392.0), (293.66, 369.99, 440.0), (329.63, 415.3, 493.88, 659.25)]
    durees = [0.35, 0.35, 1.6]
    x = np.zeros(0)
    pos = 0.0
    pistes = []
    for accord, d in zip(accords, durees):
        a = sum(osc(f, d, "saw") + osc(f * 1.003, d, "saw") for f in accord)
        a = filtre(a, "bas", 4000) * env_adsr(d, 0.01, 0.1, 0.7, min(0.3, d / 2)) * 0.2
        pistes.append(decale(a, pos))
        pos += d
    x = mix(*pistes)
    return reverbe(x, 1.2, 0.3)


@son("serie", volume=0.6)
def _():
    d = 0.5
    return reverbe(mix(osc(glisse(400, 1600, 0.25), 0.25, "carre") * env_exp(0.25, 0.1) * 0.3,
                       decale(osc(1600, 0.3, "tri") * env_exp(0.3, 0.08) * 0.5, 0.2)), 0.4, 0.2)


@son("menu_clic", volume=0.4)
def _():
    d = 0.08
    return mix(osc(1200, d, "tri") * env_exp(d, 0.015), clic(0.005, 4000) * 0.4)


@son("menu_survol", volume=0.25)
def _():
    d = 0.05
    return osc(2000, d) * env_exp(d, 0.01)


# ---------------------------------------------------------------------------
# Musiques (synthwave, 120 BPM, boucles de 16 mesures)
# ---------------------------------------------------------------------------
BPM = 120
TEMPS = 60 / BPM
MESURE = TEMPS * 4


def note(n):  # numéro MIDI -> Hz
    return 440 * 2 ** ((n - 69) / 12)


def kick():
    d = 0.4
    return mix(osc(glisse(150, 42, 0.12), d) * env_exp(d, 0.09, 0.001), clic(0.004, 3000) * 0.3)


def caisse():
    d = 0.3
    return filtre(bruit(d), "bande", (1200, 7000)) * env_exp(d, 0.05) * 0.8 + osc(190, d) * env_exp(d, 0.04) * 0.5


def charley(ouvert=False):
    d = 0.25 if ouvert else 0.05
    return filtre(bruit(d), "haut", 7000) * env_exp(d, 0.08 if ouvert else 0.012) * 0.35


def poser(piste, x, temps_s):
    i = int(temps_s * SR)
    fin = min(len(piste), i + len(x))
    piste[i:fin] += x[: fin - i]


def musique(intense=True):
    mesures = 16
    duree = mesures * MESURE
    n = int(duree * SR)
    batterie, basse, arpege, nappe = (np.zeros(n) for _ in range(4))
    # Am - F - C - G (une mesure chacun)
    progression = [(57, [57, 60, 64]), (53, [53, 57, 60]), (48, [55, 60, 64]), (55, [55, 59, 62])]
    for m in range(mesures):
        racine, accord = progression[m % 4]
        debut = m * MESURE
        # nappe
        d = MESURE
        a = sum(osc(note(k + 12), d, "saw") + osc(note(k + 12) * 1.004, d, "saw") for k in accord)
        a = filtre(a, "bas", 1400 if intense else 900) * env_adsr(d, 0.3, 0.2, 0.8, 0.3) * 0.08
        poser(nappe, a, debut)
        # basse en croches
        for c in range(8):
            if not intense and c % 2:
                continue
            dn = TEMPS / 2
            b = osc(note(racine - 12), dn, "saw")
            b = filtre(b, "bas", 700) * env_adsr(dn, 0.005, 0.08, 0.6, 0.05) * 0.35
            poser(basse, b, debut + c * dn)
        # arpège en doubles croches
        motif = [0, 1, 2, 1, 2, 0, 1, 2]
        for s in range(16):
            dn = TEMPS / 4
            k = accord[motif[s % 8]] + 24
            x = osc(note(k), dn, "carre") * env_exp(dn, 0.04) * 0.08
            poser(arpege, filtre(x, "bas", 3500 if intense else 1600), debut + s * dn)
        # batterie
        if intense:
            for b in range(4):
                poser(batterie, kick(), debut + b * TEMPS)
                if b % 2 == 1:
                    poser(batterie, caisse(), debut + b * TEMPS)
                for h in range(2):
                    poser(batterie, charley(ouvert=(h == 1 and b == 3)), debut + b * TEMPS + h * TEMPS / 2)
    # « pompage » de la nappe et de la basse sur le kick
    t = np.arange(n) / SR
    pompe = 1 - 0.5 * np.exp(-((t % TEMPS) / 0.12)) if intense else np.ones(n)
    piste = batterie * 0.9 + (basse + nappe) * pompe + arpege
    # réverbération dont la queue revient au début : la boucle reste parfaite
    r = reverbe(piste, 1.5, 0.3 if not intense else 0.12, 3000)
    sortie = r[:n].copy()
    queue = r[n:]
    sortie[: len(queue)] += queue
    return normalise(sortie, 0.8)


# ---------------------------------------------------------------------------
# Assemblage du fichier unique + manifeste Luau
# ---------------------------------------------------------------------------
def main():
    musiques = {
        "musique_combat": (musique(True), True, 0.45),
        "musique_calme": (musique(False), True, 0.45),
    }
    tout = dict(SONS)
    tout.update(musiques)
    silence = np.zeros(int(0.25 * SR))
    morceaux, regions = [], {}
    position = 0.25
    morceaux.append(silence)
    os.makedirs(os.path.join(ICI, "separes"), exist_ok=True)
    for nom, (x, boucle, volume) in tout.items():
        x = x.astype(np.float32)
        regions[nom] = (position, len(x) / SR, boucle, volume)
        morceaux.append(x)
        morceaux.append(silence)
        position += len(x) / SR + len(silence) / SR
        ecrire_ogg(os.path.join(ICI, "separes", f"{nom}.ogg"), x)
    audio = np.concatenate(morceaux)
    ecrire_ogg(os.path.join(ICI, "VelociteAudio.ogg"), audio.astype(np.float32))

    L = [
        "-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/generer_sons.py — ne pas modifier à la main.",
        "-- Position de chaque son dans le fichier audio unique VelociteAudio.ogg (en secondes).",
        "",
        "export type Region = { debut: number, duree: number, boucle: boolean, volume: number }",
        "",
        "local regions: { [string]: Region } = {",
    ]
    for nom, (debut, duree, boucle, volume) in regions.items():
        L.append(f"\t{nom} = {{ debut = {debut:.4f}, duree = {duree:.4f}, boucle = {'true' if boucle else 'false'}, volume = {volume} }},")
    L += ["}", "", f"-- durée totale du fichier : {len(audio) / SR:.1f} s", "", "return regions", ""]
    with open(os.path.join(RACINE, "src", "shared", "SonsAtlas.luau"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(L))
    print(f"OK : {len(SONS)} bruitages + {len(musiques)} musiques, {len(audio) / SR:.1f} s au total")


main()
