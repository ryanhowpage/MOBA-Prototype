// The Night: next or live match, schedule, standings, results and the winner.
// Visitors without a code see the same page without the parts about "you".
import { el, link, portrait, voyager, replayLink, watchPanel, teamName, matchTitle, statusTag, resultText, standingsTable, renderWhenChanged } from "/static/common.js";
import { MAP, ordinal } from "/static/rules.js";

const parts = new WeakMap();

function layout(host) {
  if (parts.has(host)) return parts.get(host);
  const boxes = Object.fromEntries(["head", "winner", "next", "schedule", "standings", "teams", "results"].map(name => [name, el("div")]));
  host.replaceChildren(boxes.head, boxes.winner, boxes.next,
    el("div", { class: "split" }, boxes.schedule, el("div", {}, boxes.standings, boxes.teams)), boxes.results);
  parts.set(host, boxes);
  return boxes;
}

export function renderNight(host, night, me = null) {
  const box = layout(host);
  const empty = !night.teams.length;
  renderWhenChanged(box.head, [night.name, night.phase, night.round, empty], () => el("div", { class: "view-head" },
    el("div", {}, el("h1", {}, night.name || "Manager Night"), el("p", { class: "soft" }, phaseText(night, empty)))));
  renderWhenChanged(box.winner, [night.champion, night.standings], () => night.champion && winnerPanel(night, me));
  renderWhenChanged(box.next, me && [me.next, me.live, me.locked, me.ready, night.teams, night.phase, night.standings], () => me && nextPanel(night, me));
  renderWhenChanged(box.schedule, [night.matches, night.teams, me?.team], () => !empty && schedulePanel(night, me));
  renderWhenChanged(box.standings, [night.standings, night.teams], () => !empty && el("div", { class: "panel" },
    el("h2", {}, "Standings"), standingsTable(night, me?.team),
    el("p", { class: "soft small standings-note" }, "The top two teams play the final.")));
  renderWhenChanged(box.teams, [night.teams, night.phase], () => !empty && teamsPanel(night));
  renderWhenChanged(box.results, [night.matches, night.teams, me?.reports], () => !empty && resultsPanel(night, me));
}

function phaseText(night, empty) {
  if (empty) return "The night hasn't been set up yet. This page updates by itself.";
  return {
    setup: "The first round hasn't started yet.",
    league: `The league is in round ${night.round} of 3.`,
    final: `The final is in game ${night.round}. The first team to win two games wins the night.`,
    done: "The night is over.",
  }[night.phase] || "";
}

function winnerPanel(night, me) {
  const winner = night.teams.find(t => t.id === night.champion);
  const loser = night.matches.find(m => m.stage === "final")?.teams.find(t => t !== night.champion);
  return el("div", { class: "panel gold" }, el("h2", {}, `${winner?.name} Won The Night`),
    el("p", { class: "soft" }, `${winner?.manager}'s team beat ${teamName(night, loser)} in the final.${me?.team === night.champion ? " Congratulations!" : ""}`));
}

const pair = (night, match) => el("div", { class: "versus" }, teamName(night, match.teams[0]), el("span", {}, "against"), teamName(night, match.teams[1]));

function nextPanel(night, me) {
  const match = me.next;
  if (me.live && match) {
    return el("div", { class: "panel lit" }, el("h2", {}, "Your Match Is Live"), pair(night, match),
      el("p", { class: "soft" }, `${matchTitle(match)}, ${MAP}. The bots play it by themselves. The draft starts about a minute after the match opens.`),
      el("h3", { class: "watch-title" }, "How To Watch"), watchPanel(me.live.connect, me.live.password));
  }
  if (me.locked) {
    return el("div", { class: "panel lit" }, el("h2", {}, "Your Match Is Starting"), match && pair(night, match),
      el("p", { class: "soft" }, "The details for watching appear here in a moment."));
  }
  if (match) {
    const other = match.teams.find(t => t !== me.team);
    const theirs = night.teams.find(t => t.id === other);
    const side = match.teams[0] === me.team ? "blue" : "red";
    return el("div", { class: "panel" }, el("h2", {}, "Next Match"), pair(night, match),
      el("p", { class: "soft" }, `${matchTitle(match)}, ${MAP}. You play on the ${side} side.`),
      el("p", { class: "soft" }, `${me.ready ? "Your team sheet is locked." : "Your team sheet isn't locked yet."} ${theirs?.name} ${theirs?.ready ? "is ready" : "isn't ready yet"}.`),
      el("div", { class: "btns next-buttons" }, link(me.ready ? "Open Team Sheet" : "Finish Team Sheet", "#sheet", { class: me.ready ? "" : "primary" })));
  }
  const place = night.standings.find(r => r.team === me.team)?.place;
  if (night.phase === "done" || night.phase === "final") {
    return night.champion === me.team ? null : el("div", { class: "panel" }, el("h2", {}, "Your Night Is Over"),
      el("p", { class: "soft" }, `Your team finished the league in ${ordinal(place)} place. Thank you for playing.`));
  }
  return el("div", { class: "panel" }, el("h2", {}, "Your League Matches Are Done"),
    el("p", { class: "soft" }, "The final starts after every league match has finished. The top two teams play it."));
}

function schedulePanel(night, me) {
  const rounds = new Map();
  for (const match of night.matches) {
    const title = match.stage === "final" ? "Final, Best Of Three" : `Round ${match.round}`;
    rounds.set(title, [...(rounds.get(title) || []), match]);
  }
  return el("div", { class: "panel" }, el("h2", {}, "Schedule"), [...rounds].map(([title, matches]) => {
    const open = matches.every(m => !m.teams[0]);
    return el("div", { class: "round" }, el("h3", {}, title), open
      ? el("div", { class: "match" }, el("p", { class: "soft" }, "The top two teams of the league play here."), statusTag("waiting"))
      : matches.map(m => el("div", { class: "match" }, scoreLines(night, m, me), el("div", { class: "side" }, statusTag(m.status)))));
  }));
}

function scoreLines(night, match, me) {
  return el("div", { class: "teams" }, match.teams.map((team, i) => {
    const won = match.status === "done" && match.winner === team;
    return el("div", { class: match.status !== "done" ? "" : won ? "won" : "lost" },
      el("span", {}, teamName(night, team), me?.team === team && el("span", { class: "soft" }, " (You)"), won && el("span", { class: "sr" }, " won")),
      match.kills && el("span", { class: "num" }, `${match.kills[i]} ${match.kills[i] === 1 ? "kill" : "kills"}`));
  }));
}

function teamsPanel(night) {
  const playing = night.phase === "done" ? [] : night.phase === "final" ? night.standings.slice(0, 2).map(r => r.team) : night.teams.map(t => t.id);
  return el("div", { class: "panel" }, el("h2", {}, "Managers"), night.teams.map(team => el("div", { class: "match" },
    el("div", {}, el("div", { class: "strong" }, team.name), el("div", { class: "soft small" }, team.manager)),
    playing.includes(team.id) && el("span", { class: `tag ${team.ready ? "good" : ""}` }, team.ready ? "Ready" : "Not Ready"))));
}

function resultsPanel(night, me) {
  const done = night.matches.filter(m => m.status === "done").reverse();
  return el("div", { class: "panel" }, el("h2", {}, "Results"),
    !done.length && el("p", { class: "soft" }, "No match has finished yet."),
    done.map(match => {
      const replay = replayLink(match.replay), report = me?.reports.includes(match.id);
      return el("div", { class: "match" },
        el("div", {}, el("div", { class: "strong" }, `${matchTitle(match)}: ${teamName(night, match.winner)} Beat ${teamName(night, match.teams.find(t => t !== match.winner))}`),
          el("div", { class: "soft small" }, resultText(night, match))),
        (report || replay) && el("div", { class: "btns result-buttons" }, report && link("Read Report", `#report/${match.id}`), replay),
        match.voyagers?.some(v => v.length) && el("div", { class: "lineups" }, match.teams.map((team, i) =>
          el("div", {}, el("div", { class: "soft small" }, `${teamName(night, team)}${match.kills ? `, ${match.kills[i]} kills` : ""}`),
            el("div", { class: "slots" }, match.voyagers[i].map(id => el("span", { class: "slot", title: voyager(id).name }, portrait(id, { loading: "lazy" }))))))));
    }));
}
