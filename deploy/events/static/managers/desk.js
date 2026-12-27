// The desk: sets up the night, starts matches and settles problems. It never
// gets a team sheet from the service, so it can't show one.
import { $, el, button, link, call, cleanKey, confirmDialog, field, copyText, watchPanel, teamName, matchTitle, statusTag, resultText, standingsTable, replayLink, renderWhenChanged, forget } from "/static/common.js";

const KEY = "managers-admin-key";
let key = sessionStorage.getItem(KEY) || "", night = null, timer = 0, turn = 0, creating = false;

// ------------------------------------------------------------ signing in

$("signIn").addEventListener("submit", async event => {
  event.preventDefault();
  key = cleanKey($("key").value);
  if (!key) return;
  $("signInError").textContent = "";
  if (await refresh()) {
    sessionStorage.setItem(KEY, key);
    $("key").value = "";
    $("main").focus({ preventScroll: true });
    window.scrollTo(0, 0);
  }
});
$("signOut").addEventListener("click", () => leave(""));

function leave(message) {
  key = "";
  night = null;
  creating = false;
  turn++;
  clearTimeout(timer);
  sessionStorage.removeItem(KEY);
  document.querySelectorAll("dialog").forEach(d => d.close());
  for (const id of ["head", "create", "matches", "teams", "standings", "issues", "log", "problem"]) forget($(id));
  $("signIn").hidden = false;
  $("desk").hidden = $("signOut").hidden = true;
  $("signInError").textContent = message;
}

async function refresh() {
  if (!key) return false;
  clearTimeout(timer);
  const mine = ++turn;
  let worked = false;
  try {
    const answer = await call("/v1/admin/night", key);
    if (mine !== turn) return true;
    night = answer;
    worked = true;
    $("problem").replaceChildren();
    draw();
  } catch (problem) {
    if (mine !== turn) return false;
    if ([401, 403].includes(problem.status) || !night) {
      leave(problem.status === 401 ? "That key isn't right. Check it and try again." : problem.message);
      return false;
    }
    $("problem").replaceChildren(el("div", { class: "panel notice bad" }, el("p", {}, `${problem.message} This page keeps trying.`)));
  }
  timer = setTimeout(refresh, 4000);
  return worked;
}

async function act(action, body) {
  try {
    await call(`/v1/admin/${action}`, key, body);
  } finally {
    await refresh();
  }
}

// ------------------------------------------------------------ the page

const name = id => teamName(night, id);
const versus = match => `${name(match.teams[0])} against ${name(match.teams[1])}`;

function draw() {
  $("signIn").hidden = true;
  $("desk").hidden = $("signOut").hidden = false;
  const empty = !night.teams.length;
  const phase = { setup: "No match has started yet.", league: `The league is in round ${night.round} of 3.`, final: `The final is in game ${night.round}.`, done: `The night is over. ${name(night.champion)} won.` }[night.phase];
  const canCreate = night.phase === "setup" || night.phase === "done";
  renderWhenChanged($("head"), [night.name, phase, empty, canCreate, creating], () => [
    el("div", { class: "view-head" }, el("div", {}, el("h1", {}, night.name || "Manager Night"), el("p", { class: "soft" }, empty ? "Create the night to get a code for each manager." : phase)),
      !empty && canCreate && !creating && button(night.phase === "done" ? "Create A New Night" : "Change Teams", () => { creating = true; draw(); })),
    el("div", { class: "panel notice" }, el("p", { class: "soft" }, "Team sheets stay hidden from this desk too. It shows who is ready, but never a sheet, a Voyager pool or a ban list. After a match, only the two managers who played it can see each other's sheet.")),
  ]);
  // The form keeps what was typed: it is only built when it opens.
  renderWhenChanged($("create"), [empty || creating, creating], () => (empty || creating) && createForm(empty));
  renderWhenChanged($("matches"), [night.matches, night.teams, night.standings], () => !empty && matchesPanel());
  renderWhenChanged($("teams"), [night.teams, night.event], () => !empty && teamsPanel());
  renderWhenChanged($("standings"), [night.standings, night.teams], () => !empty && el("div", { class: "panel" }, el("h2", {}, "Standings"), standingsTable(night)));
  renderWhenChanged($("issues"), [empty, night.issues], () => !empty && issuesPanel());
  renderWhenChanged($("log"), [night.audit, night.teams], () => night.audit.length > 0 && logPanel());
}

function createForm(first) {
  const again = night.phase === "done";
  const input = (value, max, props = {}) => el("input", { type: "text", value, maxLength: max, required: true, autocomplete: "off", ...props });
  const event = input(first || again ? `night-${new Date().toLocaleDateString("en-CA")}` : night.event, 30, { pattern: "[A-Za-z0-9_\\-]+" });
  const title = input(night.name || "Manager Night", 40);
  const teams = Array.from({ length: 4 }, (_, i) => ({
    team: input(night.teams[i]?.name || "", 20), manager: input(night.teams[i]?.manager || "", 24),
  }));
  const error = el("p", { class: "error", role: "alert" });
  const submit = el("button", { class: "btn primary" }, first || again ? "Create The Night" : "Save Teams");
  const form = el("form", { class: "panel" }, el("h2", {}, first || again ? "Create The Night" : "Change Teams"),
    el("p", { class: "soft" }, first || again ? "Four teams play each other once. The top two then play a best of three."
      : "A team that keeps its name also keeps its code and its sheet. A renamed team gets a new code and starts over."),
    el("div", { class: "pair" }, field("name", "Night's Name", title).node, field("event", "Event ID (Letters, Numbers, - And _)", event).node),
    teams.map((row, i) => el("div", { class: "pair" }, field("team", `Team ${i + 1}`, row.team).node, field("manager", `Manager ${i + 1}`, row.manager).node)),
    error, el("div", { class: "btns form-buttons" }, submit, !first && button("Cancel", () => { creating = false; draw(); })));
  form.addEventListener("submit", async e => {
    e.preventDefault();
    submit.disabled = true;
    error.textContent = "";
    try {
      const body = { event: event.value.trim(), name: title.value.trim(), teams: teams.map(row => ({ name: row.team.value.trim(), manager: row.manager.value.trim() })) };
      await call("/v1/admin/create", key, body);
      creating = false;
      await refresh();
    } catch (problem) {
      error.textContent = problem.message;
    } finally {
      submit.disabled = false;
    }
  });
  return form;
}

// ------------------------------------------------------------ matches

function matchesPanel() {
  const rounds = [1, 2, 3].map(round => ({ title: `Round ${round}`, label: `Start Round ${round}`, body: { round }, matches: night.matches.filter(m => m.stage === "league" && m.round === round) }));
  const games = night.matches.filter(m => m.stage === "final");
  const upcoming = games.find(m => m.status === "ready");
  rounds.push({ title: "Final, Best Of Three", label: `Start Final Game ${upcoming?.round || ""}`, body: { final: true }, matches: games });
  return rounds.map(({ title, label, body, matches }) => {
    const ready = matches.filter(m => m.status === "ready");
    const decided = matches.length > 0 && matches[0].teams[0];
    return el("div", { class: `panel ${ready.length ? "lit" : ""}` },
      el("div", { class: "view-head round-head" }, el("h2", {}, title), ready.length > 0 && button(label, () => start(label, body, ready), { class: "primary" })),
      decided ? matches.map(m => matchRow(m, ready.length > 1 && m.stage === "league"))
        : el("p", { class: "soft" }, "The top two teams of the league play the final. It opens when all six league matches are done."));
  });
}

function matchRow(match, alone) {
  const buttons = [
    match.status === "ready" && alone && button("Start Match", () => start("Start Match", { match: match.id }, [match])),
    ["ready", "live"].includes(match.status) && button("Award Match", () => award(match)),
    (["live", "done"].includes(match.status) || match.starting) && button("Void Match", () => voidMatch(match), { class: "danger" }),
    match.status === "done" && replayLink(match.replay),
  ].filter(Boolean);
  return el("div", { class: "desk-match" },
    el("div", { class: "row fixed" }, el("div", {}, el("div", { class: "strong" }, versus(match)), el("div", { class: "soft small" }, subline(match))),
      match.starting ? el("span", { class: "tag warn" }, "Starting") : statusTag(match.status)),
    match.status === "live" && match.server === "gone" && el("p", { class: "error" }, "This match's server is gone. If no result arrives in a minute, void the match and start it again."),
    match.status === "live" && match.connect && el("details", { class: "plain" }, el("summary", {}, "How To Watch"), watchPanel(match.connect, match.password)),
    buttons.length > 0 && el("div", { class: "btns" }, buttons));
}

function subline(match) {
  if (match.starting) return "The sheets are locked and the match server is starting.";
  if (match.status === "done") return `${resultText(night, match)}${match.kills ? ` Kills: ${match.kills[0]} to ${match.kills[1]}.` : ""}`;
  if (match.status === "live") return `Match ${match.id} started at ${time(match.started_at)}.`;
  const late = notReady([match]);
  if (match.status === "ready") return late.length ? `Not ready: ${late.join(" and ")}.` : "Both teams are ready.";
  return "Both teams have to finish their earlier matches first.";
}

const notReady = matches => matches.flatMap(m => m.teams).filter(id => !night.teams.find(t => t.id === id)?.ready).map(name);

function start(label, body, matches) {
  const late = notReady(matches);
  return confirmDialog({ title: `${label}?`, label: late.length ? "Start Anyway" : label, work: () => act("start", body), body: [
    el("ul", {}, matches.map(m => el("li", {}, versus(m)))),
    late.length
      ? el("p", { class: "confirm-note warn-text" }, `${new Intl.ListFormat("en").format(late)} ${late.length === 1 ? "is" : "are"} not ready. ${late.length === 1 ? "That team plays" : "Those teams play"} with the last sheet that was saved.`)
      : el("p", { class: "confirm-note soft" }, "Every team is ready."),
    el("p", { class: "soft" }, "Starting locks the team sheets until the match ends."),
  ] });
}

const reasonField = () => field("reason", "Reason", el("input", { type: "text", maxLength: 200, required: true, autocomplete: "off" }));

function award(match) {
  const winner = el("select", { required: true }, el("option", { value: "" }, "Choose A Team"), match.teams.map(id => el("option", { value: id }, name(id))));
  return confirmDialog({ title: "Award This Match?", label: "Award Match", danger: true, fields: [field("winner", "Winner", winner), reasonField()],
    body: [el("p", { class: "soft" }, `${versus(match)}. The winner gets the win without a played result.${match.status === "live" ? " The running game no longer counts." : ""}`)],
    work: values => act("award", { match: match.id, ...values }) });
}

function voidMatch(match) {
  return confirmDialog({ title: "Void This Match?", label: "Void Match", danger: true, fields: [reasonField()],
    body: [el("p", { class: "soft" }, `${versus(match)}. This throws the game out, so it can be started again. Both teams can change their sheets first.`)],
    work: values => act("void", { match: match.id, ...values }) });
}

// ------------------------------------------------------------ teams

function teamsPanel() {
  return el("div", { class: "panel" }, el("h2", {}, "Managers And Codes"),
    el("p", { class: "soft small codes-note" }, "Send each code only to its manager."),
    night.teams.map(team => {
      const copy = button("Copy Code", async () => {
        copy.textContent = await copyText(team.code) ? "Copied" : "Copy Failed";
        setTimeout(() => { copy.textContent = "Copy Code"; }, 1800);
      }, { "aria-label": `Copy the code of ${team.name}` });
      return el("div", { class: "desk-match" }, el("div", { class: "row" },
        el("div", {}, el("div", { class: "strong" }, team.name), el("div", { class: "soft small" }, team.manager)),
        el("span", { class: `tag ${team.ready ? "good" : ""}` }, team.ready ? "Ready" : "Not Ready")),
      el("div", { class: "row" }, el("span", { class: "code" }, team.code), el("div", { class: "btns" }, copy,
        button("New Code", () => confirmDialog({ title: "Make A New Code?", label: "Make New Code", danger: true, work: () => act("code", { team: team.id }),
          body: [el("p", { class: "soft" }, `${team.manager}'s old code stops working right away. The team sheet stays as it is.`)] }), { "aria-label": `New code for ${team.name}` }))));
    }), el("div", { class: "btns form-buttons" }, link("Open The Manager Page", "/", { target: "_blank", rel: "noopener" })));
}

// ------------------------------------------------------------ problems and the log

function issuesPanel() {
  return el("div", { class: `panel ${night.issues.length ? "gold" : ""}` }, el("h2", {}, "Unmatched Results"),
    !night.issues.length ? el("p", { class: "soft" }, "Every result file belongs to a match.")
      : night.issues.map(issue => el("div", { class: "desk-match" }, el("div", { class: "strong" }, `${issue.status}: ${issue.file}`), el("p", { class: "soft" }, issue.error))));
}

const time = stamp => stamp ? new Date(stamp).toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit" }) : "";

function logText(entry) {
  const match = night.matches.find(m => m.id === entry.match);
  const title = match ? `${matchTitle(match)}${match.stage === "league" ? ` (${match.id})` : ""}` : entry.match;
  const reason = entry.reason ? ` Reason: ${entry.reason}` : "";
  return {
    create: () => `The night ${entry.event} was created or changed.`,
    code: () => `${name(entry.team)} got a new code.`,
    ready: () => `${name(entry.team)} ${entry.ready ? "is ready" : "is no longer ready"}.`,
    lock: () => `The sheets for ${new Intl.ListFormat("en").format(entry.matches)} were locked.`,
    start: () => `${title} started.`,
    start_failed: () => `${title} could not be started. Its sheets are unlocked again.`,
    result: () => `The result of ${title} arrived.`,
    void: () => `${title} was voided.${reason}`,
    award: () => `${title} was awarded to ${name(entry.winner)}.${reason}`,
    issue: () => `A result file needs attention: ${entry.file}`,
    replay: () => `The replay of ${title} is ready.`,
  }[entry.action]?.() || entry.action;
}

function logPanel() {
  return el("details", { class: "panel", open: $("log").querySelector("details")?.open || false }, el("summary", {}, "Activity Log"),
    el("ol", { class: "log", tabIndex: 0, "aria-label": "Activity Log" }, [...night.audit].reverse().map(entry => el("li", {}, el("time", { dateTime: entry.at }, time(entry.at)), el("span", {}, logText(entry))))));
}

if (key) refresh();
