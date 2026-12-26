"""
🔊 Choix des sons du jeu dans la bibliothèque professionnelle « Pro Sound Effects »,
offerte par Roblox à tous les jeux (rien à importer).

Ce script écoute (mesure) chaque son choisi et écrit src/shared/SonsPro.luau :
où le son commence vraiment (pas de retard), combien de temps il dure, et à quel
volume le jouer pour que toutes les variantes aient la même force.

    python sons/choisir_sons.py        (il faut numpy, soundfile et ffmpeg)

Pour changer un son : remplace ses numéros dans CHOIX, puis relance le script.
Un choix = numéro, ou (numéro, début, durée) pour ne prendre qu'un morceau.
"""

import gzip
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "src", "shared", "SonsPro.luau")
CACHE = os.environ.get("CACHE_SONS", os.path.join(ICI, "..", "build", "sons_pro"))
SR = 44100

# nom : (force voulue, durée maximale, [choix])   force = niveau perçu, en décibels
CHOIX = {
    # Armes : de vraies armes à feu, sans les accélérer ni les ralentir
    "pulsar_tir": (-17, 1.1, [9116337462, 9116337104, 9116343569, 9116343230]),  # AK-47 dehors
    "eventail_tir": (-14, 1.2, [9112910543, 9112912106, 9112910526, 9112912168, 9112910429]),  # calibre 12
    "aiguille_tir": (-14, 1.8, [9118173988, 9118174272, 9118173739, 9118173992, 9118173999, 9118174270]),  # Barrett .50
    "comete_tir": (-15, 1.0, [9117895522, 9117897320]),  # souffle de lancement
    "explosion": (-12, 2.2, [9114086455, 9114086583, 9114086424, 9114086405]),
    "recharge_sortie": (-27, 0.35, [(9116347793, 0.33, 0.3), (9116348209, 1.06, 0.3)]),
    "recharge_entree": (-25, 0.3, [(9116347641, 1.75, 0.3), (9116347612, 0.21, 0.3)]),
    "recharge_culasse": (-25, 0.5, [9116357621, 9116357355]),
    "recharge_verrou": (-25, 0.55, [9116357383, 9116357348]),
    "recharge_pompe": (-24, 0.5, [9112913564, 9112913483, 9112913049, 9112913280]),
    "recharge_cartouche": (-28, 0.2, [9117396156, (9117396464, 0.57, 0.2), 9112911339]),
    "recharge_roquette": (-24, 0.8, [9116727889, 9116724437]),
    "changer_arme": (-29, 0.45, [9114702107, 9114702116]),
    "vide": (-29, 0.12, [9117028855, 9117029050]),
    # Combat
    "impact": (-27, 0.4, [9113632382, 9120483953, 9113632067, 9113632523]),
    "sifflement": (-26, 0.3, [9118168273, 9118168585, 9118168291, 9118168320]),  # une balle qui te frôle : un souffle sec
    "touche": (-24, 0.08, [9119717971, 9119717950]),
    "touche_tete": (-20, 0.2, [9113542208, 9113542363, 9113541546]),
    "elimination": (-18, 0.9, [9116727645, 9116725218]),
    "degats": (-23, 0.35, [9113490003, 9113490193, 9113490447, 9113487470]),
    # Mouvements : courts et discrets, ce sont ceux qu'on entend tout le temps
    "pas": (-34, 0.16, [9114523345, 9114523358, 9114523629, 9114523161, 9113487470]),
    "saut": (-34, 0.22, [(9113823418, 0.34, 0.22), (9113824230, 0.56, 0.22)]),
    "double_saut": (-28, 0.4, [9114890978]),
    "atterrissage": (-28, 0.35, [(9113469532, 0.28, 0.25), 9113490078, 9113490193]),
    "saut_mural": (-30, 0.2, [9114523161, 9113487470]),
    "dash": (-24, 0.4, [9117896034, 9120709477]),
    "grappin_tir": (-25, 0.45, [9117050303, 9117050183]),
    "trampoline": (-27, 0.7, [9125577719, 9125577263]),
    "escalade": (-32, 0.35, [9113241463, 9113242188]),
    "frappe_sol": (-19, 0.9, [9119186435]),
    "chute_rapide": (-30, 0.3, [9120709195]),
    # Le jeu et l'interface : mécanique et grave, pas de « bip » de dessin animé
    "soin": (-30, 0.6, [(9114887989, 0.19, 0.6)]),
    "apparition": (-29, 0.7, [9116385056]),
    "compte": (-27, 0.16, [9120101530]),
    "partie_debut": (-21, 1.4, [9120113588]),
    "partie_fin": (-20, 1.1, [9116384473]),
    "serie": (-25, 0.7, [9116384799]),
    "menu_clic": (-31, 0.06, [9119717523]),
    "menu_survol": (-39, 0.05, [9119717971]),
    # Boucles : (numéro, début, durée) d'un passage régulier
    "roquette_vol": (-24, 0, [(9114554564, 1.7, 2.0)]),
    "glissade": (-31, 0, [(9118655392, 7.5, 2.0)]),
    "course_murale": (-32, 0, [(9125883879, 4.7, 2.0)]),
    "grappin_traction": (-33, 0, [(9118773057, 34.9, 3.0)]),
    "vent": (-32, 0, [(9119462416, 6.9, 4.0)]),
    # Le fond des arènes : plus bas que les pas (-34), pour ne jamais couvrir un adversaire
    "ambiance_ville": (-42, 0, [(9112797864, 1.0, 32.0)]),  # la rue, vue d'un cinquième étage
    "ambiance_toits": (-42, 0, [(9112771063, 11.5, 22.0)]),  # la ville au loin
    "ambiance_jungle": (-43, 0, [(9112803829, 13.5, 18.5)]),  # oiseaux lointains
    "ambiance_glace": (-41, 0, [(9113286969, 4.0, 28.0)]),  # vent froid
    "ambiance_lave": (-42, 0, [(9112823199, 2.0, 40.0)]),
    "ambiance_station": (-43, 0, [(9112812234, 2.0, 28.0)]),  # souffle d'une machine
    "ambiance_eau": (-37, 0, [(9120552418, 2.0, 22.0)]),  # les cascades du temple (de près seulement)
}


def charger(numero):
    chemin = os.path.join(CACHE, f"{numero}.npy")
    if os.path.exists(chemin):
        return np.load(chemin)
    for essai in range(5):
        try:
            b = urllib.request.urlopen(f"https://assetdelivery.roblox.com/v1/asset/?id={numero}", timeout=30).read()
            break
        except urllib.error.HTTPError as e:  # Roblox est parfois occupé : on redemande
            if e.code != 503 or essai == 4:
                raise
            time.sleep(2 + 2 * essai)
    if b[:2] == b"\x1f\x8b":
        b = gzip.decompress(b)
    r = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", "pipe:0", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        input=b, capture_output=True, check=True,
    ).stdout
    x = np.frombuffer(r, dtype=np.float32)
    os.makedirs(CACHE, exist_ok=True)
    np.save(chemin, x)
    return x


def enveloppe(x, n=220):
    m = len(x) // n
    return np.sqrt((x[: m * n].reshape(m, n) ** 2).mean(1)) + 1e-9


def ponderer(x):
    """Filtre A : ce que l'oreille entend vraiment (les graves comptent moins)."""
    s = np.fft.rfft(x)
    f2 = np.fft.rfftfreq(len(x), 1 / SR) ** 2
    a = 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2))
    return np.fft.irfft(s * a * 1.2589, len(x))


def force(x):
    """Niveau perçu (dB) des 60 ms les plus fortes."""
    y = ponderer(x) ** 2
    n = min(int(0.06 * SR), len(y))
    c = np.cumsum(np.concatenate([[0], y]))
    return 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-12)


def boucler(x, debut, duree):
    """Ajuste la fin de la boucle pour que le raccord ne s'entende pas."""
    d, n, w = int(debut * SR), int(duree * SR), 400
    ref = x[d : d + w]
    meilleur = min(range(-6000, 6000, 3), key=lambda k: float(((x[d + n + k : d + n + k + w] - ref) ** 2).sum()))
    return debut, (n + meilleur) / SR


def mesurer(nom, cible, maxi, choix):
    boucle = maxi == 0
    numero, debut, duree = choix if isinstance(choix, tuple) else (choix, None, maxi)
    x = charger(numero)
    if boucle:
        debut, duree = boucler(x, debut, duree)
    else:
        e = enveloppe(x)
        a = 0 if debut is None else int(debut * SR / 220)
        z = len(e) if debut is None else min(len(e), a + int(duree * SR / 220))
        # le premier instant à 20 % du maximum = le vrai départ du son
        depart = a + int(np.argmax(e[a:z] > 0.2 * e[a:z].max()))
        fin_choix = z * 220 / SR
        debut = max(0.0, depart * 220 / SR - 0.008)
        bout = e[int(debut * SR / 220) : int((debut + duree) * SR / 220)]
        utile = np.where(bout > 0.004 * bout.max())[0][-1] * 220 / SR + 0.02
        duree = min(duree, utile, fin_choix - debut, len(x) / SR - debut)
    s = x[int(debut * SR) : int((debut + duree) * SR)]
    crete = float(np.abs(s).max())
    v = 10 ** ((cible - force(s)) / 20)
    limite = 1.2 / crete  # pas de saturation
    if v > min(limite, 6):
        print(f"  ⚠️ {nom} {numero} : volume limité ({v:.2f} → {min(limite, 6):.2f})")
        v = min(limite, 6)
    suite = x[int((debut + duree) * SR) :]
    coupe = not boucle and len(suite) > 200 and float(np.abs(suite[: SR // 20]).max()) > 0.01 * crete
    return dict(id=numero, debut=debut, duree=duree, volume=v, coupe=coupe)


def main():
    taches = [(n, c, m, x) for n, (c, m, l) in CHOIX.items() for x in l]
    numeros = {x[0] if isinstance(x, tuple) else x for *_, x in taches}
    with ThreadPoolExecutor(6) as ex:
        list(ex.map(charger, numeros))
    lignes = {}
    for n, c, m, x in taches:
        lignes.setdefault(n, []).append(mesurer(n, c, m, x))
    with open(SORTIE, "w", encoding="utf-8") as f:
        f.write(
            "--!strict\n"
            "-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/choisir_sons.py — ne pas modifier à la main.\n"
            "-- Les sons du jeu, pris dans la bibliothèque « Pro Sound Effects » que Roblox offre à tous\n"
            "-- les jeux (rien à importer). debut / duree : le morceau utile, en secondes.\n"
            "-- coupe : le morceau s'arrête avant la fin du son, il faut l'éteindre en douceur.\n\n"
            "export type Variante = { id: number, debut: number, duree: number, volume: number, coupe: boolean }\n\n"
            "local sons: { [string]: { Variante } } = {\n"
        )
        for n, l in lignes.items():
            f.write(f"\t{n} = {{\n")
            for v in l:
                f.write(
                    f"\t\t{{ id = {v['id']}, debut = {v['debut']:.3f}, duree = {v['duree']:.3f}, "
                    f"volume = {v['volume']:.3f}, coupe = {str(v['coupe']).lower()} }},\n"
                )
            f.write("\t},\n")
        f.write("}\n\nreturn sons\n")
    print(f"{len(lignes)} sons, {len(taches)} variantes, {len(numeros)} fichiers -> {os.path.relpath(SORTIE)}")


if __name__ == "__main__":
    main()
