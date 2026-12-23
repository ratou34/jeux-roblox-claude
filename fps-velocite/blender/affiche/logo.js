// le logo HOOKSHOT, dessiné lettre par lettre :  node logo.js sortie.png L H variante [fond.png]
const { chromium } = require('playwright'); const fs = require('fs');
const [,, out, L, H, VAR = 'A', fond] = process.argv; const k = L / 1920;
const h = 100, w = 68, s = 23, c = 17, g = 8; // hauteur, largeur, épaisseur, coin coupé, écart
const P = a => 'M' + a.map(p => p.join(' ')).join('L') + 'Z';
const LET = {
  H: [[P([[0,0],[s,0],[s,h],[c*.0+0,h]]), P([[w-s,0],[w,0],[w,h],[w-s,h]]), P([[s,39],[w-s,39],[w-s,61],[s,61]])], w],
  O: [[P([[c,0],[w,0],[w,h-c],[w-c,h],[0,h],[0,c]]) + P([[s,s+4],[s,h-s],[w-s-3,h-s],[w-s,h-s-4],[w-s,s],[s+3,s]].slice())], w],
  V: [[P([[c,0],[w,0],[w,h-c],[w-c,h],[0,h],[0,c]]) + P([[s,s+4],[s,h-s],[w-s-3,h-s],[w-s,h-s-4],[w-s,s],[s+3,s]])], w],
  K: [[P([[0,0],[s,0],[s,h],[0,h]]), P([[s+4,43],[w-26,0],[w+3,0],[s+31,50],[w+5,h],[w-24,h],[s+4,57]])], w+4],
  S: [[P([[c,0],[w,0],[w-9,s],[s,s],[s,39],[w-c,39],[w,39+c],[w,h-c],[w-c,h],[0,h],[9,h-s],[w-s,h-s],[w-s,61],[c,61],[0,61-c],[0,c]])], w],
  T: [[P([[0,0],[w+2,0],[w-7,s],[w/2+s/2+1,s],[w/2+s/2+1,h],[w/2-s/2+1,h],[w/2-s/2+1,s],[0,s]])], w+2],
};
let x = 0; const pose = []; 'HOOKSHOT'.split('').forEach((l, i) => { const [d, la] = LET[l]; pose.push({ l, i, d: d.join(''), x }); x += la + g; if (i === 3) x += 2; });
const W = x - g, O2 = pose[2];
const lettres = f => pose.map(p => `<path transform="translate(${p.x})" d="${p.d}" fill-rule="evenodd" fill="${f(p)}"/>`).join('');
// variante A : deux couleurs et le grappin ; B : blanc, coupé en biais
const col = p => VAR === 'B' ? 'url(#bl)' : (p.i < 4 ? 'url(#bl)' : 'url(#or)');
const hx = W * .90, hy = 123; // le câble, tendu, et le crochet du grappin
const hook = `<g fill="#FFB52E"><path d="${P([[-7,hy-3.5],[hx-5,hy-3.5],[hx-5,hy+3.5],[-9,hy+3.5]])}"/><path d="${P([[hx-2,hy-7],[hx+6,hy-7],[hx+6,hy+7],[hx-2,hy+7]])}"/>
<path transform="translate(${hx} ${hy}) scale(.62)" d="M9 -6L30 -6C30 -14 20 -19 4 -19L14 -29C34 -29 46 -19 49 -7L66 0L49 7C46 19 34 29 14 29L4 19C20 19 30 14 30 6L9 6Z"/></g>`;
const coupe = VAR === 'B' ? `<mask id="cm"><rect x="-60" y="-40" width="${W+120}" height="200" fill="#fff"/><path d="${P([[-40,71],[W+40,45],[W+40,49.5],[-40,75.5]])}" fill="#000"/></mask>` : '';
const Lp = 1200 * k, ech = Lp / (W + 24), Hp = 160 * ech;
const corps = `<g ${VAR === 'B' ? 'mask="url(#cm)"' : ''}>${lettres(col)}</g>${VAR === 'B' ? '' : hook}`;
const svg = `<svg xmlns="http://www.w3.org/2000/svg" style="position:absolute;left:${54*k}px;bottom:${26*k}px;overflow:visible" width="${Lp}" height="${Hp}" viewBox="-8 -14 ${W+24} 160">
<defs><linearGradient id="bl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".62" stop-color="#fff"/><stop offset="1" stop-color="#CFCBEA"/></linearGradient>
<linearGradient id="or" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD257"/><stop offset="1" stop-color="#FF9A1F"/></linearGradient>${coupe}
<filter id="om" x="-20%" y="-60%" width="140%" height="240%"><feGaussianBlur stdDeviation="7"/></filter></defs>
<g transform="skewX(-9) translate(16 0)"><g filter="url(#om)" opacity=".85" transform="translate(0 5)">${lettres(() => '#0A0618')}</g>
<g stroke="#0A0618" stroke-width="9" stroke-linejoin="miter" transform="translate(1.5 4)">${lettres(() => '#0A0618')}${VAR === 'B' ? '' : hook.replace('fill="#FFB52E"', 'fill="#0A0618"')}</g>${corps}
<g transform="translate(0 -46) scale(.30)">${['1V1', '2V2'].map((t, i) => { const X = i*172; const un = 'M8 0L30 0L30 100L8 100L8 24L-6 24Z', v = 'M0 0L25 0L38 66L51 0L76 0L52 100L24 100Z', de = 'M14 0L68 0L68 47L54 60L24 60L24 78L68 78L68 100L0 100L0 52L14 40L44 40L44 22L0 22Z'; const n = t[0] === '1' ? un : de, ln = t[0] === '1' ? 34 : 72; return `<g transform="translate(${i ? 232 : 12})"><path d="M-30 -24L${ln*2+76+46-24} -24L${ln*2+76+46} 0L${ln*2+76+46} 124L-6 124L-30 100Z" fill="${i ? '#FFB52E' : '#2F6BFF'}" stroke="#0A0618" stroke-width="13"/><g fill="${i ? '#160B2E' : '#fff'}"><path d="${n}" transform="translate(${t[0]==='1'?4:0})"/><path d="${v}" transform="translate(${ln+8})"/><path d="${n}" transform="translate(${ln+76+(t[0]==='1'?20:16)})"/></g></g>`; }).join('')}</g></g></svg>`;
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: +L, height: +H } });
  const im = fond ? `background:url(data:image/png;base64,${fs.readFileSync(fond).toString('base64')}) 0 0/100% 100%` : 'background:transparent';
  await p.setContent(`<body style="margin:0;width:${L}px;height:${H}px;${im}">${svg}</body>`); await p.screenshot({ path: out, omitBackground: true }); await b.close(); })();
