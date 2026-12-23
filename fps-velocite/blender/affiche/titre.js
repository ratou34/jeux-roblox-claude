// titre transparent : node titre.js sortie.png L H
const { chromium } = require('playwright'); const fs = require('fs');
(async () => { const [,, out, L, H] = process.argv; const css = fs.readFileSync(process.env.POLICES, 'utf8'); const k = L / 1920;
const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: +L, height: +H } });
await p.setContent(`<style>${css} body{margin:0;background:transparent} .g{position:absolute;left:${64*k}px;bottom:${44*k}px;transform:skewX(-4deg);transform-origin:0 100%}
.t{font:italic 700 ${268*k}px/.86 'Roboto Condensed';letter-spacing:${-7*k}px;position:relative;white-space:nowrap} .t span{position:relative}
.a{color:#fff}.b{color:#FFB52E} .o{position:absolute;left:0;top:0;-webkit-text-stroke:${26*k}px #0d0a1c;color:#0d0a1c;text-shadow:0 ${10*k}px 0 #0d0a1c}
.m{display:flex;gap:${14*k}px;margin:0 0 ${20*k}px ${8*k}px} .m i{font:italic 700 ${64*k}px/1 'Roboto Condensed';color:#fff;background:#2563EB;padding:${8*k}px ${26*k}px ${10*k}px;border:${6*k}px solid #0d0a1c}</style>
<div class=g><div class=m><i>1V1</i><i>2V2</i></div><div class=t><div class=o>HOOKSHOT</div><span class=a>HOOK</span><span class=b>SHOT</span></div></div>`);
await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: out, omitBackground: true }); await b.close(); })();
