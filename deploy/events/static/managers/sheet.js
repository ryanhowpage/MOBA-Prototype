// The team sheet: one builder for the editable sheet and the read-only one.
import { el, button, icon, portrait, voyager, voyagers, makeDialog, openDialog } from "/static/common.js";
import { SKILLS, PLAN, STYLE, LANES, COST, MAX_POOL, MAX_BANS, nameProblem, moved, points, BUDGET } from "/static/rules.js";

// A native range input does the work, so keys, touch and screen readers all
// behave; a click also jumps straight to the stop under the pointer.
function range(value, label, describe, onInput, inset) {
  const input = el("input", { type: "range", min: 1, max: 5, step: 1, value, "aria-label": label, "aria-valuetext": describe(value) });
  const update = () => {
    input.setAttribute("aria-valuetext", describe(+input.value));
    onInput(+input.value);
  };
  input.addEventListener("input", update);
  input.addEventListener("click", event => {
    const box = input.getBoundingClientRect();
    const share = (event.clientX - box.left - inset(box)) / (box.width - 2 * inset(box));
    const stop = Math.max(1, Math.min(5, Math.round(share * 4) + 1));
    if (stop !== +input.value) {
      input.value = stop;
      update();
    }
  });
  return input;
}

function skill(player, key, label, onChange) {
  const pips = Array.from({ length: 5 }, () => el("i"));
  const paint = value => pips.forEach((pip, i) => pip.classList.toggle("on", i < value));
  paint(player.skills[key]);
  const box = el("div", { class: "pips" }, pips);
  if (onChange) {
    box.append(range(player.skills[key], label, v => `${v} of 5, costs ${points(COST[v])}`, value => {
      player.skills[key] = value;
      paint(value);
      onChange();
    }, area => area.width / 10));
  } else {
    box.setAttribute("role", "img");
    box.setAttribute("aria-label", `${player.skills[key]} of 5`);
  }
  return el("div", { class: "skill" }, el("span", {}, label), box);
}

function slider(target, key, label, low, high, onChange) {
  const describe = v => [`${low}, 1 of 5`, `Toward ${low}, 2 of 5`, "In the middle, 3 of 5", `Toward ${high}, 4 of 5`, `${high}, 5 of 5`][v - 1];
  let control;
  if (onChange) {
    control = range(target[key], label, describe, value => {
      target[key] = value;
      onChange();
    }, () => 9);
  } else {
    const knob = el("b");
    knob.style.left = `${(target[key] - 1) * 25}%`;
    control = el("div", { class: "track", role: "img", "aria-label": `${label}: ${describe(target[key])}` }, knob);
  }
  return [control, el("div", { class: "ends", "aria-hidden": "true" }, el("span", {}, low), el("span", {}, high))];
}

// Lets the pictures in a row, or the lines in a list, be dragged into another order.
function sortable(host, onMove) {
  let ignoreClick = false;
  host.addEventListener("click", event => {
    if (ignoreClick) event.stopPropagation(), event.preventDefault();
    ignoreClick = false;
  }, true);
  host.addEventListener("pointerdown", event => {
    const items = [...host.children].filter(n => n.dataset.place);
    const item = event.target.closest("[data-place]");
    ignoreClick = false;
    if (!item || items.length < 2 || event.button !== 0 || (item.tagName === "LI" && event.target.closest("button"))) return;
    const from = +item.dataset.place;
    const homes = items.map(n => n.getBoundingClientRect());
    const start = { x: event.clientX, y: event.clientY };
    let to = from, active = false;
    const move = e => {
      if (e.pointerId !== event.pointerId) return;
      const [dx, dy] = [e.clientX - start.x, e.clientY - start.y];
      if (!active) {
        if (Math.hypot(dx, dy) < 6) return;
        active = true;
        item.setPointerCapture(event.pointerId);
        item.classList.add("dragging");
      }
      const at = { x: homes[from].left + homes[from].width / 2 + dx, y: homes[from].top + homes[from].height / 2 + dy };
      const gaps = homes.map(h => Math.hypot(h.left + h.width / 2 - at.x, h.top + h.height / 2 - at.y));
      to = gaps.indexOf(Math.min(...gaps));
      const order = moved(items.map((_, i) => i), from, to);
      items.forEach((n, i) => {
        const home = homes[order.indexOf(i)];
        n.style.transform = i === from ? `translate(${dx}px, ${dy}px)` : `translate(${home.left - homes[i].left}px, ${home.top - homes[i].top}px)`;
      });
    };
    const end = e => {
      if (e.pointerId !== event.pointerId) return;
      window.removeEventListener("pointermove", move);
      window.removeEventListener("pointerup", end);
      window.removeEventListener("pointercancel", end);
      if (!active) return;
      ignoreClick = e.type === "pointerup";
      item.classList.remove("dragging");
      items.forEach(n => { n.style.transform = ""; });
      if (e.type === "pointerup" && to !== from) onMove(from, to);
    };
    window.addEventListener("pointermove", move);
    window.addEventListener("pointerup", end);
    window.addEventListener("pointercancel", end);
  });
}

function slotRow({ list, max, used = [], what, onChange }) {
  const row = el("div", { class: "slots" });
  const open = async () => {
    await pickVoyagers({ list, max, used, ...what, onChange: () => { paint(); onChange(); } });
    if (document.activeElement === document.body) row.querySelector("button")?.focus({ preventScroll: true });
  };
  function paint() {
    row.replaceChildren(...list.map((id, i) => {
      const known = voyager(id), spent = used.includes(id);
      const props = { class: `slot ${spent ? "used" : ""}`, title: known.name, "data-place": i };
      const inside = [portrait(id, { alt: onChange ? "" : known.name }), spent && el("span", { class: "stamp" }, "Used")];
      return onChange ? el("button", { type: "button", ...props, onclick: open,
        "aria-label": `${known.name}, number ${i + 1} in ${what.title}${spent ? ", already used" : ""}. Change` }, inside) : el("span", props, inside);
    }));
    if (onChange) {
      for (let i = list.length; i < max; i++) {
        row.append(el("button", { type: "button", class: "slot empty", onclick: open, "aria-label": `Add a Voyager to ${what.title}` }, icon("plus")));
      }
    } else if (!list.length) row.append(el("span", { class: "soft small" }, what.none));
  }
  paint();
  if (onChange) {
    sortable(row, (from, to) => {
      list.splice(0, list.length, ...moved(list, from, to));
      paint();
      onChange();
    });
  }
  return row;
}

const names = ids => new Intl.ListFormat("en", { type: "conjunction" }).format(ids.map(id => voyager(id).name));

// Builds the two panels of a sheet. With `onChange` it edits `sheet` in place;
// without it, everything is plain pictures and text.
export function buildSheet(sheet, { used = [], onChange } = {}) {
  const inputs = [];
  const checkNames = () => inputs.forEach((input, seat) => {
    const bad = nameProblem(sheet.players, seat);
    input.setAttribute("aria-invalid", String(Boolean(bad)));
    input.title = bad;
  });
  const players = sheet.players.map((player, seat) => {
    let name;
    if (onChange) {
      name = el("input", { type: "text", class: "player-name", value: player.name, maxLength: 16, autocomplete: "off", spellcheck: false,
        "aria-label": `Name of player ${seat + 1}, ${LANES[player.lane]}` });
      name.addEventListener("input", () => {
        player.name = name.value;
        checkNames();
        onChange();
      });
      name.addEventListener("keydown", event => event.key === "Enter" && name.blur());
      inputs.push(name);
    } else name = el("h3", { class: "player-name" }, player.name);
    const note = el("p", { class: "pool-note", hidden: true });
    const warn = () => {
      const spent = onChange ? player.pool.filter(id => used.includes(id)) : [];
      note.hidden = !spent.length;
      note.textContent = spent.length ? `Your team already used ${names(spent)} in this stage and can't pick ${spent.length > 1 ? "them" : "it"} again.` : "";
    };
    warn();
    return el("section", { class: "player", role: "group", "aria-label": `Player ${seat + 1}, ${LANES[player.lane]}` },
      el("div", { class: "id" }, name, el("div", { class: "lane" }, LANES[player.lane])),
      el("div", { class: "skills" }, SKILLS.map(([key, label]) => skill(player, key, label, onChange))),
      el("div", { class: "slider" }, el("div", { class: "cell-label" }, "Style (Free)"), slider(player, "style", STYLE[0], STYLE[1], STYLE[2], onChange)),
      el("div", { class: "pool" }, slotRow({ list: player.pool, max: MAX_POOL, used: onChange ? used : [], onChange: onChange && (() => { warn(); onChange(); }),
        what: { title: `${player.name.trim() || `Player ${seat + 1}`}'s Voyager Pool`, none: "Any Voyager",
          help: `Choose up to ${MAX_POOL} Voyagers, best first. If all of them are taken, banned or used, this player picks another one.` } })),
      note);
  });
  checkNames();
  const head = ["Player", "Skills (Cost Points)", "Style (Free)", "Voyager Pool (Free)"].map(text => el("div", {}, text));
  return [
    el("div", { class: "panel" }, el("div", { class: "players-head", "aria-hidden": "true" }, head), players),
    el("div", { class: "panel" }, el("h2", {}, "Team Plan (Free)"),
      el("div", { class: "plan" }, PLAN.map(([key, label, low, high]) =>
        el("div", { class: "slider" }, el("div", { class: "name" }, label), slider(sheet.plan, key, label, low, high, onChange)))),
      el("div", { class: "bans" }, el("span", { class: "strong" }, "Ban Order"),
        slotRow({ list: sheet.bans, max: MAX_BANS, onChange, what: { title: "Ban Order", none: "No bans",
          help: `Choose up to ${MAX_BANS} Voyagers in the order you want them banned. The first ones still free get banned.` } }),
        onChange && el("span", { class: "soft small" }, "The first ones still free get banned."))),
  ];
}

export function helpPanel() {
  const lines = [...SKILLS.map(([, label, text]) => [label, text]), [STYLE[0], STYLE[3]],
    ["Voyager Pool", "The Voyagers a player picks from, best first. Your team can't play the same Voyager twice in one stage."],
    ...PLAN.map(([, label, , , text]) => [label, text]),
    ["Skill Points", `Level 1 costs 0 points, 2 costs 1, 3 costs 2, 4 costs 4 and 5 costs 6. Level 3 is average. Your team has ${BUDGET} points.`]];
  return el("details", { class: "panel" }, el("summary", {}, "What Do These Do?"),
    el("dl", { class: "help" }, lines.map(([term, text]) => el("div", {}, el("dt", {}, term), el("dd", {}, text)))));
}

// The picker changes `list` in place. Used Voyagers stay visible, with a mark.
let filter = "All";
export function pickVoyagers({ list, max, used = [], title, help, onChange }) {
  const chosen = el("ol", { class: "chosen" });
  const found = el("div", { class: "found", role: "group", "aria-label": "Voyagers" });
  const status = el("p", { class: "small soft", role: "status" });
  const search = el("input", { type: "search", placeholder: "Search Voyagers", "aria-label": "Search Voyagers", autocomplete: "off" });
  const classes = ["All", ...new Set(voyagers().map(v => v.class))].sort((a, b) => (b === "All") - (a === "All") || a.localeCompare(b));
  if (!classes.includes(filter)) filter = "All";
  const chips = classes.map(name => el("button", { type: "button", class: "chip", "aria-pressed": String(name === filter), onclick: () => {
    filter = name;
    chips.forEach((chip, i) => chip.setAttribute("aria-pressed", String(classes[i] === name)));
    find();
  } }, name));

  const say = text => { status.textContent = text; };
  const count = () => say(list.length ? `${list.length} of ${max} chosen.` : "Nothing chosen yet.");
  const change = () => {
    onChange();
    count();
    show();
    mark();
  };
  const reorder = (from, to, focus) => {
    if (to < 0 || to >= list.length) return;
    list.splice(0, list.length, ...moved(list, from, to));
    change();
    const row = chosen.children[to];
    const wanted = focus && row.querySelector(`[data-do=${focus}]`);
    if (wanted) (wanted.disabled ? row.querySelector("button:not(:disabled)") : wanted).focus();
  };
  function show() {
    chosen.hidden = !list.length;
    chosen.replaceChildren(...list.map((id, i) => {
      const { name } = voyager(id);
      const act = (what, label, run, disabled) => el("button", { type: "button", class: "btn icon quiet", "data-do": what, "aria-label": label, title: label, disabled, onclick: run }, icon(what));
      return el("li", { "data-place": i }, el("span", { class: "rank", "aria-hidden": "true" }, String(i + 1)),
        el("span", { class: `face ${used.includes(id) ? "used" : ""}` }, portrait(id, { alt: "" })),
        el("span", { class: "who" }, name, used.includes(id) && el("small", {}, "Already used in this stage")),
        el("span", { class: "btns" },
          act("up", `Move ${name} Up`, () => reorder(i, i - 1, "up"), i === 0),
          act("down", `Move ${name} Down`, () => reorder(i, i + 1, "down"), i === list.length - 1),
          act("close", `Remove ${name}`, () => { list.splice(i, 1); change(); (chosen.querySelector("button") || search).focus(); })));
    }));
  }
  const picks = new Map(voyagers().map(v => {
    const spent = used.includes(v.id);
    const place = el("span", { class: "place", "aria-hidden": "true" });
    const node = el("button", { type: "button", class: "pick", onclick: () => toggle(v) },
      el("span", { class: `face ${spent ? "used" : ""}` }, portrait(v.id, { alt: "", loading: "lazy" }), spent && el("span", { class: "stamp" }, "Used"), place),
      el("span", {}, v.name), el("small", {}, v.class));
    return [v.id, { v, node, place }];
  }));
  function toggle(v) {
    const at = list.indexOf(v.id);
    if (at >= 0) list.splice(at, 1);
    else if (list.length >= max) return say(`You already have ${max}. Remove one before you add ${v.name}.`);
    else list.push(v.id);
    change();
    if (at < 0 && used.includes(v.id)) say(`Your team already used ${v.name} in this stage and can't pick it again.`);
  }
  function mark() {
    for (const [id, { node, place }] of picks) {
      const at = list.indexOf(id);
      node.setAttribute("aria-pressed", String(at >= 0));
      place.hidden = at < 0;
      place.textContent = at < 0 ? "" : at + 1;
    }
  }
  function find() {
    const words = search.value.trim().toLowerCase();
    const hits = [...picks.values()].filter(({ v }) => (filter === "All" || v.class === filter) && `${v.name} ${v.id}`.toLowerCase().includes(words));
    found.replaceChildren(...hits.map(h => h.node));
    if (!hits.length) found.append(el("p", { class: "soft small" }, "No Voyager matches. Clear the search or choose All."));
  }
  search.addEventListener("input", find);
  sortable(chosen, (from, to) => reorder(from, to));
  const dialog = makeDialog(title, { class: "picker" }, el("p", { class: "soft small" }, help), chosen,
    el("div", { class: "finder" }, search, el("div", { class: "chips", role: "group", "aria-label": "Class" }, chips)),
    found, el("div", { class: "picker-foot" }, status, button("Done", () => dialog.close(), { class: "primary" })));
  show();
  mark();
  count();
  find();
  return openDialog(dialog);
}

export function showSheet(title, sheet) {
  return openDialog(makeDialog(title, { class: "wide" }, el("p", { class: "soft" }, "This is the sheet they locked for this match. You can read it but not change it."), buildSheet(sheet)));
}
