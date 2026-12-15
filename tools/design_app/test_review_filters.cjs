// Run with node tools/design_app/test_review_filters.cjs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync(__dirname + '/pages/review/index.html', 'utf8');
const code = html.slice(html.indexOf('function buildFilters()'), html.indexOf("['q','onlyChg','onlyEd']"));
const data = JSON.parse(html.match(/<script id="data"[^>]*>(.*?)<\/script>/s)[1]);
const druid = data.v.find(r => r.name.includes('Drone Druid'));
assert.equal(druid.cls2, 'Mage');
const card = {dataset: {id: druid.id}};
const controls = [];
const field = {value: ''};
const ctx = {
  TAB: 'v', T: {v: {cards: [card], by: {[druid.id]: druid}, filters: data.vfilters}, i: {filters: data.ifilters}},
  document: {getElementById: () => field, createElement: () => ({dataset: {}, setAttribute(){}, addEventListener(){}})},
  fbox: {appendChild: s => controls.push(s), querySelectorAll: () => controls.filter(s => s.dataset)},
  vs: {setAttribute(){}, addEventListener(){}}, E: {}, esc: String, lab: String, ekey(){}, simOf(){}, wtRender(){}
};
vm.runInNewContext(code, ctx);
ctx.buildFilters();
const cls = controls.find(s => s.dataset?.f === 'cls');
for (const value of [druid.cls, druid.cls2, 'unrelated']) {
  cls.value = value;
  ctx.applyF();
  assert.equal(card.hidden, value === 'unrelated');
}
cls.value = '';
field.value = 'mage';
ctx.applyF();
assert.equal(card.hidden, false);
ctx.vs.value = 'None Yet';
ctx.applyF();
assert.equal(card.hidden, false);
// Missing fields must not turn into literal search hits.
field.value = 'null';
ctx.applyF();
assert.equal(card.hidden, true);
field.value = '';
ctx.applyF();
assert.equal(field.textContent, 1);
const entry = {};
card.dataset.m = 'v';
card.querySelector = () => ({});
Object.assign(ctx, {
  list: {addEventListener(type, fn){ctx.change = fn}},
  getE: () => entry, save: key => {ctx.E[key] = entry}, summary: () => ''
});
vm.runInNewContext(html.slice(html.indexOf("list.addEventListener('change'"), html.indexOf("list.addEventListener('input'")), ctx);
ctx.change({target:{dataset:{k:'verdict'}, value:'Keep', closest: s => s === 'details.card' ? card : null}});
assert.equal(card.hidden, true);
assert.equal(field.textContent, 0);
ctx.TAB = 'i';
ctx.vs.value = '';
const relic = data.items.find(r => r.name === 'Momentum Core');
const relicCard = {dataset: {id: relic.id}};
Object.assign(ctx.T.i, {cards: [relicCard], by: {[relic.id]: relic}});
ctx.lab = vm.runInNewContext(html.split('\n').filter(line => /^const (TOK|STATN|lab)=/.test(line)).join('\n') + '\nlab');
assert.equal(ctx.lab('adaptive'), 'Adaptive (NRG or 0.6x KIN)');
for (field.value of ['adaptive','kin','nrg','null']) {
  ctx.applyF();
  assert.equal(relicCard.hidden, field.value === 'null');
}
ctx.buildFilters();
const tier = controls.find(s => s.dataset?.f === 'tier');
assert.match(tier.innerHTML, /value="advanced">Advanced</);
assert.doesNotMatch(code, /None yet|No sim games/);
assert.match(html, /Default Order/);
assert.match(html, /\$\{n\} Game/);
console.log('Review filter and label checks passed');
