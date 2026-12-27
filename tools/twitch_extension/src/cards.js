"use strict";
// Shows what an item or ability does when a viewer hovers it on the stream.
//
// The Relay Stream app on the streamer's PC sends the cards through Twitch
// (tools/stream_app/cards.go): where each icon sits in the picture, and the
// text the game itself shows for it. Nothing is stored, no viewer data is
// read, and nothing is loaded from anywhere but Twitch.
(function () {
  const picture = document.getElementById("picture");
  const card = document.getElementById("card");
  const KINDS = { passive: "Passive", ward: "Ward", relic: "Relic", spell: "Utility spell", item: "Item", ability: "Ability" };
  // The app repeats itself every 10 s. After this long without a word the
  // stream has moved on, and old cards would sit over the wrong picture.
  const FORGET_MS = 35000;

  let delay = 0;        // seconds the video runs behind the streamer
  let ratio = 16 / 9;
  let cards = [];
  let open = "";        // slot whose card is showing
  let parts = { n: -1, got: [] };
  let forget = 0;

  function kind(slot) {
    if (KINDS[slot]) return KINDS[slot];
    if (/^spell\d$/.test(slot)) return KINDS.spell;
    return /^item\d$/.test(slot) ? KINDS.item : slot === "R" ? "Ultimate, R" : KINDS.ability + ", " + slot;
  }

  function line(cls, text) {
    const e = document.createElement(cls === "title" ? "h1" : cls === "kind" ? "div" : "p");
    if (cls !== "title" && cls) e.className = cls;
    e.textContent = text;
    return e;
  }

  // The game's tooltip text: a title, then lines. "~" marks the short
  // description, bullets are stats.
  function fill(c) {
    const lines = String(c.text).split("\n");
    const title = lines.shift().replace(/^\[\w+\]\s*|\s*\((Relic|ultimate)\)$/g, "").replace(/\s+/g, " ");
    const soft = [], stats = [], body = [], end = [];
    for (const l of lines) {
      if (l.startsWith("~ ")) soft.push(l.slice(2));
      else if (l.startsWith("• ")) stats.push(l.slice(2));
      else if (/^(Mana |Cooldown |Cost \d)/.test(l)) end.push(l.replace(/\s{2,}/g, "  ·  "));
      else body.push(l.startsWith("Talent ") ? "\n" + l : l);
    }
    card.replaceChildren(line("kind", kind(c.slot)), line("title", title));
    if (soft.length) card.append(line("soft", soft.join("\n")));
    if (stats.length) card.append(line("stats", stats.join("\n")));
    if (body.length) card.append(line("", body.join("\n")));
    if (end.length) card.append(line("soft", end.join("\n")));
  }

  function show(c, zone) {
    open = c.slot;
    fill(c);
    card.hidden = false;
    const z = zone.getBoundingClientRect(), w = card.offsetWidth, h = card.offsetHeight, gap = 10;
    const x = Math.min(Math.max(gap, z.left + z.width / 2 - w / 2), innerWidth - w - gap);
    const y = z.top - h - gap >= gap ? z.top - h - gap : Math.min(z.bottom + gap, innerHeight - h - gap);
    card.style.left = x + "px";
    card.style.top = Math.max(gap, y) + "px";
  }
  function hide() { open = ""; card.hidden = true; }

  function draw() {
    const was = open;
    let still = false;
    picture.replaceChildren(...cards.map(c => {
      const z = document.createElement("div");
      z.className = "zone";
      ["left", "top", "width", "height"].forEach((side, i) => { z.style[side] = c.box[i] * 100 + "%"; });
      z.addEventListener("mouseenter", () => show(c, z));
      z.addEventListener("mouseleave", hide);
      return z;
    }));
    cards.forEach((c, i) => { if (c.slot === was) { still = true; show(c, picture.children[i]); } });
    if (!still) hide();
  }

  function valid(c) {
    return c && typeof c.slot === "string" && typeof c.text === "string" && Array.isArray(c.box) && c.box.length === 4 &&
      c.box.every(v => typeof v === "number" && v >= 0 && v <= 1);
  }

  function take(list) {
    clearTimeout(forget);
    forget = setTimeout(() => { cards = []; draw(); }, FORGET_MS);
    const next = list.filter(valid);
    if (JSON.stringify(next) === JSON.stringify(cards)) return;
    cards = next;
    draw();
  }

  async function unpack(text) {
    const bytes = Uint8Array.from(atob(text), c => c.charCodeAt(0));
    const plain = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("deflate-raw"));
    return JSON.parse(await new Response(plain).text());
  }

  // One message is {v, n, i, of, d}: part i of update n.
  async function receive(message) {
    const m = JSON.parse(message);
    if (m.v !== 1 || !(m.of >= 1 && m.of <= 8)) return;
    if (parts.n !== m.n) parts = { n: m.n, got: [] };
    parts.got[m.i] = m.d;
    if (parts.got.filter(Boolean).length < m.of) return;
    const list = await unpack(parts.got.join(""));
    // The message beats the video here by the stream's delay.
    if (Array.isArray(list)) setTimeout(() => take(list), delay * 1000);
  }

  function fit() {
    const w = Math.min(innerWidth, innerHeight * ratio), h = w / ratio;
    picture.style.cssText = `left:${(innerWidth - w) / 2}px;top:${(innerHeight - h) / 2}px;width:${w}px;height:${h}px`;
    hide();
  }
  addEventListener("resize", fit);
  fit();

  window.Twitch.ext.onContext(c => {
    if (typeof c.hlsLatencyBroadcaster === "number") delay = Math.min(Math.max(c.hlsLatencyBroadcaster, 0), 60);
    const size = /^(\d+)x(\d+)$/.exec(c.videoResolution || "");
    if (size && +size[1] && +size[2] && size[1] / size[2] !== ratio) { ratio = size[1] / size[2]; fit(); }
    // Outline what can be hovered while the viewer's mouse is over the video.
    if (typeof c.arePlayerControlsVisible === "boolean") picture.classList.toggle("hint", c.arePlayerControlsVisible);
  });
  window.Twitch.ext.listen("broadcast", (target, type, message) => { receive(message).catch(e => console.error("The Relay Cards:", e)); });
})();
