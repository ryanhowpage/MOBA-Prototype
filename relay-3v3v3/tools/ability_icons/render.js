// node render.js <svgdir> <pngdir> [size]
const { chromium } = require('/opt/node-tools/node_modules/playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const [src, dst, size = '128'] = process.argv.slice(2);
  fs.mkdirSync(dst, { recursive: true });
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: +size, height: +size } });
  for (const f of fs.readdirSync(src).filter(f => f.endsWith('.svg'))) {
    const svg = fs.readFileSync(path.join(src, f), 'utf8').replace(/width="128" height="128"/, `width="${size}" height="${size}"`);
    await p.setContent(`<html><body style="margin:0;background:transparent">${svg}</body></html>`);
    await p.locator('svg').screenshot({ path: path.join(dst, f.replace('.svg', '.png')), omitBackground: true });
  }
  await b.close();
})();
