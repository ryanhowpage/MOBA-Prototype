"use strict";
// Draws a key, 144 x 144: what is going on at the top, the picture, and the
// key's name at the bottom. The name always stays, so a key can be told apart
// while the app or OBS is closed. build.py draws the resting pictures with it.
const icons = require("./icons.js");

const NAMES = {
  match: "Match", live: "Go Live", hide: "Hide Screen", clip: "Save Clip", record: "Record", mic: "Mic", game: "Game Sound", step: "Next Step",
  starting: "Starting Soon", gameplay: "Gameplay", claude: "Claude Big", both: "Claude + Demo", demo: "Demo Big", tools: "Design Tools", break: "Break", ending: "Ending",
  castauto: "Auto Camera", castfight: "Go To Fight", castkill: "Replay Kill", castrecent: "Replay 10s", castspeed: "Replay Speed", castback: "Back To Live", castclean: "Clean Shot",
  castteam: "Team Stats", castplayer: "Player Card", castduel: "Head To Head", castdamage: "Damage", castgold: "Gold Story", castsources: "Gold Sources", caststandings: "Standings",
  castcam1: "Camera 1", castcam2: "Camera 2", castcam3: "Camera 3", castcam4: "Camera 4",
};
const COLOR = { back: "#121829", on: "#7650E8", red: "#C9353B", ink: "#E8ECF4", dim: "#77829C" };

const escape = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
const line = (text, y, size, ink) => `<text x="72" y="${y}" text-anchor="middle" font-family="Arial, sans-serif" font-weight="bold" font-size="${size}" fill="${ink}">${escape(text)}</text>`;

// Two words go on two lines when one line would be too small to read.
function split(name) {
  if (name.length <= 8) return [name];
  const at = name.lastIndexOf(" ");
  return at < 0 ? [name] : [name.slice(0, at), name.slice(at + 1)];
}

// f: { name, status, back, dim, crossed, picture }, all optional.
function svg(id, f = {}) {
  const ink = f.dim ? COLOR.dim : COLOR.ink, words = split(f.name || NAMES[id]);
  const top = f.status ? 27 : 6, bottom = words.length > 1 ? 84 : 108;
  // The drawings fill about 26 to 98 of their 144 units.
  const size = bottom - top, scale = Math.min(1, size / 78), y = (top + bottom) / 2;
  const art = f.picture
    ? `<image x="${72 - size / 2}" y="${top}" width="${size}" height="${size}" xlink:href="${f.picture}"${f.dim ? ' opacity="0.4"' : ""}/>`
    : `<g transform="translate(72 ${y}) scale(${scale.toFixed(3)}) translate(-72 -61)" fill="none" stroke="${ink}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">${icons[id].replaceAll("#fff", ink)}${f.crossed ? '<path d="M42 30l60 62"/>' : ""}</g>`;
  const longest = Math.max(...words.map(w => w.length));
  const text = longest > 9 ? 23 : 27;
  return `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="144" height="144" viewBox="0 0 144 144"><rect width="144" height="144" fill="${f.back || COLOR.back}"/>${f.status ? line(f.status, 22, 19, ink) : ""}${art}${words.map((w, i) => line(w, 134 - 26 * (words.length - 1 - i), text, ink)).join("")}</svg>`;
}

module.exports = { NAMES, COLOR, svg };
