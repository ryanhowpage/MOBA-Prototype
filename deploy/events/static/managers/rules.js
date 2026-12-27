// The team sheet's rules and wording, shared by every part of the pages. The
// service checks each sheet again (deploy/events/manager_night.py).

export const SKILLS = [
  ["farming", "Farming", "How few last hits and camps they miss."],
  ["reactions", "Reactions", "How quickly they act and cast."],
  ["fight_sense", "Fight Sense", "How well they judge whether a fight is winnable."],
  ["map_sense", "Map Sense", "How many wards they place, how far away they notice enemies and how readily they help teammates."],
];
export const PLAN = [
  ["group_up", "Group Up", "Late", "Early", "How early the team leaves the lanes and moves as one group."],
  ["objectives", "Neutral Objectives", "Give Up", "Contest", "Whether the team gives up neutral objectives or fights for them."],
  ["towers", "Towers", "Farm First", "Push First", "Whether the team farms first or attacks towers first."],
];
export const STYLE = ["Style", "Cautious", "Bold", "Cautious players fight only when it looks good for them. Bold players take risks. It costs no points."];
export const LANES = { top: "Top", jungle: "Jungle", mid: "Mid", bottom: "Bottom" };
export const COST = [0, 0, 1, 2, 4, 6];
export const BUDGET = 40;
export const MAX_POOL = 3;
export const MAX_BANS = 5;
export const MAP = "Relay Prime 5v5";

export const copyOf = value => JSON.parse(JSON.stringify(value));

// Same content, whatever order the keys came in.
export function same(a, b) {
  if (a === b) return true;
  if (!a || !b || typeof a !== "object" || typeof b !== "object" || Array.isArray(a) !== Array.isArray(b)) return false;
  const keys = Object.keys(a);
  return keys.length === Object.keys(b).length && keys.every(key => same(a[key], b[key]));
}

export function pointsUsed(sheet) {
  return sheet.players.reduce((sum, p) => sum + SKILLS.reduce((own, [key]) => own + COST[p.skills[key]], 0), 0);
}

export function points(count) {
  return count === 1 ? "1 point" : `${count} points`;
}

// What is wrong with a player's name, or "".
export function nameProblem(players, seat) {
  const name = players[seat].name.trim();
  if (!name) return `Player ${seat + 1} needs a name.`;
  if (name.length > 16) return `${name} is too long. A name has at most 16 characters.`;
  if (!/^[A-Za-z0-9 ._'&-]+$/.test(name)) return `${name} has a character that isn't allowed. Use letters, numbers, spaces and . _ ' & -`;
  if (players.some((p, i) => i < seat && p.name.trim() === name)) return `Two players are named ${name}. Give one of them another name.`;
  return "";
}

// The first thing that stops this sheet from being saved, or "".
export function sheetProblem(sheet, budget = BUDGET) {
  const used = pointsUsed(sheet);
  if (used > budget) return `You are ${points(used - budget)} over the limit. Lower a skill before you save.`;
  for (let seat = 0; seat < sheet.players.length; seat++) {
    const problem = nameProblem(sheet.players, seat);
    if (problem) return problem;
  }
  return "";
}

export function moved(list, from, to) {
  const out = [...list];
  out.splice(Math.max(0, Math.min(to, list.length - 1)), 0, ...out.splice(from, 1));
  return out;
}

export function clock(seconds) {
  const whole = Math.max(0, Math.floor(seconds));
  return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`;
}

export function goldText(value) {
  const size = Math.abs(value), sign = value < 0 ? "-" : "+";
  if (!value) return "Even";
  return size >= 1000 ? `${sign}${+(size / 1000).toFixed(1)}k` : `${sign}${size}`;
}

// A round number at or above the size, for the ends of the gold axis.
export function roundUp(size) {
  if (size <= 0) return 0;
  const unit = 10 ** Math.floor(Math.log10(size));
  return [1, 2, 3, 4, 5, 6, 8, 10].map(n => n * unit).find(n => n >= size * 0.999);
}

// The lead at any moment, on the line between the two nearest points.
export function leadAt(gold, t) {
  const after = gold.findIndex(p => p[0] >= t);
  if (after < 0) return gold[gold.length - 1][1];
  if (after === 0) return gold[0][1];
  const [a, b] = [gold[after - 1], gold[after]];
  return a[1] + (b[1] - a[1]) * (t - a[0]) / ((b[0] - a[0]) || 1);
}

export function ordinal(place) {
  return ["", "first", "second", "third", "fourth"][place] || String(place);
}

// Only a normal web address may become a link.
export function safeLink(value) {
  try {
    const url = new URL(value);
    return url.protocol === "https:" || url.protocol === "http:" ? url.href : "";
  } catch {
    return "";
  }
}
