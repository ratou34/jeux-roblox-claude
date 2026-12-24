# la bande-son de la vidéo : python son.py <dossier sons/sources> <dossier du paquet CC0 @fastmotion/sfx/sounds> <sortie.wav>
import sys, subprocess, wave, numpy as np
SRC, KIT, OUT = sys.argv[1:4]; R = 48000; DUR = 355/30; N = int(DUR*R); rng = np.random.default_rng(3)
T = .43333; G0 = 128/30  # un temps = un skin (13 images) : tout tombe sur la même grille
def lire(p):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-f', 'f32le', '-ac', '2', '-ar', str(R), '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(b, np.float32).reshape(-1, 2).astype(np.float64); x /= max(np.abs(x).max(), 1e-9); return x
def net(x): return x[max(int(np.argmax(np.abs(x).max(1) > .12))-48, 0):]  # sans le silence du début
s = lambda n: net(lire(f'{SRC}/{n}.flac')) if n.startswith('tir_') else lire(f'{SRC}/{n}.flac'); k = lambda n: lire(f'{KIT}/{n}.flac')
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
# ---- avant le duel : la tension monte (fa mineur)
n0 = int(3.05*R); t0 = np.arange(n0)/R; bourdon = scie(29, 3.05, 260)+.7*scie(41, 3.05, 420); harm[:n0] += bourdon*(.35+.65*(t0/3.05)**1.5)[:, None]*.55
for i in range(int(3.0/(T/4))):   # petites notes qui s'ouvrent
    t = 2.967-i*T/4; u = t/3
    if t < .3: break
    x = scie([53, 60, 65, 68, 65, 60][i % 6], .16, 500+3600*u*u, .06); pose(harm, pan(fondu(x*np.exp(-np.arange(len(x))/R/.06)[:, None]), .5*(-1)**i), t, .20+.26*u)
for i in range(3): pose(basse, b808(29, .42), .367+i*2*T, .5)
pose(eff, k('risers-and-fallers/riser-2s-strong'), 3.0-2.1, .42)
# ---- la musique part quand le perso arrive
FIN_ = G0+11*T
def mesure(b, t, note, d): pose(b, b808(note, d), t, .82)
for i, (b, m, d) in enumerate([(0, 29, 1.0), (1.5, 29, .5), (2.75, 32, .45), (4, 29, 1.0), (5.5, 29, .5), (6.5, 27, .55), (8, 25, 1.0), (9.5, 25, .4), (10, 27, .42)]): mesure(basse, G0+b*T, m, d); pose(batt, KI, G0+b*T, .95)
for b in (2, 6, 10): pose(batt, CL, G0+b*T, .62)
for i in range(22):
    if i in (19, 20, 21): continue
    pose(batt, pan(H1, .25*(-1)**i), G0+i*T/2, .30 if i % 2 else .42)
for b, n in ((3, 4), (7, 6)):
    for i in range(n): pose(batt, pan(H1, -.4+.8*i/n), G0+(b+i/n)*T, .16+.18*i/n)
for b in (1.5, 5.5, 9.5): pose(batt, H2, G0+b*T, .22)
for b, ac, d in ((0, (53, 56, 60, 65), 1.6), (4, (53, 56, 60, 68), 1.6), (8, (49, 53, 56, 65), 1.2)):
    x = sum(scie(m, d, 2300) for m in ac)/2.4; pose(harm, fondu(x*np.exp(-np.arange(len(x))/R/(d*.7))[:, None], .01, .12), G0+b*T, .50)
MEL = [(0, 77), (.75, 75), (1.5, 72), (2.5, 68), (3, 72), (4, 77), (4.75, 80), (5.5, 75), (6.5, 72), (7, 75), (8, 77), (8.75, 75), (9.5, 73)]
for b, m in MEL: x = scie(m, .34, 3800, .07); pose(harm, fondu(x*np.exp(-np.arange(len(x))/R/.13)[:, None], .002), G0+b*T, .34)
# ---- le logo : gros coup, puis ça retombe
pose(batt, KI, FIN_, 1.1); pose(basse, b808(29, 1.7), FIN_, .95); x = sum(scie(m, 2.7, 3000) for m in (41, 53, 60, 65, 68, 72))/3; pose(harm, fondu(x*np.exp(-np.arange(len(x))/R/1.1)[:, None], .003, .5), FIN_, .62)
for b, g in ((2, .55), (4, .45)): pose(batt, KI, FIN_+b*T, g)
for i in range(1, 10): pose(batt, pan(H1, .3*(-1)**i), FIN_+i*T/2, .26*(1-i/11))
# ---- les bruits, calés sur l'image
F = lambda n: n/30
vent = vit(s('air_1'), .9); vent = filtre(np.tile(vent, (2, 1))[:int(2.6*R)], 250, 5000, 1); tv = np.arange(len(vent))/R; pose(eff, fondu(vent*(np.sin(np.pi*np.clip(tv/2.5, 0, 1))**1.2)[:, None], .05, .1), .15, .34)
pose(eff, s('metal_claque'), F(5), .50); pose(eff, s('swish_7'), F(5), .55); pose(eff, vit(s('cliquet'), 1.25), F(8), .28); pose(eff, s('acier'), F(10), .42); pose(eff, k('whooshes/whoosh-slow-hard'), F(14), .42); pose(eff, k('whooshes/whoosh-medium-hard'), F(50), .50); pose(eff, s('culasse_2'), F(62), .22)
for i, d in enumerate((75, 83, 90)):
    pose(eff, fondu(s(f'tir_ar15_{i+1}')[:int(.9*R)], .0005, .3), F(d), .95); pose(eff, vit(s('cine_choc')[:int(.25*R)], 1.5), F(d), .28); pose(eff, pan(s('cartouche'), .5), F(d)+.16, .16)
pose(eff, s('cine_choc'), F(91), .95); pose(eff, s('explosion'), F(91), .50); pose(eff, k('shimmers/shimmer-medium-sparkle'), F(91)+.03, .30); pose(eff, k('booms-and-bass/bass-sub-drop-medium'), F(91), .22)
pose(eff, k('reverse-whooshes/reverse-whoosh-medium-strong'), G0-.80, .50); pose(eff, s('cine_tambour'), G0, .48); pose(eff, k('whooshes/whoosh-medium-hard'), G0, .35)
for f in (13, 26): pose(eff, k('impacts/impact-heavy-hard'), F(128+f), .42)
ARMES = ['culasse_2', 'pompe_arriere', 'culasse_fusil', 'chargeur_entre_1', 'outil_8', 'culasse_2', 'metal_ferme']
for i, a in enumerate(ARMES):
    t = F(180+13*i); pose(eff, pan(k('whooshes/whoosh-fast-hard'), .5*(-1)**i), t-.05, .42); pose(eff, k('impacts/impact-deep-firm'), t, .26); pose(eff, pan(s(a)[:int(.4*R)], .2*(-1)**i), t+.06, .40)
pose(eff, s('pompe_avant'), F(193)+.2, .36); pose(eff, k('risers-and-fallers/riser-1s-strong'), FIN_-1.05, .34); pose(eff, k('reverse-whooshes/reverse-whoosh-short-strong'), FIN_-.48, .46)
pose(eff, s('cine_choc'), FIN_, .80); pose(eff, s('cine_metal'), FIN_, .40); pose(eff, k('whooshes/whoosh-fast-medium'), F(287), .30); pose(eff, s('metal_ferme'), F(297), .36); pose(eff, k('impacts/impact-heavy-hard'), F(297), .36)
# ---- mélange : la musique s'efface sous les coups
t = np.arange(N)/R; duck = np.ones(N)
def creux(t0, p, d): 
    global duck; duck *= 1-p*np.exp(-np.maximum(t-t0, 0)/d)*(t >= t0)
for b in (0, 1.5, 2.75, 4, 5.5, 6.5, 8, 9.5, 10, 11): creux(G0+b*T, .55, .11)
for d in (75, 83, 90): creux(F(d), .6, .10)
creux(F(91), .9, .5)
harm += reverb(harm, 1.8)*.45; harm = filtre(harm, 110, 12000, 2)*duck[:, None]; eff += reverb(eff, 1.3)*.20; batt += reverb(batt, .6, 500, 8000)*.10
m = np.repeat(basse[:, :1], 2, 1); basse = filtre(m, 32, 2500, 2)*.62+filtre(np.tanh(m*5), 170, 1500, 2)*.62  # le deuxième : pour l'entendre sur un téléphone
mix = batt*.62+filtre(batt, 700, None, 1)*.65+basse*.52+harm*1.25+eff*.70+filtre(eff, 350, None, 1)*.75; mix = filtre(mix, 28, 17500, 2); fin = np.clip((DUR-t)/.45, 0, 1); mix *= fin[:, None]
def limite(x, g, pl=.80):
    x = np.tanh(x*g*.9)/.9; p = np.abs(x).max(1); L = int(.004*R); e = np.maximum.reduceat(p, np.arange(0, N, 48)); e = np.maximum.reduce([np.roll(e, j) for j in range(-5, 6)]); e = np.interp(np.arange(N), np.arange(len(e))*48, e); r = np.minimum(1, pl/np.maximum(e, 1e-9)); w = np.hanning(L); w /= w.sum(); return x*np.convolve(r, w, 'same')[:, None]
mix = limite(mix/np.abs(mix).max(), float(sys.argv[4]) if len(sys.argv) > 4 else 2.0)
for n, b in (('batterie', batt), ('basse', basse), ('harmonie', harm), ('effets', eff)): print(n, 'pic', round(np.abs(b).max(), 2), 'rms', round(20*np.log10(np.sqrt((b**2).mean())), 1))
print('pic', np.abs(mix).max()); w = wave.open(OUT, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(mix, -1, 1)*32767).astype('<i2').tobytes()); w.close()

def bande(a, b): X = np.abs(np.fft.rfft(mix.mean(1)))**2; f = np.fft.rfftfreq(N, 1/R); return 10*np.log10(X[(f >= a) & (f < b)].sum()/X.sum())
print('bandes dB', {f'{a}-{b}': round(float(bande(a, b)), 1) for a, b in ((20, 80), (80, 160), (160, 400), (400, 1000), (1000, 2500), (2500, 6000), (6000, 16000))})
