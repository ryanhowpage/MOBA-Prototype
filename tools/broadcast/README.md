# Broadcast pages (Delta Cup)

Stream graphics that live outside the game client. The draft boards and the
in-game stream bar are in the client itself (spectators: `ui/broadcast_draft.gd`,
`ui/stream_bar.gd`, switched with B, the Spectator "Broadcast overlay" key).

## standings.html: bracket and standings ("Standings" scene)

Stage 1 standings (The Delta, 12 teams, 4 rounds) beside the Stage 2 double
elimination bracket on Relay Prime, with the Spire play-in.

1. In Streamlabs Desktop, add a **Browser Source** to the Standings scene.
2. Tick **Local File** and pick `tools/broadcast/standings.html`.
3. Width 1920, height 1080.

### Event day: fills itself

Nobody edits anything on event day. The game servers write each finished
game's result file, the event service (`deploy/events/relay-bracket.py`)
scores it within about five seconds, and the page reads the service's
`/event.js` every 10 seconds: Stage 1 points per round (bonuses and the
doubled round 4 included), first places, cores, the order after tiebreaks,
a LIVE tag on teams whose lobby is playing, every bracket series with game
wins, and the headline chip (the match marked Live on the admin page, else
what is playing, else what is next).

Point the page at the service once, either way:

- open `event.js` and set `feed: "https://<event service address>"`, or
- use the browser source's URL option and add `?feed=https://<event service address>`
  to standings.html.

Set `BROADCAST_SUBTITLE` in `/etc/moba/bracket.env` (for example
`March 2027 · $5,000 prize pool`) for the line under the title; the current
stage is added after it. If the service can't be reached, the page keeps the
last standings it showed.

`deploy/events/test_server_result_feed.py` checks this end to end: a real
game server's result file goes through the event service into `/event.js`,
and headless Chrome renders it on standings.html.

### Without the event service (rehearsals)

Leave `feed` empty and the page reads `event.js` next to it every 10 seconds.
Edit `event.js` and save to update the stream: team rows (points per round,
first places, cores) and each bracket match (team names, game wins, `live`
for the match on stream, `done` once it is over). Empty slots show labels
such as "Winner US1". Standings sort by points, then first places, then
cores; set `order` on a team to force a place after a referee tiebreak.
