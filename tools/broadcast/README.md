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

The page reads `event.js` next to it every 10 seconds. Edit `event.js` and save
to update the stream: team rows (points per round, first places, cores) and
each bracket match (team names, game wins, `live` for the match on stream,
`done` once it is over). Empty slots show labels such as "Winner US1".
Standings sort by points, then first places, then cores; set `order` on a
team to force a place after a referee tiebreak.

For a live event, use the browser-source URL option and append `?feed=https://event.example.org` to the URL for standings.html. The overlay loads the event service’s `/event.js` every 10 seconds. Omit the feed parameter to keep using the local file.
