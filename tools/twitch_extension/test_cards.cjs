"use strict";
// node --test tools/twitch_extension/test_cards.cjs
const {test} = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");
const {deflateRawSync} = require("node:zlib");

test("delayed updates, sender restart and hover after redraw", async () => {
  const timers = [];
  let context, underPointer = true;
  function element() {
    return {
      style: {}, children: [],
      replaceChildren(...children) { this.children = children; },
      addEventListener(name, fn) { this[name] = fn; },
      getBoundingClientRect() { return {left: 800, top: 400, width: 50, bottom: 450}; }
    };
  }
  const picture = element(), card = element();
  Object.defineProperty(card, "offsetWidth", {get() {
    assert.equal(card.style.left, "0px");
    assert.equal(card.style.top, "0px");
    return 300;
  }});
  card.offsetHeight = 100;
  const ctx = {
    innerWidth: 1000, innerHeight: 600, addEventListener() {},
    setTimeout(fn, ms) { timers.push({fn, ms}); }, clearTimeout() {},
    Blob, Response, DecompressionStream, atob,
    window: {Twitch: {ext: {onContext(fn) { context = fn; }, listen() {}}}},
    document: {
      getElementById: id => id === "picture" ? picture : card,
      createElement: element,
      elementFromPoint(x, y) {
        assert.deepEqual([x, y], [825, 425]);
        return underPointer ? picture.children[0] : picture;
      }
    }
  };
  const source = fs.readFileSync(__dirname + "/src/cards.js", "utf8");
  vm.runInNewContext(source.replace("async function receive(", "window.receive = async function("), ctx);
  async function send(n, text, latency) {
    context({hlsLatencyBroadcaster: latency});
    const list = [{slot: "Q", text, box: [.8, .7, .05, .05]}];
    const d = deflateRawSync(JSON.stringify(list)).toString("base64");
    await ctx.window.receive(JSON.stringify({v: 1, n, i: 0, of: 1, d}));
    const timer = timers.pop();
    assert.equal(timer.ms, latency * 1000);
    return timer.fn;
  }
  const old = await send(90, "old", 5);
  (await send(1, "restart", 0))();
  old();
  picture.children[0].mouseenter({clientX: 825, clientY: 425});
  assert.equal(card.children[1].textContent, "restart");
  (await send(2, "updated", 0))();
  assert.equal(card.children[1].textContent, "updated");
  assert.equal(card.hidden, false);
  underPointer = false;
  (await send(3, "moved", 0))();
  assert.equal(card.hidden, true);
});
