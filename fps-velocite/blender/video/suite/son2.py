# la bande-son des quatre vidéos : python son2.py <sons/sources> <paquet CC0 @fastmotion/sfx/sounds> <sortie.wav> <duel|coffre|cartes|folie>
import sys, subprocess, wave, numpy as np
SRC, KIT, OUT = sys.argv[1:4]; R = 48000; import json, os; NOM = sys.argv[4]; PLAN = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'plan.json')))[NOM]; DEB = {}; a = 0
for n, l in PLAN: DEB[n] = a; a += l
DUR = a/30; N = int(DUR*R); rng = np.random.default_rng(3)
T = .43333; G0 = 0  # un temps = un skin (13 images) : tout tombe sur la même grille
def lire(p):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-f', 'f32le', '-ac', '2', '-ar', str(R), '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(b, np.float32).reshape(-1, 2).astype(np.float64); x /= max(np.abs(x).max(), 1e-9); return x
def net(x): return x[max(int(np.argmax(np.abs(x).max(1) > .12))-48, 0):]  # sans le silence du début
CACHE = {}
def memo(f): return lambda n: CACHE.setdefault((f, n), f(n))
s = memo(lambda n: net(lire(f'{SRC}/{n}.flac')) if n.startswith('tir_') else lire(f'{SRC}/{n}.flac')); k = memo(lambda n: lire(f'{KIT}/{n}.flac'))
def filtre(x, bas=None, haut=None, o=4):   # passe-haut « bas », passe-bas « haut » (Hz)
    n = len(x)+4096; f = np.fft.rfftfreq(n, 1/R); g = np.ones_like(f)
    if bas: g *= 1/np.sqrt(1+(bas/np.maximum(f, 1e-3))**(2*o))
    if haut: g *= 1/np.sqrt(1+(f/haut)**(2*o))
    return np.fft.irfft(np.fft.rfft(x, n, axis=0)*(g[:, None] if x.ndim == 2 else g), n, axis=0)[:len(x)]
def vit(x, v): i = np.arange(0, len(x)-1, v); return np.stack([np.interp(i, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
def pan(x, p): return x*np.array([np.cos((p+1)*np.pi/4), np.sin((p+1)*np.pi/4)])*1.414
def pose(b, x, t, g=1.0):
    i = int(round(t*R)); d = max(-i, 0); x = x[d:]; i = max(i, 0); n = min(len(x), len(b)-i)
    if n > 0: b[i:i+n] += x[:n]*g
def fondu(x, a=.002, r=.02): e = np.ones(len(x)); na, nr = int(a*R), int(r*R); e[:na] = np.linspace(0, 1, na); e[-nr:] *= np.linspace(1, 0, nr); return x*e[:, None]
def reverb(x, d=1.6, bas=250, haut=6500):
    n = int(d*2*R); t = np.arange(n)/R; ir = rng.standard_normal((n, 2))*np.exp(-6.9*t/d)[:, None]; ir[:int(.012*R)] = 0; ir = filtre(ir, bas, haut, 2); ir /= np.sqrt((ir**2).sum(0)); m = len(x)+n
    return np.fft.irfft(np.fft.rfft(x, m, axis=0)*np.fft.rfft(ir, m, axis=0), m, axis=0)[:len(x)]
nul = lambda: np.zeros((N, 2)); st = lambda x: np.stack([x, x], 1)
batt, basse, harm, eff = nul(), nul(), nul(), nul()
# ---- instruments
def kick():
    t = np.arange(int(.34*R))/R; f = 46+150*np.exp(-t/.028); x = np.sin(2*np.pi*np.cumsum(f)/R)*np.exp(-t/.13); x += .25*filtre(rng.standard_normal(len(t)), 1800, 9000)*np.exp(-t/.004); return fondu(st(np.tanh(x*2.0)), .0005)
def clap():
    t = np.arange(int(.32*R))/R; e = sum(np.exp(-np.maximum(t-d, 0)/.009)*(t >= d) for d in (0, .010, .021))*.55+np.exp(-np.maximum(t-.028, 0)/.085)*(t >= .028)
    x = np.stack([filtre(rng.standard_normal(len(t)), 900, 8500, 2) for _ in (0, 1)], 1)*e[:, None]; c = np.sin(2*np.pi*195*t)*np.exp(-t/.05)*.6; return fondu(x*.55+st(c), .0005)
def hat(l): t = np.arange(int((l*4+.01)*R))/R; return fondu(np.stack([filtre(rng.standard_normal(len(t)), 7500, 15000, 3) for _ in (0, 1)], 1)*np.exp(-t/l)[:, None]*.5, .0005, .005)
nt = lambda m: 440*2**((m-69)/12)
def b808(m, d):
    t = np.arange(int(d*R))/R; f = nt(m)*(1+.8*np.exp(-t/.02)); p = 2*np.pi*np.cumsum(f)/R; x = np.tanh(2.2*np.sin(p))*.8+.12*np.sin(2*p); return fondu(st(x*np.exp(-t/(d*.9))), .003, .05)
def scie(m, d, haut, larg=.10):   # nappe / accord : dents de scie désaccordées, douces
    t = np.arange(int(d*R))/R; o = np.zeros((len(t), 2))
    for i, c in enumerate(np.linspace(-1, 1, 7)):
        f = nt(m+c*larg); q = rng.random(); x = sum(np.sin(2*np.pi*h*(f*t+q))/h for h in range(1, int(min(haut*2.2, 15000)/f)+1)); o += pan(st(x), c*.8)
    return filtre(o/7, 90, haut, 2)
KI, CL, H1, H2 = kick(), clap(), hat(.018), hat(.075)

# ---- une couleur musicale par vidéo : tonique, suite de basses, accords, mélodie, batterie
ST = {
 'duel':   dict(ton=29, bas=[0, 0, -4, -2], acc=[(0, 3, 7, 12), (0, 3, 7, 10), (-4, 0, 3, 8), (-2, 2, 5, 10)], mel=[(0, 24), (.75, 22), (1.5, 19), (2.5, 15), (3, 19)], kick=[0, 1.5, 2.75], clap=[2], hat=.5),
 'coffre': dict(ton=26, bas=[0, 1, 0, -2], acc=[(0, 3, 7, 12), (1, 5, 8, 13), (0, 3, 7, 15), (-2, 1, 5, 10)], mel=[(0, 24), (1, 25), (2, 24), (2.5, 19), (3.5, 20)], kick=[0, 1.75, 2.5], clap=[2], hat=.25),
 'cartes': dict(ton=33, bas=[0, -4, 3, -2], acc=[(0, 3, 7, 14), (-4, 0, 3, 10), (3, 7, 10, 15), (-2, 2, 5, 12)], mel=[(0, 24), (.5, 26), (1, 27), (2, 31), (3, 26)], kick=[0, 1, 2, 3], clap=[1, 3], hat=.5),
 'folie':  dict(ton=28, bas=[0, 0, 3, 1], acc=[(0, 3, 7, 12), (0, 3, 8, 12), (3, 7, 10, 15), (1, 5, 8, 13)], mel=[(0, 24), (.25, 24), (.75, 27), (1.5, 24), (2, 31), (2.75, 29), (3.5, 27)], kick=[0, .75, 2, 2.75], clap=[1, 3], hat=.25)}[NOM]
KI, CL, H1, H2 = kick(), clap(), hat(.018), hat(.075); F = lambda sc_, n=0: (DEB[sc_]+n)/30; coups_ = []; NOTES = {}
def note(m, d, h, l=.08): return NOTES.setdefault((m, d, h, l), scie(m, d, h, l))
def fin_(x, d): return fondu(x*np.exp(-np.arange(len(x))/R/d)[:, None], .003, .03)
def groove(sc_, b0, nb, force=1.0, melodie=True, batterie=True):
    """`nb` temps à partir du temps b0 de la scène ; tout est sur la grille des images"""
    t0 = F(sc_)+b0*T; dep = round(t0/T)
    for b in range(nb):
        m, q = divmod(b, 4); t = t0+b*T; ba = ST['ton']+ST['bas'][m % 4]
        if batterie:
            for kk in ST['kick']:
                if int(kk) == q and kk < nb-m*4: pose(batt, KI, t0+(m*4+kk)*T, .95*force); coups_.append((t0+(m*4+kk)*T, .55, .11)); pose(basse, b808(ba+(12 if kk == ST['kick'][-1] and m % 2 else 0), min(.9, .8)), t0+(m*4+kk)*T, .80*force)
            if q in ST['clap']: pose(batt, CL, t, .60*force)
            n = int(round(1/ST['hat']))
            for i in range(n): pose(batt, pan(H1, .25*(-1)**i), t+i*T/n, (.42 if i == 0 else .26)*force)
            if q == 3 and m % 2: [pose(batt, pan(H1, -.4+.8*i/6), t+i*T/6, .15+.03*i) for i in range(6)]
            if q == 1: pose(batt, H2, t+T/2, .22*force)
        elif q == 0: pose(basse, b808(ba, 1.2), t, .45*force)
        if q == 0: pose(harm, sum(fin_(note(ST['ton']+24+a, 1.7, 2300 if batterie else 900), 1.0) for a in ST['acc'][m % 4])/2.4, t, .50*force)
        if melodie:
            for bb, mm in ST['mel']:
                if int(bb) == q and m*4+bb < nb: pose(harm, fin_(note(ST['ton']+24+mm+(ST['bas'][m % 4] if m % 2 else 0), .34, 3800), .13), t0+(m*4+bb)*T, .34*force)
def tension(sc_, b0, nb, monte=True):
    """nappe sombre et petites notes qui s'ouvrent"""
    t0 = F(sc_)+b0*T; n = int(nb*T*R); u = np.arange(n)/n; x = scie(ST['ton'], nb*T+.01, 260)[:n]+.7*scie(ST['ton']+12, nb*T+.01, 420)[:n]; pose(harm, fondu(x*(.35+.65*u**1.5 if monte else .6)[:, None] if monte else x*.6, .05, .05), t0, .5)
    for i in range(nb*4): v = i/(nb*4) if monte else .3; pose(harm, pan(fin_(scie(ST['ton']+24+[0, 7, 12, 15, 12, 7][i % 6], .16, 500+3600*v*v, .06), .06), .5*(-1)**i), t0+i*T/4, .16+.26*v)
    for i in range(0, nb, 2): pose(basse, b808(ST['ton'], .5), t0+i*T, .5)
def monte(t, g=.42): pose(eff, k('risers-and-fallers/riser-2s-strong'), t-2.1, g)
def aspire(t, g=.48): pose(eff, k('reverse-whooshes/reverse-whoosh-short-strong'), t-.48, g)
def passe(t, g=.42, p=0): pose(eff, pan(k('whooshes/whoosh-fast-hard'), p), t-.05, g)
def coup(t, g=.40): pose(eff, k('impacts/impact-heavy-hard'), t, g)
def gros(t, g=.85): pose(eff, s('cine_choc'), t, g); pose(eff, s('cine_tambour'), t, g*.45); coups_.append((t, .55, .35))
def tir(t, n=1, g=.95): pose(eff, fondu(s(f'tir_ar15_{n}')[:int(.9*R)], .0005, .3), t, g); pose(eff, vit(s('cine_choc')[:int(.25*R)], 1.5), t, .28*g); pose(eff, pan(s('cartouche'), .5), t+.16, .16); coups_.append((t, .55, .10))
def sniper(t, g=1.0): pose(eff, fondu(s('tir_sniper_1')[:int(1.6*R)], .0005, .5), t, g); pose(eff, s('cine_choc')[:int(.4*R)], t, .35*g); pose(eff, s('culasse_fusil'), t+.42, .30); coups_.append((t, .75, .25))
def pompe(t, g=1.0): pose(eff, fondu(s('tir_pompe_1')[:int(1.0*R)], .0005, .4), t, g); pose(eff, s('cine_choc')[:int(.3*R)], t, .3*g); pose(eff, s('pompe_arriere'), t+.30, .34); pose(eff, s('pompe_avant'), t+.44, .34); coups_.append((t, .65, .18))
def mort_(t, g=.8): pose(eff, s('cine_choc'), t, g); pose(eff, s('explosion'), t, .5*g); pose(eff, k('shimmers/shimmer-medium-sparkle'), t+.03, .30); coups_.append((t, .7, .25))
def boum(t, g=1.0): pose(eff, vit(s('explosion'), .8), t, .9*g); pose(eff, s('cine_choc'), t, .9*g); pose(eff, s('gravats'), t+.1, .35); pose(eff, vit(s('tonnerre'), 1.3)[:int(2*R)]*np.linspace(1, 0, int(2*R))[:, None], t, .45); coups_.append((t, .8, .4))
def grappin(t): pose(eff, s('metal_claque'), t, .5); pose(eff, s('swish_7'), t, .55); pose(eff, vit(s('cliquet'), 1.25), t+.1, .28); pose(eff, s('acier'), t+.17, .42)
def vent(t, d, g=.3): x = filtre(np.tile(s('air_1'), (3, 1))[:int(d*R)], 250, 5000, 1); pose(eff, fondu(x*(np.sin(np.pi*np.arange(len(x))/len(x))**1.1)[:, None], .05, .1), t, g)
def clic(t, a='culasse_2', g=.40): pose(eff, s(a)[:int(.4*R)], t, g)
def logo():
    t = F('logo'); aspire(t); pose(eff, k('risers-and-fallers/riser-1s-strong'), t-1.05, .34); pose(batt, KI, t, 1.1); pose(basse, b808(ST['ton'], 1.7), t, .95); coups_.append((t, .5, .12)); pose(harm, sum(fin_(note(ST['ton']+a, 2.7, 3000), 1.1) for a in (12, 24, 31, 36, 39, 43))/3, t, .62)
    for b, g in ((2, .55), (4, .45)): pose(batt, KI, t+b*T, g)
    for i in range(1, 10): pose(batt, pan(H1, .3*(-1)**i), t+i*T/2, .26*(1-i/11))
    gros(t, .8); pose(eff, s('cine_metal'), t, .4); passe(t+T, .3); pose(eff, s('metal_ferme'), t+2*T, .36); coup(t+2*T, .36)
if NOM == 'duel':
    tension('vs', 0, 5); passe(F('vs'), .5); coup(F('vs', 8), .3); coup(F('vs', 12), .3); gros(F('vs', 26), .7); coup(F('vs', 39), .3); aspire(F('duel1'))
    groove('duel1', 0, 12, .85); passe(F('duel1'), .4); grappin(F('duel1', 26)); vent(F('duel1', 20), 2.4); [tir(F('duel1', q), 1+i % 4) for i, q in enumerate((84, 91, 98, 104))]; mort_(F('duel1', 104)); clic(F('duel1', 117), 'metal_ferme', .35); coup(F('duel1', 117), .3)
    groove('duel2', 0, 3, .85, False); passe(F('duel2'), .45)
    for q in (20, 33): tir(F('duel2', q), 2, .75)
    for q in (13, 26): pose(eff, fondu(s('tir_ak47_1')[:int(.7*R)], .0005, .3), F('duel2', q), .6); passe(F('duel2', q+1), .3, -.6)
    pose(eff, s('tir_ak47_2'), F('duel2', 46), .9); gros(F('duel2', 46), .9); pose(eff, s('chair_1'), F('duel2', 46), .5); pose(eff, k('booms-and-bass/bass-sub-drop-medium'), F('duel2', 46), .5)
    gros(F('egalite'), .7); coup(F('egalite', 13), .4); tension('duel3', 0, 9); vent(F('duel3', 20), 2.2); grappin(F('duel3', 26)); clic(F('duel3', 92), 'culasse_fusil', .5); monte(F('duel3', 122)); sniper(F('duel3', 126), 1.1)
    x = vit(s('souffle_lent'), .62); pose(eff, x, F('balle', 2), .55); pose(eff, k('whooshes/whoosh-slow-hard'), F('balle', 18), .45); [pose(basse, b808(ST['ton'], .3), F('balle', q), .55) for q in (4, 10, 26, 32, 40, 45)]; aspire(F('balle', 52), .6)
    mort_(F('balle', 52), 1.0); gros(F('balle', 65), .7); groove('balle', 4, 5, 1.0); groove('rangs', 0, 7); passe(F('rangs'))
    for i in range(7): coup(F('rangs', 10.8*i), .26+.03*i); pose(eff, k('shimmers/shimmer-short-bright'), F('rangs', 10.8*i), .14+.03*i)
    groove('bacon', 0, 5); gros(F('bacon'), .5); coup(F('bacon', 13)); coup(F('bacon', 26))
if NOM == 'coffre':
    tension('chance', 0, 8); gros(F('chance'), .6); coup(F('chance', 13), .4); coup(F('chance', 39), .4)
    for i in range(12): g = .25+.55*i/11; pose(eff, vit(s('coup_1' if i % 2 else 'coup_3'), .85), 13*i/30, g*.8); pose(eff, pan(s('ferraille_2'), .3*(-1)**i), 13*i/30+.03, g*.45); pose(basse, b808(ST['ton']-2, .3), 13*i/30, .3+.4*g)
    tension('suspense', 0, 4); monte(F('ouvre')); aspire(F('ouvre'), .6); pose(eff, vit(s('acier'), .6), F('ouvre'), .6); boum(F('ouvre'), .85); pose(eff, k('shimmers/shimmer-long-sparkle'), F('ouvre', 8), .4); gros(F('ouvre', 26), .8); groove('ouvre', 2, 2)
    groove('skin', 0, 12); coup(F('skin', 4), .35); coup(F('skin', 9), .35); passe(F('skin')); clic(F('skin', 78), 'culasse_fusil', .3); groove('ultimes', 0, 12)
    for i, a in enumerate(['culasse_2', 'pompe_arriere', 'culasse_fusil', 'chargeur_entre_1', 'outil_8', 'culasse_2', 'metal_ferme', 'chargeur_entre_2', 'pompe_avant', 'outil_7', 'culasse_fusil', 'metal_ferme']): t = F('ultimes', 13*i); passe(t, .40, .5*(-1)**i); pose(eff, k('impacts/impact-deep-firm'), t, .26); clic(t+.06, a, .38)
    groove('obtenir', 0, 8, .9); passe(F('obtenir')); [(passe(F('obtenir', q), .4), coup(F('obtenir', q+4), .34)) for q in (26, 39, 52)]; gros(F('obtenir', 72), .5); groove('lequel', 0, 5); passe(F('lequel')); [clic(F('lequel', 10+6.5*i), 'metal_ferme', .34) for i in range(4)]
if NOM == 'cartes':
    tension('intro_c', 0, 3); gros(F('intro_c'), .7); [passe(F('intro_c', 6.5*i), .34, .5*(-1)**i) for i in range(6)]; monte(F('c_Orbite'), .3)
    for i, c in enumerate(('Orbite', 'Temple', 'Toits', 'Glacier', 'Forge', 'Neon')): n = 'c_'+c; aspire(F(n), .42); gros(F(n), .55); passe(F(n, 2), .35); coup(F(n, 9), .34); vent(F(n, 5), 2.3, .20); groove(n, 0, 6, .8+.04*i, i > 0)
    groove('grille', 0, 8, .8); gros(F('grille'), .5); [clic(F('grille', 6+6.5*i), 'metal_ferme', .34) for i in range(6)]; coup(F('grille', 52)); groove('arenes', 0, 6); [(passe(F('arenes', 13*i), .4, .5*(-1)**i), coup(F('arenes', 13*i), .3)) for i in range(6)]; tir(F('arenes', 65), 1, .0001); groove('bacon', 0, 4); gros(F('bacon'), .5); coup(F('bacon', 13)); coup(F('bacon', 26))
if NOM == 'folie':
    groove('titre_f', 0, 4, .8, False); gros(F('titre_f'), .7); coup(F('titre_f', 13)); coup(F('titre_f', 18))
    for c in ('roquettes', 'fragiles', 'dash', 'tetes'): n = 'k_'+c; tension(n, 0, 3); gros(F(n), .6); passe(F(n, 3), .4); clic(F(n, 13), 'culasse_fusil', .4); aspire(F(n, 39), .5)
    groove('folie', 0, 10); vent(F('folie', 8), 3.4, .36); pose(eff, k('whooshes/whoosh-slow-hard'), F('folie', 9), .5)
    for q, b in ((52, 65), (91, 104)): pose(eff, s('cine_tambour')[:int(.5*R)], F('folie', q), .6); pose(eff, vit(s('tir_pompe_2'), .75)[:int(.8*R)], F('folie', q), .7); pose(eff, vit(s('souffle_moyen'), .8), F('folie', q), .7); boum(F('folie', b), 1.0)
    x = vit(s('explosion'), .45); pose(eff, x, F('ralenti', 14), .8); pose(eff, vit(s('cine_choc'), .6), F('ralenti', 14), .8); pose(eff, vit(s('souffle_lent'), .6), F('ralenti'), .5); tension('ralenti', 0, 5, False)
    groove('fragiles', 0, 6); [(sniper(F('fragiles', q), .95), mort_(F('fragiles', q), .5)) for q in (39, 65)]; groove('dash', 0, 6)
    for q in (11, 41, 57): pose(eff, s('souffle_vif'), F('dash', q), .75); passe(F('dash', q), .5)
    for q in (26, 52, 74): pompe(F('dash', q), .95); mort_(F('dash', q), .5)
    groove('tetes', 0, 6); gros(F('tetes', 65), .45)
    for i, q in enumerate((26, 39, 52)): tir(F('tetes', q), 1+i); mort_(F('tetes', q), .5); pose(eff, vit(s('acier'), 1.5), F('tetes', q)+.02, .40)
    groove('chaos', 0, 6, 1.0); gros(F('chaos'), .7); [passe(F('chaos', 13*i), .45, .6*(-1)**i) for i in range(6)]; boum(F('chaos', 65), .5); groove('preferee', 0, 5); passe(F('preferee')); [clic(F('preferee', 5+4*i), 'metal_ferme', .30) for i in range(7)]; coup(F('preferee', 36))
logo()
# ---- mélange : la musique s'efface sous les coups
t = np.arange(N)/R; duck = np.ones(N)
def creux(t0, p, d): 
    global duck; duck *= 1-p*np.exp(-np.maximum(t-t0, 0)/d)*(t >= t0)
for q in coups_: creux(*q)
harm += reverb(harm, 1.8)*.45; harm = filtre(harm, 110, 12000, 2)*duck[:, None]; eff += reverb(eff, 1.3)*.20; batt += reverb(batt, .6, 500, 8000)*.10
m = np.repeat(basse[:, :1], 2, 1); basse = filtre(m, 32, 2500, 2)*.62+filtre(np.tanh(m*5), 170, 1500, 2)*.62  # le deuxième : pour l'entendre sur un téléphone
mix = batt*.62+filtre(batt, 700, None, 1)*.65+basse*.52+harm*1.25+eff*.70+filtre(eff, 350, None, 1)*.75; mix = filtre(mix, 28, 17500, 2); fin = np.clip((DUR-t)/.45, 0, 1); mix *= fin[:, None]
def limite(x, g, pl=.80):
    x = np.tanh(x*g*.9)/.9; p = np.abs(x).max(1); L = int(.004*R); e = np.maximum.reduceat(p, np.arange(0, N, 48)); e = np.maximum.reduce([np.roll(e, j) for j in range(-5, 6)]); e = np.interp(np.arange(N), np.arange(len(e))*48, e); r = np.minimum(1, pl/np.maximum(e, 1e-9)); w = np.hanning(L); w /= w.sum(); return x*np.convolve(r, w, 'same')[:, None]
mix = limite(mix/np.abs(mix).max(), float(os.environ.get('FORCE', 1.6)))
for n, b in (('batterie', batt), ('basse', basse), ('harmonie', harm), ('effets', eff)): print(n, 'pic', round(np.abs(b).max(), 2), 'rms', round(20*np.log10(np.sqrt((b**2).mean())), 1))
print('pic', np.abs(mix).max()); w = wave.open(OUT, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(mix, -1, 1)*32767).astype('<i2').tobytes()); w.close()

def bande(a, b): X = np.abs(np.fft.rfft(mix.mean(1)))**2; f = np.fft.rfftfreq(N, 1/R); return 10*np.log10(X[(f >= a) & (f < b)].sum()/X.sum())
print('bandes dB', {f'{a}-{b}': round(float(bande(a, b)), 1) for a, b in ((20, 80), (80, 160), (160, 400), (400, 1000), (1000, 2500), (2500, 6000), (6000, 16000))})
