"use strict";
// The Stream Deck plugin. Stream Deck starts this file and talks to it over a
// WebSocket; this file asks the stream app on the same PC (launcher/stream)
// what is going on and tells it what a key press should do. The caster keys
// (ids that begin with "cast") do the same with the game while it is casting
// (core/caster_deck.gd). It never talks to anything else.
const fs = require("node:fs");
const path = require("node:path");
const dgram = require("node:dgram");
const { spawn } = require("node:child_process");
const { NAMES, COLOR, svg } = require("./face.js");

const APP = process.env.RELAY_STREAM_APP || "http://127.0.0.1:47841";
const CAST_PORT = Number(process.env.RELAY_SPECTATOR_PORT || 47834);
const HOLD_MS = 1000;
const ANSWER_MS = 500; // how long the Spectator has to answer a press
const isCast = id => id.startsWith("cast");
const SCENES = new Set(["starting", "gameplay", "claude", "both", "demo", "tools", "break", "ending"]);
const PLAY_ONLY = new Set([...SCENES, "match", "clip", "step"]); // nothing to show or do in Cast mode

const args = {};
for (let i = 2; i < process.argv.length; i += 2) args[process.argv[i].replace(/^-+/, "")] = process.argv[i + 1];

const keys = new Map(); // context -> { id, shown, timer, holding }
let state = null; // the app's last answer, null while it is closed
let portrait = { id: "", data: "" };
let deck;
let cast = null; // The Relay Spectator's last answer, null while no match is open in it
let unanswered = 0;
let castPressed = []; // caster keys waiting for their answer, { context, what, timer }

const send = message => { if (deck.readyState === WebSocket.OPEN) deck.send(JSON.stringify(message)); };

// A caster key: the Spectator answers every packet with how things stand.
function castFace(id, s) {
  if (!s) return { status: "No Match Open", dim: true };
  const replays = s.live ? {} : { status: "Not Live", dim: true };
  switch (id) {
    case "castauto": return s.auto ? { status: "On", back: COLOR.on } : { status: "Off" };
    case "castfight": return s.fight ? { status: s.fight.split(", ").pop(), back: COLOR.on } : { status: "No Fight", dim: true };
    case "castkill": return s.live && !s.kills ? { status: "No Kills Yet", dim: true } : replays;
    case "castrecent": return replays;
    case "castspeed": return s.speed ? { status: s.speed } : replays;
    case "castback": return s.on_air ? { status: "Replay On", back: COLOR.red } : { status: s.live ? "Live" : "Not Live", dim: true };
    case "castteam": case "castplayer": case "castduel": case "castdamage": case "castgold": case "castsources":
      if (s.graphic === undefined) return { status: "Update The App", dim: true };
      if (s.graphic === id.slice(4)) return { status: s.graphic_left ? `${s.graphic_left} s Left` : "Kept Up", back: COLOR.on };
      return s.match_over ? { status: "Match Over", dim: true } : {};
    case "caststandings": return s.standings === "up" ? { status: "Showing", back: COLOR.on } : s.standings ? {} : { status: "Not Set Up", dim: true };
    case "castclean": return s.clean ? { status: "On", back: COLOR.on } : { status: "Off" };
  }
  const camera = s.cameras[Number(id.slice(-1)) - 1];
  return camera ? { status: camera } : { status: "Not Saved", dim: true };
}

const caster = dgram.createSocket("udp4");
caster.on("error", () => {}); // refused while the Spectator is closed
caster.on("message", (bytes, from) => {
  if (from.address !== "127.0.0.1" || from.port !== CAST_PORT) return;
  let s;
  try { s = JSON.parse(bytes); } catch { return; }
  if (s.v !== 1 || !Array.isArray(s.cameras)) return;
  cast = s;
  unanswered = 0;
  const press = s.did && castPressed.find(p => p.what === s.did);
  if (press) answered(press, s.ok);
  drawAll();
});
const tellCaster = what => caster.send(JSON.stringify({ v: 1, do: what }), CAST_PORT, "127.0.0.1");
function askCaster() {
  if (unanswered++ >= 2 && cast) { cast = null; drawAll(); }
  tellCaster("");
}
// A press inside a Multi Action has no key on the page to have asked first, so
// the order always goes out and silence is what shows as a failure.
function pressCast(context, id) {
  const press = { context, what: id.slice(4) };
  press.timer = setTimeout(() => answered(press, false), ANSWER_MS);
  castPressed.push(press);
  tellCaster(press.what);
}
function answered(press, ok) {
  clearTimeout(press.timer);
  castPressed = castPressed.filter(p => p !== press);
  if (!ok) send({ event: "showAlert", context: press.context });
}

// What a key looks like now, for svg() in face.js.
function face(id, s) {
  if (!s) return { status: "App Closed", dim: true };
  if (s.mode === "cast" && PLAY_ONLY.has(id)) return { status: "Casting", dim: true };
  const match = s.game.info && s.game.info.match;
  if (id === "match") {
    const me = match && match.me;
    if (!me) return { status: s.game.open ? "Not Playing" : "Game Closed", dim: true };
    return { name: `${me.kills}/${me.deaths}/${me.assists}`, picture: portrait.id === me.id ? portrait.data : "", dim: !me.alive && me.alive !== undefined };
  }
  if (s.obs !== "ready") return { status: s.obs === "closed" ? "OBS Closed" : "OBS Not Ready", dim: true };
  if (SCENES.has(id)) return s.scene === NAMES[id] ? { status: "Showing", back: COLOR.on } : {};
  switch (id) {
    case "live": return s.live ? { name: "Live", status: s.live_time, back: COLOR.red } : {};
    case "hide": return s.hidden ? { name: "Show Screen", status: "Hidden", back: COLOR.red } : {};
    case "clip": return s.clips_on ? {} : { status: match ? "Not Ready" : "Not Playing", dim: true };
    case "record": return s.recording ? { name: "Recording", status: s.record_time, back: COLOR.red } : {};
    case "mic": return s.mic ? { name: "Mic On" } : { name: "Mic Off", back: COLOR.red, crossed: true };
    case "game": return s.game_sound ? { status: "On" } : { status: "Off", dim: true, crossed: true };
    case "step": {
      const steps = s.settings.steps, done = steps.filter(x => x.done).length;
      return steps.length ? { status: `${done} of ${steps.length} Done`, dim: done === steps.length } : { status: "No Steps", dim: true };
    }
  }
  return {};
}

function draw(context) {
  const key = keys.get(context);
  if (!key) return;
  const picture = svg(key.id, key.holding ? { name: state && state.live ? "End Stream" : "", status: "Keep Holding", back: COLOR.on } : isCast(key.id) ? castFace(key.id, cast) : face(key.id, state));
  if (picture === key.shown) return;
  key.shown = picture;
  send({ event: "setImage", context, payload: { image: "data:image/svg+xml," + encodeURIComponent(picture), target: 0 } });
}
const drawAll = () => { for (const context of keys.keys()) draw(context); };

async function look() {
  try {
    state = await (await fetch(APP + "/api/state", { signal: AbortSignal.timeout(3000) })).json();
    const me = state.game.info && state.game.info.match && state.game.info.match.me;
    if (me && me.id !== portrait.id && /^[a-z0-9_]+$/.test(me.id)) {
      const got = await fetch(`${APP}/overlay/portraits/${me.id}.png`, { signal: AbortSignal.timeout(3000) });
      portrait = { id: me.id, data: got.ok ? "data:image/png;base64," + Buffer.from(await got.arrayBuffer()).toString("base64") : "" };
    }
  } catch {
    state = null;
  }
  drawAll();
}

async function tell(action, value = "") {
  const answer = await (await fetch(APP + "/api/do", { method: "POST", body: JSON.stringify({ action, value }), signal: AbortSignal.timeout(20000) })).json();
  if (!answer.ok) throw new Error(answer.error);
}

// The app notes where it is each time it runs. Relay Stream is the older app,
// for a PC that doesn't have the new one yet.
function findApp() {
  for (const [folder, name] of [["RelaySpectator", /^relayspectator.*\.exe$/i], ["RelayStream", /^relaystream.*\.exe$/i]]) {
    try {
      const exe = fs.readFileSync(path.join(process.env.LOCALAPPDATA || "", folder, "app-path.txt"), "utf8").trim();
      if (name.test(path.basename(exe)) && fs.existsSync(exe)) return exe;
    } catch {} // that app never ran here
  }
  throw new Error("The app was not found. Open it once by hand");
}
function openApp() {
  const exe = findApp();
  spawn(exe, { detached: true, stdio: "ignore" }).on("error", e => log(e)).unref();
}

async function press(id) {
  if (!state) return openApp();
  if (id === "match") return;
  if (state.obs === "closed") return tell("start_obs");
  if (SCENES.has(id)) return tell("scene", NAMES[id]);
  if (id === "mic" || id === "game") return tell("sound", id);
  await tell(id === "step" ? "next_step" : id);
  return id === "clip";
}

const log = e => send({ event: "logMessage", payload: { message: String(e && e.message || e) } });

async function run(context, id) {
  try {
    // Hidden multi-action keys can outlive the visible-key polling loop.
    if (!keys.has(context)) await look();
    if (await press(id)) send({ event: "showOk", context });
  } catch (e) {
    log(e);
    send({ event: "showAlert", context });
  }
  await look();
}

function onEvent(m) {
  const id = (m.action || "").split(".").pop(), key = keys.get(m.context);
  switch (m.event) {
    case "willAppear":
      if (!NAMES[id]) return;
      keys.set(m.context, { id, shown: "", timer: null, holding: false });
      draw(m.context);
      if (isCast(id)) tellCaster("");
      return;
    case "willDisappear":
      if (key) clearTimeout(key.timer);
      keys.delete(m.context);
      return;
    case "keyDown":
      // Going live and ending the stream take a one second hold, so a stray
      // press can't do either. A multi action has no hold.
      if (key && id === "live" && state && state.obs !== "closed" && !(m.payload && m.payload.isInMultiAction)) {
        key.holding = true;
        key.timer = setTimeout(() => { key.holding = false; run(m.context, id); }, HOLD_MS);
        draw(m.context);
        return;
      }
      if (isCast(id)) pressCast(m.context, id);
      else if (NAMES[id]) run(m.context, id);
      return;
    case "keyUp":
      if (key && key.holding) {
        clearTimeout(key.timer);
        key.holding = false;
        draw(m.context);
      }
      return;
    case "systemDidWakeUp":
      look();
  }
}

deck = new WebSocket("ws://127.0.0.1:" + args.port);
deck.onopen = () => {
  send({ event: args.registerEvent, uuid: args.pluginUUID });
  look();
  setInterval(() => {
    const ids = [...keys.values()].map(k => k.id);
    if (ids.some(isCast)) askCaster();
    if (ids.some(id => !isCast(id))) look();
  }, 1000);
};
deck.onmessage = e => { try { onEvent(JSON.parse(e.data)); } catch (err) { log(err); } };
deck.onclose = () => process.exit(0);
