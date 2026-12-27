// The report after a match: gold lead, what the settings did, the other
// team's sheet and the players' numbers.
import { el, svg, button, link, portrait, voyager, replayLink } from "/static/common.js";
import { clock, goldText, roundUp, leadAt, LANES } from "/static/rules.js";
import { showSheet } from "/static/sheet.js";

const possessive = name => `${name}${name.endsWith("s") ? "'" : "'s"}`;

export function buildReport(report, mine) {
  const replay = replayLink(report.replay, { class: "big" });
  const { opponent } = report;
  return [
    el("div", { class: "view-head" }, el("div", {}, el("h1", {}, report.title), el("p", { class: "soft" }, report.summary)),
      el("span", { class: `tag ${report.won ? "good" : ""}` }, report.won ? "Won" : "Lost")),
    el("div", { class: "panel" }, el("h2", {}, "Gold Lead"), goldChart(report.gold || [], report.turning_point)),
    el("div", { class: "panel" }, el("h2", {}, "What Your Settings Did"),
      report.settings?.length ? report.settings.map(row => el("div", { class: "effect" }, el("b", {}, row.label), el("span", { class: "soft" }, row.text)))
        : el("p", { class: "soft" }, "The match log has nothing to show about your settings.")),
    el("div", { class: "panel" }, el("h2", {}, `${possessive(opponent.name)} Sheet, Now Revealed`),
      el("p", { class: "soft" }, opponent.summary),
      el("div", { class: "btns report-buttons" }, link("Change My Sheet", "#sheet", { class: "primary big" }), replay,
        opponent.sheet && button("Open Full Sheet", () => showSheet(`${possessive(opponent.name)} Sheet`, opponent.sheet), { class: "big" })),
      replay && /\.rrep$/.test(replay.href) && el("p", { class: "soft small replay-note" },
        "The replay downloads as a file. In the game, choose Play, Online and Replays, then put the file in your replays folder.")),
    report.players?.some(side => side.length) && el("div", { class: "panel stats" }, el("h2", {}, "Players"),
      report.players.map((side, i) => side.length > 0 && [el("h3", {}, i ? opponent.name : mine), playerTable(side)])),
  ];
}

function playerTable(players) {
  const count = value => typeof value === "number" ? Math.round(value).toLocaleString("en-US") : "";
  const columns = [["Kills / Deaths / Assists", p => `${p.kills} / ${p.deaths} / ${p.assists}`], ["Minions And Monsters", p => count(p.cs)],
    ["Gold", p => count(p.gold)], ["Damage", p => count(p.damage)], ["Wards", p => count(p.wards)]];
  return el("table", {}, el("thead", {}, el("tr", {}, el("th", { class: "left" }, "Player"), columns.map(([label]) => el("th", {}, label)))),
    el("tbody", {}, players.map(p => {
      const known = p.voyager ? voyager(p.voyager) : null;
      return el("tr", {}, el("td", {}, el("div", { class: "who" }, known && el("span", { class: "slot" }, portrait(p.voyager, { alt: "" })),
        el("div", {}, el("span", { class: "strong" }, p.name), el("small", {}, [known?.name, LANES[p.lane]].filter(Boolean).join(", "))))),
      columns.map(([label, text]) => el("td", { "data-label": label }, text(p))));
    })));
}

// ------------------------------------------------------------ the chart

const spoken = lead => !lead ? "The teams are even" : `Your team is ${lead > 0 ? "ahead" : "behind"} by ${Math.abs(Math.round(lead)).toLocaleString("en-US")} gold`;

function goldChart(gold, turning) {
  if (gold.length < 2) return el("p", { class: "soft" }, "No gold numbers were recorded for this match.");
  const box = el("div", { class: "chart", tabIndex: 0, role: "slider", "aria-label": "Gold lead over the match. Use the left and right keys to move through it.",
    "aria-valuemin": 0, "aria-valuemax": gold.length - 1 });
  const caption = turning && el("p", { class: "turn-caption" }, turning.text);
  let plot, at = gold.length - 1;

  const draw = () => {
    const width = Math.floor(box.clientWidth);
    if (!width) return;
    plot = drawChart(box, width, gold, turning);
    if (caption) caption.hidden = plot.labelled;
  };
  const show = index => {
    at = Math.max(0, Math.min(gold.length - 1, index));
    const [t, lead] = gold[at];
    box.setAttribute("aria-valuenow", at);
    box.setAttribute("aria-valuetext", `${clock(t)}. ${spoken(lead)}.`);
    return [t, lead];
  };
  show(at);
  const point = index => plot && plot.point(...show(index));
  box.addEventListener("pointermove", event => {
    if (!plot) return;
    const t = plot.timeAt(event.clientX - box.getBoundingClientRect().left);
    let near = 0;
    gold.forEach((p, i) => { if (Math.abs(p[0] - t) < Math.abs(gold[near][0] - t)) near = i; });
    point(near);
  });
  box.addEventListener("pointerdown", event => event.pointerType !== "mouse" && box.dispatchEvent(new PointerEvent("pointermove", event)));
  box.addEventListener("pointerleave", event => event.pointerType === "mouse" && document.activeElement !== box && plot?.clear());
  box.addEventListener("focus", () => box.matches(":focus-visible") && point(at));
  box.addEventListener("blur", () => plot?.clear());
  box.addEventListener("keydown", event => {
    const step = { ArrowLeft: at - 1, ArrowRight: at + 1, ArrowDown: at - 1, ArrowUp: at + 1, PageDown: at - 10, PageUp: at + 10, Home: 0, End: gold.length - 1 }[event.key];
    if (step === undefined) return;
    event.preventDefault();
    point(step);
  });
  new ResizeObserver(draw).observe(box);
  document.fonts?.ready.then(draw);

  const rows = gold.filter((p, i) => p[0] % 120 === 0 || i === gold.length - 1);
  const numbers = el("details", { class: "plain" }, el("summary", {}, "Show The Numbers"), el("div", { class: "scroll", tabIndex: 0, role: "region", "aria-label": "Gold lead numbers" },
    el("table", {}, el("thead", {}, el("tr", {}, el("th", { class: "left" }, "Time"), el("th", {}, "Gold Lead"))),
      el("tbody", {}, rows.map(([t, lead]) => el("tr", {}, el("td", { class: "left" }, clock(t)), el("td", {}, `${lead > 0 ? "+" : ""}${Math.round(lead).toLocaleString("en-US")}`)))))));
  return [box, caption, numbers];
}

function drawChart(box, width, gold, turning) {
  const rem = parseFloat(getComputedStyle(document.documentElement).fontSize) / 16;
  const text = 15 * rem, left = 62 * rem, right = width - 14 * rem, top = 26 * rem, bottom = top + 168 * rem, height = bottom + 26 * rem;
  const end = gold[gold.length - 1][0] || 1;
  const high = roundUp(Math.max(0, ...gold.map(p => p[1]))), low = -roundUp(-Math.min(0, ...gold.map(p => p[1])));
  const span = high - low || 1;
  const x = t => left + (right - left) * t / end;
  const y = lead => top + (bottom - top) * (high === low ? 0.5 : (high - lead) / span);
  const labels = [[0, "Even"]];
  // An end so close to the middle line that the words would touch stays out.
  for (const lead of [high, low]) if (lead && Math.abs(y(lead) - y(0)) > text * 1.2) labels.push([lead, goldText(lead)]);
  const step = (end >= 1200 ? [600, 1200, 1800] : [60, 120, 300, 600]).find(s => (right - left) * s / end > 62 * rem) || 3600;
  const ticks = [];
  for (let t = step; t <= end; t += step) ticks.push(t);

  const picture = svg("svg", { viewBox: `0 0 ${width} ${height}`, height, "aria-hidden": "true" },
    svg("line", { class: "zero", x1: left, x2: width, y1: y(0), y2: y(0) }),
    ...labels.map(([lead, words]) => svg("text", { class: "axis", x: 0, y: y(lead) + text * 0.35 }, words)),
    ...ticks.map(t => svg("text", { class: "axis", x: Math.min(x(t), width - 24 * rem), y: height - 3 * rem, "text-anchor": "middle" }, `${t / 60} min`)),
    svg("polyline", { class: "lead", points: gold.map(([t, lead]) => `${x(t).toFixed(1)},${y(lead).toFixed(1)}`).join(" ") }));
  const cross = svg("line", { class: "cross", y1: top - 8 * rem, y2: bottom, visibility: "hidden" });
  const dot = svg("circle", { class: "at", r: 5 * rem, visibility: "hidden" });
  const readout = el("div", { class: "readout", hidden: true, "aria-hidden": "true" });
  picture.append(cross);
  let labelled = true;
  box.replaceChildren(picture, readout);
  if (turning) {
    const [cx, cy] = [x(turning.t), y(leadAt(gold, turning.t))];
    picture.append(svg("circle", { class: "turn", cx, cy, r: 6 * rem }));
    const label = svg("text", { class: "label" }, turning.text);
    picture.append(label);
    const spot = freeSpot(label.getComputedTextLength(), text, cx, cy);
    labelled = Boolean(spot);
    if (spot) Object.entries(spot).forEach(([key, value]) => label.setAttribute(key, value));
    else label.remove();
  }
  picture.append(dot);

  // Beside the turning point, where the words cross neither the lead nor the middle line.
  function freeSpot(length, size, cx, cy) {
    const gap = 14 * rem;
    for (const dy of [-20, -34, 30, 44, -50, 60, -70, 80]) {
      const base = cy + dy * rem;
      if (base - size < 0 || base + 4 * rem > bottom + 6 * rem) continue;
      for (const from of [cx + gap, cx - gap - length, cx - length / 2]) {
        const to = from + length;
        if (from < left || to > width) continue;
        const [ceiling, floor] = [base - size, base + size * 0.35];
        const hit = value => value > ceiling - 3 * rem && value < floor + 3 * rem;
        if (hit(y(0)) || (Math.abs(cx - (from + to) / 2) < length / 2 && Math.abs(cy - base + size / 3) < size)) continue;
        let clear = true;
        for (let px = from; clear && px <= to + 4; px += 4) {
          const t = (px - left) / (right - left) * end;
          if (t <= end) clear = !hit(y(leadAt(gold, t)));
        }
        if (clear) return { x: from, y: base };
      }
    }
    return null;
  }

  return {
    labelled,
    timeAt: px => (px - left) / (right - left) * end,
    point(t, lead) {
      for (const [key, value] of Object.entries({ x1: x(t), x2: x(t), visibility: "visible" })) cross.setAttribute(key, value);
      for (const [key, value] of Object.entries({ cx: x(t), cy: y(lead), visibility: "visible" })) dot.setAttribute(key, value);
      readout.hidden = false;
      const amount = Math.abs(Math.round(lead)).toLocaleString("en-US");
      readout.replaceChildren(el("b", {}, !lead ? "Even" : `${amount} Gold ${lead > 0 ? "Ahead" : "Behind"}`), clock(t));
      const side = x(t) + 12 * rem + readout.offsetWidth > width ? x(t) - 12 * rem - readout.offsetWidth : x(t) + 12 * rem;
      readout.style.left = `${Math.max(0, side)}px`;
      readout.style.top = `${y(lead) > (top + bottom) / 2 ? top : bottom - readout.offsetHeight}px`;
    },
    clear() {
      cross.setAttribute("visibility", "hidden");
      dot.setAttribute("visibility", "hidden");
      readout.hidden = true;
    },
  };
}
