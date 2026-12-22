// Transforme les dessins de monstres.html en images PNG transparentes dans images/monstres/.
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1000, height: 900 } });
  p.on('pageerror', (e) => console.error(e.message));
  await p.goto('file://' + path.join(__dirname, 'monstres.html'));
  for (const s of await p.$$('svg')) {
    await s.screenshot({ path: path.join(__dirname, '../../images/monstres', (await s.getAttribute('id')) + '.png'), omitBackground: true });
  }
  await b.close();
})();
