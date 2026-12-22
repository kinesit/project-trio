// node outils/export_modeles/exporter.cjs   (demande : npm i three@0.160.0 playwright)
const fs = require("fs"), path = require("path"), http = require("http"), { chromium } = require("playwright");
const ici = __dirname, racine = path.resolve(ici, "../.."), web = path.join(racine, "version-web/js/models.js");
const three = process.env.THREE_DIR || path.join(racine, "node_modules/three");
const page = `<!DOCTYPE html><meta charset="utf-8"><script type="importmap">{"imports":{"three":"/three/build/three.module.js","three/addons/":"/three/examples/jsm/"}}</script>
<script type="module">import * as T from "three";window.THREE=T;for(const s of["/models.js","/objets.js"])await new Promise(ok=>{const e=document.createElement("script");e.src=s;e.onload=ok;document.head.append(e)});await import("/export.js")</script>`;
const serveur = http.createServer((q, r) => {
  const u = q.url.split("?")[0], f = u.startsWith("/three/") ? path.join(three, u.slice(7)) : u === "/models.js" ? web : path.join(ici, u);
  if (u === "/") return r.setHeader("content-type", "text/html"), r.end(page);
  if (!fs.existsSync(f)) return r.writeHead(404), r.end(); r.setHeader("content-type", "text/javascript"); r.end(fs.readFileSync(f));
});
serveur.listen(0, async () => {
  const b = await chromium.launch(), p = await b.newPage(); p.on("pageerror", e => console.error(e)); p.on("console", m => m.type() === "error" && console.error(m.text()));
  await p.goto(`http://localhost:${serveur.address().port}/`); await p.waitForFunction("window.pret", null, { timeout: 30000 });
  const F = await p.evaluate("toutExporter()"); let total = 0;
  for (const k in F) { const d = path.join(racine, "modeles", k + ".glb"), o = Buffer.from(F[k], "base64"); fs.mkdirSync(path.dirname(d), { recursive: true }); fs.writeFileSync(d, o); total += o.length; }
  console.log(Object.keys(F).length + " modèles, " + (total / 1e6).toFixed(1) + " Mo"); await b.close(); serveur.close();
});
