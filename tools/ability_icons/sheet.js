// node sheet.js <pngdir> <out.png> <labels.json> : contact sheet, one row per champion,
// each icon at 128 px with a 48 px (HUD size) copy under it.
const { chromium } = require('/opt/node-tools/node_modules/playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const [dir, out, labelsFile] = process.argv.slice(2);
  const rows = JSON.parse(fs.readFileSync(labelsFile, 'utf8')); // [{title, items:[{file, label}]}]
  const img = f => 'data:image/png;base64,' + fs.readFileSync(path.join(dir, f)).toString('base64');
  let html = `<html><body style="margin:0;padding:20px;background:#070A12;font-family:Arial,sans-serif;color:#E8ECF4;width:max-content">`;
  for (const r of rows) {
    html += `<div style="display:flex;align-items:flex-start;gap:16px;margin-bottom:18px"><div style="width:150px;padding-top:50px;font-size:17px;font-weight:bold">${r.title}</div>`;
    for (const it of r.items) {
      const src = img(it.file);
      html += `<div style="width:132px;text-align:center"><img src="${src}" width="128" height="128"><div style="font-size:12px;margin:2px 0 4px;height:30px">${it.label}</div><img src="${src}" width="48" height="48"></div>`;
    }
    html += `</div>`;
  }
  html += `</body></html>`;
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1000, height: 600 } });
  await p.setContent(html);
  await p.screenshot({ path: out, fullPage: true });
  await b.close();
})();
