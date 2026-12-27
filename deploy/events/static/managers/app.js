// The manager's page: sign in, the team sheet, the night and the reports.
import { $, el, button, link, call, cleanKey, loadVoyagers, matchTitle, confirmDialog, renderWhenChanged, forget, teamName, ServiceError } from "/static/common.js";
import { copyOf, same, pointsUsed, points, sheetProblem, MAP } from "/static/rules.js";
import { buildSheet, helpPanel } from "/static/sheet.js";
import { renderNight } from "/static/night.js";
import { buildReport } from "/static/report.js";

const KEY = "manager-code", SEEN = "manager-reports-read";
const EVERY = 5000;

let code = sessionStorage.getItem(KEY) || "";
let night = null;      // The last answer from the service.
let saved = null;      // The sheet as the service has it.
let draft = null;      // The sheet on the screen.
let elsewhere = false; // Saved from another tab or device while this one has edits.
let saving = false;
let changes = 0;       // Counts saves, so an answer asked for before one is dropped.
let sheetView = null;
let timer = 0;
const reports = new Map();

const me = () => night?.me;
const dirty = () => Boolean(draft && saved && !same(draft, saved));
const atRisk = () => dirty() && !(me() && !me().gone && finished(me()));
// No match left for this team tonight: its sheet is only there to look at.
const finished = who => !who.next && (night.phase === "final" || night.phase === "done");
const editable = () => Boolean(me() && !me().locked && !me().ready && !finished(me()));
const typing = () => Boolean(document.activeElement?.closest?.("#view-sheet input, dialog.picker"));

// ------------------------------------------------------------ signing in

$("showCode").addEventListener("change", event => { $("code").type = event.target.checked ? "text" : "password"; });
$("signIn").addEventListener("submit", async event => {
  event.preventDefault();
  const submit = event.target.querySelector(".primary");
  const typed = cleanKey($("code").value);
  if (!typed || submit.disabled) return;
  submit.disabled = true;
  $("signInError").textContent = "";
  try {
    const answer = await call("/v1/manager", typed);
    code = typed;
    sessionStorage.setItem(KEY, code);
    $("code").value = "";
    if (draft && night?.me?.team !== answer.me.team) saved = draft = null;
    take(answer);
    show();
    $("main").focus({ preventScroll: true });
    window.scrollTo(0, 0);
  } catch (problem) {
    $("signInError").textContent = problem.status === 401 ? "That code isn't right. Check it and try again." : problem.message;
  } finally {
    submit.disabled = false;
  }
});

$("signOut").addEventListener("click", async () => {
  if (atRisk() && !await confirmDialog({ title: "Sign Out Without Saving?", label: "Sign Out", danger: true,
    body: [el("p", { class: "soft" }, "Your team sheet has changes that aren't saved. They are lost when you sign out.")] })) return;
  saved = draft = null;
  leave("");
});

// Back to the sign-in form. Edits stay in memory, in case the code was replaced.
function leave(message) {
  code = "";
  sessionStorage.removeItem(KEY);
  changes++;
  reports.clear();
  document.querySelectorAll("dialog").forEach(d => d.close());
  if (night) night = { ...night, me: draft ? { ...night.me, gone: true } : null };
  for (const id of ["view-sheet", "view-report", "notices"]) forget($(id));
  sheetView = null;
  $("signInError").textContent = message;
  show();
  refresh();
}

// ------------------------------------------------------------ staying up to date

async function refresh() {
  clearTimeout(timer);
  const asked = changes, key = code;
  try {
    const answer = await call(key ? "/v1/manager" : "/v1/night", key);
    if (asked === changes && key === code && !saving) {
      if (key) take(answer);
      else night = { ...answer, me: night?.me?.gone ? night.me : null };
      notice("offline", null);
      show();
    }
  } catch (problem) {
    if (key && key === code && problem.status === 401) return leave("Your code doesn't work any more. Ask the desk for the new one.");
    if (key === code) notice("offline", el("p", {}, `${problem.message} This page keeps trying.`), "bad");
    if (!night) show();
  }
  clearTimeout(timer);
  timer = setTimeout(refresh, document.hidden ? EVERY * 4 : EVERY);
}
document.addEventListener("visibilitychange", () => { if (!document.hidden) refresh(); });

// Takes in an answer without ever touching edits in progress.
function take(answer) {
  const incoming = answer.me.sheet;
  night = answer;
  if (!draft) {
    saved = copyOf(incoming);
    draft = copyOf(incoming);
  } else if (!same(incoming, saved)) {
    if (!dirty() && !typing()) {
      saved = copyOf(incoming);
      draft = copyOf(incoming);
      sheetView = null;
    } else if (dirty()) {
      saved = copyOf(incoming);
      elsewhere = !same(draft, saved);
    }
  }
  if (!editable()) document.querySelectorAll("dialog.picker").forEach(d => d.close());
}

window.addEventListener("beforeunload", event => {
  if (atRisk()) event.preventDefault();
});

// ------------------------------------------------------------ pages

const VIEWS = ["sheet", "night", "report"];
function place() {
  const [view, id] = location.hash.slice(1).split("/");
  return { view: VIEWS.includes(view) ? view : night?.phase === "done" ? "night" : "sheet", id };
}
window.addEventListener("hashchange", () => {
  show();
  window.scrollTo(0, 0);
});

function show() {
  const signedIn = Boolean(code && me() && !me().gone);
  $("signIn").hidden = signedIn || Boolean(code && !night);
  $("tabs").hidden = $("signOut").hidden = !signedIn;
  if (night?.name) $("brand").textContent = night.name;
  if (!signedIn) {
    for (const view of VIEWS) $(`view-${view}`).hidden = view !== "night" || !night;
    if (night) renderNight($("view-night"), night);
    document.title = "Manager Night";
    return;
  }
  const { view, id } = place();
  for (const name of VIEWS) $(`view-${name}`).hidden = name !== view;
  document.querySelectorAll("#tabs a").forEach(a => a.dataset.view === view ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current"));
  document.title = `${{ sheet: "Team Sheet", night: "The Night", report: "Reports" }[view]}, ${night.name}`;
  if (view === "report") showReport(id);
  $("newReport").hidden = !unread().length;
  showNotices(view);
  renderNight($("view-night"), night, me());
  showSheetPage();
}

// ------------------------------------------------------------ messages at the top

const notices = new Map();
function notice(id, content, look = "") {
  const old = notices.get(id);
  const key = content && content.textContent + look;
  if (old?.key === key || (!old && !content)) return;
  old?.node.remove();
  notices.delete(id);
  if (content) {
    const node = el("div", { class: `panel notice ${look}` }, content);
    notices.set(id, { key, node });
    $("notices").append(node);
  }
}

const seen = () => JSON.parse(sessionStorage.getItem(SEEN) || "[]");
const seenKey = id => `${night.event}:${id}:${night.matches.find(m => m.id === id)?.duration ?? ""}`;
const unread = () => me().reports.filter(id => !seen().includes(seenKey(id)));

function showNotices(view) {
  const fresh = unread().at(-1);
  const match = fresh && night.matches.find(m => m.id === fresh);
  notice("report", match && view !== "report" ? el("div", { class: "btns" },
    el("p", {}, `${matchTitle(match)} is finished. ${match.winner === me().team ? "Your team won." : `${teamName(night, match.winner)} won.`}`),
    link("Read Report", `#report/${fresh}`, { class: "primary" })) : null, "warn");
}

// ------------------------------------------------------------ the team sheet

function showSheetPage() {
  const host = $("view-sheet");
  const mode = `${editable()}|${JSON.stringify(me().used)}`;
  if (!sheetView || sheetView.mode !== mode) {
    if (sheetView && sheetView.mode.startsWith("true") && editable() && (typing() || dirty())) {
      sheetView.mode = mode; // Only the used list changed: redraw later, not under the manager's hands.
    } else drawSheet(host, mode);
  }
  updateSheet();
}

function drawSheet(host, mode) {
  const output = el("output", {});
  const pointsBox = el("div", { class: "points" }, output, el("div", { class: "soft small" }, "Skill Points Used"));
  const save = button("Save", () => send(false), { class: "big" });
  const lock = button("Lock Team Sheet", () => editable() ? send(true) : unlock(), { class: "primary big" });
  const next = el("p", { class: "soft" }), message = el("p", { class: "sheet-message", role: "status" });
  const helpOpen = host.querySelector("details.panel")?.open;
  const help = helpPanel();
  help.open = Boolean(helpOpen);
  host.replaceChildren(el("div", { class: "sheet" },
    el("div", { class: "sheet-head" }, el("div", { class: "sheet-title" }, el("h1", {}, teamName(night, me().team)), next),
      el("div", { class: "sheet-actions" }, pointsBox, el("div", { class: "btns" }, save, lock))),
    message, buildSheet(draft, { used: me().used, onChange: editable() ? updateSheet : null }), help));
  sheetView = { mode, output, pointsBox, save, lock, next, message };
}

function updateSheet() {
  if (!sheetView) return;
  const { output, pointsBox, save, lock, next, message } = sheetView;
  const who = me(), used = pointsUsed(draft), over = used > who.budget;
  output.textContent = `${used} / ${who.budget}`;
  pointsBox.classList.toggle("over", over);
  next.textContent = nextLine(who);
  const can = editable(), problem = can ? sheetProblem(draft, who.budget) : "";
  save.hidden = !can;
  save.textContent = saving ? "Saving" : "Save";
  save.disabled = saving || Boolean(problem) || !dirty();
  lock.hidden = who.locked || finished(who) || (can && !who.next);
  lock.textContent = can ? "Lock Team Sheet" : "Unlock Team Sheet";
  lock.classList.toggle("primary", can);
  lock.disabled = saving || Boolean(problem);
  const [text, look] = sheetMessage(who, can, problem);
  if (message.textContent !== text) message.textContent = text;
  message.className = `sheet-message ${look} ${over && can ? "over" : ""}`;
}

function nextLine(who) {
  if (!who.next) return night.phase === "league" ? "Your league matches are done." : "No match left tonight.";
  const other = teamName(night, who.next.teams.find(t => t !== who.team));
  return who.locked ? `Playing now: ${other}, ${MAP}` : `Next: ${other}, ${MAP}`;
}

function sheetMessage(who, can, problem) {
  if (problem) return [problem, "error"];
  if (finished(who)) return ["Your team has no match left, so this sheet can't change any more.", "soft"];
  if (who.locked) {
    return [`Your match has started, so your sheet can't change until it ends.${dirty() ? " It uses your last saved sheet. Your unsaved changes are still here and you can save them after the match." : ""}`, "soft"];
  }
  if (!can && dirty()) return ["Your team is ready with the sheet that was saved before. Unlock the sheet to save the changes you see here.", "soft"];
  if (!can) return ["Your team is ready. Unlock the sheet if you want to change it before the match starts.", "soft"];
  if (sheetView.failed) return [sheetView.failed, "error"];
  if (elsewhere && dirty()) return ["This sheet was also saved in another tab or on another device. Saving here replaces that one.", "soft"];
  if (dirty()) return ["You have changes that aren't saved.", "soft"];
  if (who.next && pointsUsed(draft) < who.budget) return [`You have ${points(who.budget - pointsUsed(draft))} left to use.`, "soft"];
  return [who.saved_at ? `Saved at ${new Date(who.saved_at).toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit" })}.` : "", "soft"];
}

async function send(ready) {
  if (saving || sheetProblem(draft, me().budget)) return;
  const sheet = copyOf(draft);
  sheet.players.forEach(p => { p.name = p.name.trim(); });
  await change("/v1/manager/sheet", { sheet, ready }, () => {
    saved = copyOf(night.me.sheet);
    // Anything edited while the save was on its way stays an edit.
    const trimmed = copyOf(draft);
    trimmed.players.forEach(p => { p.name = p.name.trim(); });
    if (same(trimmed, sheet)) draft = copyOf(saved), sheetView = document.activeElement?.closest("#view-sheet input") ? sheetView : null;
    elsewhere = false;
  });
}
const unlock = () => change("/v1/manager/ready", { ready: false }, () => {});

async function change(path, body, after) {
  saving = true;
  changes++;
  if (sheetView) sheetView.failed = "";
  updateSheet();
  let failed = "";
  const focused = document.activeElement?.closest(".sheet-actions .btn");
  try {
    const answer = await call(path, code, body);
    // Older services answer only {"ok": true}: then ask for the new state.
    night = answer.me ? answer : await call("/v1/manager", code);
    after();
  } catch (problem) {
    if (!(problem instanceof ServiceError)) throw problem;
    failed = problem.message;
    if (problem.status === 401) {
      saving = false;
      return leave("Your code doesn't work any more. Ask the desk for the new one.");
    }
  } finally {
    saving = false;
    changes++;
  }
  show();
  if (failed) {
    sheetView.failed = failed;
    updateSheet();
    sheetView.failed = "";
  }
  if (focused && !focused.isConnected) sheetView.lock.focus({ preventScroll: true });
  refresh();
}

// ------------------------------------------------------------ reports

async function showReport(id) {
  const host = $("view-report");
  const list = me().reports;
  const wanted = list.includes(id) ? id : list.at(-1);
  if (!wanted) {
    renderWhenChanged(host, "none", () => [el("div", { class: "view-head" }, el("h1", {}, "Reports")),
      el("div", { class: "panel" }, el("p", { class: "soft" }, "Your first report appears here when your first match has finished."))]);
    return;
  }
  const key = seenKey(wanted);
  if (!seen().includes(key)) sessionStorage.setItem(SEEN, JSON.stringify([...seen(), key]));
  const match = night.matches.find(m => m.id === wanted);
  // The replay link can arrive a while after the match.
  const stamp = `${key}:${match.replay}`;
  if (!reports.has(stamp)) {
    reports.set(stamp, null);
    call(`/v1/manager/report/${wanted}`, code).then(answer => {
      reports.set(stamp, answer);
    }, problem => {
      reports.set(stamp, { error: problem.message });
      setTimeout(() => reports.delete(stamp), EVERY);
    }).then(() => { if (code) show(); });
  }
  const report = reports.get(stamp);
  if (!report && host.childElementCount && host.dataset.match === wanted) return; // Keep the old one until the new one is here.
  host.dataset.match = wanted;
  renderWhenChanged(host, [stamp, Boolean(report), report?.error, list], () => [
    list.length > 1 && el("nav", { class: "report-pick", "aria-label": "Choose A Report" }, list.map(other => {
      const m = night.matches.find(row => row.id === other);
      return el("a", { class: "chip", href: `#report/${other}`, "aria-current": other === wanted ? "true" : null }, matchTitle(m));
    })),
    !report ? el("p", { class: "soft report-wait" }, "Loading the report.")
      : report.error ? el("div", { class: "panel" }, el("p", { class: "error" }, report.error))
        : buildReport(report, teamName(night, me().team)),
  ]);
}

await loadVoyagers();
await refresh();
