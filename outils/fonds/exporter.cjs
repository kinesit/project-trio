// Transforme les décors de fonds.html en images dans /tmp, à convertir ensuite en .webp dans images/fonds/.
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
  p.on('pageerror', (e) => console.error(e.message));
  await p.goto('file://' + path.join(__dirname, 'fonds.html'));
  for (const s of await p.$$('svg')) await s.screenshot({ path: '/tmp/fond_' + (await s.getAttribute('id')) + '.png' });
  await b.close();
})();
