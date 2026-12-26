// 🖼️ Dessine les écrans enregistrés par tests/partie_complete.luau (mise en page Roblox refaite en JavaScript).
//   node tests/ecrans.js ecrans.json dossier [largeur hauteur]
const fs = require('fs'), { chromium } = require('playwright');
const [, , source, dossier, W = 1600, H = 900] = process.argv;
const POLICES = { Michroma: 'Michroma', GothamBold: '700 Montserrat', GothamBlack: '900 Montserrat', GothamMedium: '500 Montserrat', Gotham: '400 Montserrat' };
function dessiner(ecrans, W, H, polices, images, fond, telephone) {
  const col = (c, a) => `rgba(${c.map(v => Math.round(v * 255)).join(',')},${a})`;
  const trouver = (o, c) => o.e.find(x => x.c === c);
  const root = document.body; root.innerHTML = ''; root.style.background = fond ? `url(${fond}) center/cover` : '';
  const s = telephone && Math.min(W, H) <= 500 ? Math.max(0.44, Math.min(0.8, Math.min(W / 1360, H / 720))) : Math.max(0.42, Math.min(2.2, Math.min(W / 1600, H / 900))); // comme UI.facteur
  const norm = o => { if (!Array.isArray(o.e)) o.e = []; o.e.forEach(norm); };
  ecrans.forEach(norm);
  function boite(o, x, y, w, h, parent, op) {
    const d = document.createElement('div');
    d.style.cssText = `position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;box-sizing:border-box;`;
    if (o.Rotation) d.style.transform = `rotate(${o.Rotation}deg)`;
    if (o.ClipsDescendants || o.c === 'ScrollingFrame') d.style.overflow = 'hidden';
    if (o.c === 'ScrollingFrame') d.dataset.defile = 1;
    if (o.ZIndex !== undefined) d.style.zIndex = o.ZIndex;
    const coin = trouver(o, 'UICorner'), trait = trouver(o, 'UIStroke'), deg = trouver(o, 'UIGradient');
    if (coin) d.style.borderRadius = Math.min(coin.CornerRadius[0] * Math.min(w, h) + coin.CornerRadius[1], Math.min(w, h) / 2) + 'px';
    const t = o.BackgroundTransparency ?? 0;
    const image = (base) => {
      const tr = deg && deg.Transparency ? deg.Transparency : [[0, 0], [1, 0]], cs = deg && deg.Color ? deg.Color : [[0, 1, 1, 1], [1, 1, 1, 1]];
      const pts = [...new Set([...tr.map(p => p[0]), ...cs.map(p => p[0])])].sort((a, b) => a - b);
      const lire = (l, q, n) => { let i = 0; while (i < l.length - 2 && l[i + 1][0] < q) i++; const a = l[i], b = l[i + 1] || a, k = b[0] > a[0] ? (q - a[0]) / (b[0] - a[0]) : 0; return Array.from({ length: n }, (_, j) => a[j + 1] + (b[j + 1] - a[j + 1]) * k); };
      return `linear-gradient(${90 + (deg.Rotation || 0)}deg, ${pts.map(q => { const c = lire(cs, q, 3), a = lire(tr, q, 1)[0]; return col([c[0] * base.c[0], c[1] * base.c[1], c[2] * base.c[2]], (1 - a) * (1 - base.t)) + ' ' + q * 100 + '%'; }).join(',')})`;
    };
    if (o.BackgroundColor3 && t < 1) { if (deg) d.style.backgroundImage = image({ c: o.BackgroundColor3, t }); else d.style.backgroundColor = col(o.BackgroundColor3, 1 - t); }
    if (trait && (trait.Transparency ?? 0) < 1 && trait.Enabled !== false && !o.Text) d.style.boxShadow = `0 0 0 ${trait.Thickness ?? 1}px ${col(trait.Color || [0, 0, 0], 1 - (trait.Transparency || 0))}`;
    if (trait && o.Text !== undefined && t < 1) d.style.boxShadow = `0 0 0 ${trait.Thickness ?? 1}px ${col(trait.Color || [0, 0, 0], 1 - (trait.Transparency || 0))}`;
    if (o.Text && (o.TextTransparency ?? 0) < 1) {
      const sp = document.createElement('div');
      const F = Array.isArray(o.FontFace) ? o.FontFace : null;
      const p = F ? (F[1] === 'Regular' ? 400 : 700) + ' ' + F[0].replace(/([a-z])([A-Z])/g, '$1 $2') : polices[o.Font] || '700 Montserrat';
      const m = p.match(/^(\d+) (.*)$/);
      sp.style.cssText = `position:absolute;inset:0;display:flex;font-family:'${m ? m[2] : p}';font-weight:${m ? m[1] : 400};font-size:${o.TextSize * (F ? 0.853 : 0.8)}px;line-height:1.2;font-style:${F && F[2] === 'Italic' ? 'italic' : 'normal'};color:${col(o.TextColor3, 1 - (o.TextTransparency || 0))};white-space:${o.TextWrapped ? 'pre-wrap' : 'pre'};`;
      sp.style.justifyContent = { Left: 'flex-start', Right: 'flex-end', Center: 'center' }[o.TextXAlignment || 'Center'];
      sp.style.textAlign = (o.TextXAlignment || 'Center').toLowerCase();
      sp.style.alignItems = { Top: 'flex-start', Bottom: 'flex-end', Center: 'center' }[o.TextYAlignment || 'Center'];
      const inn = document.createElement('span'); if (o.RichText) inn.innerHTML = o.Text.replace(/<font ([^>]*?)size="(\d+)"/g, (_, avant, t) => `<font ${avant}style="font-size:${t * (F ? 0.853 : 0.8)}px"`); else inn.textContent = o.Text;
      inn.style.flexShrink = 0; if (o.TextWrapped) inn.style.maxWidth = '100%';
      if (deg) { inn.style.backgroundImage = image({ c: o.TextColor3, t: 0 }); inn.style.webkitBackgroundClip = 'text'; inn.style.color = 'transparent'; }
      sp.appendChild(inn); d.appendChild(sp);
      d.dataset.texte = o.Text; d.dataset.coupe = o.TextTruncate && o.TextTruncate !== 'None' ? 1 : '';
    }
    if (o.c === 'ImageLabel' && images[o.Image] && o.ImageRectSize) { // un morceau d'une grande image, recadré comme ScaleType.Crop
      const [ox, oy] = o.ImageRectOffset, [lw, lh] = o.ImageRectSize, k = Math.max(w / lw, h / lh);
      d.style.background = `url(${images[o.Image]}) ${-(ox + lw / 2) * k + w / 2}px ${-(oy + lh / 2) * k + h / 2}px / ${1024 * k}px ${1024 * k}px no-repeat`;
    }
    if (o.c === 'ViewportFrame' && images[o.image]) { d.style.background = `url(${images[o.image]}) center/contain no-repeat`; }
    else if (o.c === 'ViewportFrame') { d.style.outline = '1px dashed rgba(255,255,255,.25)'; d.style.color = 'rgba(255,255,255,.6)'; d.style.font = '11px sans-serif'; d.style.display = 'flex'; d.style.alignItems = d.style.justifyContent = 'center'; d.textContent = '3D ' + (o.modele || '') + ' ' + (o.skin || ''); }
    parent.appendChild(d);
    const pad = trouver(o, 'UIPadding'); let px = 0, py = 0, pw = w, ph = h;
    if (pad) { const v = (q, l) => q ? q[0] * l + q[1] : 0; px = v(pad.PaddingLeft, w); py = v(pad.PaddingTop, h); pw = w - px - v(pad.PaddingRight, w); ph = h - py - v(pad.PaddingBottom, h); }
    const liste = trouver(o, 'UIListLayout'), grille = trouver(o, 'UIGridLayout');
    const enfants = o.e.filter(e => e.Size && e.c !== 'Folder');
    const largeurTexte = e => { // AutomaticSize = X
      const F = e.FontFace, c = (window.crayon = window.crayon || document.createElement('canvas').getContext('2d'));
      c.font = `${F && F[2] === 'Italic' ? 'italic ' : ''}${F && F[1] === 'Regular' ? 400 : 700} ${e.TextSize * 0.853}px '${F ? F[0].replace(/([a-z])([A-Z])/g, '$1 $2') : 'Montserrat'}'`;
      return Math.ceil(c.measureText(e.Text || '').width) + 1;
    };
    const taille = e => [e.AutomaticSize === 'X' ? largeurTexte(e) : e.Size[0] * pw + e.Size[1], e.Size[2] * ph + e.Size[3]];
    if (liste || grille) {
      const ord = enfants.map((e, i) => [e, i]).sort((a, b) => (a[0].LayoutOrder || 0) - (b[0].LayoutOrder || 0) || a[1] - b[1]).map(a => a[0]);
      if (liste) {
        const vert = (liste.FillDirection || 'Vertical') === 'Vertical', ec = liste.Padding ? liste.Padding[1] : 0;
        const total = ord.reduce((t, e) => t + taille(e)[vert ? 1 : 0] + ec, -ec); let pos = 0;
        if (!vert) pos = { Left: 0, Center: (pw - total) / 2, Right: pw - total }[liste.HorizontalAlignment || 'Left'];
        else pos = { Top: 0, Center: (ph - total) / 2, Bottom: ph - total }[liste.VerticalAlignment || 'Top'];
        for (const e of ord) { const [a, b] = taille(e); const cx = { Left: 0, Center: (pw - a) / 2, Right: pw - a }[liste.HorizontalAlignment || 'Left'], cy = { Top: 0, Center: (ph - b) / 2, Bottom: ph - b }[liste.VerticalAlignment || 'Top']; boite(e, px + (vert ? cx : pos), py + (vert ? pos : cy), a, b, d); pos += (vert ? b : a) + ec; }
      } else {
        const cw = grille.CellSize[0] * pw + grille.CellSize[1], ch = grille.CellSize[2] * ph + grille.CellSize[3], gx = grille.CellPadding[0] * pw + grille.CellPadding[1], gy = grille.CellPadding[2] * ph + grille.CellPadding[3];
        const n = Math.max(1, Math.floor((pw + gx + 0.01) / (cw + gx)));
        ord.forEach((e, i) => boite(e, px + (i % n) * (cw + gx), py + Math.floor(i / n) * (ch + gy), cw, ch, d));
      }
    } else for (const e of enfants) {
      const [a, b] = taille(e), an = e.AnchorPoint || [0, 0];
      boite(e, px + e.Position[0] * pw + e.Position[1] - an[0] * a, py + e.Position[2] * ph + e.Position[3] - an[1] * b, a, b, d);
      const ech = trouver(e, 'UIScale'); if (ech && ech.Scale && ech.Scale !== 1) { d.lastChild.style.transform = `scale(${ech.Scale})`; d.lastChild.style.transformOrigin = `${an[0] * 100}% ${an[1] * 100}%`; }
    }
  }
  for (const g of ecrans.sort((a, b) => (a.DisplayOrder || 0) - (b.DisplayOrder || 0))) {
    const k = g.e.some(e => e.n === 'Racine') ? s : 1; // sans « Racine » : posé en vrais pixels
    const c = document.createElement('div'); c.style.cssText = `position:absolute;left:0;top:0;width:${W / k}px;height:${H / k}px;transform:scale(${k});transform-origin:0 0;z-index:${g.DisplayOrder || 0}`;
    root.appendChild(c);
    for (const e of g.e) if (e.Size) { const w = e.Size[0] * W / k + e.Size[1], h = e.Size[2] * H / k + e.Size[3], an = e.AnchorPoint || [0, 0], p = e.Position || [0, 0, 0, 0];
      if (k === 1) boite(e, p[0] * W + p[1] - an[0] * w, p[2] * H + p[3] - an[1] * h, w, h, c); else boite(e, 0, 0, W / s, H / s, c); }
  }
  // textes qui débordent de leur boîte ou de l'écran
  const pb = [];
  for (const d of document.querySelectorAll('[data-texte]')) {
    const i = d.querySelector('span'), a = i.offsetWidth, b = i.offsetHeight;
    if (!d.dataset.coupe && (a > d.offsetWidth + 3 || b * 0.8 > d.offsetHeight + 2)) pb.push(`« ${d.dataset.texte.slice(0, 60)} » ${a}×${b} dans ${d.offsetWidth}×${d.offsetHeight}`);
    else if (!d.closest('[data-defile]')) { const r = i.getBoundingClientRect(); if (r.right > W + 2 || r.left < -2 || r.bottom > H + 2 || r.top < -2) pb.push(`« ${d.dataset.texte.slice(0, 60)} » sort de l'écran`); }
  }
  // textes écrits l'un sur l'autre (même écran, ni l'un ni l'autre caché par un cadre plein)
  const vus = [];
  for (const d of document.querySelectorAll('[data-texte]')) {
    const r = d.querySelector('span').getBoundingClientRect();
    if (r.width < 2 || !d.dataset.texte.trim()) continue;
    const devant = document.elementsFromPoint(r.left + r.width / 2, r.top + r.height / 2);
    const plein = devant.findIndex(e => { const c = getComputedStyle(e).backgroundColor.match(/[\d.]+/g) || []; return c.length === 3 || +c[3] > 0.85; });
    const moi = devant.findIndex(e => d.contains(e));
    if (moi < 0 || (plein >= 0 && plein < moi && !d.contains(devant[plein]))) continue;
    vus.push([d, r]);
  }
  for (let i = 0; i < vus.length; i++) for (let j = 0; j < i; j++) {
    const [d, a] = vus[i], [e, b] = vus[j];
    const l = Math.min(a.right, b.right) - Math.max(a.left, b.left), h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
    if (l > 4 && h > 0.35 * Math.min(a.height, b.height) && d.dataset.texte !== e.dataset.texte) pb.push(`« ${e.dataset.texte.slice(0, 40)} » et « ${d.dataset.texte.slice(0, 40)} » se chevauchent`);
  }
  return pb;
}
(async () => {
  const lu = JSON.parse(fs.readFileSync(source, 'utf8')), ecrans = lu.ecrans;
  const image64 = f => fs.existsSync(f) ? 'data:image/png;base64,' + fs.readFileSync(f).toString('base64') : null; // dessinées par rendu_scene.py
  const images = {}; for (const k in lu.vignettes) images[k] = image64(`${dossier}/3d/v_${k}.png`); fs.mkdirSync(dossier, { recursive: true });
  if (process.env.PHOTOS) for (const x of process.env.PHOTOS.split(',')) { const [id, f] = x.split('='); images[`rbxassetid://${id}`] = image64(f); } // PHOTOS=111=a.png,222=b.png
  const nav = await chromium.launch(), page = await nav.newPage({ viewport: { width: +W, height: +H } });
  const polices = process.env.POLICES || '';
  await page.setContent(`<style>${polices ? fs.readFileSync(polices, 'utf8') : ''} body{margin:0;overflow:hidden;background:linear-gradient(#33507a,#6a6f8a 55%,#3a3f4c)}</style><body></body>`);
  for (const nom of Object.keys(ecrans).sort()) {
    const f = async () => page.evaluate(`(${dessiner})(${JSON.stringify(ecrans[nom])}, ${W}, ${H}, ${JSON.stringify(POLICES)}, ${JSON.stringify(images)}, ${JSON.stringify(image64(`${dossier}/3d/s_${nom}.png`))}, ${process.env.TACTILE === "1"})`);
    await f(); await page.evaluate(() => document.fonts.ready); const pb = await f();
    await page.screenshot({ path: `${dossier}/${nom}.png` });
    for (const p of [...new Set(pb)]) console.log(nom, p);
  }
  await nav.close();
})();
