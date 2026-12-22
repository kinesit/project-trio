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
};
