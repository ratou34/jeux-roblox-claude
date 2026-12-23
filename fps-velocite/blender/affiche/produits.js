// les images des 8 produits :  node produits.js <dossier des rendus> <sortie>
const { chromium } = require('playwright'); const fs = require('fs'); const [,, D, OUT] = process.argv;
const P = a => 'M' + a.map(p => p.join(' ')).join('L') + 'Z', w = 68, s = 23, c = 17, h = 100;
const O = P([[c,0],[w,0],[w,h-c],[w-c,h],[0,h],[0,c]]) + P([[s,s+4],[s,h-s],[w-s-3,h-s],[w-s,h-s-4],[w-s,s],[s+3,s]]), I = P([[0,0],[s,0],[s,h],[0,h]]);
const L = { // même dessin que le logo HOOKSHOT
  O: [O, w], I: [I, s], S: [P([[c,0],[w,0],[w-9,s],[s,s],[s,39],[w-c,39],[w,39+c],[w,h-c],[w-c,h],[0,h],[9,h-s],[w-s,h-s],[w-s,61],[c,61],[0,61-c],[0,c]]), w], T: [P([[0,0],[w+2,0],[w-7,s],[w/2+s/2,s],[w/2+s/2,h],[w/2-s/2,h],[w/2-s/2,s],[0,s]]), w],
  C: [P([[c,0],[w,0],[w-9,s],[s,s],[s,h-s],[w,h-s],[w-9,h],[c,h],[0,h-c],[0,c]]), w-2], M: [P([[0,0],[24,0],[45,44],[66,0],[90,0],[90,h],[67,h],[67,46],[51,78],[39,78],[23,46],[23,h],[0,h]]), 90], N: [P([[0,0],[24,0],[49,56],[49,0],[72,0],[72,h],[48,h],[23,44],[23,h],[0,h]]), 72],
  R: [P([[0,0],[w-c,0],[w,c],[w,48],[w-14,62],[w+2,h],[w-24,h],[w-39,65],[s,65],[s,h],[0,h]]) + P([[s,s],[s,43],[w-s,43],[w-s,s]]), w], P: [P([[0,0],[w-c,0],[w,c],[w,50],[w-c,67],[s,67],[s,h],[0,h]]) + P([[s,s],[s,45],[w-s,45],[w-s,s]]), w-2], A: [P([[c,0],[w,0],[w,h],[w-s,h],[w-s,72],[s,72],[s,h],[0,h],[0,c]]) + P([[s,s],[s,50],[w-s,50],[w-s,s]]), w],
  E: [P([[0,0],[64,0],[55,s],[s,s],[s,39],[54,39],[54,61],[s,61],[s,h-s],[64,h-s],[55,h],[0,h]]), 60], L: [P([[0,0],[s,0],[s,h-s],[60,h-s],[51,h],[0,h]]), 55], G: [P([[c,0],[w,0],[w-9,s],[s,s],[s,h-s],[w-s,h-s],[w-s,66],[38,66],[38,46],[w,46],[w,h-c],[w-c,h],[c,h],[0,h-c],[0,c]]), w],
  D: [P([[0,0],[w-c,0],[w,c],[w,h-c],[w-c,h],[0,h]]) + P([[s,s],[s,h-s],[w-s,h-s],[w-s,s]]), w], Y: [P([[-4,0],[21,0],[34,34],[47,0],[72,0],[46,60],[46,h],[22,h],[22,60]]), 66], H: [P([[0,0],[s,0],[s,39],[w-s,39],[w-s,0],[w,0],[w,h],[w-s,h],[w-s,61],[s,61],[s,h],[0,h]]), w], U: [P([[0,0],[s,0],[s,h-s],[w-s,h-s],[w-s,0],[w,0],[w,h-c],[w-c,h],[c,h],[0,h-c]]), w] };
const mot = (t, cx, y, haut, larg, f, trait) => { let x = 0, d = ''; for (const l of t) { d += `<path transform="translate(${x})" fill-rule="evenodd" d="${L[l][0]}"/>`; x += L[l][1] + 9; } x -= 9; const k = Math.min(haut/100, larg/(x+16));
  return `<g transform="translate(${cx} ${y}) skewX(-9) scale(${k}) translate(${-x/2+8} -50)"><g fill="#0A0618" stroke="#0A0618" stroke-width="${trait/k}" stroke-linejoin="miter" transform="translate(${2/k} ${5/k})">${d}</g><g fill="${f}">${d}</g></g>`; };
const TOUS = [['1_Prism_Chest','PRISM','co/3d/v_Coffre_Prisme_nil','#7B5CFF','#38E1FF','#1A1050',1], ['2_Astral_Chest','ASTRAL','co/3d/v_Coffre_Astral_nil','#B04DFF','#FFC24D','#2A0C5C',1], ['3_Common_Item','COMMON','a_Commun','#7D8AA6','#DCE4F5','#1C2233'], ['4_Rare_Item','RARE','a_Rare','#2F7BFF','#9CCBFF','#0A1E57'], ['5_Epic_Item','EPIC','a_Epique','#A03CFF','#E3B0FF','#2C0A5E'], ['6_Legendary_Item','LEGENDARY','a_Legendaire','#D9730A','#FFD98A','#5A2206'], ['7_Mythic_Item','MYTHIC','a_Mythique','#C81E3A','#FFB08A','#3A0614'], ['8_Ultimate_Item','ULTIMATE','a_Ultime','#FF2878','#FFC0DA','#4A0430']];
(async () => { const b = await chromium.launch(); fs.mkdirSync(OUT, { recursive: true });
for (const [n, t, im, A, B, N, coffre] of TOUS) {
  const p = await b.newPage({ viewport: { width: 512, height: 512 } }), img = 'data:image/png;base64,' + fs.readFileSync(`${D}/${im}.png`).toString('base64');
  let ray = ''; for (let i = 0; i < 16; i++) { const a = i*Math.PI/8+.12, e = i % 2 ? .055 : .10, q = u => `${256+Math.cos(u)*420} ${222+Math.sin(u)*420}`; ray += `<path d="M256 222L${q(a-e)}L${q(a+e)}Z"/>`; }
  const im2 = coffre ? `x="-52" y="22" width="616" height="390"` : `x="46" y="12" width="412" height="412"`;
  await p.setContent(`<body style="margin:0"><svg width="512" height="512" viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg"><defs>
<radialGradient id="f" cx=".5" cy=".43" r=".62"><stop offset="0" stop-color="${B}"/><stop offset=".30" stop-color="${A}"/><stop offset="1" stop-color="${N}"/></radialGradient>
<radialGradient id="r" gradientUnits="userSpaceOnUse" cx="256" cy="222" r="300"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<linearGradient id="t" x1="0" y1="0" x2="0" y2="1"><stop offset=".4" stop-color="#fff"/><stop offset="1" stop-color="${B}"/></linearGradient><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${N}" stop-opacity="0"/><stop offset="1" stop-color="${N}"/></linearGradient>
<filter id="o" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="9" stdDeviation="9" flood-color="#05030F" flood-opacity=".75"/></filter></defs>
<rect width="512" height="512" fill="url(#f)"/><g fill="url(#r)">${ray}</g><rect y="290" width="512" height="222" fill="url(#b)"/>
<image href="${img}" ${im2} filter="url(#o)"/>${mot(t, 256, 398, 72, 356, 'url(#t)', 13)}</svg></body>`);
  await p.waitForTimeout(150); await p.screenshot({ path: `${OUT}/${n}.png` }); await p.close(); } await b.close(); })();
