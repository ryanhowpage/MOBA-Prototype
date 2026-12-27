// Small helpers for the manager page and the desk. Text from the service only
// ever goes in through el(), which uses text nodes, never HTML.
import { safeLink, clock } from "/static/rules.js";

export const $ = id => document.getElementById(id);

export function el(tag, props = {}, ...children) {
  const node = document.createElement(tag);
  setProps(node, props);
  node.append(...children.flat(Infinity).filter(c => c !== null && c !== undefined && c !== false));
  return node;
}

function setProps(node, props) {
  for (const [key, value] of Object.entries(props)) {
    if (value === null || value === undefined || value === false) continue;
    if (key === "class") node.setAttribute("class", value);
    else if (key.startsWith("on")) node.addEventListener(key.slice(2), value);
    else if (key in node && key !== "list" && !key.includes("-") && node.namespaceURI !== SVG) node[key] = value;
    else node.setAttribute(key, value === true ? "" : value);
  }
}

const SVG = "http://www.w3.org/2000/svg";
export function svg(tag, props = {}, ...children) {
  const node = document.createElementNS(SVG, tag);
  setProps(node, props);
  node.append(...children);
  return node;
}

const ICONS = { plus: "M10 4v12M4 10h12", close: "M5 5l10 10M15 5L5 15", up: "M4 13l6-6 6 6", down: "M4 7l6 6 6-6" };
export function icon(name) {
  return svg("svg", { viewBox: "0 0 20 20", "aria-hidden": "true" },
    svg("path", { d: ICONS[name], fill: "none", stroke: "currentColor", "stroke-width": "2.2", "stroke-linecap": "round" }));
}

// A button that can't be pressed twice while its work runs. It isn't disabled
// meanwhile, because that would take the keyboard focus away.
export function button(label, run, props = {}) {
  const node = el("button", { type: "button", ...props, class: `btn ${props.class || ""}` }, label);
  let busy = false;
  node.addEventListener("click", async event => {
    if (busy) return;
    busy = true;
    try {
      await run(event);
    } finally {
      busy = false;
    }
  });
  return node;
}

export function link(label, href, props = {}) {
  return el("a", { href, ...props, class: `btn ${props.class || ""}` }, label);
}

export function replayLink(address, props = {}) {
  const href = safeLink(address);
  return href && link("Watch The Replay", href, { target: "_blank", rel: "noopener noreferrer", ...props });
}

// ------------------------------------------------------------ the service

export class ServiceError extends Error {
  constructor(message, status) {
    super(message);
    this.status = status;
  }
}

export async function call(path, key, body) {
  const headers = {};
  if (key) headers.Authorization = `Bearer ${key}`;
  if (body !== undefined) headers["Content-Type"] = "application/json";
  let response;
  try {
    response = await fetch(path, {
      method: body === undefined ? "GET" : "POST", headers, cache: "no-store", redirect: "error", credentials: "omit",
      body: body === undefined ? undefined : JSON.stringify(body), signal: AbortSignal.timeout(path.endsWith("/start") ? 240000 : 20000), // A round answers once its servers are up.
    });
  } catch {
    throw new ServiceError("The Manager Night service can't be reached. Check your connection and try again.", 0);
  }
  const data = await response.json().catch(() => null);
  if (!response.ok || !data) {
    const text = data && typeof data.error === "string" ? data.error : `The service answered with error ${response.status}. Try again in a moment.`;
    throw new ServiceError(text, response.ok ? 502 : response.status);
  }
  return data;
}

// A code or key as pasted; a header can only carry plain characters.
export function cleanKey(text) {
  return text.replace(/[^\x21-\x7E]/g, "");
}

// ------------------------------------------------------------ Voyagers

let roster = [];
export async function loadVoyagers() {
  roster = await call("/static/voyagers.json").catch(() => []);
}
export const voyagers = () => roster;
export function voyager(id) {
  return roster.find(v => v.id === id) || { id, name: id, class: "", unknown: true };
}
export function portrait(id, props = {}) {
  const known = voyager(id);
  const image = el("img", { alt: known.name, draggable: false, width: 104, height: 104, decoding: "async", ...props });
  // An older page may not know a new Voyager: the box then stays plain.
  if (/^[a-z0-9_]{1,40}$/.test(id)) image.src = `/static/portraits/${id}.webp`;
  return image;
}

// ------------------------------------------------------------ dialogs

// Opens a dialog and resolves with its return value when it closes.
export function openDialog(dialog) {
  const back = document.activeElement;
  document.body.append(dialog);
  dialog.showModal();
  return new Promise(resolve => dialog.addEventListener("close", () => {
    dialog.remove();
    if (back && back.isConnected) back.focus({ preventScroll: true });
    resolve(dialog.returnValue);
  }, { once: true }));
}

let dialogs = 0;
export function makeDialog(title, props, ...content) {
  const id = `dialog-${++dialogs}`;
  const dialog = el("dialog", { "aria-labelledby": id, ...props },
    el("div", { class: "dialog-head" }, el("h2", { id }, title),
      button(icon("close"), () => dialog.close(), { class: "icon quiet", "aria-label": "Close" })),
    ...content);
  return dialog;
}

// Asks before something that can't be undone. `work` runs while the dialog is
// open, so an error shows next to the button that caused it.
export async function confirmDialog({ title, body = [], label, danger, fields = [], work = async () => {} }) {
  const error = el("p", { class: "error", role: "alert" });
  const submit = el("button", { class: `btn ${danger ? "danger" : "primary"}` }, label);
  const form = el("form", {}, ...body, ...fields.map(f => f.node), error,
    el("div", { class: "btns" }, submit, button("Cancel", () => dialog.close())));
  const dialog = makeDialog(title, { class: "small-dialog" }, form);
  form.addEventListener("submit", async event => {
    event.preventDefault();
    submit.disabled = true;
    error.textContent = "";
    try {
      await work(Object.fromEntries(fields.map(f => [f.key, f.input.value.trim()])));
      dialog.close("yes");
    } catch (problem) {
      error.textContent = problem.message;
    } finally {
      submit.disabled = false;
    }
  });
  return await openDialog(dialog) === "yes";
}

export function field(key, label, input) {
  return { key, input, node: el("label", { class: "field" }, label, input) };
}

// ------------------------------------------------------------ shared pieces

export function copyBox(label, value) {
  const copy = button("Copy", async () => {
    const done = await copyText(value);
    copy.textContent = done ? "Copied" : "Copy Failed";
    setTimeout(() => { copy.textContent = "Copy"; }, 1800);
  }, { "aria-label": `Copy ${label}` });
  return el("div", { class: "copy" }, el("div", {}, el("small", {}, label), el("code", {}, value)), copy);
}

export async function copyText(value) {
  try {
    await navigator.clipboard.writeText(value);
    return true;
  } catch {
    // The clipboard needs https. On a plain address, the old way still works.
    const box = el("textarea", { value, readOnly: true, class: "sr" });
    (document.querySelector("dialog[open]") || document.body).append(box);
    box.select();
    const done = document.execCommand("copy");
    box.remove();
    return done;
  }
}

// How to watch a live match, with the address split the way the game asks.
export function watchPanel(connect, password) {
  const address = String(connect || ""), cut = address.lastIndexOf(":");
  const boxes = cut > 0 ? [copyBox("Server Address", address.slice(0, cut)), copyBox("Port", address.slice(cut + 1))]
    : address ? [copyBox("Server Address", address)] : [];
  if (password) boxes.push(copyBox("Password", String(password)));
  return el("div", {},
    el("ol", { class: "steps soft" },
      el("li", {}, "Open The Relay, choose Play and then Online."),
      el("li", {}, "Turn on Direct Connect / Host (LAN)."),
      el("li", {}, "Enter these details and choose Spectate.")),
    el("div", { class: "copies" }, boxes));
}

export const teamName = (night, id) => night.teams.find(t => t.id === id)?.name || "To Be Decided";

export function matchTitle(match) {
  return match.stage === "final" ? `Final, Game ${match.round}` : `Round ${match.round}`;
}

const STATUS = { waiting: ["Waiting", ""], ready: ["Up Next", ""], live: ["Live", "live"], done: ["Finished", "good"] };
export function statusTag(status) {
  const [label, look] = STATUS[status] || [status, ""];
  return el("span", { class: `tag ${look}` }, label);
}

// How a match ended, in one sentence.
export function resultText(night, match) {
  const winner = teamName(night, match.winner);
  if (match.decided_by === "award") return `The desk awarded this match to ${winner}.${match.reason ? ` Reason: ${match.reason}` : ""}`;
  const how = { referee: " The referee decided it.", surrender: " The other team surrendered." }[match.decided_by] || "";
  return `${winner} won in ${clock(match.duration || 0)}.${how}`;
}

export function standingsTable(night, mine) {
  const rows = night.standings.map(row => el("tr", { class: row.team === mine ? "mine" : "" },
    el("td", { class: "left" }, String(row.place)),
    el("td", { class: "left" }, teamName(night, row.team), row.team === mine && el("span", { class: "sr" }, " (your team)")),
    el("td", {}, String(row.wins)), el("td", {}, String(row.losses)),
    el("td", {}, `${row.kill_diff > 0 ? "+" : ""}${row.kill_diff}`)));
  return el("table", {}, el("thead", {}, el("tr", {}, el("th", { class: "left" }, "Place"), el("th", { class: "left" }, "Team"),
    el("th", {}, "Won"), el("th", {}, "Lost"), el("th", {}, "Kills +/-"))), el("tbody", {}, rows));
}

// Puts new content in a box only when it changed, so a refresh doesn't drop
// the reader's focus, scroll or an open section.
const shown = new WeakMap();
export function renderWhenChanged(host, data, build) {
  const key = JSON.stringify(data);
  if (shown.get(host) === key) return;
  shown.set(host, key);
  host.replaceChildren(...[build()].flat(Infinity).filter(Boolean));
}
export function forget(host) {
  shown.delete(host);
  host.replaceChildren();
}
