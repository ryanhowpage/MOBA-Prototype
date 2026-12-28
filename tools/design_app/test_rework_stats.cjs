// Run with node tools/design_app/test_rework_stats.cjs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const page = name => fs.readFileSync(__dirname + '/pages/' + name + '/index.html', 'utf8');
const item = page('item-rework');
const shared = fs.readFileSync(__dirname + '/pages/theme/rework.js', 'utf8');
const part = (start, end, text = item) => text.slice(text.indexOf(start), text.indexOf(end, text.indexOf(start)));
const files = {};
for (const dir of ['items', 'relics']) {
  const path = __dirname + '/../../data/' + dir + '/';
  for (const file of fs.readdirSync(path).filter(f => f.endsWith('.tres')))
    files[dir + '/' + file] = fs.readFileSync(path + file, 'utf8');
}
const input = {setAttribute(){}};
const ctx = vm.createContext({files, $: id => id === 'who' ? input : {}, esc: String});
vm.runInContext([
  part('function balanced(v)', '/* One line of the sheet', shared),
  part('const STAT=', 'function useData()'),
  part('function relicRows(', 'function rowsFor('),
  part('function sugShow()', "$('who').addEventListener('input'"),
  'let sugItems, sugIdx; ALL = Object.values(ingest(files).ro);'
].join('\n'), ctx);
const adaptive = vm.runInContext('ALL.filter(v => v.relic && v.r.stats?.adaptive)', ctx);
assert.deepEqual(Array.from(adaptive, v => v.id).sort(), ['momentum_core','phase_drive','resonance_prism']);
const ratio = Number(fs.readFileSync(__dirname + '/../../data/relic_data.gd', 'utf8').match(/ADAPTIVE_KIN := ([\d.]+)/)[1]);
for (const relic of adaptive) {
  const row = ctx.relicRows(relic).flatMap(s => s.items).find(r => r.id === 'stat:adaptive');
  for (const n of relic.r.stats.adaptive) assert.ok(row.val.includes('+' + n + ' NRG or +' + Math.round(n * ratio) + ' KIN'));
}
for (input.value of ['adaptive', 'kin', 'nrg']) {
  const hits = vm.runInContext('sugShow(); sugItems', ctx);
  for (const relic of adaptive) assert.ok(hits.includes(relic), input.value + ' missed ' + relic.name);
}
const labels = page('rework').split('\n').filter(line => /^const (STATS|NAMES)=/.test(line)).join('\n');
const {stats, names} = vm.runInNewContext(labels + '\n({stats:Object.fromEntries(STATS.map(([label,key])=>[key,label])),names:NAMES})');
assert.equal(stats.attack_damage, 'KIN');
assert.equal(stats.armor, 'K.Res');
assert.equal(stats.energy_resist, 'E.Res');
assert.equal(names.ad_ratio, 'KIN ratio');
assert.equal(names.ap_ratio, 'NRG ratio');
assert.equal(names.bonus_ad_ratio, 'Bonus KIN ratio');
const rework = page('rework');
const nice = vm.runInNewContext(rework.slice(rework.indexOf('const NAMES='), rework.indexOf('const num=', rework.indexOf('const NAMES='))) + '\nnice');
for (const [key, expected] of Object.entries({
  attack_damage:'KIN', ad_per_level:'KIN per level', line_burst_ap_ratio:'Line burst NRG ratio',
  feedback_ap_ratio:'Feedback NRG ratio', band_true_ad_ratio:'Band true KIN ratio',
  shatter_ap_ratio:'Shatter NRG ratio', cast_buff_ad_pct:'Cast buff KIN %',
  self_shield_ap_ratio:'Self shield NRG ratio', stance_ability_power:'Stance NRG',
  reload_ad_ratio:'Reload KIN ratio', bolt_ap_ratio:'Bolt NRG ratio',
  sail_ad_ratio:'Sail KIN ratio', field_tick_ap_ratio:'Field tick NRG ratio',
  dash_speed:'Dash speed', adaptive:'Adaptive'
})) assert.equal(nice(key), expected);
console.log('Adaptive relic display, search and Voyager labels passed');
