const assert = require('node:assert/strict');
const {test} = require('node:test');
const fs = require('node:fs');
const vm = require('node:vm');

test('six different active items fit without warnings', () => {
  const html = fs.readFileSync(__dirname + '/pages/build-creator/index.html', 'utf8');
  const inSlots = Array.from({length:6}, (_,id)=>({id, act:1}));
  const warnings = html.slice(html.indexOf('const w=[],six='), html.indexOf("$('warns').innerHTML"));
  assert.equal(vm.runInNewContext(warnings + ';w.length', {inSlots, by:inSlots}), 0);
});
