// Convertit les modèles de la version web en fichiers .glb pour Godot.
// Un maillage par articulation : couleurs dans COLOR_0 (rgb = couleur, a = épaisseur du trait),
// normales lissées pour le contour dans UV2. Les matériaux sont remplacés à l'import par modeles/import_toon.gd.
import * as THREE from "three";
import { GLTFExporter } from "three/addons/exporters/GLTFExporter.js";

const RIG = { root: "Modele", body: "body", torso: "torso", head: "head", armL: "armL", armR: "armR", foreL: "foreL", foreR: "foreR", legL: "legL", legR: "legR" };
const TRAIT_MAX = .05;
const rubanWeb = window.ribbon; // mémorise les couleurs des rubans, que la version web peint dans une texture
window.ribbon = (p, c, edge, o) => { const r = rubanWeb(p, c, edge, o); r.m.userData.ruban = { ...o, c, edge }; return r; };

const oct = n => { const s = Math.abs(n.x) + Math.abs(n.y) + Math.abs(n.z); let x = n.x / s, y = n.y / s; if (n.z < 0) { const a = (1 - Math.abs(y)) * (x >= 0 ? 1 : -1), b = (1 - Math.abs(x)) * (y >= 0 ? 1 : -1); x = a; y = b; } return [x, y]; };

function lisse(pos, nor) { // moyenne des normales des sommets confondus
  const cle = i => [0, 1, 2].map(k => Math.round(pos.getComponent(i, k) * 1e4)).join(), M = new Map(), v = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) { const k = cle(i); v.fromBufferAttribute(nor, i); const l = M.get(k) ?? M.set(k, []).get(k); if (!l.some(q => q.distanceTo(v) < .01)) l.push(v.clone()); }
  return i => M.get(cle(i)).reduce((s, q) => s.add(q), new THREE.Vector3()).normalize();
}

function fusion(meshes, parent) {
  const lots = new Map(), inv = parent.matrixWorld.clone().invert(), sRGB = {};
  meshes.forEach((m, rang) => {
    const mt = m.material, g = m.geometry.clone().applyMatrix4(inv.clone().multiply(m.matrixWorld)), n = g.attributes.position.count;
    const feu = m.geometry === G.fire, envers = mt.side === THREE.BackSide, nom = feu ? "flamme" : mt.isMeshBasicMaterial ? "lueur" : mt.side === THREE.DoubleSide ? "toon_double" : "toon";
    const cle = nom + (mt.map?.uuid ?? ""), L = lots.get(cle) ?? lots.set(cle, { nom, map: mt.map, p: [], n: [], c: [], u: [], u2: [], i: [] }).get(cle);
    const base = L.p.length / 3, pos = g.attributes.position, nor = g.attributes.normal, uv = g.attributes.uv, trait = m.children.find(e => e.material?.uniforms?.w), w = trait ? Math.min(1, trait.material.uniforms.w.value / TRAIT_MAX) : 0, li = lisse(pos, nor), t = new THREE.Vector2(), col = mt.color.getRGB({}, THREE.SRGBColorSpace), y0 = feu ? m.geometry.attributes.position : null;
    const det = inv.clone().multiply(m.matrixWorld).determinant() < 0; if (mt.map) mt.map.updateMatrix();
    for (let i = 0; i < n; i++) {
      const s = envers ? -1 : 1; L.p.push(pos.getX(i), pos.getY(i), pos.getZ(i)); L.n.push(nor.getX(i) * s, nor.getY(i) * s, nor.getZ(i) * s); L.c.push(col.r, col.g, col.b, w); L.u2.push(...oct(li(i)));
      if (feu) L.u.push(rang * 1.9, y0.getY(i) * m.scale.y); else { t.fromBufferAttribute(uv, i); if (mt.map) t.applyMatrix3(mt.map.matrix); L.u.push(t.x, t.y); }
    }
    const ix = g.index ? [...g.index.array] : [...Array(n).keys()]; for (let k = 0; k < ix.length; k += 3) { const [a, b, c] = [ix[k], ix[k + 1], ix[k + 2]]; L.i.push(base + a, base + (envers !== det ? c : b), base + (envers !== det ? b : c)); }
  });
  const g = new THREE.BufferGeometry(), T = { p: [], n: [], c: [], u: [], u2: [], i: [] }, mats = [];
  for (const L of lots.values()) { const base = T.p.length / 3, d = T.i.length; for (const k of ["p", "n", "c", "u", "u2"]) for (const x of L[k]) T[k].push(x); for (const x of L.i) T.i.push(x + base); g.addGroup(d, L.i.length, mats.length); mats.push(new THREE.MeshStandardMaterial({ name: L.nom, map: L.map ?? null, vertexColors: true, side: L.nom === "toon_double" ? THREE.DoubleSide : THREE.FrontSide })); }
  for (const [k, a, s] of [["p", "position", 3], ["n", "normal", 3], ["c", "color", 4], ["u", "uv", 2], ["u2", "uv1", 2]]) g.setAttribute(a, new THREE.Float32BufferAttribute(T[k], s)); g.setIndex(T.i);
  return new THREE.Mesh(g, mats.length > 1 ? mats : mats[0]);
}

function cuire(root, noms) { // noms : Map objet -> nom de l'articulation
  root.position.set(0, 0, 0); root.rotation.set(0, 0, 0); root.updateMatrixWorld(true);
  const out = new Map(), par = new Map(), rubans = [];
  const parent = o => { while (!noms.has(o)) o = o.parent; return o; };
  root.traverse(o => { if (o.isMesh) { if (o.userData.ruban) rubans.push(o); else if (!o.material.isShaderMaterial) { const p = parent(o); (par.get(p) ?? par.set(p, []).get(p)).push(o); } } });
  root.traverse(o => { if (!noms.has(o)) return; const n = par.has(o) ? fusion(par.get(o), o) : new THREE.Group(); n.name = noms.get(o); n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale); out.set(o, n); if (o !== root) out.get(parent(o.parent)).add(n); });
  rubans.forEach((o, i) => { const g = new THREE.PlaneGeometry(1, 1, 16, 2), n = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ name: "ruban" })); n.name = "ruban" + i; n.userData = { ruban: o.userData.ruban }; out.get(parent(o.parent)).add(n); });
  return out.get(root);
}
const glb = o => new Promise((ok, ko) => new GLTFExporter().parse(o, b => { const u = new Uint8Array(b); let s = ""; for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode(...u.subarray(i, i + 32768)); ok(btoa(s)); }, ko, { binary: true }));
const articule = r => { const m = new Map(); for (const k in RIG) if (r[k] && !m.has(r[k])) m.set(r[k], RIG[k]); return m; };

window.toutExporter = async () => {
  const F = {};
  for (const k of ["guerrier", "mage", "rodeuse"]) { const r = hero(k, {}); F["personnages/" + k] = await glb(cuire(r.root, articule(r))); }
  const t = body("tavernier", { pieds: {} }); boots(t, "#4a3a32", "#6b4128"); belt(t, "#f3ead6", "#f3ead6"); add(t.torso, "box", "#f3ead6", [0, .35, .2], [.32, .46, .03], [-.1, 0, 0], .012); add(t.head, "ball", "#6b4128", [0, .075, .17], [.15, .05, .06], [0, 0, 0], .01);
  F["personnages/tavernier"] = await glb(cuire(t.root, articule(t)));
  for (const [k, n] of [["champi", "champignard"], ["cloche", "chauve_cloche"], ["golem", "gros_caillou"]]) { const r = MODEL[k](); F["monstres/" + n] = await glb(cuire(r.root, articule(r))); }
  for (const k of ["fermier", "villageoise", "chevalier_mage"]) { const r = GENS[k](); F["personnages/" + k] = await glb(cuire(r.root, articule(r))); }
  for (const k of ["bandit", "chef_bandit"]) { const r = GENS[k](); F["monstres/" + k] = await glb(cuire(r.root, articule(r))); }
  for (const k in BETES) { const r = BETES[k](); F["monstres/" + k] = await glb(cuire(r.root, articule(r))); }
  for (const k in OBJETS) { const p = new THREE.Group(); OBJETS[k](p); const m = new Map([[p, k]]); p.traverse(o => { if (o.name) m.set(o, o.name); }); F["objets/" + k] = await glb(cuire(p, m)); }
  return F;
};
window.pret = true;
