"use strict";
// Relay Stream's Stream Deck plugin. Stream Deck starts this file and talks to
// it over a WebSocket; this file asks the Relay Stream app on the same PC what
// is going on and tells it what a key press should do. It never talks to
// anything else.
const fs = require("node:fs");
const path = require("node:path");
const { spawn } = require("node:child_process");
const icons = require("./icons.js");

const APP = process.env.RELAY_STREAM_APP || "http://127.0.0.1:47841";
const HOLD_MS = 1000;
const SCENES = { starting: "Starting Soon", gameplay: "Gameplay", claude: "Claude Big", both: "Claude + Demo", demo: "Demo Big", break: "Break", ending: "Ending" };
const NAMES = { ...SCENES, match: "Match", live: "Go Live", hide: "Hide Screen", clip: "Save Clip", record: "Record", mic: "Mic", game: "Game Sound", step: "Next Step" };
const COLOR = { back: "#121829", on: "#7650E8", red: "#C9353B", ink: "#E8ECF4", dim: "#77829C" };

const args = {};
for (let i = 2; i < process.argv.length; i += 2) args[process.argv[i].replace(/^-+/, "")] = process.argv[i + 1];

const keys = new Map(); // context -> { id, shown, timer, holding }
let state = null; // the app's last answer, null while it is closed
let portrait = { id: "", data: "" };
let deck;

const send = message => { if (deck.readyState === WebSocket.OPEN) deck.send(JSON.stringify(message)); };
const escape = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

// What a key looks like now: { words, back, dim, picture }.
function face(id, s) {
  if (!s) return { words: ["Open App"], dim: true };
  if (id === "match") {
    const me = s.game.info && s.game.info.match && s.game.info.match.me;
    if (!me) return { words: [s.game.open ? "No Match" : "Game Closed"], dim: true };
    return { words: [`${me.kills}/${me.deaths}/${me.assists}`], picture: portrait.id === me.id ? portrait.data : "", dim: !me.alive && me.alive !== undefined };
  }
  if (s.obs !== "ready") return { words: [s.obs === "closed" ? "Start OBS" : "OBS Not Ready"], dim: true };
  if (SCENES[id]) return { words: [SCENES[id]], back: s.scene === SCENES[id] ? COLOR.on : undefined };
  switch (id) {
    case "live": return s.live ? { words: [s.live_time], back: COLOR.red } : { words: ["Go Live"] };
    case "hide": return s.hidden ? { words: ["Hidden"], back: COLOR.red } : { words: ["Hide Screen"] };
    case "clip": return { words: ["Save Clip"], dim: !s.clips_on };
    case "record": return s.recording ? { words: [s.record_time], back: COLOR.red } : { words: ["Record"] };
    case "mic": return s.mic ? { words: ["Mic On"] } : { words: ["Mic Off"], back: COLOR.red, crossed: true };
    case "game": return s.game_sound ? { words: ["Sound On"] } : { words: ["Sound Off"], dim: true, crossed: true };
    case "step": {
      const steps = s.settings.steps, done = steps.filter(x => x.done).length;
      return steps.length ? { words: [`${done} of ${steps.length}`], dim: done === steps.length } : { words: ["No Steps"], dim: true };
    }
  }
  return { words: [NAMES[id]] };
}

function svg(id, f) {
  const ink = f.dim ? COLOR.dim : COLOR.ink;
  const text = f.words[0], size = text.length > 11 ? 19 : text.length > 8 ? 22 : 27;
  const art = f.picture
    ? `<image x="22" y="4" width="100" height="100" xlink:href="${f.picture}"${f.dim ? ' opacity="0.4"' : ""}/>`
    : `<g fill="none" stroke="${ink}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">${icons[id].replaceAll("#fff", ink)}${f.crossed ? '<path d="M42 30l60 62"/>' : ""}</g>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="144" height="144" viewBox="0 0 144 144"><rect width="144" height="144" fill="${f.back || COLOR.back}"/>${art}<text x="72" y="130" text-anchor="middle" font-family="Arial, sans-serif" font-weight="bold" font-size="${size}" fill="${ink}">${escape(text)}</text></svg>`;
}

function draw(context) {
  const key = keys.get(context);
  if (!key) return;
  const picture = svg(key.id, key.holding ? { words: ["Hold"], back: COLOR.on } : face(key.id, state));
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

// The app notes where it is each time it runs.
function openApp() {
  const file = path.join(process.env.LOCALAPPDATA || "", "RelayStream", "app-path.txt");
  const exe = fs.readFileSync(file, "utf8").trim();
  if (path.basename(exe).toLowerCase() !== "relaystream.exe" && !/^relaystream.*\.exe$/i.test(path.basename(exe))) throw new Error("Not the app: " + exe);
  spawn(exe, { detached: true, stdio: "ignore" }).on("error", e => log(e)).unref();
}

async function press(id) {
  if (!state) return openApp();
  if (id === "match") return;
  if (state.obs === "closed") return tell("start_obs");
  if (SCENES[id]) return tell("scene", SCENES[id]);
  if (id === "mic" || id === "game") return tell("sound", id);
  return tell(id === "step" ? "next_step" : id);
}

const log = e => send({ event: "logMessage", payload: { message: String(e && e.message || e) } });

async function run(context, id) {
  try {
    await press(id);
    if (id === "clip" && state) send({ event: "showOk", context });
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
      if (!icons[id]) return;
      keys.set(m.context, { id, shown: "", timer: null, holding: false });
      draw(m.context);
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
      if (icons[id]) run(m.context, id);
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
  setInterval(() => { if (keys.size) look(); }, 1000);
};
deck.onmessage = e => { try { onEvent(JSON.parse(e.data)); } catch (err) { log(err); } };
deck.onclose = () => process.exit(0);
