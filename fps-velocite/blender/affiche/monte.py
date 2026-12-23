import sys, json, math, numpy as np
from PIL import Image, ImageFilter, ImageDraw
D, VUE, sortie, L, H = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]); K = H/1080
def lire(n, m='RGBA'): return np.asarray(Image.open(f'{D}/{n}.png').convert(m).resize((L, H), Image.LANCZOS), dtype=np.float32)/255
def flou(a, r):  # flou gaussien exact, bords prolongés
    un = a.ndim == 2; a = np.clip(a[..., None] if un else a, 0, 8); m = int(min(3*r+4, min(L, H)-1)); q = np.pad(a, ((m, m), (m, m), (0, 0)), 'edge')
    fy = np.fft.fftfreq(q.shape[0])[:, None]; fx = np.fft.rfftfreq(q.shape[1])[None]; g = np.exp(-2*(math.pi*r)**2*(fx**2+fy**2))[..., None]
    q = np.fft.irfft2(np.fft.rfft2(q, axes=(0, 1))*g, s=q.shape[:2], axes=(0, 1)).astype(np.float32)[m:-m, m:-m]; return np.clip(q[..., 0] if un else q, 0, 8)
def ecran(a, b): return 1-(1-np.clip(a, 0, 1))*(1-np.clip(b, 0, 1))
yy, xx = np.mgrid[0:H, 0:L].astype(np.float32); xx /= L; yy /= H; asp = L/H
c = lambda r, g, b: np.array([r, g, b], np.float32)/255
def halo(x, y, r, p=2): d = np.sqrt(((xx-x)*asp)**2+(yy-y)**2)/r; return np.clip(1-d, 0, 1)[..., None]**p
J = json.load(open(f'{D}/{VUE}.json')); P = lambda k: (J[k][0], 1-J[k][1])
G = VUE == 'large'; cx, cy = (.70, .36) if G else (.60, .40)
# ciel : nuit violette, lueur chaude derrière le héros
t = yy[..., None]; ciel = c(22, 12, 58)*(1-t)+c(120, 34, 128)*t; ciel = ecran(ciel, halo(cx, cy, .95, 1.5)*(c(255, 60, 150)*.8 if G else c(120, 30, 255)*.95)); ciel = ecran(ciel, halo(cx, cy, .52 if G else .62, 1.4)*(c(255, 160, 80)*.62 if G else c(235, 60, 235)*.8))
f = lire('large_fond' if G else 'icone_fond'); b = lire('large_brume' if G else 'icone_brume', 'L')
v = f[..., :3]; al = f[..., 3:]; v = np.clip(v*1.35, 0, 1)
br = np.clip(b, 0, 1)[..., None]**.9*(.40 if G else .52); v = v*(1-br)+ciel*br*1.05
im = ciel*(1-al)+v*al; im = flou(im, 2.4*K if G else 6*K)
lum = np.clip(f[..., :3]*al-.55, 0, 1)*2; im = ecran(im, flou(lum, 14*K)*.6); im = ecran(im, flou(lum, 50*K)*.5)
im *= (1-.35*np.clip(yy-.55, 0, 1)/.45)[..., None]
# traits de vitesse, très légers, vers le héros
rng = np.random.default_rng(4); tr = Image.new('L', (L, H)); d = ImageDraw.Draw(tr)
for _ in range(60):
    an = rng.uniform(0, 2*math.pi); r0 = rng.uniform(.62, .95)*H*(1.25 if G else 1); r1 = r0+rng.uniform(.2, .6)*H; w = rng.uniform(1, 3.2)*K; x, y = cx*L, cy*H; n = (-math.sin(an)*w, math.cos(an)*w)
    p0 = (x+math.cos(an)*r0, y+math.sin(an)*r0); p1 = (x+math.cos(an)*r1, y+math.sin(an)*r1); d.polygon([p0, (p1[0]+n[0], p1[1]+n[1]), (p1[0]-n[0], p1[1]-n[1])], fill=int(rng.uniform(60, 150)))
im = ecran(im, np.asarray(tr.filter(ImageFilter.GaussianBlur(1.2*K)), np.float32)[..., None]/255*.42)
def pose(im, n, lueur, bord=None):
    h = lire(n); a = h[..., 3:]; rgb = h[..., :3]
    if bord is not None: im = ecran(im, flou(a[..., 0], 26*K)[..., None]*bord)
    rgb = np.clip((rgb-.5)*1.10+.525, 0, 1); g = rgb.mean(-1, keepdims=True); rgb = np.clip(g+(rgb-g)*1.16, 0, 1)
    im = im*(1-a)+rgb*a; hl = np.clip(rgb.max(-1, keepdims=True)-.86, 0, 1)*7*np.clip(rgb.max(-1, keepdims=True)-rgb.min(-1, keepdims=True)-.35, 0, 1)*2*a*rgb
    return ecran(ecran(im, flou(hl, 9*K)*lueur), flou(hl, 30*K)*lueur)
if G:
    im = pose(im, 'large_ennemi', .8, c(255, 40, 60)*.75)
    (x0, y0), (x1, y1) = P('bout'), (P('ennemi')[0]+.012, P('ennemi')[1]+.035)
    def ligne(w): 
        i = Image.new('L', (L, H)); dd = ImageDraw.Draw(i); ax, ay, bx, by = x0*L, y0*H, x1*L, y1*H; n = np.array([-(by-ay), bx-ax]); n = n/np.linalg.norm(n)*w
        dd.polygon([(ax+n[0], ay+n[1]), (bx+n[0]*.45, by+n[1]*.45), (bx-n[0]*.45, by-n[1]*.45), (ax-n[0], ay-n[1])], fill=255); return np.asarray(i, np.float32)[..., None]/255
    im = ecran(im, flou(ligne(13*K), 14*K)[..., None]*c(255, 150, 30)*1.3 if False else flou(np.repeat(ligne(13*K), 3, 2), 14*K)*c(255, 140, 30)*1.4); im = ecran(im, flou(np.repeat(ligne(4.5*K), 3, 2), 1.2*K)*c(255, 244, 200))
    def eclat(x, y, r, n, s, col, k=1):
        rg = np.random.default_rng(s); i = Image.new('L', (L, H)); dd = ImageDraw.Draw(i)
        for j in range(n):
            an = 2*math.pi*j/n+rg.uniform(-.22, .22); R = r*rg.uniform(.45, 1)*H; w = R*.075; px, py = x*L, y*H
            dd.polygon([(px-math.sin(an)*w, py+math.cos(an)*w), (px+math.cos(an)*R, py+math.sin(an)*R), (px+math.sin(an)*w, py-math.cos(an)*w), (px-math.cos(an)*w, py-math.sin(an)*w)], fill=255)
        m = np.repeat(np.asarray(i, np.float32)[..., None]/255, 3, 2); return ecran(ecran(flou(m, 10*K)*col*1.3, flou(m, 1.3*K)*(col*.35+.65)), halo(x, y, r*1.5, 2.2)*col*.9*k)
    im = ecran(im, eclat(x1, y1, .095, 11, 7, c(255, 120, 40)))
im = pose(im, f'{VUE}_heros', .85 if G else .7, c(255, 170, 90)*.34)
if G: im = ecran(im, eclat(x0-.004, y0, .135, 11, 3, c(255, 178, 50)))
else: xb, yb = P('bout'); im = ecran(im, halo(xb, yb, .16, 2)*c(255, 150, 40)*.8)
im *= (1-.42*np.clip(np.sqrt(((xx-.5)*1.0)**2+(yy-.5)**2)-.38, 0, 1)/.33)[..., None]; im = np.clip(im, 0, 1)
o = Image.fromarray((im*255).astype(np.uint8))
if len(sys.argv) > 6: t = Image.open(sys.argv[6]).convert('RGBA'); o = o.convert('RGBA'); o.alpha_composite(t); o = o.convert('RGB')
o.filter(ImageFilter.UnsharpMask(1.4, 60, 2)).save(sortie)
