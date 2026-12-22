// Décors : chaque fonction construit un objet posé au sol, centré sur l'origine, face vers +Z.
// Les formes de base (add, grp, lathe...) viennent de version-web/js/models.js.
const BOIS = "#6b3f2a", BOIS_SOMBRE = "#4a2a22", BOIS_CLAIR = "#b9794a", FER = "#4d4a58", OR = "#d8b04a";
const FEU = () => G.fire ??= lathe([[.01, 0], [.4, .08], [.5, .25], [.34, .52], [.12, .8], [.01, 1]]);

function planches(a, b, rangs, vertical) {
  return canvasTex(512, 512, (x, w, h) => {
    let s = 5; const R = () => (s = (s * 16807) % 2147483647) / 2147483647;
    if (vertical) { x.translate(w, 0); x.rotate(Math.PI / 2); }
    for (let i = 0; i < rangs; i++) {
      const y = i * h / rangs;
      x.fillStyle = i % 2 ? a : b; x.fillRect(0, y, w, h / rangs);
      x.fillStyle = "#2a1420"; x.fillRect(0, y, w, 4); x.fillRect(R() * w, y, 4, h / rangs);
      x.globalAlpha = .18; for (let k = 0; k < 5; k++) x.fillRect(R() * w, y + 8 + R() * (h / rangs - 16), 60 + R() * 150, 2.5); x.globalAlpha = 1;
    }
  });
}
const plaque = (p, tex, l, h, pos, rot = [0, 0, 0]) => add(p, new THREE.PlaneGeometry(l, h), cloth(tex), pos, 1, rot, 0);

function arbre(p, c1, c2) {
  add(p, "cyl", "#7a4630", [0, 1, 0], [.24, 2.2, .24], [0, 0, .05], .03);
  add(p, "ball", c1, [0, 2.7, 0], [1.25, 1.05, 1.15], [0, 0, 0], .04);
  add(p, "ball", c2, [-.75, 2.25, .25], [.75, .62, .7], [0, 0, 0], .04);
  add(p, "ball", c2, [.72, 2.35, .1], [.8, .7, .7], [0, 0, 0], .04);
}
function chope(p, x, y, z) {
  add(p, "cyl", "#c98a4a", [x, y + .13, z], [.11, .26, .11], [0, 0, 0], .015);
  add(p, "ball", "#fff6df", [x, y + .27, z], [.12, .07, .12], [0, 0, 0], .012);
  add(p, "ring", "#c98a4a", [x + .14, y + .14, z], [.075, .075, .09], [0, 0, 0], .01);
}
function banniere(p, c) {
  add(p, "cyl", BOIS_SOMBRE, [0, 1.75, 0], [.04, 1.1, .04], [0, 0, Math.PI / 2], .015);
  add(p, "box", c, [0, .9, 0], [.8, 1.7, .05], [0, 0, 0], .02);
  add(p, "cone", c, [0, -.15, 0], [.4, .45, .03], [Math.PI, Math.PI / 4, 0], 0);
  add(p, "ball", "#e8b95a", [0, 1, .04], [.2, .2, .03], [0, 0, 0], .012);
}

const PIERRE = "#aaa2a6", PIERRE_CLAIRE = "#c4bcbc", CREPI = "#f3e6cc", BLEU = "#3f5fc0";
const prisme = (l, h, prof) => { const s = new THREE.Shape(); s.moveTo(-l / 2, 0); s.lineTo(l / 2, 0); s.lineTo(0, h); s.closePath(); return new THREE.ExtrudeGeometry(s, { depth: prof, bevelEnabled: false }).translate(0, 0, -prof / 2); };
// Toit à deux pentes, pignons vers +Z et -Z. l : largeur, h : hauteur, prof : profondeur, bord : débord.
function toit(p, y, l, h, prof, c, bord = .5) {
  const a = Math.atan2(h, l / 2), long = Math.hypot(l / 2, h) + bord, sombre = new THREE.Color(c).multiplyScalar(.8).getStyle();
  add(p, prisme(l, h, prof), CREPI, [0, y, 0], 1, [0, 0, 0], .02);
  for (const k of [-1, 1]) {
    const q = grp(p, 0, y + h, 0); q.rotation.z = -a * k;
    add(q, "box", c, [long / 2 * k, .1, 0], [long, .22, prof + bord * 2], [0, 0, 0], .035);
    for (let r = 1; r < 5; r++) add(q, "box", sombre, [long * r / 5 * k, .215, 0], [.05, .03, prof + bord * 2], [0, 0, 0], 0);
    for (let r = 0; r < 5; r++) for (let j = 0; j < 5; j++) add(q, "box", sombre, [long * (r + .5) / 5 * k, .215, (j - 2 + (r % 2 ? .5 : 0)) * (prof + bord) / 5.2], [long / 5, .03, .05], [0, 0, 0], 0);
    for (const z of [-1, 1]) add(q, "box", BOIS, [long / 2 * k, -.08, z * (prof / 2 + bord - .06)], [long, .2, .14], [0, 0, 0], .02);
  }
  add(p, "cyl", c, [0, y + h + .16, 0], [.16, prof + bord * 2 + .1, .16], [Math.PI / 2, 0, 0], .025);
}
function fenetre(p, x, y, z, ry = 0, s = 1, lum) { const f = grp(p, x, y, z); f.rotation.y = ry; f.scale.setScalar(s); add(f, "box", BOIS, [0, 0, 0], [.9, 1, .14], [0, 0, 0], .02); add(f, "box", glow(lum ? "#ffd98a" : "#3f74b8"), [0, 0, .04], [.68, .78, .12], [0, 0, 0], 0); add(f, "box", BOIS, [0, 0, .1], [.07, .78, .06], [0, 0, 0], 0); add(f, "box", BOIS, [0, 0, .1], [.68, .07, .06], [0, 0, 0], 0); }
function porteArc(p, x, z, l = 1.3, h = 1.7, c = PIERRE_CLAIRE, y = 0) {
  add(p, "box", c, [x, y + h / 2, z], [l + .4, h, .3], [0, 0, 0], .02); add(p, "cyl", c, [x, y + h, z], [l / 2 + .2, .3, l / 2 + .2], [Math.PI / 2, 0, 0], .02);
  add(p, "box", "#8a5230", [x, y + h / 2, z + .06], [l, h, .3], [0, 0, 0], .012); add(p, "cyl", "#8a5230", [x, y + h, z + .06], [l / 2, .3, l / 2], [Math.PI / 2, 0, 0], .012);
  for (const k of [-.25, 0, .25]) add(p, "box", BOIS_SOMBRE, [x + k * l, y + h / 2 + .1, z + .215], [.03, h + .3, .01], [0, 0, 0], 0); add(p, "ball", OR, [x + l * .34, y + h * .55, z + .24], .06, [0, 0, 0], .01);
}
// Maison à colombages, porte vers +Z. enseigne : fonction qui dessine le symbole.
function chaumiere(p, l, prof, enseigne) {
  add(p, "box", PIERRE, [0, .35, 0], [l + .25, .7, prof + .25], [0, 0, 0], .035); add(p, "box", CREPI, [0, 1.6, 0], [l, 2.5, prof], [0, 0, 0], .03);
  for (let i = 0; i < 6; i++) { add(p, "box", i % 2 ? PIERRE_CLAIRE : "#938b92", [-l / 2 + (i + .5) * l / 6, .3 + (i % 3) * .14, prof / 2 + .13], [.55, .24, .06], [0, 0, 0], .01); add(p, "box", i % 2 ? PIERRE_CLAIRE : "#938b92", [l / 2 + .13, .3 + (i % 3) * .14, -prof / 2 + (i + .5) * prof / 6], [.06, .24, .5], [0, 0, 0], .01); }
  for (const x of [-1, 1]) for (const z of [-1, 1]) add(p, "box", BOIS, [x * l / 2, 1.8, z * prof / 2], [.32, 2.4, .32], [0, 0, 0], .025);
  add(p, "box", BOIS, [0, 2.95, 0], [l + .5, .32, prof + .5], [0, 0, 0], .03); add(p, "box", CREPI, [0, 3.5, 0], [l + .3, .8, prof + .3], [0, 0, 0], .02); add(p, "box", BOIS, [0, 3.95, 0], [l + .42, .24, prof + .42], [0, 0, 0], .025);
  for (let i = 0; i < 5; i++) { const x = (i - 2) * (l + .1) / 4; for (const z of [-1, 1]) add(p, "box", BOIS, [x, 3.45, z * (prof / 2 + .17)], [.2, .8, .1], [0, 0, 0], .012); }
  const h = l * .62; toit(p, 4.05, l + .5, h, prof + .3, "#d2553c", .55);
  for (const z of [1, -1]) { add(p, "box", BOIS, [0, 4.05 + h * .42, z * (prof / 2 + .2)], [.2, h * .8, .1], [0, 0, 0], .012); add(p, "box", BOIS, [0, 4.05 + h * .36, z * (prof / 2 + .2)], [l * .62, .2, .1], [0, 0, 0], .012); }
  fenetre(p, 0, 4.75, prof / 2 + .24, 0, .95); fenetre(p, -l * .27, 1.75, prof / 2 + .06, 0, 1, 1); for (const k of [-1, 1]) for (const z of [-prof * .24, prof * .24]) fenetre(p, k * (l / 2 + .04), 1.8, z, k * Math.PI / 2, 1);
  porteArc(p, l * .22, prof / 2 + .06); add(p, "box", PIERRE_CLAIRE, [l * .22, .08, prof / 2 + .6], [1.9, .18, 1], [0, 0, 0], .02);
  add(p, "box", PIERRE, [l * .24, 5.6 + h * .4, -prof * .2], [.9, 3, .9], [0, 0, 0], .03); add(p, "box", PIERRE_CLAIRE, [l * .24, 7.1 + h * .4, -prof * .2], [1.15, .3, 1.15], [0, 0, 0], .03);
  // Lucarne
  const u = grp(p, -l * .3, 4.05 + h * .42, prof * .12); u.rotation.y = -Math.PI / 2; add(u, "box", CREPI, [0, .15, .2], [1.2, 1.1, 1.3], [0, 0, 0], .02); toit(u, .7, 1.3, .7, 1.4, "#d2553c", .2); fenetre(u, 0, .2, .88, 0, .75);
  if (enseigne) { const e = grp(p, l * .22 - 1.6, 2.5, prof / 2 + .75); add(e, "box", BOIS_SOMBRE, [0, .72, -.3], [.1, .1, 1.1], [0, 0, 0], .015); add(e, "box", "#8a5230", [0, 0, 0], [1.05, .95, .12], [0, 0, 0], .025); add(e, "cone", "#8a5230", [0, -.62, 0], [.74, .34, .085], [Math.PI, Math.PI / 4, 0], .02); add(e, "box", BOIS, [0, 0, .04], [.86, .78, .1], [0, 0, 0], .01); enseigne(e); }
}
const lys = (p, x, y, z, s) => { const g = grp(p, x, y, z); g.scale.setScalar(s); add(g, "ball", "#f6ecd0", [0, .12, 0], [.1, .34, .04], [0, 0, 0], 0); for (const k of [-1, 1]) add(g, "ball", "#f6ecd0", [.19 * k, .04, 0], [.08, .24, .04], [0, 0, -.5 * k], 0); add(g, "box", "#f6ecd0", [0, -.12, .02], [.4, .07, .05], [0, 0, 0], 0); add(g, "cone", "#f6ecd0", [0, -.27, 0], [.13, .26, .04], [0, 0, 0], 0); };
const etendard = (p, x, y, z, l, h) => { add(p, "box", OR, [x, y, z], [l + .1, h, .05], [0, 0, 0], .015); add(p, "box", BLEU, [x, y + .03, z + .01], [l, h - .06, .06], [0, 0, 0], 0); add(p, "cone", BLEU, [x, y - h / 2 - l * .22, z], [l * .7, l * .45, .04], [Math.PI, Math.PI / 4, 0], .015); lys(p, x, y, z + .06, l * 1.05); };
function etal(p, c) {
  for (const x of [-1.7, 1.7]) for (const z of [-.8, .8]) add(p, "box", BOIS, [x, 1.2 + (z < 0 ? .25 : 0), z], [.16, 2.4 + (z < 0 ? .5 : 0), .16], [0, 0, 0], .02);
  add(p, "box", BOIS_CLAIR, [0, .85, .35], [3.7, .16, 1.2], [0, 0, 0], .025); add(p, "box", "#8a5230", [0, .4, .35], [3.4, .75, .95], [0, 0, 0], .02);
  const q = grp(p, 0, 2.65, .1); q.rotation.x = .26; for (let i = 0; i < 8; i++) { const x = (i - 3.5) * .52; add(q, "box", i % 2 ? "#fff4e4" : c, [x, 0, 0], [.52, .1, 2.6], [0, 0, 0], .02); add(q, "cyl", i % 2 ? "#fff4e4" : c, [x, -.14, 1.3], [.26, .08, .26], [Math.PI / 2, 0, 0], .015); }
  for (const [x, y, z, s, k] of [[-1.3, 1.08, .5, .17, "#d8632e"], [-.95, 1.06, .35, .15, "#e8a13a"], [-1.15, 1.05, .15, .15, "#c93a34"], [-.2, 1.1, .4, .2, "#b9794a"], [.3, 1.08, .5, .17, "#8fae3a"], [.62, 1.06, .3, .15, "#c93a34"], [1.2, 1.1, .4, .2, "#d8632e"]]) add(p, "ball", k, [x, y, z], [s, s * .9, s], [0, 0, 0], .014);
}
const OBJETS = {
  arbre_vert: p => arbre(p, "#4f9a4a", "#3f8446"),
  arbre_orange: p => arbre(p, "#e8793a", "#d65f34"),
  arbre_jaune: p => arbre(p, "#f0a23c", "#e08a30"),
  sapin: p => {
    add(p, "cyl", "#6b3f2a", [0, .5, 0], [.2, 1, .2], [0, 0, 0], .03);
    [[1.35, 1.25, 1.5], [2.2, 1, 1.4], [3, .72, 1.3]].forEach(([y, r, h], i) => add(p, "cone", i % 2 ? "#3f8a5a" : "#347a52", [0, y, 0], [r, h, r], [0, i, 0], .04));
  },
  buisson: p => {
    add(p, "ball", "#4f9a4a", [0, .35, 0], [.6, .5, .55], [0, 0, 0], .03);
    add(p, "ball", "#3f8446", [.48, .26, .12], [.4, .36, .4], [0, 0, 0], .03);
    add(p, "ball", "#5aa752", [-.45, .27, .08], [.42, .36, .4], [0, 0, 0], .03);
    for (const [x, y, z] of [[.15, .6, .4], [-.4, .45, .42], [.5, .4, .45]]) add(p, "ball", "#ff5a6a", [x, y, z], .07, [0, 0, 0], .012);
  },
  rocher: p => {
    add(p, "rock", "#a99aa6", [0, .4, 0], [1, .75, .85], [.3, .4, 0], .03);
    add(p, "rock", "#968894", [.85, .2, .3], [.42, .36, .4], [.2, 1, 0], .03);
  },
  fleurs: p => [[0, 0, "#fff3c9"], [.4, .25, "#ff8fb0"], [-.35, .3, "#ffd23f"], [.1, .55, "#ff8fb0"], [-.3, -.3, "#fff3c9"]].forEach(([x, z, c]) => {
    add(p, "cyl", "#5a9a3c", [x, .14, z], [.02, .28, .02], [0, 0, 0], 0);
    add(p, "ball", c, [x, .32, z], .09, [0, 0, 0], .012);
  }),
  herbes: p => [[0, 0], [.5, .3], [-.45, .35], [.2, -.45]].forEach(([x, z]) => {
    for (const k of [-1, 0, 1]) add(p, "cone", "#5f9a3e", [x + k * .09, .13, z], [.05, .3 + (k ? 0 : .1), .03], [0, 0, -k * .4], 0);
  }),
  colline: p => add(p, "ball", "#6c8a58", [0, -.42, 0], [1.3, .8, 1], [0, 0, 0], 0),
  tour: p => {
    for (let i = 0; i < 5; i++) add(p, "cyl", i % 2 ? "#b8a0a8" : "#a68d9a", [0, .8 + i * 1.5, 0], [1.7 - i * .09, 1.5, 1.7 - i * .09], [0, 0, 0], .05);
    for (let i = 0; i < 5; i++) add(p, "box", "#b8a0a8", [Math.cos(i * 1.26) * 1.25, 8.4 - (i % 2) * .3, Math.sin(i * 1.26) * 1.25], [.6, .9, .6], [0, -i * 1.26, 0], .04);
    add(p, "ball", glow("#ffcf6a"), [-.2, 5.2, 1.35], [.3, .5, .1], [0, 0, 0], .03);
    add(p, "box", BOIS_SOMBRE, [0, .95, 1.62], [1, 1.9, .2], [0, 0, 0], .03);
  },
  maison: p => {
    add(p, "box", "#8a8292", [0, .3, 0], [5.2, .6, 4.2], [0, 0, 0], .04);
    add(p, "box", "#f0dcb4", [0, 1.8, 0], [4.8, 2.6, 3.8], [0, 0, 0], .04);
    for (const x of [-2.4, 2.4]) for (const z of [-1.9, 1.9]) add(p, "box", BOIS, [x, 1.8, z], [.28, 2.7, .28], [0, 0, 0], .02);
    add(p, "box", BOIS, [0, 3.05, 1.92], [5, .24, .2], [0, 0, 0], .02);
    const toit = new THREE.Shape(); toit.moveTo(-2.5, 0); toit.lineTo(2.5, 0); toit.lineTo(0, 2.1); toit.closePath();
    add(p, new THREE.ExtrudeGeometry(toit, { depth: 4.6, bevelEnabled: false }).rotateY(Math.PI / 2).translate(-2.3, 0, 0), "#f0dcb4", [0, 3.1, 0], [.98, .96, .82], [0, 0, 0], 0);
    for (const k of [-1, 1]) add(p, "box", "#c4513c", [0, 4.12, 1.32 * k], [5.6, .2, 3.4], [.7 * k, 0, 0], .04);
    add(p, "box", "#8a8292", [1.5, 4.8, -.9], [.6, 1.7, .6], [0, 0, 0], .03);
    add(p, "box", BOIS_SOMBRE, [0, 1.35, 1.95], [1.2, 2.1, .16], [0, 0, 0], .02); add(p, "box", "#8a5230", [0, 1.32, 2], [.96, 1.94, .16], [0, 0, 0], .012); add(p, "ball", OR, [.33, 1.3, 2.12], .06, [0, 0, 0], .01);
    for (const x of [-1.6, 1.6]) { add(p, "box", BOIS_SOMBRE, [x, 1.9, 1.92], [1, 1, .14], [0, 0, 0], .02); add(p, "box", glow("#ffd98a"), [x, 1.9, 1.95], [.8, .8, .14], [0, 0, 0], 0); add(p, "box", BOIS_SOMBRE, [x, 1.9, 2], [.07, .8, .1], [0, 0, 0], 0); add(p, "box", BOIS_SOMBRE, [x, 1.9, 2], [.8, .07, .1], [0, 0, 0], 0); }
  },
  barriere: p => {
    for (const x of [-.95, 0, .95]) { add(p, "box", BOIS, [x, .5, 0], [.16, 1, .16], [0, 0, 0], .02); }
    for (const y of [.4, .78]) add(p, "box", "#8a5a38", [0, y, .02], [2.05, .13, .08], [0, 0, 0], .018);
  },
  panneau: p => {
    add(p, "cyl", BOIS, [0, .7, 0], [.08, 1.4, .08], [0, 0, .04], .02);
    add(p, "box", "#b98d63", [0, 1.25, .08], [1.2, .6, .08], [0, 0, -.05], .025);
    for (let i = 0; i < 3; i++) add(p, "box", BOIS_SOMBRE, [i === 2 ? -.12 : 0, 1.4 - i * .14, .125], [i === 2 ? .5 : .8, .045, .01], [0, 0, -.05], 0);
  },
  lanterne: p => {
    add(p, "cyl", BOIS_SOMBRE, [0, 1.1, 0], [.07, 2.2, .07], [0, 0, 0], .02); add(p, "box", BOIS_SOMBRE, [.25, 2.15, 0], [.6, .08, .08], [0, 0, 0], .015);
    add(p, "cyl", FER, [.45, 1.98, 0], [.17, .06, .17], [0, 0, 0], .012); add(p, "cyl", FER, [.45, 1.62, 0], [.15, .06, .15], [0, 0, 0], .012);
    add(p, "cyl", glow("#ffd98a"), [.45, 1.8, 0], [.13, .32, .13], [0, 0, 0], .012);
  },
  feu_de_camp: p => {
    for (let i = 0; i < 8; i++) add(p, "rock", "#968894", [Math.cos(i * .785) * .6, .08, Math.sin(i * .785) * .6], [.17, .14, .17], [i, i, 0], .018);
    for (const a of [0, 1.05, 2.1]) add(p, "cyl", "#5a3222", [0, .16, 0], [.09, 1, .09], [Math.PI / 2, 0, a], .018);
    for (const [x, h, w, c, z] of [[0, 1.05, .6, "#ff6a1e", 0], [-.18, .7, .4, "#ff8a2e", .1], [.2, .75, .4, "#ff8a2e", .08], [0, .6, .32, "#ffe27a", .2]]) add(p, FEU(), glow(c), [x, .15, z], [w, h, w], [0, 0, 0], 0);
  },
  coffre: p => {
    add(p, "box", "#8a5230", [0, .3, 0], [1, .6, .66], [0, 0, 0], .025);
    for (const x of [-.4, .4]) add(p, "box", OR, [x, .3, 0], [.12, .64, .7], [0, 0, 0], .012);
    const c = grp(p, 0, .6, -.33); c.name = "couvercle";
    add(c, "cyl", "#a0643c", [0, 0, .33], [.33, 1, .33], [0, 0, Math.PI / 2], .025);
    for (const x of [-.4, .4]) add(c, "cyl", OR, [x, 0, .33], [.355, .12, .355], [0, 0, Math.PI / 2], .012);
    add(c, "box", OR, [0, 0, .69], [.2, .26, .06], [0, 0, 0], .012);
  },
  table: p => {
    add(p, "cyl", BOIS_CLAIR, [0, .85, 0], [.95, .12, .95], [0, 0, 0], .03); add(p, "cyl", BOIS, [0, .42, 0], [.14, .84, .14]); add(p, "cyl", BOIS, [0, .06, 0], [.45, .1, .45]);
    chope(p, -.3, .91, .2); chope(p, .35, .91, -.1); add(p, "cyl", "#fff3dc", [0, 1.02, -.3], [.07, .24, .07]); add(p, FEU(), glow("#ffd35c"), [0, 1.14, -.3], [.14, .26, .14], [0, 0, 0], 0);
  },
  tabouret: p => {
    add(p, "cyl", "#9a6038", [0, .5, 0], [.3, .1, .3], [0, 0, 0], .02);
    for (const k of [0, 2.1, 4.2]) add(p, "cyl", BOIS, [Math.cos(k) * .18, .24, Math.sin(k) * .18], [.04, .48, .04], [0, 0, 0], .012);
  },
  tonneau: p => {
    add(p, lathe([[.01, 0], [.4, 0], [.5, .3], [.52, .5], [.5, .7], [.4, 1], [.01, 1]]), "#9a6038", [0, 0, 0], 1, [0, 0, 0], .03);
    for (const y of [.2, .8]) add(p, "cyl", FER, [0, y, 0], [.49, .08, .49], [0, 0, 0], .015);
  },
  comptoir: p => {
    add(p, "box", "#8a5230", [0, .62, 0], [4.4, 1.24, .8], [0, 0, 0], .035); add(p, "box", BOIS_CLAIR, [0, 1.3, 0], [4.7, .14, 1.05], [0, 0, 0], .03);
    for (let i = 0; i < 4; i++) add(p, "box", BOIS, [-1.6 + i * 1.07, .62, .42], [.85, .85, .05], [0, 0, 0], .015);
    chope(p, -1.5, 1.37, .15); chope(p, -1.1, 1.37, -.05); chope(p, 1.6, 1.37, .1);
  },
  etagere: p => { for (const y of [2.35, 3.45]) { add(p, "box", BOIS, [0, y, .25], [4, .12, .45], [0, 0, 0], .02); for (let i = 0; i < 8; i++) { const c = ["#3f8556", "#a02634", "#5a4494", "#d8932e"][(i + (y > 3 ? 1 : 0)) % 4], x = -1.7 + i * .48; add(p, "cyl", c, [x, y + .28, .25], [.12, .42, .12], [0, 0, 0], .015); add(p, "cyl", c, [x, y + .56, .25], [.05, .2, .05], [0, 0, 0], .012); } } },
  cheminee: p => {
    add(p, "box", "#8a8292", [0, 1.4, 0], [3.1, 2.8, 1], [0, 0, 0], .035); add(p, "box", "#241420", [0, .95, .3], [1.7, 1.7, .6], [0, 0, 0], 0); add(p, "box", "#766e80", [0, 4.4, -.1], [1.9, 3.2, .7], [0, 0, 0], .035); add(p, "box", BOIS, [0, 2.9, .15], [3.5, .24, 1.3], [0, 0, 0], .03);
    for (const [x, y] of [[-1.2, .4], [1.2, .5], [-1.25, 1.3], [1.18, 1.5], [-1.15, 2.2], [1.2, 2.3], [0, 2.3], [-.5, 2.25]]) add(p, "box", "#9d95a6", [x, y, .5], [.46, .32, .08], [0, 0, 0], .015);
    for (const k of [-1, 1]) add(p, "cyl", "#5a3222", [.1 * k, .2, .62], [.11, 1.1, .11], [0, .4 * k, Math.PI / 2], .02);
    for (const [x, y, w, c, z] of [[0, 1.25, .95, "#ff6a1e", .6], [-.38, .8, .6, "#ff8a2e", .66], [.4, .9, .6, "#ff8a2e", .66], [0, .75, .5, "#ffe27a", .8]]) add(p, FEU(), glow(c), [x, .2, z], [w, y, w * .4], [0, 0, 0], 0);
    add(p, "cyl", OR, [-.9, 3.25, .25], [.1, .44, .1]); add(p, "ball", "#7fae5a", [1, 3.2, .25], .2); add(p, "ring", OR, [0, 4.3, .3], .5, [0, 0, 0], .02); for (const k of [-1, 1]) add(p, "box", "#c4cbd6", [0, 4.3, .33 + k * .01], [.09, 1.7, .05], [0, 0, .8 * k], .015);
  },
  lustre: p => {
    add(p, "cyl", BOIS_SOMBRE, [0, .8, 0], [.03, 1.6, .03], [0, 0, 0], .01); add(p, "ring", BOIS, [0, 0, 0], [.95, .95, .8], [Math.PI / 2, 0, 0], .02);
    for (let i = 0; i < 6; i++) { const X = Math.cos(i * 1.05) * .95, Z = Math.sin(i * 1.05) * .95; add(p, "cyl", "#fff3dc", [X, .2, Z], [.06, .26, .06], [0, 0, 0], .01); add(p, FEU(), glow("#ffd35c"), [X, .33, Z], [.13, .24, .13], [0, 0, 0], 0); }
  },
  banniere_rouge: p => banniere(p, "#a02634"), banniere_violette: p => banniere(p, "#5a4494"), banniere_verte: p => banniere(p, "#3f8556"),
  fenetre: p => {
    add(p, "box", BOIS_SOMBRE, [0, 0, 0], [2.3, 2.5, .2], [0, 0, 0], .03); add(p, "box", glow("#2c3f86"), [0, 0, .05], [2, 2.2, .2], [0, 0, 0], 0); add(p, "ball", glow("#fff3c4"), [.4, .5, .15], [.3, .3, .03], [0, 0, 0], 0);
    add(p, "box", BOIS_SOMBRE, [0, 0, .17], [.1, 2.2, .06], [0, 0, 0], 0); add(p, "box", BOIS_SOMBRE, [0, 0, .17], [2, .1, .06], [0, 0, 0], 0);
  },
  tableau_quetes: p => {
    for (const x of [-1.5, 1.5]) add(p, "box", BOIS_SOMBRE, [x, 1.3, -.05], [.16, 2.6, .16], [0, 0, 0], .025);
    const q = grp(p, 0, 1.75, 0); add(q, "box", BOIS_SOMBRE, [0, 0, 0], [3.4, 2.3, .14], [0, 0, 0], .03); add(q, "box", "#c9965a", [0, 0, .05], [3.1, 2, .1], [0, 0, 0], .012);
    for (const [x, y, a, c] of [[-1, .42, .08, "#fbeecb"], [-.05, .5, -.06, "#f6e2b4"], [.95, .4, .05, "#fbeecb"], [-.62, -.5, -.07, "#f6e2b4"], [.55, -.48, .09, "#fbeecb"]]) { const n = grp(q, x, y, .12); n.rotation.z = a; add(n, "box", c, [0, 0, 0], [.72, .8, .02], [0, 0, 0], .012); add(n, "ball", "#d2203a", [0, .33, .03], .045, [0, 0, 0], .008); for (let i = 0; i < 4; i++) add(n, "box", "#7a5a3a", [i === 3 ? -.1 : 0, .15 - i * .13, .013], [i === 3 ? .3 : .5, .03, .01], [0, 0, 0], 0); }
  },
  tapis: p => { add(p, new THREE.CircleGeometry(1, 40), "#8e2a34", [0, .015, 0], [3.6, 2.2, 1], [-Math.PI / 2, 0, 0], 0); add(p, new THREE.RingGeometry(.86, .92, 40), "#e8b95a", [0, .02, 0], [3.6, 2.2, 1], [-Math.PI / 2, 0, 0], 0); },
  // Modules de 4 m : à aligner avec l'aimantation de Godot.
  sol_bois: p => plaque(p, planches("#9a6038", "#8a5430", 6), 4, 4, [0, 0, 0], [-Math.PI / 2, 0, 0]),
  mur_bois: p => {
    const t = planches("#7d4a32", "#72422c", 6, 1); t.repeat.set(1, 1.5);
    plaque(p, t, 4, 6, [0, 3, .1]); plaque(p, t, 4, 6, [0, 3, -.1], [0, Math.PI, 0]);
    add(p, "box", "#b98d63", [0, .55, 0], [4, 1.1, .3], [0, 0, 0], 0); add(p, "box", BOIS_SOMBRE, [0, 1.14, 0], [4, .12, .4], [0, 0, 0], .02); add(p, "box", BOIS_SOMBRE, [0, 5.85, 0], [4, .3, .5], [0, 0, 0], .02); add(p, "box", BOIS_SOMBRE, [-2, 3, 0], [.4, 6, .44], [0, 0, 0], .03);
  },
  porte: p => {
    add(p, "box", BOIS_SOMBRE, [0, 1.6, 0], [2.3, 3.2, .4], [0, 0, 0], .03);
    for (const k of [-1, 1]) { add(p, "box", "#a0643c", [.47 * k, 1.5, .06], [.9, 2.9, .4], [0, 0, 0], .015); for (const y of [.7, 2.3]) add(p, "box", FER, [.47 * k, y, .1], [.86, .14, .4], [0, 0, 0], .01); add(p, "ball", OR, [.14 * k, 1.45, .32], .08, [0, 0, 0], .012); }
  },
  sol_herbe: p => add(p, new THREE.PlaneGeometry(20, 20), "#7fb24d", [0, 0, 0], 1, [-Math.PI / 2, 0, 0], 0),
  chemin: p => add(p, new THREE.CircleGeometry(1, 40), "#d9ad6c", [0, .015, 0], [2.4, 2.4, 1], [-Math.PI / 2, 0, 0], 0),
  // La cité blanche, d'après l'image de rayken33100-source
  maison_rouge: p => chaumiere(p, 5, 4.6),
  boutique: p => chaumiere(p, 6.4, 5.4, e => { add(e, "box", "#e8ebf2", [.06, .08, .11], [.1, .62, .05], [0, 0, -.6], .01); add(e, "box", "#e8ebf2", [-.14, -.2, .11], [.34, .08, .06], [0, 0, -.6], .01); add(e, "box", "#c4a05a", [-.22, -.3, .11], [.08, .2, .05], [0, 0, -.6], .01); }),
  auberge: p => chaumiere(p, 5.8, 5, e => { add(e, arcG(.24, .075, Math.PI * 1.25), "#ffd35c", [0, 0, .1], [1, 1, .6], [0, 0, 2.2], .01); add(e, "ball", "#ffd35c", [.08, .05, .1], [.05, .05, .03], [0, 0, 0], 0); }),
  eglise: p => {
    add(p, "box", PIERRE, [0, .35, 0], [7.2, .7, 10.2], [0, 0, 0], .04); add(p, "box", CREPI, [0, 2.7, 0], [6.8, 4.2, 9.8], [0, 0, 0], .035);
    for (const x of [-3.45, 3.45]) for (const z of [-4.9, -1.6, 1.6, 4.9]) add(p, "box", PIERRE_CLAIRE, [x, 2.2, z], [.5, 3.6, .55], [0, 0, 0], .025);
    toit(p, 4.8, 7.2, 4.2, 9.8, "#3f5a9c", .7);
    for (let i = 0; i < 4; i++) add(p, "box", i % 2 ? PIERRE : PIERRE_CLAIRE, [0, .62 - i * .17, 5.4 + i * .5], [3.6 + i * .5, .18, .6 + (i ? 0 : .5)], [0, 0, 0], .02);
    porteArc(p, 0, 4.98, 1.7, 1.9, PIERRE_CLAIRE, .7); etendard(p, 0, 6.2, 5.02, 1.15, 2.1); for (const x of [-2.35, 2.35]) { etendard(p, x, 3.1, 5.02, .7, 1.4); add(p, "box", BOIS, [x, 4, 5.05], [1.1, .16, .2], [0, 0, 0], .015); }
    for (const k of [-1, 1]) for (const z of [-3.2, 0, 3.2]) fenetre(p, k * 3.42, 2.7, z, k * Math.PI / 2, 1.2, 1);
    const c = grp(p, 0, 7.6, 1.6); add(c, "box", CREPI, [0, .9, 0], [2.3, 3, 2.3], [0, 0, 0], .035); add(c, "box", PIERRE_CLAIRE, [0, 2.45, 0], [2.6, .25, 2.6], [0, 0, 0], .03); for (const x of [-1, 1]) for (const z of [-1, 1]) add(c, "box", CREPI, [x, 3.4, z], [.42, 1.8, .42], [0, 0, 0], .025); add(c, "box", PIERRE_CLAIRE, [0, 4.4, 0], [2.6, .25, 2.6], [0, 0, 0], .03);
    add(c, "cone", "#4a5fae", [0, 6.6, 0], [2.25, 4.3, 2.25], [0, 0, 0], .045); add(c, "cyl", OR, [0, 9.1, 0], [.05, .9, .05], [0, 0, 0], .015); add(c, "ball", OR, [0, 9.6, 0], .12, [0, 0, 0], .015); add(c, lathe([[.01, .5], [.2, .48], [.3, .1], [.44, -.12], [.4, -.16], [.01, -.14]]), OR, [0, 3.45, 0], 1.1, [0, 0, 0], .02);
  },
  fontaine: p => {
    add(p, "cyl", PIERRE, [0, .15, 0], [2.7, .3, 2.7], [0, 0, 0], .035); add(p, lathe([[1.95, .1], [2.5, .1], [2.5, .8], [1.95, .8], [1.95, .1]]), PIERRE_CLAIRE, [0, 0, 0], 1, [0, 0, 0], .035);
    for (let i = 0; i < 14; i++) add(p, "box", i % 2 ? "#938b92" : "#b8b0b2", [Math.cos(i * .449) * 2.47, .32 + (i % 2) * .22, Math.sin(i * .449) * 2.47], [.2, .3, .8], [0, -i * .449, 0], .012);
    add(p, "cyl", glow("#4fc3ee"), [0, .6, 0], [2, .1, 2], [0, 0, 0], 0); add(p, "ring", glow("#c9f3ff"), [0, .65, 0], [1.3, 1.3, .2], [Math.PI / 2, 0, 0], 0);
    add(p, lathe([[.01, .3], [.55, .3], [.36, .9], [.34, 1.5], [1.25, 1.85], [1.3, 2.1], [.01, 2.1]]), PIERRE_CLAIRE, [0, 0, 0], 1, [0, 0, 0], .03); add(p, "cyl", glow("#6fd4f6"), [0, 2.11, 0], [1.14, .04, 1.14], [0, 0, 0], 0);
    add(p, lathe([[.01, 2], [.34, 2], [.2, 2.4], [.24, 3], [.5, 3.15], [.48, 3.3], [.2, 3.4], [.01, 3.8]]), PIERRE, [0, 0, 0], 1, [0, 0, 0], .025);
    for (let i = 0; i < 8; i++) { const a = i * .785; add(p, "cyl", glow(i % 2 ? "#a9e8fb" : "#6fd4f6"), [Math.cos(a) * 1.3, 1.3, Math.sin(a) * 1.3], [.1, 1.5, .1], [0, 0, 0], 0); add(p, "cyl", glow("#a9e8fb"), [Math.cos(a) * .5, 2.65, Math.sin(a) * .5], [.07, 1.1, .07], [0, 0, 0], 0); add(p, "ball", glow("#ffffff"), [Math.cos(a) * 1.3, .66, Math.sin(a) * 1.3], [.2, .06, .2], [0, 0, 0], 0); }
  },
  etal_bleu: p => etal(p, "#3f6fd0"), etal_rouge: p => etal(p, "#e0483c"),
  caisse: p => { add(p, "box", "#a0643c", [0, .4, 0], [.8, .8, .8], [0, 0, 0], .025); for (const y of [.08, .72]) add(p, "box", BOIS, [0, y, 0], [.88, .14, .88], [0, 0, 0], .015); for (const x of [-.4, .4]) for (const z of [-.4, .4]) add(p, "box", BOIS, [x, .4, z], [.12, .8, .12], [0, 0, 0], .012); },
  mat_banniere: p => { add(p, "box", BOIS, [0, 2, 0], [.2, 4, .2], [0, 0, 0], .025); add(p, "box", BOIS, [.5, 3.75, 0], [1.7, .16, .16], [0, 0, 0], .02); etendard(p, .85, 2.75, 0, .85, 1.7); },
  dalles: p => [[0, 0, .8, .55], [1.5, .3, .6, .5], [-1.4, .5, .65, .45], [.5, 1.3, .7, .5], [-.8, -1.2, .6, .5], [1, -1.3, .75, .5], [-1.8, -.8, .45, .4], [-1, 1.7, .5, .4], [2.1, 1.3, .4, .35]].forEach(([x, z, a, b], i) => add(p, "cyl", i % 3 ? "#cfb896" : "#c2ae98", [x, .02, z], [a, .05, b], [0, i * .7, 0], .012)),
  arbre_rond: p => {
    add(p, "cyl", "#7a4630", [0, 1.1, 0], [.32, 2.4, .32], [0, 0, .04], .03);
    for (const [x, y, z, r, c] of [[0, 3.5, 0, 1.6, "#6fbb3e"], [-1.2, 2.9, .3, 1.05, "#5cab38"], [1.25, 3, .2, 1.1, "#62b03a"], [.4, 4.5, .1, 1.05, "#86cc4a"], [-.6, 4.2, .5, .9, "#7cc544"], [.3, 2.8, .95, .85, "#7cc544"]]) add(p, "ball", c, [x, y, z], [r, r * .85, r], [0, 0, 0], .035);
  },
  chateau: p => {
    const tour = (x, z, r, h) => { add(p, "cyl", "#dcd3dc", [x, h / 2, z], [r, h, r], [0, 0, 0], .05); add(p, "cyl", "#c4b9c8", [x, h, z], [r * 1.18, r * .5, r * 1.18], [0, 0, 0], .05); add(p, "cone", "#5f7ac4", [x, h + r * 1.7, z], [r * 1.35, r * 3, r * 1.35], [0, 0, 0], .05); add(p, "box", "#6a7ab0", [x, h * .7, z + r], [r * .3, r * .6, .1], [0, 0, 0], 0); };
    add(p, "box", "#d4cad6", [0, 1.6, 0], [10, 3.2, 5], [0, 0, 0], .05); for (let i = 0; i < 9; i++) add(p, "box", "#d4cad6", [(i - 4) * 1.15, 3.4, 2.4], [.6, .6, .3], [0, 0, 0], .03);
    tour(-5, 2, 1, 4.6); tour(5, 2, 1, 4.6); tour(-2.6, 0, 1.1, 6.4); tour(2.6, 0, 1.1, 6.4); tour(0, -.6, 1.5, 8.6); porteArc(p, 0, 2.5, 1.5, 1.4);
  },
  nuage: p => { for (const [x, y, r] of [[0, 0, 1.5], [-1.7, -.3, 1.05], [1.8, -.25, 1.15], [.8, .75, 1.05], [-.8, .55, .95], [3, -.5, .7], [-2.8, -.55, .65]]) add(p, "ball", glow("#ffffff"), [x, y, 0], [r, r * .75, r * .5], [0, 0, 0], 0); },
  // Campagne
  moulin: p => {
    add(p, lathe([[.01, 0], [2.1, 0], [1.9, .5], [1.45, 4.6], [.01, 4.6]]), "#f3ead6", [0, 0, 0], 1, [0, 0, 0], .05);
    add(p, "cyl", "#8a8292", [0, .25, 0], [2.2, .5, 2.2], [0, 0, 0], .04);
    add(p, "cone", "#c4513c", [0, 5.5, 0], [1.9, 1.9, 1.9], [0, 0, 0], .05);
    add(p, "box", BOIS_SOMBRE, [0, 1.35, 1.78], [1.1, 1.9, .3], [-.09, 0, 0], .02); add(p, "box", "#8a5230", [0, 1.3, 1.84], [.86, 1.7, .3], [-.09, 0, 0], .012);
    add(p, "box", glow("#ffd98a"), [0, 3.2, 1.55], [.6, .7, .2], [-.09, 0, 0], .03);
    const a = grp(p, 0, 4.35, 1.95); a.name = "ailes";
    add(a, "cyl", BOIS_SOMBRE, [0, 0, -.2], [.16, .8, .16], [Math.PI / 2, 0, 0], .02);
    for (let i = 0; i < 4; i++) { const b = grp(a); b.rotation.z = i * Math.PI / 2 + .4; add(b, "box", BOIS, [0, 1.7, 0], [.12, 3.4, .1], [0, 0, 0], .02); add(b, "box", "#fff4df", [.42, 2, 0], [.72, 2.5, .04], [0, 0, 0], .02); for (const y of [1.1, 1.7, 2.3, 2.9]) add(b, "box", BOIS, [.42, y, .03], [.74, .06, .05], [0, 0, 0], 0); }
  },
  botte_de_foin: p => {
    add(p, "cyl", "#e8c25a", [0, .7, 0], [.7, 1.2, .7], [0, 0, Math.PI / 2], .03);
    for (const x of [-.3, .3]) add(p, "cyl", "#a8763a", [x, .7, 0], [.715, .07, .715], [0, 0, Math.PI / 2], .01);
    for (const k of [-1, 1]) for (const r of [.5, .3, .1]) add(p, "ring", "#c99a3c", [.605 * k, .7, 0], [r, r, .15], [0, Math.PI / 2, 0], 0);
  },
  eau: p => { add(p, new THREE.PlaneGeometry(10, 10), "#4fb3dc", [0, .02, 0], 1, [-Math.PI / 2, 0, 0], 0); for (const [x, z, l] of [[-3, -2, 1.6], [1, -3.4, 1.1], [2.6, .4, 1.8], [-1.6, 1.6, 1.2], [.6, 3.4, 1.5], [-3.8, 4, .9]]) add(p, "box", glow("#c9f0fb"), [x, .03, z], [l, .01, .09], [0, 0, 0], 0); },
  pont: p => {
    for (let i = 0; i < 9; i++) { const x = (i - 4) * .75; add(p, "box", i % 2 ? "#a0643c" : "#8f5836", [x, .2, 0], [.7, .14, 2.8], [0, 0, 0], .02); }
    for (const z of [-1.35, 1.35]) { for (const x of [-3, -1, 1, 3]) add(p, "box", BOIS, [x, .7, z], [.16, 1.1, .16], [0, 0, 0], .02); add(p, "box", BOIS, [0, 1.2, z], [6.6, .14, .14], [0, 0, 0], .02); }
  },
  tente: p => {
    const f = new THREE.Shape(); f.moveTo(-1.6, 0); f.lineTo(-.55, 0); f.lineTo(0, 1.7); f.lineTo(.55, 0); f.lineTo(1.6, 0); f.lineTo(0, 2.3); f.closePath();
    add(p, new THREE.ExtrudeGeometry(f, { depth: .12, bevelEnabled: false }), "#8e2a34", [0, 0, 1.3], 1, [0, 0, 0], .03);
    for (const k of [-1, 1]) add(p, "box", "#a8322c", [.8 * k, 1.15, 0], [.1, 2.82, 2.7], [0, 0, .608 * k], .03);
    add(p, "box", "#5c1420", [0, .9, -1.3], [1.7, 1.8, .08], [0, 0, 0], 0); add(p, "box", "#241420", [0, .02, 0], [2.6, .03, 2.5], [0, 0, 0], 0);
    for (const z of [-1.4, 1.45]) add(p, "cyl", BOIS_SOMBRE, [0, 1.3, z], [.06, 2.7, .06], [0, 0, 0], .015);
  },
  drapeau_bandit: p => {
    add(p, "cyl", BOIS_SOMBRE, [0, 1.7, 0], [.07, 3.4, .07], [0, 0, 0], .02); add(p, "box", "#241c2a", [.72, 2.75, 0], [1.3, .95, .05], [0, 0, 0], .025);
    add(p, "ball", "#f3ead6", [.72, 2.82, .03], [.24, .22, .04], [0, 0, 0], 0); add(p, "box", "#f3ead6", [.72, 2.6, .03], [.22, .14, .05], [0, 0, 0], 0); for (const k of [-1, 1]) { add(p, "ball", "#241c2a", [.72 + .09 * k, 2.82, .07], [.06, .065, .02], [0, 0, 0], 0); add(p, "box", "#d2203a", [.72, 2.72, .02], [1, .07, .05], [0, 0, .5 * k], 0); }
  },
};

/* ---------- Habitants et bandits : même corps que les héros ---------- */
Object.assign(LOOK, {
  fermier: { skin: "#e8b08a", iris: "#4a6a2a", hair: "#c98a3a", brow: "#8a5a20", pants: "#4a6a9a", shirt: "#d9c7a4" },
  villageoise: { skin: "#f2c8a8", iris: "#3a6a8a", hair: "#7a3a24", brow: "#5a2a18", pants: "#5a4a6a", shirt: "#f3ead6" },
  bandit: { skin: "#d9a07a", iris: "#6a2a1a", hair: "#2a2430", brow: "#1a1420", pants: "#3a3038", shirt: "#5a4a3a" },
});
function chapeau_paille(r) {
  add(r.head, lathe([[.01, 0], [.42, -.03], [.42, .01], [.22, .05], [.2, .2], [.01, .24]]), "#e8c25a", [0, .32, -.02], 1, [-.12, 0, .04], .014);
  add(r.head, "cyl", "#a8322c", [0, .39, -.03], [.222, .05, .222], [-.12, 0, .04], .008);
}
const GENS = {
  fermier: () => { const r = body("fermier", { tete: { id: "chapeau" } }); chapeau_paille(r); boots(r, "#6b4128", "#8d6a48"); belt(r, "#6b4128", OR); for (const k of [-1, 1]) add(r.torso, "box", "#4a6a9a", [.1 * k, .4, .17], [.05, .6, .03], [-.05, 0, 0], .008); return r; },
  villageoise: () => { const r = body("villageoise", {}); boots(r, "#5a3a26", "#8d6a48"); shell(r.torso, [[.5, -.72], [.38, -.35], [.225, .08], [.268, .4], [.25, .6], [.13, .73]], .02, "#3f7a9a", "#28506a"); belt(r, "#f3ead6", OR); return r; },
  bandit: () => { const r = body("bandit", {}); boots(r, "#2a2430", "#5a4a3a"); vest(r, "#4a3a34", "#2a2020"); band(r, "#a8322c"); mask(r, "#a8322c"); wraps(r, "#8a7a6a"); r.weapon = sword(r.foreR, 1); return r; },
  chef_bandit: () => {
    const r = body("bandit", {}); boots(r, "#2a2430", OR); vest(r, "#7a2028", "#3a1014"); neck(r, "#8a7a6a"); band(r, "#241c2a"); mask(r, "#241c2a"); cuffs(r, OR);
    for (const k of [-1, 1]) { add(r.torso, "ball", "#6a6474", [.3 * k, .62, 0], [.17, .13, .17], [0, 0, 0], .014); for (const a of [-.5, 0, .5]) add(r.torso, "cone", "#e8ebf2", [.36 * k + a * .12 * k, .76, a * .18], [.035, .16, .035], [0, 0, -.5 * k], .008); }
    const m = grp(r.foreR, 0, -.38, .03); m.rotation.x = -.9; add(m, "cyl", BOIS_SOMBRE, [0, -.3, 0], [.035, 1, .035], [0, 0, 0], .01); add(m, "cyl", FER, [0, -.95, 0], [.17, .5, .17], [0, 0, 0], .016); for (let i = 0; i < 6; i++) add(m, "cone", "#e8ebf2", [Math.sin(i * 1.05) * .2, -.85 - (i % 2) * .2, Math.cos(i * 1.05) * .2], [.04, .13, .04], [Math.PI / 2, 0, 0], .006); return r;
  },
};
/* ---------- Monstres de la prairie ---------- */
const BETES = {
  boulherbe() {
    const root = new THREE.Group(), b = grp(root, 0, .62, 0), r = { root, body: b, torso: b }; add(b, "ball", "#7cc04a", [0, 0, 0], [.72, .64, .68], [0, 0, 0], .025); add(b, "ball", "#d9efb0", [0, -.14, .32], [.46, .4, .4], [0, 0, 0], 0);
    eyes(b, .1, .6, .2, .11); add(b, "ball", "#7a2a3a", [0, -.18, .7], [.14, .09, .05], [0, 0, 0], .012); for (const k of [-1, 1]) { add(b, "box", "#2f6a24", [.2 * k, .32, .6], [.2, .05, .06], [0, 0, -.35 * k], 0); add(b, "ball", "#ff9ab0", [.4 * k, -.06, .55], [.09, .06, .04], [0, 0, 0], 0); add(b, "ball", "#5a9a3c", [.28 * k, -.55, .12], [.2, .11, .26], [0, 0, 0], .018); }
    r.head = grp(b, 0, .5, 0); for (const [a, l] of [[-.9, .4], [-.45, .55], [0, .68], [.45, .55], [.9, .4]]) add(r.head, "cone", a ? "#5f9a3e" : "#6fae44", [Math.sin(a) * .28, .12 + Math.cos(a) * l * .4, 0], [.1, l, .07], [0, 0, -a], .014); add(r.head, "ball", "#ffd23f", [.26, .3, .22], .08, [0, 0, 0], .01); for (let i = 0; i < 5; i++) add(r.head, "ball", "#fff6df", [.26 + Math.cos(i * 1.26) * .12, .3 + Math.sin(i * 1.26) * .12, .2], .065, [0, 0, 0], .01);
    r.armL = grp(b, .62, -.02, .15); r.armR = grp(b, -.62, -.02, .15); for (const [a, k] of [[r.armL, 1], [r.armR, -1]]) add(a, "cone", "#6fae44", [.14 * k, -.1, .05], [.13, .42, .07], [0, 0, (Math.PI + .7) * k], .014); r.h = 1.6; return r;
  },
  bourdon() {
    const root = new THREE.Group(), b = grp(root, 0, 1.15, 0), r = { root, body: b, torso: b }; add(b, "ball", "#ffc936", [0, 0, 0], [.5, .47, .6], [0, 0, 0], .024); for (const z of [-.12, -.36]) add(b, "ball", "#2b2433", [0, 0, z], [.515 - Math.abs(z) * .22, .485 - Math.abs(z) * .22, .09], [0, 0, 0], 0);
    add(b, "cone", "#2b2433", [0, -.02, -.72], [.09, .34, .09], [-Math.PI / 2, 0, 0], .014); eyes(b, .1, .5, .17, .12, "#3a1030"); for (const k of [-1, 1]) { add(b, "box", "#2b2433", [.17 * k, .32, .48], [.17, .045, .05], [0, 0, -.4 * k], 0); add(b, "cyl", "#2b2433", [.13 * k, .55, .3], [.02, .3, .02], [.4, 0, -.35 * k], 0); add(b, "ball", "#2b2433", [.19 * k, .69, .37], .055, [0, 0, 0], .01); }
    r.head = grp(b, 0, 0, 0); r.armL = grp(b, .3, .34, -.05); r.armR = grp(b, -.3, .34, -.05); for (const [a, k] of [[r.armL, 1], [r.armR, -1]]) { add(a, "ball", "#dff4ff", [.4 * k, .16, 0], [.46, .05, .26], [0, 0, .35 * k], .018); add(a, "ball", "#dff4ff", [.3 * k, .02, -.26], [.32, .045, .18], [0, .4 * k, .2 * k], .018); } r.h = 1.95; return r;
  },
};

// ---------- Le chevalier mage, d'après l'image de Yacine ----------
LOOK.chevalier_mage = { skin: "#d9a27a", iris: "#8a5a2a", hair: "#241d24", brow: "#1c161c", pants: "#383038", shirt: "#f2ead9" };
const SABLE = "#f1e6d2", DORE = "#d2a24c", POURPRE = "#a3182f", BRAISE = "#ffb63c";
// Tissu crème brodé d'or en bas, comme la cape de l'image.
const tissuBrode = base => canvasTex(1024, 512, (x, w, h) => {
  x.fillStyle = base; x.fillRect(0, 0, w, h); x.fillStyle = x.strokeStyle = DORE; x.lineCap = "round"; x.fillRect(0, h - 20, w, 20); x.fillRect(0, h - 108, w, 9); x.fillRect(0, 0, 16, h); x.fillRect(w - 16, 0, 16, h);
  for (let i = 0; i < 14; i++) { const a = (i + .5) * w / 14, b = h - 60; x.lineWidth = 7; x.beginPath(); x.moveTo(a - 28, b + 18); x.bezierCurveTo(a - 30, b - 30, a + 8, b - 32, a + 6, b); x.bezierCurveTo(a + 4, b + 18, a - 14, b + 12, a - 8, b); x.moveTo(a + 6, b); x.bezierCurveTo(a + 12, b + 28, a + 32, b + 18, a + 28, b - 18); x.stroke(); }
});
function cimeterre(p) { // lame courbe : une suite de plaques qui s'élargissent puis finissent en pointe
  const s = grp(p, 0, -.38, .03); s.rotation.x = -.62;
  add(s, "cyl", "#2a2028", [0, .08, 0], [.026, .24, .026], [0, 0, 0], .008); add(s, "ball", DORE, [0, .22, 0], .042, [0, 0, 0], .008);
  add(s, "box", DORE, [0, -.06, 0], [.07, .06, .26], [0, 0, 0], .01); for (const k of [-1, 1]) add(s, "ball", DORE, [0, -.05 + .03 * k, .14 * k], [.04, .045, .045], [0, 0, 0], .008);
  const f = new THREE.Shape(); f.moveTo(-.055, -.08); f.bezierCurveTo(-.05, -.45, -.02, -.8, .3, -1.28); f.bezierCurveTo(.24, -.95, .2, -.75, .13, -.6); f.lineTo(.07, -.08); f.closePath();
  const g = f => { const e = new THREE.ExtrudeGeometry(f, { depth: 1, bevelEnabled: false, curveSegments: 14 }); e.translate(0, 0, -.5); return e; };
  const lame = g(f); lame.rotateY(-Math.PI / 2); add(s, lame, "#f4efe6", [0, 0, 0], [.03, 1, 1], [0, 0, 0], .009);
  const c = new THREE.Shape(); c.moveTo(-.025, -.1); c.bezierCurveTo(-.015, -.45, .03, -.75, .18, -1.02); c.bezierCurveTo(.15, -.8, .13, -.65, .08, -.55); c.lineTo(.045, -.1); c.closePath();
  const coeur = g(c); coeur.rotateY(-Math.PI / 2); add(s, coeur, "#3a3038", [0, 0, 0], [.04, 1, 1], [0, 0, 0], 0);
  for (let i = 0; i < 6; i++) { const y = -.2 - i * .13, z = .01 + i * i * .0045; add(s, "box", glow(BRAISE), [0, y, z], [.048, .1, .012], [i % 2 ? .5 : -.4, 0, 0], 0); }
  return s;
}
GENS.chevalier_mage = () => {
  const r = body("chevalier_mage", { tete: { id: "chapeau" } }), t = r.torso, h = r.head, brode = tissuBrode(SABLE);
  for (const m of [...h.children]) if (m.geometry === G.lock && (m.position.z < .1 || Math.abs(m.position.x) > .17)) h.remove(m); // rien ne traverse la capuche
  boots(r, "#3a3036", DORE); for (const s of r.shin) for (const [y, w] of [[-.1, .1], [.02, .104]]) add(s, "cyl", DORE, [0, y, 0], [w, .022, w], [.15, 0, .1], .006);
  // Pantalon bouffant.
  for (const l of [r.legL, r.legR]) add(l, "ball", "#383038", [0, -.42, 0], [.235, .3, .225], [0, 0, 0], .013);
  // Pans de tissu, ceinture et écharpe de taille.
  shell(t, [[.52, -.78], [.4, -.4], [.225, .1]], .8, brode, "#b9a88c", [0, .8], .1);
  add(t, "cyl", POURPRE, [0, .15, 0], [.215, .16, .18], [0, 0, 0], .011); belt(r, "#4a332a", DORE); add(t, "cyl", "#5a3f32", [0, .01, 0], [.222, .05, .186], [0, 0, .1], .009);
  const pan = (c, x, l, w, ry, b) => { const g = grp(t, x, .05, .19); g.rotation.set(-.14, ry, 0); add(g, "box", c, [0, -l / 2, 0], [w, l, .022], [0, 0, 0], .01); add(g, "box", DORE, [0, -l + .03, .004], [w * 1.02, .05, .026], [0, 0, 0], 0); if (b) add(g, "cone", DORE, [0, -l - .06, 0], [.03, .13, .03], [0, 0, 0], .006); };
  pan(POURPRE, 0, .78, .15, 0, 1); pan(SABLE, .15, .62, .11, .5); pan(SABLE, -.15, .62, .11, -.5);
  // Sphère armillaire accrochée à la ceinture.
  const a = grp(t, -.1, -.14, .27); add(a, "ball", glow(BRAISE), [0, 0, 0], .028, [0, 0, 0], .006); for (const q of [[0, 0, 0], [1.4, 0, 0], [0, 1.2, 0]]) add(a, "ring", DORE, [0, 0, 0], [.066, .066, .09], q, .005);
  // Baudrier croisé.
  add(t, "box", "#4a332a", [0, .42, .165], [.05, .5, .03], [-.1, 0, .6], .009); add(t, "box", DORE, [.03, .4, .19], [.075, .06, .02], [0, 0, .6], .006);
  // Cape : dos et côtés, avec ses bandes qui flottent.
  shell(t, [[.62, -.86], [.5, -.45], [.33, .1], [.31, .5], [.22, .68], [.12, .74]], 1.25, brode, "#a8957a", [0, 1], .16);
  for (const [k, c] of [[-1, SABLE], [1, POURPRE]]) { const e = grp(t, .27 * k, .64, 0); add(e, "ball", c, [0, 0, 0], [.16, .1, .17], [0, 0, -.4 * k], .013); add(e, new THREE.TorusGeometry(.155, .016, 6, 22), DORE, [.02 * k, -.045, 0], [1, 1.05, 1], [Math.PI / 2, .4 * k, 0], .006); }
  neck(r, POURPRE); add(t, "ball", POURPRE, [.08, .66, .12], [.2, .075, .11], [.2, 0, -.35], .012);
  r.tails.push(ribbon(t, POURPRE, "#5c0c1c", { l: 1.35, w: .24, x: -.1, y: .74, z: -.16, sx: -.25, rise: .26, drop: .15, ph: 0 }), ribbon(t, SABLE, DORE, { l: 1.15, w: .15, x: .06, y: .72, z: -.18, sx: .2, rise: .2, drop: .3, ph: 1.6 }), ribbon(t, POURPRE, "#5c0c1c", { l: .95, w: .16, x: .2, y: .6, z: -.18, sx: .3, rise: .02, drop: .55, ph: 3 }));
  // Capuche ouverte sur le visage, avec son galon doré.
  const cap = new THREE.SphereGeometry(1, 28, 18, Math.PI * .5 + .92, Math.PI * 2 - 1.84, 0, Math.PI * .8);
  for (const [k, c, cote] of [[1, SABLE, THREE.FrontSide], [.96, "#8f7d66", THREE.BackSide]]) add(h, cap, cote === THREE.FrontSide ? c : mat(c, { side: cote }), [0, .2, -.02], [.262 * k, .285 * k, .275 * k], [-.1, 0, 0], k === 1 ? .013 : 0);
  spike(h, [0, .25, -1], .3, .19, SABLE, [0, .3, -.12]);
  const bord = []; for (let i = 0; i <= 24; i++) { const u = i / 24, th = .16 + u * Math.PI * .62; bord.push(V(Math.sin(.92) * Math.sin(th) * .268, .2 + Math.cos(th) * .29, -.02 + Math.cos(.92) * Math.sin(th) * .282)); }
  for (const k of [-1, 1]) add(h, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(bord.map(v => V(v.x * k, v.y, v.z))), 24, .016, 6), DORE, [0, 0, 0], 1, [-.1, 0, 0], .006);
  // Longues mèches noires, barbe courte et cicatrice.
  for (const k of [-1, 1]) { spike(h, [.25 * k, -1, .2], .46, .06, "#241d24", [.16 * k, .3, .1]); spike(h, [.5 * k, -1, .05], .4, .055, "#241d24", [.19 * k, .22, .06]); spike(h, [.55 * k, -.75, .5], .2, .05, "#241d24", [.03 * k, .38, .15]); }
  add(h, "ball", "#2a2026", [0, .025, .115], [.1, .06, .085], [.2, 0, 0], .008); add(h, "box", "#2a2026", [0, .09, .186], [.085, .014, .02], [0, 0, 0], 0); for (const k of [-1, 1]) add(h, "ball", "#2a2026", [.125 * k, .075, .1], [.05, .075, .06], [0, 0, .3 * k], 0);
  add(h, "box", "#a85a48", [-.075, .17, .19], [.009, .13, .012], [0, -.36, .15], 0);
  // Bras droit mécanique, veiné de lumière.
  const b = r.armR, e = r.foreR, ACIER = "#5a5560", CLAIR = "#b9b4bd";
  add(b, "cap", ACIER, [0, -.16, 0], [.078, .12, .078], [0, 0, 0], .012); add(b, "box", CLAIR, [-.03, -.13, .03], [.11, .15, .12], [0, .3, .1], .011); add(b, "ball", ACIER, [0, -.32, 0], .085, [0, 0, 0], .011);
  add(e, "cap", ACIER, [0, -.16, 0], [.074, .11, .074], [0, 0, 0], .012); add(e, "box", CLAIR, [-.025, -.14, .035], [.12, .2, .12], [0, .3, 0], .011); add(e, "ball", glow(BRAISE), [-.045, -.1, .105], .036, [0, 0, 0], .008); add(e, "cyl", DORE, [0, -.29, 0], [.09, .045, .09], [0, 0, 0], .01); add(e, "ball", "#3a363f", [0, -.37, 0], [.076, .095, .085], [0, 0, 0], .012);
  for (const [q, y, z, rz] of [[b, -.1, .098, .5], [b, -.2, .09, -.4], [e, -.19, .1, .35]]) add(q, "box", glow(BRAISE), [-.035, y, z], [.016, .1, .012], [0, .3, rz], 0);
  // Bras gauche : manche courte et bandes de cuir.
  add(r.armL, "ball", "#f2ead9", [0, -.1, 0], [.115, .17, .115], [0, 0, 0], .012); for (let i = 0; i < 3; i++) add(r.foreL, "cyl", i % 2 ? "#5a3f32" : "#3f2c28", [0, -.12 - i * .075, 0], [.076, .07, .076], [.1, 0, .12], .008); add(r.foreL, "cyl", DORE, [0, -.31, 0], [.074, .025, .074], [0, 0, 0], .007);
  // Faucon sur l'épaule gauche.
  const o = grp(t, .33, .76, .03); o.rotation.y = .35; add(o, "ball", "#6b5142", [0, .13, -.01], [.075, .13, .085], [.25, 0, 0], .01); add(o, "ball", "#f3e9d8", [0, .12, .035], [.055, .1, .055], [.2, 0, 0], 0); add(o, "ball", "#7a5e4c", [0, .275, .025], [.056, .056, .06], [0, 0, 0], .009); add(o, "ball", "#f3e9d8", [0, .258, .05], [.04, .035, .04], [0, 0, 0], 0);
  add(o, "cone", "#f0b63c", [0, .262, .098], [.018, .05, .02], [Math.PI / 2 + .5, 0, 0], .005); for (const k of [-1, 1]) { add(o, "ball", "#1a1216", [.034 * k, .288, .064], .011, [0, 0, 0], 0); add(o, "ball", "#4d3a30", [.065 * k, .12, -.03], [.028, .125, .075], [.35, 0, 0], .008); } add(o, "box", "#4d3a30", [0, -.02, -.1], [.08, .16, .025], [.45, 0, 0], .008);
  r.weapon = cimeterre(e); return r;
};
OBJETS.estrade = p => {
  add(p, "cyl", BOIS_SOMBRE, [0, .09, 0], [2.05, .18, 1.5], [0, 0, 0], .025); add(p, "cyl", "#8a5a36", [0, .2, 0], [1.9, .08, 1.36], [0, 0, 0], .02); add(p, "cyl", POURPRE, [0, .245, 0], [1.65, .02, 1.12], [0, 0, 0], 0); add(p, "cyl", DORE, [0, .238, 0], [1.72, .02, 1.19], [0, 0, 0], 0);
};
