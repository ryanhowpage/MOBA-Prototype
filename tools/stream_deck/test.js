"use strict";
// Runs the plugin against a stand-in for the Stream Deck software and for the
// app: `NODE_PATH=<folder>/node_modules node test.js [keys.html]`. Needs `ws`.
// With a file name it also writes a page showing every key it drew.
const assert = require("node:assert");
const http = require("node:http");
const dgram = require("node:dgram");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawn } = require("node:child_process");
const { WebSocketServer } = require("ws");

const orders = [];
let state = null, refuse = false;
const app = http.createServer((q, r) => {
  if (q.url === "/api/state") {
    if (!state) return q.socket.destroy();
    return r.end(JSON.stringify(state));
  }
  if (q.url.startsWith("/overlay/portraits/")) return r.end(fs.readFileSync(__dirname + "/../../art/portraits_broadcast/keel.png"));
  let body = "";
  q.on("data", d => body += d).on("end", () => {
    assert.equal(q.headers.origin, undefined, "a web page's Origin would be refused by the app");
    orders.push(JSON.parse(body));
    r.end(JSON.stringify(refuse ? { ok: false, error: "no" } : { ok: true }));
  });
});
// A stand-in for The Relay Spectator, quiet until `watching` is set.
const castOrders = [];
let watching = null;
const spectator = dgram.createSocket("udp4");
spectator.on("message", (bytes, from) => {
  const m = JSON.parse(bytes);
  if (m.do) castOrders.push(m.do);
  if (watching) spectator.send(JSON.stringify({ v: 1, did: m.do, ok: !refuse, ...watching }), from.port, from.address);
});
const wait = ms => new Promise(f => setTimeout(f, ms));
const ready = {
  obs: "ready", scene: "Gameplay", live: false, live_time: "0:00", hidden: false, recording: false, record_time: "0:00", mic: true, game_sound: true, clips_on: true,
  settings: { steps: [{ text: "a", done: true }, { text: "b", done: false }] },
  game: { open: true, info: { match: { me: { id: "keel", voyager: "Keel", kills: 4, deaths: 1, assists: 7, alive: true } } } },
};

// Stand-ins for the two apps: each writes its name when it is opened.
const home = fs.mkdtempSync(path.join(os.tmpdir(), "deck-"));
const opened = () => { try { return fs.readFileSync(home + "/opened", "utf8").trim(); } catch { return ""; } finally { fs.rmSync(home + "/opened", { force: true }); } };
function install(folder, name) {
  const exe = path.join(home, name);
  fs.writeFileSync(exe, `#!/bin/sh\necho ${name.replaceAll(" ", "_").replace(/[()]/g, "")} > "${home}/opened"\n`, { mode: 0o755 });
  fs.mkdirSync(path.join(home, folder), { recursive: true });
  fs.writeFileSync(path.join(home, folder, "app-path.txt"), exe + "\n");
}

app.listen(0, "127.0.0.1", async () => {
  await new Promise(f => spectator.bind(0, "127.0.0.1", f));
  const deck = new WebSocketServer({ port: 0, host: "127.0.0.1" });
  await new Promise(f => deck.on("listening", f));
  const joined = new Promise(f => deck.on("connection", f));
  const plugin = spawn(process.execPath, [__dirname + "/com.relaymoba.stream.sdPlugin/plugin.js", "-port", deck.address().port, "-pluginUUID", "U", "-registerEvent", "registerPlugin", "-info", "{}"],
    { stdio: "inherit", env: { ...process.env, RELAY_STREAM_APP: "http://127.0.0.1:" + app.address().port, RELAY_SPECTATOR_PORT: spectator.address().port, LOCALAPPDATA: home } });
  const s = await joined, got = [], shown = {};
  s.on("message", d => { const m = JSON.parse(d); got.push(m); if (m.event === "setImage") shown[m.context] = decodeURIComponent(m.payload.image.split(",").slice(1).join(",")); });
  const fire = (event, id) => s.send(JSON.stringify({ event, context: id, action: "com.relaymoba.stream." + id, payload: {} }));
  const has = (id, ...texts) => texts.forEach(text => assert.ok(shown[id].includes(">" + text + "<"), id + " should say " + text + ": " + (shown[id].match(/<text.*/) || [""])[0]));
  // Every key keeps its own name, whatever it reports.
  const named = () => manifest.Actions.forEach(a => { const id = a.UUID.split(".").pop(); has(id, ...(a.Name.length <= 8 || !a.Name.includes(" ") ? [a.Name] : [a.Name.slice(0, a.Name.lastIndexOf(" ")), a.Name.split(" ").pop()].filter(Boolean))); });
  const page = [];
  const snap = title => page.push("<h2>" + title + "</h2>" + Object.values(shown).join(" "));
  const manifest = JSON.parse(fs.readFileSync(__dirname + "/com.relaymoba.stream.sdPlugin/manifest.json"));
  const ids = manifest.Actions.map(a => a.UUID.split(".").pop());

  await wait(200);
  assert.deepEqual(got[0], { event: "registerPlugin", uuid: "U" });
  ids.forEach(id => fire("willAppear", id));
  await wait(200);
  ids.forEach(id => has(id, id.startsWith("cast") ? "No Match Open" : "App Closed"));
  named();
  snap("App closed");
  fire("keyDown", "mic");
  await wait(200);
  assert.ok(got.some(m => m.event === "showAlert"), "the app can't be found: the key says so");
  const opens = async () => { fire("keyDown", "mic"); await wait(300); return opened(); };
  install("RelayStream", "RelayStream (1).exe");
  assert.equal(await opens(), "RelayStream_1.exe", "without the new app the older one opens");
  install("RelaySpectator", "Other.exe");
  assert.equal(await opens(), "RelayStream_1.exe", "nothing but the app is ever opened");
  install("RelaySpectator", "RelaySpectator.exe");
  assert.equal(await opens(), "RelaySpectator.exe", "the new app comes first");
  fs.rmSync(home + "/RelaySpectator.exe");
  assert.equal(await opens(), "RelayStream_1.exe", "an app that was removed is passed over");

  state = { ...ready, obs: "closed" };
  await wait(1300);
  has("mic", "OBS Closed", "Mic"); has("live", "Go Live");
  snap("OBS closed");
  fire("keyDown", "mic");
  await wait(150);
  assert.deepEqual(orders.pop(), { action: "start_obs", value: "" });

  fire("keyDown", "clip");
  await wait(150);
  assert.equal(orders.pop().action, "start_obs");
  assert.ok(!got.some(m => m.event === "showOk"), "starting OBS did not save a clip");

  state = ready;
  s.send(JSON.stringify({ event: "keyDown", context: "hidden", action: "com.relaymoba.stream.clip", payload: { isInMultiAction: true } }));
  await wait(200);
  assert.equal(orders.pop().action, "clip");
  assert.ok(got.some(m => m.event === "showOk" && m.context === "hidden"));

  state = { ...ready, obs: "other" };
  await wait(1300);
  orders.length = 0;
  fire("keyDown", "live"); await wait(200); fire("keyUp", "live"); await wait(900);
  assert.equal(orders.length, 0, "the hold also counts while OBS is not ready");

  state = ready;
  await wait(1300);
  has("match", "4/1/7"); has("step", "1 of 2 Done", "Next", "Step"); has("both", "Claude +", "Demo"); has("gameplay", "Showing", "Gameplay"); has("game", "Game", "Sound", "On"); has("mic", "Mic On"); has("live", "Go Live");
  assert.ok(shown.match.includes("data:image/png;base64,"), "portrait");
  assert.ok(shown.gameplay.includes("#7650E8") && !shown.demo.includes("#7650E8"), "only the showing scene is lit");
  snap("Ready");
  orders.length = 0;
  for (const [id, action, value] of [["claude", "scene", "Claude Big"], ["both", "scene", "Claude + Demo"], ["hide", "hide", ""], ["clip", "clip", ""], ["record", "record", ""], ["mic", "sound", "mic"], ["game", "sound", "game"], ["step", "next_step", ""]]) {
    fire("keyDown", id); fire("keyUp", id);
    await wait(80);
    assert.deepEqual(orders.pop(), { action, value }, id);
  }
  fire("keyDown", "live"); await wait(300); has("live", "Keep Holding", "Go Live"); fire("keyUp", "live"); await wait(900);
  assert.equal(orders.length, 0, "a short press must not go live");
  fire("keyDown", "live"); await wait(1200); fire("keyUp", "live");
  assert.deepEqual(orders.pop(), { action: "live", value: "" });
  got.length = 0; refuse = true;
  fire("keyDown", "clip"); await wait(150);
  assert.ok(got.some(m => m.event === "showAlert") && !got.some(m => m.event === "showOk"), "a refusal shows");

  state = { ...ready, mode: "cast", scene: "Match", settings: { steps: [] }, game: { open: false } };
  await wait(1300);
  for (const id of ["gameplay", "clip", "step", "match"]) has(id, "Casting");
  has("mic", "Mic On"); has("live", "Go Live"); has("hide", "Hide");
  snap("Cast mode");
  got.length = 0; orders.length = 0;
  fire("keyDown", "gameplay"); await wait(150);
  assert.deepEqual(orders.pop(), { action: "scene", value: "Gameplay" });
  assert.ok(got.some(m => m.event === "showAlert" && m.context === "gameplay"), "a scene key can't do anything while casting, and says so");

  state = { ...ready, live: true, live_time: "1:02:09", hidden: true, scene: "Screen Hidden", mic: false, game_sound: false, recording: true, record_time: "12:40", clips_on: false };
  await wait(1300);
  has("live", "1:02:09", "Live"); has("hide", "Hidden", "Show", "Screen"); has("mic", "Mic Off"); has("record", "12:40", "Recording");
  snap("Live, screen hidden, mic off");
  state = null;
  await wait(1300);
  has("live", "App Closed", "Go Live");
  has("castkill", "No Match Open");

  // The caster keys work without the stream app.
  refuse = false;
  watching = { live: true, on_air: false, speed: "0.5x", kills: 0, auto: true, clean: false, fight: "Top Lane, 2 vs 3", cameras: ["Middle", "Leviathan"], graphic: "player", graphic_left: 8, standings: "ready", match_over: false };
  await wait(1300);
  has("castauto", "On", "Auto", "Camera"); has("castfight", "2 vs 3", "Go To", "Fight"); has("castkill", "No Kills Yet"); has("castspeed", "0.5x"); has("castback", "Live"); has("castcam2", "Leviathan", "Camera 2"); has("castcam3", "Not Saved");
  has("castplayer", "8 s Left", "Player", "Card"); has("castduel", "Head To", "Head"); has("castdamage", "Damage"); has("castsources", "Gold", "Sources");
  assert.ok(shown.castplayer.includes("#7650E8") && !shown.castteam.includes("#7650E8") && !shown.caststandings.includes("#7650E8"), "only the graphic that is up is lit");
  snap("Casting");
  orders.length = 0;
  for (const what of ["auto", "fight", "kill", "recent", "speed", "back", "clean", "team", "player", "duel", "damage", "gold", "sources", "standings", "cam1", "cam4"]) {
    fire("keyDown", "cast" + what); fire("keyUp", "cast" + what);
    await wait(60);
    assert.equal(castOrders.pop(), what);
  }
  assert.equal(orders.length, 0, "the stream app hears nothing of it");
  watching = { ...watching, on_air: true, kills: 2, graphic: "team", graphic_left: 0, standings: "up", match_over: true };
  await wait(1300);
  has("castback", "Replay On"); assert.ok(!shown.castkill.includes("No Kills"));
  has("castteam", "Kept Up"); has("caststandings", "Showing"); has("castgold", "Match Over");
  snap("Replay on the air");
  got.length = 0; refuse = true;
  fire("keyDown", "castfight"); await wait(150);
  assert.ok(got.some(m => m.event === "showAlert" && m.context === "castfight"), "an order that can't be done shows");
  refuse = false;
  // A Multi Action's keys never appear on the page.
  for (const id of ids.filter(id => id.startsWith("cast"))) fire("willDisappear", id);
  watching = null;
  await wait(1200);
  got.length = 0; castOrders.length = 0;
  fire("keyDown", "castkill"); await wait(700);
  assert.ok(got.some(m => m.event === "showAlert" && m.context === "castkill"), "a press nobody answers shows");
  watching = { live: true, on_air: false, speed: "0.5x", kills: 2, auto: true, clean: false, fight: "", cameras: [] }; // an older Spectator
  got.length = 0; castOrders.length = 0;
  fire("keyDown", "castkill"); fire("keyDown", "castspeed"); await wait(700);
  assert.deepEqual(castOrders, ["kill", "speed"]);
  assert.ok(!got.some(m => m.event === "showAlert"), "a Multi Action works with no caster key on the page");
  fire("willAppear", "castauto"); await wait(200);
  has("castauto", "On");
  fire("willAppear", "castgold"); await wait(200);
  has("castgold", "Update The App");
  watching = null;
  await wait(4300);
  has("castauto", "No Match Open");
  if (process.argv[2]) fs.writeFileSync(process.argv[2], "<body style='background:#000;color:#fff;font-family:Arial'>" + page.join(""));
  const ended = new Promise(f => plugin.on("exit", f));
  s.close();
  assert.equal(await ended, 0, "ends with the Stream Deck software");
  console.log("Stream Deck plugin: PASS");
  fs.rmSync(home, { recursive: true });
  process.exit(0);
});
