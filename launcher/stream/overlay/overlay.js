// Draws one stream scene (body data-scene). Settings come from /settings.js,
// which the app writes fresh each time, live match info included.
(function () {
  "use strict";
  var scene = document.body.dataset.scene;
  var root = document.getElementById("root");
  var shown = "", s0 = {};
  // A scene made in Edit Scenes shows the page of the scene it was copied from.
  var own = new URLSearchParams(location.search).get("scene");
  var at = {}, moved = []; // what is where this page expects it, and the frames for the rest
  var artTimer = 0, clockTimer = 0;

  // Only Voyagers that are already on LIVE.
  var VOYAGERS = [
    ["parsec", "Parsec", "Long-haul jumper"], ["keel", "Keel", "Escort captain"],
    ["coil", "Coil", "Magnetic brawler"], ["epoch", "Epoch", "The Master Clock"],
    ["crucible", "Crucible", "Foundry warden"], ["corvid", "Corvid", "The Scattered Eye"],
    ["rime", "Rime", "Cryo-pod survivor"], ["equinox", "Equinox", "Balance-sworn duelist"],
    ["goobler", "Goobler", "Debris Field Wrangler"], ["null", "Null", "Void stalker"],
    ["albedo", "Albedo", "The Polished Sail"], ["vesper", "Vesper", "Sentry gunner"],
  ];

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    return e;
  }
  function put(e, x, y, w, h) {
    e.style.left = x + "px"; e.style.top = y + "px";
    if (w) e.style.width = w + "px";
    if (h) e.style.height = h + "px";
    root.appendChild(e);
    return e;
  }
  function img(name) { var i = el("img"); i.src = "art/" + name; i.alt = ""; return i; }

  // The game's chamfered corner, as an SVG path.
  function cut(x, y, w, h, c) {
    return "M" + (x + c) + " " + y + "H" + (x + w - c) + "l" + c + " " + c + "V" + (y + h - c) +
      "l" + -c + " " + c + "H" + (x + c) + "l" + -c + " " + -c + "V" + (y + c) + "Z";
  }
  var SVG = "http://www.w3.org/2000/svg";
  function frames() {
    var s = document.createElementNS(SVG, "svg");
    s.setAttribute("class", "frames");
    s.setAttribute("viewBox", "0 0 1920 1080");
    s.innerHTML = '<defs><linearGradient id="hull" x1="0" y1="0" x2="1" y2="1">' +
      '<stop offset="0" stop-color="#8FEFFF"/><stop offset=".35" stop-color="#5E6FB8"/><stop offset="1" stop-color="#7650E8"/></linearGradient>' +
      '<radialGradient id="sky" cx=".7" cy="0" r="1.1"><stop offset="0" stop-color="#2A2063"/><stop offset=".45" stop-color="#14152F"/><stop offset="1" stop-color="#0B0F1A"/></radialGradient></defs>';
    root.appendChild(s);
    return {
      path: function (d, attrs) {
        var p = document.createElementNS(SVG, "path");
        p.setAttribute("d", d);
        for (var k in attrs) p.setAttribute(k, attrs[k]);
        s.appendChild(p);
      },
      // An open window: whatever sits under the overlay shows through.
      hole: function (x, y, w, h, c) { this.path(cut(x - 2, y - 2, w + 4, h + 4, c), { fill: "none", stroke: "url(#hull)", "stroke-width": 4 }); },
      panel: function (x, y, w, h, c) { this.path(cut(x, y, w, h, c), { fill: "#0E1322", "fill-opacity": .92, stroke: "#2A3550", "stroke-width": 2 }); },
      // Backing for the Chat Box, which sits above the overlay.
      chat: function (x, y, w, h) { this.panel(x, y, w, h, 12); this.hole(x, y, w, h, 12); },
      // Solid backdrop with openings cut out of it, plus a few fixed stars.
      backdrop: function (holes) {
        var d = "M0 0H1920V1080H0Z";
        holes.forEach(function (r) { d += cut(r[0], r[1], r[2], r[3], r[4]); });
        this.path(d, { fill: "url(#sky)", "fill-rule": "evenodd" });
      },
    };
  }

  function steps(dev) {
    return (dev.steps || []).slice(0, 5).map(function (t) {
      var done = /^x\s+/i.test(t);
      return { text: t.replace(/^x\s+/i, ""), done: done };
    });
  }
  function current(list) { for (var i = 0; i < list.length; i++) if (!list[i].done) return i; return -1; }

  function gameplay(s) {
    var f = frames(), g = s.game || {};
    // Clear of every HUD part at 1920x1080 and 100% UI scale.
    f.panel(16, 960, 334, 104, 12);
    var x = 34;
    if (g.id) {
      var face = put(img("../portraits/" + g.id + ".png"), 28, 972, 80, 80);
      face.onerror = function () { face.remove(); };
      x = 122;
    }
    var b = put(el("div", "box"), x, 973, 338 - x, 80), r = el("div", "row");
    r.appendChild(el("div", "d cut", g.voyager || s.streamer || "")).style.fontSize = "30px";
    if (g.build) r.appendChild(el("span", "tag", g.build));
    b.appendChild(r);
    var under = [g.record ? g.record + " today" : "", g.detail || "The Relay"].filter(Boolean).join("  ·  ");
    var p = b.appendChild(el("p", "cut ink2", under)); p.style.cssText = "margin-top:9px;font-size:18px";
    f.panel(1326, 960, 294, 104, 12);   // The Spire's wide minimap starts at 1634
    put(img("logo-horizontal.svg"), 1342, 975, 262);
    var l = put(el("div", "cut", s.link || ""), 1342, 1027, 262); l.style.cssText += "text-align:center;font-weight:600;font-size:19px";
    if (at["Camera"]) f.hole(1564, 560, 340, 191, 12);
    movedFrames(f);
  }

  function topbar(s) {
    put(img("logo-horizontal.svg"), 24, 22, 322);
    var t = put(el("div", "row"), 384, 22, 1512, 56);
    var h = el("h1", "cut", (s.dev || {}).task || ""); h.style.cssText = "font-size:38px;flex:1;padding-bottom:4px";
    t.appendChild(h);
    t.appendChild(el("span", "dot"));
    t.appendChild(el("span", "", "Building live")).style.cssText = "font-weight:600;flex:none";
  }
  function label(x, y, text) { put(el("div", "d", text), x, y).style.fontSize = "22px"; }
  function list(dev, x, y, w, h) {
    var all = steps(dev), now = current(all), ul = el("ul");
    all.forEach(function (st, i) {
      var li = el("li", st.done ? "done" : i === now ? "now" : "");
      li.appendChild(el("i")); li.appendChild(el("span", "", st.text)); ul.appendChild(li);
    });
    put(el("div", "box"), x, y, w, h).appendChild(ul);
  }

  // Fills the chat's place while no chat is connected.
  function brand(f, x, y, w, h) {
    f.panel(x, y, w, h, 12);
    var c = put(el("div", "brand"), x, y, w, h);
    c.appendChild(img("logo-stacked.svg"));
    c.appendChild(el("p", "", s0.link || ""));
  }

  // Parts that were moved sit on top of the page, each with its own frame.
  function movedFrames(f) {
    moved.forEach(function (r) {
      if (r[4]) f.panel(r[0], r[1], r[2], r[3], 0);
      f.hole(r[0], r[1], r[2], r[3], 0);
    });
  }

  function devBoth(s) {
    var f = frames(), dev = s.dev || {}, cam = at["Camera"], holes = [];
    if (at["Claude Window"]) holes.push([24, 132, 736, 920, 16]);
    if (at["Demo Window"]) holes.push([784, 132, 1112, 626, 16]);
    if (cam) holes.push([1200, 812, 312, 240, 12]);
    f.backdrop(holes);
    holes.forEach(function (r) { f.hole.apply(f, r); });
    if (s.chat) f.chat(1536, 812, 360, 240); else brand(f, 1536, 812, 360, 240);
    topbar(s);
    if (at["Claude Window"]) label(28, 100, "Claude");
    if (at["Demo Window"]) label(788, 100, dev.demoLabel || "Demo");
    if (s.chat) label(1540, 780, "Chat");
    var w = cam ? 392 : 728;
    label(788, 780, "Today");
    f.panel(784, 812, w, 240, 12);
    list(dev, 806, 834, w - 44, 200);
    movedFrames(f);
  }

  // One large window, with the camera, steps and chat beside it.
  function devBig(s, name, source) {
    var f = frames(), dev = s.dev || {}, cam = at["Camera"], holes = [];
    if (at[source]) holes.push([24, 132, 1456, 920, 16]);
    if (cam) holes.push([1504, 132, 392, 294, 12]);
    f.backdrop(holes);
    holes.forEach(function (r) { f.hole.apply(f, r); });
    if (s.chat) f.chat(1504, 758, 392, 294); else brand(f, 1504, 758, 392, 294);
    topbar(s);
    if (at[source]) label(28, 100, name);
    if (s.chat) label(1508, 726, "Chat");
    var y = cam ? 482 : 132;
    label(1508, y - 32, "Working On");
    f.panel(1504, y, 392, 696 - y, 12);
    if ((dev.steps || []).length) list(dev, 1526, y + 22, 348, 652 - y);
    else put(el("div", "", "Building The Relay"), 1526, y + 22, 348).style.cssText += "font-size:24px;font-weight:600";
    movedFrames(f);
  }

  function devDemo(s) {
    var f = frames(), dev = s.dev || {}, all = steps(dev), now = current(all), holes = [];
    if (at["Demo Window"]) holes.push([24, 132, 1456, 819, 16]);
    if (at["Claude Window"]) holes.push([1504, 132, 392, 490, 16]);
    f.backdrop(holes);
    holes.forEach(function (r) { f.hole.apply(f, r); });
    if (s.chat) f.chat(1504, 791, 392, 261); else brand(f, 1504, 762, 392, 290);
    topbar(s);
    if (at["Demo Window"]) label(28, 100, dev.demoLabel || "Demo");
    if (at["Claude Window"]) label(1508, 100, "Claude");
    if (s.chat) label(1508, 759, "Chat");
    var done = all.filter(function (x) { return x.done; }).length;
    f.panel(1504, 646, 392, 92, 12);
    var b = put(el("div"), 1524, 662, 352);
    b.appendChild(el("div", "d", all.length ? done + " of " + all.length + " steps done" : "Building live")).style.fontSize = "24px";
    var bar = el("div", "bar"), fill = el("b"); fill.style.width = (all.length ? 100 * done / all.length : 0) + "%";
    bar.appendChild(fill); bar.style.marginTop = "14px"; b.appendChild(bar);
    f.panel(24, 975, 1456, 77, 12);
    var r = put(el("div", "row"), 46, 975, 1412, 77);
    r.appendChild(el("span", "tag", now < 0 ? "Done" : "Now"));
    r.appendChild(el("div", "cut", now < 0 ? "Every step is finished" : all[now].text)).style.cssText = "font-size:26px;font-weight:600;flex:1";
    if (now >= 0 && all[now + 1]) r.appendChild(el("div", "cut ink2", "Next: " + all[now + 1].text)).style.cssText = "font-size:22px;max-width:520px";
    movedFrames(f);
  }

  function poster(s, part, first) {
    var a = put(el("div", "art"), 0, 0), pics = [];
    var i = first;
    VOYAGERS.forEach(function (v) { var p = img(v[0] + ".jpg"); a.appendChild(p); pics.push(p); });
    a.appendChild(el("div", "edge"));
    var c = put(el("div", "copy"), 112, 0);
    c.appendChild(img("logo-horizontal.svg"));
    c.appendChild(el("h1", "", part.title || ""));
    if (part.today) c.appendChild(el("p", "", part.today));
    if (part.minutes > 0) {
      var k = c.appendChild(el("div", "d clock"));
      var tick = function () {
        var left = Math.max(0, Math.ceil(((part.since || Date.now()) + part.minutes * 60000 - Date.now()) / 1000));
        k.textContent = left ? Math.floor(left / 60) + ":" + ("0" + left % 60).slice(-2) : "Any second now";
      };
      tick(); clockTimer = setInterval(tick, 250);
    }
    var foot = el("div", "foot", part === s.ending ? s.streamer || "" : (s.streamer ? s.streamer + "  ·  " : "") + (s.link || ""));
    root.appendChild(foot);
    var who = el("div", "who"); var n = who.appendChild(el("div", "d")), t = who.appendChild(el("p")); root.appendChild(who);
    var show = function () {
      pics.forEach(function (p, j) { p.className = j === i ? "on" : ""; });
      n.textContent = VOYAGERS[i][1]; t.textContent = VOYAGERS[i][2];
      i = (i + 1) % VOYAGERS.length;
    };
    show(); artTimer = setInterval(show, 9000);
    movedFrames(frames());
  }

  function hidden() {
    var h = put(el("div", "hide"), 0, 0);
    h.appendChild(img("mark.svg"));
    h.appendChild(el("h1", "", "Screen hidden"));
    h.appendChild(el("p", "", "Still live. The picture will be back shortly."));
  }

  function draw() {
    var s = window.RELAY_SETTINGS;
    if (!s) return;
    s0 = s;
    var here = (s.scenes || {})[own ? "own:" + own : scene] || {};
    at = here.at || {}; moved = here.frames || []; s.chat = at["Chat"];
    s.scenes = here; // the other scenes are no reason to draw again
    // The match changes often; only the gameplay scene shows it.
    var key = JSON.stringify(s, function (k, v) { return k === "game" && scene !== "gameplay" ? undefined : v; });
    if (key === shown) return;
    shown = key;
    clearInterval(artTimer); clearInterval(clockTimer);
    root.textContent = "";
    if (scene === "gameplay") gameplay(s);
    else if (scene === "dev-claude") devBig(s, "Claude", "Claude Window");
    else if (scene === "dev-tools") devBig(s, "Relay Design Tools", "Design Tools Window");
    else if (scene === "dev-both") devBoth(s);
    else if (scene === "dev-demo") devDemo(s);
    else if (scene === "starting") poster(s, s.starting || {}, 0);
    else if (scene === "break") poster(s, s.break || {}, 3);
    else if (scene === "ending") poster(s, s.ending || {}, 2);
  }

  // The hidden screen needs no settings, so it can never fail to cover.
  if (scene === "hidden") { hidden(); return; }

  function load() {
    var t = document.createElement("script");
    t.src = "/settings.js?t=" + Date.now();
    t.onload = function () { t.remove(); try { draw(); } catch (e) { console.error(e); } };
    t.onerror = function () { t.remove(); };
    document.head.appendChild(t);
  }
  load();
  setInterval(load, 1500);
})();
