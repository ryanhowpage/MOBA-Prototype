// Delta Cup event data for standings.html (the stream's "Standings" scene).
// EVENT DAY: nobody edits this file. Set feed below to the event service's
// public address (deploy/events, e.g. "https://bracket.example.org") and the
// page fills itself from the game servers' results every 10 seconds. The
// rest of this file is only for rehearsals or an event without the service:
// edit and save, and the page reloads it. Leave a value as null for "not
// played yet".
//
// stage1.teams: one row per team. rounds = points earned in rounds 1-4,
//   bonuses included, round 4 already doubled. wins = lobbies won (first
//   places), cores = cores destroyed. The page sorts by points, then first
//   places, then cores (the rulebook's next tiebreakers, shared game and time
//   survived, are the referee's call: set "order" to force a place).
// stage2: each match by its id. a and b are team names (or leave "" for the
//   default label), sa and sb game wins, live true while it is on stream.
window.DELTA_CUP = {
  feed: "",
  title: "DELTA CUP",
  subtitle: "March 2027 · $5,000 prize pool · 12 teams",
  next: { label: "Next: Upper semifinal 1", time: "" },
  stage1: {
    teams: [
      // { name: "Nebula Nine", rounds: [2, 3, 1, null], wins: 1, cores: 1 },
    ],
  },
  stage2: {
    US1: { a: "", b: "", sa: null, sb: null, live: false },
    US2: { a: "", b: "", sa: null, sb: null, live: false },
    UF: { a: "", b: "", sa: null, sb: null, live: false },
    GF: { a: "", b: "", sa: null, sb: null, live: false },
    PI: { a: "", b: "", sa: null, sb: null, live: false },
    LR1a: { a: "", b: "", sa: null, sb: null, live: false },
    LR1b: { a: "", b: "", sa: null, sb: null, live: false },
    LR2a: { a: "", b: "", sa: null, sb: null, live: false },
    LR2b: { a: "", b: "", sa: null, sb: null, live: false },
    LS: { a: "", b: "", sa: null, sb: null, live: false },
    LF: { a: "", b: "", sa: null, sb: null, live: false },
  },
};
