class_name DedicatedServer
extends Node
## Networking for online matches: an authoritative ENet server, plus the thin
## client side of the same protocol (Godot RPCs need the same node and the same
## RPC functions on both ends, so both live here).
##
## Server: started by net/server_main.gd. The server runs the whole simulation.
## Clients only send orders (rpc_move, rpc_attack, rpc_cast...), and the server
## checks each one and calls the matching Champion.order_* function, exactly as
## PlayerController and BotAI do offline. Every tick each client is sent only the
## units its team can see (Game.can_see), so fog of war can't be read off the wire.
## Empty champion slots are played by bots; a player who leaves is replaced by one.
##
## Phases: the server cycles lobby -> draft -> match -> results -> lobby.
##   Lobby: players join a seat on the team with fewer players (they can move
##     to any free seat) and press Ready. The lobby leader can change the map
##     and team size here (rpc_lobby_settings) between matches, so nobody
##     has to restart the server to play a different map. When every player is ready, or the
##     lobby leader (the player who joined first) presses Start, a short
##     countdown starts the draft.
##   Draft: net/draft.gd runs the champion draft (blind bans, then snake
##     picks); bots draft for empty seats. Numbers are in data/draft_rules.tres.
##     Players also choose their two utility spells (rpc_draft_spells) until
##     the draft ends; anyone who doesn't gets their class's pair.
##   Match: the map is built with the drafted champions, each player gets
##     their seat's champion (`_welcome`) and snapshots start. The world stays
##     frozen until every player's client has loaded, or load_timeout passes.
##   Results: the winner is shown for a few seconds, then back to the lobby
##     with the same seats.
## Every change in the lobby or draft is sent as `_lobby` / `_draft` messages.
## A player who joins mid-match takes over a bot's seat, champion and all.
##
## Client: net/client_world.gd draws what the server sends. This node keeps the
## last lobby, roster and every unit description it was sent, so a scene that
## starts late (or reloads between matches) can catch up.
##
## The node always lives at /root/DedicatedServer so RPC paths match on every
## machine, and it survives scene reloads between matches.
##
## Spectators: a client can join as a spectator instead of a player
## (rpc_spectate, or rpc_lobby_spectate from a lobby seat). Spectators take no
## seat, don't count toward Ready, the leader or the draft, and can't give
## orders. They see the lobby, the draft as a neutral viewer (bans stay hidden
## until the ban turn ends, like for any other team), and in a match every
## unit on the map with no fog (team -1 in _send_view), plus the scoreboard,
## kill feed and result. They keep watching from match to match until they
## leave or take a seat in the lobby. --max-spectators=N caps them (default 4).
##
## Competition (net/competition.gd, `comp`): tournament draft, team names,
## best-of series, pauses (rpc_pause, F9), passwords and referees, and a JSON
## result file per match. A referee joined with --admin-password and may
## change every lobby setting and pause or resume at any time; with no
## referee online the lobby leader holds those rights (rpc_lobby_rules,
## rpc_series_reset). A paused match freezes the world and refuses orders.
##
## Spectator delay (--spectator-delay=SECONDS): during a match everything a
## spectator is sent waits that long in _spec_queue first (_send), so a
## stream can't be used to ghost. Messages keep their order; lobby messages
## wait behind match ones until the queue is empty.
##
## Replays (--record, net/replay.gd): the server records what a spectator
## would see (every unit, no fog) from each match's start to its result, at
## RECORD_EVERY ticks, into a compressed file in --replay-dir (default
## user://replays). The main menu's Replays screen plays them back through
## the same client code (ReplayPlayer). --replay-share serves that folder
## for download on TCP at the game's port number (net/replay_share.gd), and
## --replay-keep=N (default 200) deletes the oldest past N.
##
## Run a server from the project folder:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --map=spire --team-size=2
## or from an exported game:  MOBA.exe --headless -- --server --port=7777 --map=prime
## Options (all optional): --port=7777  --max-players=10  --map=prime|spire|delta
##   --team-size=N  --tick-rate=60
##   --map picks the first map (default: Relay Prime for 5v5, otherwise The
##   Spire; The Delta is three teams of up to three, default three) and
##   --team-size the champions per team on it; the lobby leader can change
##   both between matches.
##   --quick-draft (short lobby countdown, instant bot picks, no bot bans: for testing)

signal connected_to_server
## The lobby changed: seats, ready flags, phase, countdown (see _lobby_state).
signal lobby_received(info: Dictionary)
signal referee_chunk(request: int, duration: float, packet: PackedByteArray)
signal replay_reset
## The draft changed (see Draft.state_for).
signal draft_received(state: Dictionary)
signal welcomed(champ_id: int, team: int)
signal rejected(reason: String)
## The ranked match ended. `message` says why it was called off, "" if it was
## played to the end.
signal ranked_over(message: String)
signal units_spawned(spawns: Array)
signal units_gone(ids: PackedInt32Array)
signal snapshot_received(tick: int, units: Array, me: Dictionary)
signal roster_received(rows: Array)
signal effects_received(effects: Array)
## Client: this player's own combat text events (visuals/combat_text.gd).
signal combat_text_received(data: PackedInt32Array)
## `shutdown` is the kill streak bounty collected on a champion (0 if none).
signal unit_died(victim_id: int, killer_id: int, shutdown: int)
## 5v5 map objects that aren't units: tower ruins and the salvage drop.
signal props_received(props: Dictionary)
## A line for the HUD feed (team system events, or why G did nothing).
signal notice_received(text: String, color: Color)
## A teammate's ping (core/pings.gd). Only your own team's pings arrive.
## `target_id`: the enemy unit it follows (0 for none).
signal ping_received(type: int, pos: Vector3, sender: String, label: String, target_id: int)
## A teammate's smart ping (core/smart_pings.gd): "Jump Drive ready in 40s".
signal announce_received(sender: String, text: String)
## A teammate's minimap stroke (world x/z points).
signal stroke_received(points: PackedVector2Array, sender: String)
signal match_over(winner_team: int)
## A Top Play arrived whole, or the match has none.
signal top_plays_changed
## Client: this team's surrender vote changed (see surrender_state).
signal surrender_received(state: Dictionary)
## Client: a chat line (core/chat.gd) for us: scope Chat.TEAM or Chat.ALL,
## the sender's team, player name and Voyager, and the cleaned text.
signal chat_received(scope: int, team: int, sender: String, voyager: String, text: String)
## Spectators: the match clock and team state (see _watch_state).
signal watch_received(state: Dictionary)
signal disconnected

## Bump whenever an RPC signature or the snapshot layout changes, or when
## client and server must agree on new game data (6: energy damage, energy
## resist and its items; an older client would order items this server lacks.
## 7: consumables, item slot keys and moving items between slots.
## 8: effect recipes and events, status flags; see visuals/fx_director.gd.
## 9: flat armor and energy pen and their items.
## 10: recall animations. 11: teleport animations and assist gold.
## 12: base teleport online. 13: map choice and the leader's lobby settings.
## 14: post-game stats rows ride with the match result. 15: stat points.
## 16: ability charges in the private state, for talents. 19: pings.
## 20: field samples, slingshot corridors and the leashed status.
## 21: critical hits: "crit" effect events (ck: attack or spell, amt).
## 22: kill streak bounties: roster rows carry the bounty, deaths the shutdown.
## 23: knocked-out teams on The Delta.
## 24: player names (hello carries the name; "ign" in champion descriptions,
##     roster rows end with it) and other champions' mana share in snapshot
##     rows (16-bit field mask)).
## 25: champion files renamed (flashpoint, beepis, regolith, cordon), so
##     older clients name champions the server no longer has.
## 26: private state carries "objectives", the objective respawn timers the
##     player's team knows (core/objective_timers.gd).
## 27: Null Buoys (unit kind "null_buoy", rpc_place_null_buoy).
## Main: 28: team buffs and relics online (rpc_team_buff, rpc_relic_active,
##     rpc_pick_relic; private state carries "relic" and "buffs"), and
##     effect events follow terrain sight (shots fired from fog are sent
##     once they come into view).
## Main: 29: post-game rows carry "ace" (the losing side's best player), and
##     the MVP comes from the winning team.
## BETA (beta/nebula-touched) keeps its number above main's so BETA and
## live clients never join each other's servers:
## 28: Nebula-Touched Voyagers and their status flags (sight capped,
##     grounded, shredded, marked).
## 29: pets (unit kind "pet" with its owner; Goobler's Pickler) and the
##     frenzied, hunted and enlarged statuses.
## 30: Fixation Brand's own "branded" status (bit 29).
## 31: Lodestar, Corvid and Drydock: "cons" effects (walls, rings, stars,
##     links, flocks) and the flocked and scattered statuses (bits 30, 31).
## 32: BETA takes in main's 28 and 29 (team buffs and relics online, aces).
## Main: 30: playtest notes (rpc_playtest_note: text, JPEG screenshot, client
##     details), saved by the server (core/playtest_reports.gd).
## Main: 31: smaller snapshot rows: 16-bit net ids (32-bit past 32767), and
##     health, max health and shield as whole points in 16 bits. The roster
##     is sent as changes ({"full": rows, "diff": changed fields}, see
##     _roster_delta).
## 33: spectators (BETA).
## 34: BETA takes in main's 30 (playtest notes), on top of BETA's 33.
## 35: BETA takes in main's 31 (smaller snapshot rows, roster changes).
## 36: Chorus's next chord ("chord" in the player's own state).
## 37: "rooted" effect events (Ballast Plating's root).
## 38: "knocked_up" effect events (Keel's Anchor Drop).
## 39: "cooldown_reset" effect events (Corvid's Scatter on a takedown), and
##     effect events carry pe (which passive effect fired), cl (cleansed),
##     rb (bonus resists) and dash (a shield that dashes, Brace).
## 40: Ion's Static Fan: "cone" effect messages (x, z, dx, dz, len, ang, st,
##     slow), drawn by a visual_only ConeEffect (main's 33).
## 41: hold-to-charge abilities (Salvor's Reel In): rpc_release_charge, and
##     "charge_start" / "charge_end" effect events.
## 42: Coil's Polarity: "stacks" in the player's own state (main's 33; the
##     charged look rides on the passive's effect events, since BETA's
##     status flag bits are full).
## 43: Monolith's Mass Shell: "shell_burst" effect events (its sound; the
##     ring rides on a visual_only AreaEffect).
## 44: floating combat text: rpc _combat_text (each player's own damage,
##     heal, shield and last-hit gold events, packed by CombatText.pack).
## 45: fountain turrets: unit kind "fountain_turret".
## 46: competition: rpc_pause, rpc_lobby_rules, rpc_series_reset, a password
##     on rpc_hello / rpc_spectate, and "comp" in the lobby message.
## 47: snapshot rows carry a second status word, flags2 (mask bit 512), for
##     the roadmap Voyagers' statuses (StatusFx.FLAGS2).
## 48: line hazards ("line" effect messages: x1, z1, x2, z2, w, dur, look),
##     "fence" and "waypoint" constructs, and FLAGS2 "frosted" (Comet).
## 49: Capcom, Accretor and Q.U.I.N.N.: "pick" effects (crates and debris on the
##     ground), "pickup" effect events (take / pull), the sight boost ("sb")
##     on buffed events, and "crate" in the player's own state.
## 50: Oort, Gyre and Cinder: "storm" and "trail" effect messages (Gyre's
##     storms, dash trails) and belt_lend / belt_grow / belt_break passive
##     events carrying n, dur and r (Oort's belt).
## 51: Perihelion, Equinox and Parsec: effect events "parried" and "landed",
##     construct kinds "lock" and "scales", flags2 bits 28-31.
## 52: Ansible, Cadence and Orrery: "tangle", "hop" and "planet" effect events
##     (Entangle, SignalHop, PlanetOrbiter) and flags2 bits 16-19.
## 53: Tachyon, Quasar and Solstice: "dstrike", "beam" and "lens" effects,
##     "beam_left" in the player's own state, FLAGS2 bits 24-27.
## 54: Photon, Albedo and Mirage: "mirror", "light_beam" and "dome" effects, the
##     "decoy" unit kind, and FLAGS2 bits 12-15 (focused, reflecting,
##     ghosted, veiled).
## 55: "afterimage" units (Redshift) and FLAGS2 "nightmarked" (Sable) and
##     "magnetized" (Ferrite).
## 56: The Delta's capture reactor: "reactor" in the player's private state
##     (CaptureReactor.state_dict); no Salvage drones or Relay Gate there.
## 57: "bonds" in the player's own state: their pair synergies as
##     Synergies.hud_rows (on, combo hits, stats while on) for the HUD.
## 58: Lyra renamed to Cadence: her champion id, model, fx and sound keys are
##     now "cadence", so older clients can't resolve her.
## 60: "forge" in the player's own state (Forge Core picks, Overcharged
##     picks, Cores bought, the open offer) and rpc_forge_pick.
## 61: "rush" in the player's own state (Astronaut's Sample Rush stacks and
##     seconds left).
## 62: the passive counters in the player's own state for the HUD's P box:
##     "acount" (attack_counter, attack-count passive pips), "sleft" (passive_stack_left,
##     the stack timer bar) and "pcd" (passive_cooldown_left).
## 63: minion attack animations (Lane minions wind up, strike, walk and
##     collapse; cannons fire a real shell).
## 64: "caps" in the player's own state (sight caps on its team's units,
##     net id -> meters); rpc_place_null_buoy also fires "sweep"
##     consumables (Sweep Flare); Sensor Buoys only seen by true sight.
## 65: bigger walled bases and larger maps (a client must build the same map
##     layout as the server: base walls, moved bases, longer lanes), and a
##     gate per team on The Spire.
## 66: jungle monsters send their model id and lead flag (clients drew every
##     camp as shardbacks), their attacks, and "monster_died",
##     "monster_spawn" and "monster_aggro" events (animations, effects and
##     sounds per creature).
## 69: directional charges stream aim while held.
## 70: "dstrike" carries "loop" (a Causality Loop replay) so clients count
##     the attacks queued on each target (LoopTally).
## 71: Breach Surge stacks ride private and spectator state.
## 72: Zerus forms, residue marks and target-only passive cues.
## 73: Attackable shelter domes, Pressurized state and Bounce landing markers.
## 74: Epoch clock and strike events identify their owner and follow target visibility.
## 75: Strafe transmits private Tally, alternating gun and combat timers.
## 76: Rockfall core, Peak Drop warning and window, Second Wind pack state (Summit).
## 77: rpc_attack_move: attack-move to a ground point (the server picks targets).
## 78: Whole private states go reliably (_private_full) with a send number, not over the MTU unreliably.
## 79: Relay cells in props ("cells": position, kind, time left, carrier and its team).
## 81: distinguish knockback in the second snapshot status word.
## 82: teleport parity lets clients snap even across short blinks.
## 83: objectives fixes (relay cells and tower ruins state in snapshots).
## 84: spectator watch state carries team reveals, sweeps and exact sight caps.
## 85: team vision for online landing cues and concealed delayed strike origins.
## 86: Spire drafts send seat-specific offers and shared-pool confirmations.
## 87: teleport parity applies to pets and other units as well as champions.
## 88: Null's Fade center strip (cone bw) and burst charge timers in private state.
## 89: "signal_marked" effect events (Hush's Dead Air).
## 90: Truss: "truss" (turret, pylon) and "mine" unit kinds, "blast" walls,
##     truss_* effect events.
## 91: Vela's private Full Sail flag, Solar Sail stacks and end time.
## 92: Roche's private Tidal Mass bank ("tide_bank").
## 93: Payload and Drogue: paint pips, Overwatch, High Orbit and Radar Blackout
##     in private state, the Drop warning (FLAGS2 bit 20) and "sid" on "dstrike".
## 94 adds tournament reserves, fearless locks, held seats and referee decisions.
## 95 sends each tower's tier (outer, inner, core) to clients.
## 96 adds the surrender vote (rpc_surrender, _surrender_state).
## 97 adds allied_hauler units, the Hauler clock and the on-map Leviathan.
## 98 adds The Drone Druid: his brood in the public state and minion brood buff/focus/claim flags.
## 99: public Voyager appearance byte for Vela's sails and Roche's Tidal Mass.
## 100 includes the final match clock in results for late spectators.
## 101 synchronizes the owner's brood cooldowns and acknowledges Brood Shift requests.
## 102 sends dead Voyagers' respawn timers to spectators and replays.
## 103: the draft state carries the whole turn order ("order") for the broadcast board.
## 104: The Drone Druid's reworked Q/R state.
## 105: Prism Koi river current and Wake Beacon state.
## 106: tournament first pick and side swaps in the lobby state and rules.
## 107 includes build and gameplay data fingerprints on player and spectator join.
## 108 adds the First Selection phase ("selection") and rpc_first_selection.
## 109: Stowaway: Stow's and Breakout's recast windows, the Free Ride crit and
##     the Breakout mark in private state; "stowed" and "stow_carrying"
##     (FLAGS2 bits 6 and 7).
## 110: Torque and Klaxon: Flywheel spin and Red Alert's windup in private
##     state; "clutch", "redline", "red_light" and "drawn_fire" (FLAGS2 bits
##     10, 21, 8 and 9).
## 111 changes Team Ordnance activation and replicated state.
## 113: "npc_move" / "npc_impact" events (the Leviathan's Wing Gust, Abyssal
##      Dive and Enrage, and the Salvage Haulers' telegraphed slam); an enraged
##      Leviathan sets FLAG_UNIT_MODE.
## 114: rpc_hello / rpc_spectate carry a Discord account join ticket (last argument).
## 115: private relic state includes timed bonuses, including fields from allies.
## 116: referees can request a recording chunk during a tournament match.
## 117: private state carries "undo_label" (what the shop's Undo reverts).
## 119: cast acknowledgements for predicted charges and per-client strike timing updates.
## 120: Geyser, Coupler and Hawser join DEV: Hawser's Belay/Snag/Hard Over, Geyser's
##      Steam Mantle/Blowhole, Coupler's enemy links, shared crowd control and Runaway Train.
## 121: match loading screen progress (DEV).
## 124: Homing Beacon crate follow fields (DEV).
## 125: ENet compresses multiplayer traffic.
## 126: Sharkbite state (form, Shark Bar timers, stuck javelin) and effects.
## Voyager Test: Torque, Klaxon, Stowaway and the batch of five sit above DEV.
## 127: Stowaway/Torque/Klaxon state and effect events.
## 128: Red Alert ring outcomes and spectator Flywheel capacity.
## 130: in-match text chat (rpc_chat / _chat: team and all chat, quick lines).
## 131: pings tied to an enemy unit, smart-ping announcements (rpc_announce /
##      _announce) and minimap strokes (rpc_draw_stroke / _stroke).
## 132: draft Reactor pages and public roster pages (field 16).
## 133: team and spectator Reactor bonuses and the owner's Module deadline.
## 134: Patch 0.17 on LIVE (main only: DEV 133 without Stowaway, Torque and Klaxon).
## 135: DEV after Patch 0.17; same messages as 133, a number LIVE never uses.
## 136: private state carries "timed_stats" (every timed bonus) and the pet's
##      respawn time, lobby pauses carry a reason, passive stacks go to everyone.
## 138: account levels, badges and locked Voyagers (_voyager_locks,
##      rpc_new_ticket, lobby seat cards, roster field 17).
## 139: ranked matches: _ranked_over, lobby state "ranked" with each seat's
##      "rank" and "step", draft state "held".
## 142: matches from the unranked queue: lobby state "queue_mode" (140 was
##      never merged under that number).
## 143: skins: "skin" on Voyagers, decoys and afterimages, roster field 18; title,
##      banner and Voyager mastery on seat cards, and the owner's look on wards.
## 144: private state carries "recap", what killed you (core/death_recap.gd).
## 145: lobby state "report": the match's id and the signed-in players in it
##      (core/reports.gd).
## 146: Top Plays after a match (_top_play, and `plays` on _match_over).
## 147: a player from the queue names their match in rpc_hello.
## 148: "recap" says when an execute ended the fight, and its Others row
##      lists damage by type.
## 149: relay cells are stored by the team: "cells" counts in the private and
##      watch state, a "cell_stored" effect, and no cells in the props.
## 150: Patch 0.18 on LIVE (main only).
## 151: spawn rows of afterimages and decoys carry the copied name, level and
##      mana, and a dead Voyager's roster row ends with its respawn seconds.
##      Summit's appearance byte says whose jump it is while in the air (1 Peak
##      Drop, 2 carried); Top Plays states carry standing effects and rubble.
##      Standing effects carry eid. effect_end removes a canceled one early.
##      Private state's optional "recasts" (key -> match time it closes) opens the
##      player's own second casts.
##      A guest's hello carries "guest:" and a random proof as its ticket, so a
##      dropped guest gets its own seat back.
## 152: the maps changed (more brush, six Repair Nodes on Relay Prime), so both
##      ends need the same build. No message changed.
## 153: a captain draft can be loaded into the lobby (net/loaded_draft.gd):
##      rpc_lobby_draft and rpc_lobby_draft_remove, and the lobby's "loaded".
## 154: The Spire's new map (LaneMap), so both ends need the same build, and
##      the Beacon's "site" in its state (CaptureReactor.state_dict).
## 155: Patch 0.19 on LIVE (main only: DEV 154 minus what is held).
## 156: the reworked kits (abilities/kits): "kits" in the team state (each kit's
##      own state, who is carried, scared or asleep, zones and props), "kit_prop"
##      spawns, "kit" events, and "kit_own" and "kit_recasts" in the private state.
## 200: Voyager Test only: Sapper, Gemini (the twin unit), Airlock, Launchpad and
##      Flyby state and effects. Far above DEV's numbers so the two never look
##      compatible; take DEV's next free number when these Voyagers join DEV.
## 203: DEV's 151 joins Voyager Test, and Hoo-Ahn's two forms.
## 204: DEV's 152 joins Voyager Test.
## 205: DEV's 153 joins Voyager Test.
## 206: DEV's 154 and 156 join Voyager Test, and 32 Voyagers play reworked abilities.
const PROTOCOL_VERSION := 206
const TournamentFingerprint = preload("res://net/tournament_fingerprint.gd")
const TournamentIntegrityReport = preload("res://net/tournament_integrity_report.gd")
var _verified_builds := {}
## Ticks between combat text messages (each carries every event since the last).
const COMBAT_TEXT_EVERY := 2
const NODE_NAME := "DedicatedServer"
const DEFAULT_PORT := 7777
const HELLO_TIMEOUT := 5.0
## ENet peer timeout (see ENetPacketPeer.set_timeout): a peer that stops
## acknowledging packets is dropped after PEER_TIMEOUT_MS, or after
## PEER_TIMEOUT_MIN_MS once PEER_TIMEOUT_LIMIT resends have gone unanswered.
## ENet's defaults are 32, 5000 and 30000.
const PEER_TIMEOUT_LIMIT := 32
## Allow a slow client to stand still while it builds the map.
const PEER_TIMEOUT_MIN_MS := 10000
## The stall also inflates ENet's round-trip estimate. Leave time for
## retries after loading, since each lost retry doubles the wait.
const PEER_TIMEOUT_MS := 30000
## The client's timeout for the server (see _on_connected). The server's
## main thread stands still while it builds each match's map (about 8 s on
## the 1-vCPU DEV server before the waypoint cache, a few seconds on a
## first build after it): with ENet's 5 s default the client gave up on the
## server in the middle of that, and every online match dropped at its
## start. A server that really went away is still noticed within 30 s.
const SERVER_TIMEOUT_MIN_MS := 20000
const SERVER_TIMEOUT_MS := 30000
## ENetPacketPeer.throttle_configure values for every player (see
## _on_peer_connected): ENet's default interval, and its largest step up.
const THROTTLE_INTERVAL_MS := 5000
const THROTTLE_ACCELERATION := 32
## Orders a client may send per second (token bucket), and the burst it may save up.
const ORDER_RATE := 20.0
const ORDER_BURST := 30.0
const DRAFT_RULES: DraftRules = preload("res://data/draft_rules.tres")
const SETUP: MatchSetup = preload("res://data/match_setup.tres")
const PHASE_LOBBY := "lobby"
const PHASE_DRAFT := "draft"
## Two-team tournaments, before the draft: the team holding First Selection
## picks a side or the draft order, then the other team picks the other.
const PHASE_SELECTION := "selection"
const PHASE_MATCH := "match"
const PHASE_RESULTS := "results"
## Seconds between draft messages when nothing changed, to keep timers in step.
const DRAFT_SYNC_INTERVAL := 1.0
const STATS_INTERVAL := 10.0
## Seconds between roster updates (every champion's level, score and items).
const ROSTER_INTERVAL := 1.0
const MAX_ITEM_ID_LENGTH := 64
## Largest team size the lobby leader can choose.
const MAX_TEAM_SIZE := 5
const CHAMPION_DIR := "res://data/"

## Snapshot row layout: [net_id, x, z, facing, hp, max_hp, flags, shield, level, mana, flags2, appearance].
## flags2 is a second u32 of status bits (StatusFx.FLAGS2), since `flags` is full.
## On the wire each row is packed into bytes (see _pack_row): the net id, a
## bit mask, then only the fields that changed since the last row this peer
## was sent, with positions in 1/32 m, facing in 1/10000 rad and health and
## shield in whole points (so regeneration doesn't resend health every tick). Every unit is
## sent whole every FULL_EVERY ticks in case a packet was lost. A message
## holds at most SNAPSHOT_BYTES bytes so it fits in one UDP packet. Clients
## get whole rows back as arrays through `snapshot_received`.
const ROW_SIZE := 12
const SNAPSHOT_BYTES := 1000
const POS_SCALE := 32.0
const ANGLE_SCALE := 10000.0
const ROW_WIDTHS := [2, 2, 2, 2, 2, 4, 2, 1, 1, 4, 1]
const ROW_ALL := 0x7FF
## Private state (gold, cooldowns...) goes out every this many ticks: only
## the keys that changed, with all of it every PRIVATE_FULL_EVERY sends.
const PRIVATE_EVERY := 3
const PRIVATE_FULL_EVERY := 10
## Rows that haven't changed are skipped, but every unit is sent at least
## this often (ticks), in case an unreliable packet was lost.
const FULL_EVERY := 15
const FLAG_ALIVE := 1
const FLAG_WINDING_UP := 2
const FLAG_STUNNED := 4
const FLAG_SLOWED := 8
const FLAG_RECALLING := 16
const FLAG_DASHING := 32
const FLAG_TARGETABLE := 64
const FLAG_SILENCED := 128
const FLAG_BLINDED := 256
const FLAG_STASIS := 512
## Type-specific state such as a scanning probe or the last Salvage drone.
const FLAG_UNIT_MODE := 1024

var is_server := false
var port := DEFAULT_PORT
var max_players := 10
## Spectator slots on top of the players (--max-spectators).
var max_spectators := 4
## Simulation and snapshot ticks per second (--tick-rate). 60 halves the wait
## between an order arriving and the server acting on it; a 5v5 match at 60
## uses well under one core and about 40 KB/s per player.
var tick_rate := 60
## Microseconds the last server tick spent on views, snapshots and sending
## (tests/bench_server.gd reads it).
var net_usec := 0
## Champions per team, 0 = match_setup.tres default.
var team_size := 0
## The map (a MatchSetup.MAP_* id), "" = the default for the team size.
var map_id := ""
## Lobby and draft timers (data/draft_rules.tres; --quick-draft shortens them).
var draft_rules: DraftRules = DRAFT_RULES
## Tournament rules, series, pauses and results (net/competition.gd).
var comp := Competition.new()
## peer ids (players or spectators) who joined with the admin password.
var _referees := {}
## Draft summary of the match being played, for the result file.
var _match_draft := {}
var _match_jammers := {}
## Seconds until the next lobby message while paused (keeps timers in step).
var _pause_sync_left := 0.0
## Seconds spectators' messages wait during a match (--spectator-delay).
var display_spectator_delay := 0.0
var spectator_delay: float:
	get:
		return comp.spectator_delay
	set(value):
		comp.spectator_delay = value
## Serve the replays folder for download over TCP on the game's port
## number (--replay-share, net/replay_share.gd).
var share_replays := false
## Keep at most this many replay files; older ones are deleted when a new
## recording ends (--replay-keep, 0 = keep all).
var replay_keep := 200
var _share: ReplayShare = null
## [release msec, peer id, method, args] waiting for spectators, oldest first.
var _spec_queue: Array = []
## Replay recording (--record): the recorder, its view state like a
## spectator's, and the effects of ticks it skipped.
var record_decisions := false
var _decision_part := ""
var _decisions: DecisionLog
var record_replays := false
var replay_dir := "user://replays"
var _rec: ReplayRecorder = null
## Cuts and sends the finished match's Top Plays while the results show.
var _reel: TopPlaysReel = null
var _orders: PlayerOrderLog
var _rec_view := {}
## True while a caster watches (_build_tick_view).
var _casters_watch := false
## Effects since the last look of the recorder and the casters.
var _slow_effects: Array = []
const RECORDER_ID := -1000
const CASTERS_ONLY := "Only approved casters can watch this match live."
## The recorder and casters take a view every this many ticks (60 ticks/s -> 15
## a second), on the same ticks, so a caster adds little to a recorded match.
const RECORD_EVERY := 4

## Server state ----------------------------------------------------------
## The running match scene (net/server_main.gd), or null between matches.
var world = null
## peer id -> {champ, team, seat, ready: bool, loaded: bool, name: String,
## known: Dictionary, last: Dictionary (net id -> last row sent),
## tokens: float, joined_at: float}. champ is null outside a match.
var _peers := {}
## peer id -> {name, known, last, last2, joined_at, tokens, had_samples} for
## spectators. Kept apart from _peers so seats, Ready, the leader, the draft
## and orders never see them.
var _spectators := {}
## Which phase the server is in (PHASE_*).
var phase := PHASE_LOBBY
## The server's match scene (net/server_main.gd), even between matches.
var _scene = null
## _seats[team][seat] = peer id, or 0 for a bot seat.
var _seats: Array = []
var _leader := 0
## Seconds until the draft starts, or -1 when no countdown is running.
var _countdown := -1.0
## The leader pressed Start, so the countdown runs even if not all are ready.
var _forced_start := false
## Watch Bots: a spectator started a match with no player seated, so every
## seat is a bot and the spectators watch the whole draft and match. Cleared
## when a player takes a seat and when the lobby comes back after the match.
var _watch_bots := false
## A Watch Bots series in progress: the next game starts on its own when the
## lobby reopens, until the series is decided or a player takes a seat.
var _watch_series := false
var draft: Draft = null
var _draft_dirty := false
var _draft_sync_left := 0.0
var _eliminated_at := {}
## First side for drafts that rotate between games.
var _first_team := -1
## Seconds each team gets for its First Selection choice, and how long a team
## of bots takes to choose (so spectators see the step).
const SELECTION_TIME := 30.0
const SELECTION_BOT_DELAY := 2.0
## The First Selection step in progress: {holder, stage (1 or 2), first
## (holder's stage 1 choice), left (seconds)}; empty when none is running.
var _selection := {}
## The team that drafts first in this game, as First Selection decided it
## (-1 until it has run). Cleared when the lobby comes back.
var _selected_first := -1
## The draft that First Selection paused started as Watch Bots.
var _selection_bots_only := false
var accounts: GameAccountService
## The captain draft loaded into the lobby, if there is one.
var captain_draft := LoadedDraft.new(self)
## The match from a queue this server plays, ranked (--ranked-match=ID) or
## unranked (--unranked-queue), or null.
var ranked: RankedMatch = null
var _ranked_id := ""
## --unranked-queue or --unranked-queue=false; without either, the always-on
## LIVE and DEV servers offer themselves (_takes_queue).
var _queue_flag := ""
var _lobby_defaults := {}
## Ticks (ms) until which the lobby is kept for a match from the queue.
var _queue_hold_until := 0
var _held_labels := {}
var _account_replacement := false
var _seat_handover := false
# Only while a game is in progress. Never let a guest claim a signed-in identity.
var _return_seats := {}
var _return_watchers := {}
var _report_accounts := {}
## What players typed this match, for the account service only: a person who
## reads a report sees what was really said (tools/accounts/reports.go).
var _match_chat: Array = []
var _sending_results_chat := false
const MATCH_CHAT_MAX := 600
## This match's id at the account service, and every signed-in player who had a
## seat in it: {id (the Voyager's net id), account, name, team, voyager, gone}.
## A leaver stays the one on that seat until somebody else takes it ("gone").
var _match_id := ""
var _match_people: Array[Dictionary] = []
var _held_seats := {}  # player name -> [team, seat]
## The finished match's result, [winner team, stats rows], so a spectator
## who arrives during the results screen still gets the post-game summary.
var _last_result: Array = []
var _remaking := false
var _structure_damage: Array = []  # defended team -> attacking team -> damage
var _reactor_captures := [0, 0, 0]
var _referee_result := false
var _voyager_killed := false
## This match's surrender votes (core/surrender_vote.gd), made at match start.
var surrender: SurrenderVote = null
## A team surrendered, so the result file says decided_by "surrender".
var _surrender_result := false
## Seconds until the running votes' state goes out to their teams again.
var _surrender_sync_left := 0.0
## Teams whose players were last sent a running vote, so they get one
## "no vote" message when it ends.
var _surrender_shown := {}
var _match_picks: Array = []
var _match_spells: Array = []
var _match_reactor_pages: Array = []
## Seconds left to wait for clients to load the match, or -1 once started.
var _load_left := -1.0
var _load_round := 0
var _next_load_update := 0
var _sent_load_progress := PackedByteArray()
# Client cache survives the lobby-to-world scene transfer.
signal loading_changed
var load_round := 0
var load_holding := false
var seat_load_progress := PackedByteArray()
var _next_load_send := 0
var _players_joined := 0
## peer ids that connected but haven't said hello yet -> seconds connected
var _pending := {}
var _units_by_id := {}
# Last visible economy per team survives connection changes, never a new match.
var _roster_seen := {}
var _next_id := 1
var _tick := 0
var status_file := ""
var match_name := "Match"
var autoplay_bots := false
var idle_timeout := 0
var _started_at := 0
const EMPTY_TOURNAMENT_GRACE_MS := 180000
var _occupied_ms := 0
var _status_due := 0
var _reported_phase := ""
var _frame_ms := PackedFloat32Array()
var _busy_start_us := 0
var _busy_ms := PackedFloat32Array()
var _last_frame_us := 0
var _stats_start_us := 0
var _cpu_start := -1.0
var _stats_left := STATS_INTERVAL
var _roster_left := 0.0
var _restart_left := -1.0
## Effect nodes (shots, zones) added to the world since the last tick.
var _new_effects: Array = []
## Ability effect events (FxDirector.describe) since the last tick.
var _new_fx_events: Array = []
## Combat text waiting to be sent: peer id -> PackedInt32Array (CombatText.pack).
var _combat_text := {}
## Active effects: {node, sent: {peer_id: revision}}.
## One fired from fog is sent to each player the first tick their team sees
## it, from where it is then, not dropped because its start was hidden.
var _live_effects: Array = []

## Client state ----------------------------------------------------------
var my_champ_id := 0
var my_team := -1
## Client: ask to join as a spectator on the next connect (main menu sets it).
var want_spectate := false
## The Relay Spectator: what this match sent us so far, for instant replays.
var tape: LiveTape = null
## Client: a replay (net/replay_player.gd) is feeding this node instead of a
## server. Nothing is sent; leave() ends the replay.
var replaying := false
## Client: password sent with hello (the Multiplayer screen's field).
var join_password := ""
## Client: the server has us as a spectator (from the lobby message).
var spectating := false
## Client: the server sent a spectator into the current match (welcome with
## no champion), so the lobby screen opens the match view.
var watch_ready := false
var lobby := {}
var draft_state := {}
## Resource paths of the Voyagers we still have to unlock on this server, as
## keys (_voyager_locks). Empty when everything is open.
var voyager_locks := {}
## net id -> spawn description, for every unit the server has told us about
## and not yet taken away.
var known_units := {}
## net id -> the last whole snapshot row, so rows that only carry changed
## fields can be filled in.
var _snap_rows := {}
## Server, rebuilt each tick by _build_tick_view: net id -> quantized row;
## team -> units that team is sent; packed rows by id and field mask; spawn
## descriptions by net id.
var _rows_now := {}
var _team_view := {}
var _visible_ids := {}
var _private_by_team := {}
## Server: team -> the SentView its viewers share (_view_changes).
var _shared_views := {}
# Carrier rows without the private shimmer bit, indexed by team then unit.
var _masked_carriers := {}
const STOW_BIT := 1 << int(StatusFx.FLAGS2["stow_carrying"][0])
var _caps_by_team := {}
var _pack_cache := {}
var _describe_cache := {}
var _broods_by_team := {}
var _buffs_by_team := {}
var _marks_by_team := {}
## The last whole private state; updates that only carry changed keys are
## merged into it. Empty until the first whole one arrives.
var _private_whole := {}
## Send number of the newest private update applied (_private).
var _private_seq := -1
## Per private key, the send number its current value came from, so a late
## whole state (reliable, its own channel) only fills keys no newer update
## has set, and an older changed-keys update can't overwrite a newer value.
var _private_key_seq := {}
## True once a whole private state has arrived (changed keys before it are
## kept but not shown).
var _private_have_whole := false
## A client can receive authoritative state between welcome and its first
## rendered frame. Keep the latest snapshots and ordered presentation events
## until ClientWorld has built its puppets and HUD.
var last_props := {}
var last_watch_state := {}
var last_snapshot_tick := 0
var _loading_events := []
var _awaiting_world := false

var last_roster: Array = []
var final_match_seconds := 0.0
var winner_team := -1
## Client: our team's surrender vote, as SurrenderVote.view() gives it
## ({active: false} or {} when none is running).
var surrender_state := {}
## Client: every champion's post-game stats row (MatchStats.summary_rows),
## MVP scored by the server, sent with the match result. Empty until then.
var final_stats: Array = []
## Client: the finished match's Top Plays, best first, as TopPlays.unpack()
## gives them. They arrive a few seconds after the result.
var top_plays: Array = []
## Client: the server is still cutting or sending them.
var top_plays_coming := false
## Client: play -> the pieces of its clip so far.
var _top_play_pieces := {}
var _next_top_play := 0
## Client: seconds the server shows the results before the next lobby.
var results_time := -1.0:
	set(v):
		results_time = v
		_results_from = Time.get_ticks_msec()
var _results_from := 0
## Process id of the server this game started for "Host game", or 0.
var hosted_pid := 0


## Finds the shared node, creating it at /root/DedicatedServer if needed.
## Call it outside _ready (for example deferred): the root can't take new
## children while the first scene is still being added.
static func instance(tree: SceneTree) -> DedicatedServer:
	var existing := tree.root.get_node_or_null(NODE_NAME)
	if existing != null:
		return existing
	var node := DedicatedServer.new()
	node.name = NODE_NAME
	# Last in every frame, so it flushes (client) or ticks (server) after the
	# input and simulation of that frame (see _process).
	node.process_priority = 1000
	tree.root.add_child(node)
	return node


func _reset_world_messages(awaiting: bool) -> void:
	_awaiting_world = awaiting
	last_props = {}
	last_watch_state = {}
	last_snapshot_tick = 0
	_loading_events.clear()
	_top_play_pieces.clear()
	_next_top_play = 0
	top_plays = []
	top_plays_coming = false


## Replays: what a client would hold at another moment of the recording.
func load_replay_state(state: ReplayState) -> void:
	_reset_world_messages(false)
	Game.paused = state.paused
	known_units = state.units.duplicate()
	_snap_rows = state.rows.duplicate()
	last_roster = state.roster
	last_props = state.props
	last_watch_state = state.watch
	last_snapshot_tick = state.tick
	if not state.over:
		winner_team = -1
		final_match_seconds = 0.0
		final_stats = []


func _remember_world_event(event: StringName, args: Array) -> void:
	# Bound transient effects for clients which never open a match scene.
	if _loading_events.size() == 512:
		_loading_events.pop_front()
	_loading_events.append([event, args])


## A changed-keys private packet can overtake the whole state. Only replay
## private data once its required keys are available, just as _private does
## for live signals. Public unit rows and the clock are independent.
func catch_up_snapshot(receive: Callable) -> void:
	if last_snapshot_tick > 0 or _private_have_whole:
		receive.call(last_snapshot_tick, _snap_rows.values(), _private_whole if _private_have_whole else {})


func finish_world_load() -> Array:
	var events := _loading_events
	_loading_events = []
	_awaiting_world = false
	return events


## True when this game is connected (or connecting) to a server as a client.
func is_client() -> bool:
	if replaying:
		return true
	return not is_server and multiplayer.multiplayer_peer != null \
		and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer


# ===================================================================== server

## Timer updates replace only the executable. Older directory services still
## have MAX_MATCHES=2, but already skip draining ports for both allocation
## and reuse. Scope this policy to the managed LIVE and DEV installations.
const EXTRA_PORT_FIRST := 7781
const EXTRA_PORT_LAST := 7796


static func single_match_box(executable: String, status: String) -> bool:
	return status.get_base_dir() == "/run/moba" and executable in [
		"/opt/moba/main/MOBA.x86_64", "/opt/moba/beta/MOBA.x86_64"]


static func extra_match_port(value: int) -> bool:
	return value >= EXTRA_PORT_FIRST and value <= EXTRA_PORT_LAST


static func reserve_extra_ports(directory: String) -> void:
	for extra in range(EXTRA_PORT_FIRST, EXTRA_PORT_LAST + 1):
		var marker := directory.path_join("%d.drain" % extra)
		if FileAccess.file_exists(marker):
			continue
		var file := FileAccess.open(marker, FileAccess.WRITE)
		if file != null:
			file.close()
		else:
			push_warning("Cannot reserve extra match port: " + marker)


static func open_server(peer: ENetMultiplayerPeer, bind_port: int, clients: int) -> Error:
	var err := peer.create_server(bind_port, clients)
	if err == OK:
		_configure_transport(peer)
	return err


static func open_client(peer: ENetMultiplayerPeer, address: String, server_port: int) -> Error:
	var err := peer.create_client(address, server_port)
	if err == OK:
		_configure_transport(peer)
	return err


static func _configure_transport(peer: ENetMultiplayerPeer) -> void:
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)


## Reads the command line and opens the ENet port. Returns OK or an error code.
func start_server() -> Error:
	_read_args()
	ReplayRecorder.recover(replay_dir)
	if not comp.restore_event_series(3 if map_id == MatchSetup.MAP_DELTA else 2):
		push_error("DedicatedServer: invalid event series options")
		return ERR_INVALID_PARAMETER
	# An old lobby can race the default server or a departing unit's
	# ExecStopPost. Decline that extra before it binds or reports ready.
	if single_match_box(OS.get_executable_path(), status_file) and extra_match_port(port):
		return ERR_SKIP
	accounts = GameAccountService.new()
	add_child(accounts)
	if not accounts.configure(port):
		return ERR_UNCONFIGURED
	accounts.revocations_changed.connect(_kick_revoked_accounts)
	if _ranked_id != "" and not _start_ranked(_ranked_id, RankedMatch.RANKED):
		return ERR_UNCONFIGURED
	if _ranked_id == "" and _takes_queue():
		add_child(QueueHost.new(self))
	comp.load_bundled_admin_password()
	Game.team_labels = comp.team_names.duplicate()
	var peer := ENetMultiplayerPeer.new()
	var err := open_server(peer, port, max_players + max_spectators)
	if err != OK:
		push_error("DedicatedServer: could not open UDP port %d (error %d)" % [port, err])
		return err
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	is_server = true
	_started_at = int(Time.get_unix_time_from_system())
	_occupied_ms = Time.get_ticks_msec()
	_stats_start_us = Time.get_ticks_usec()
	_cpu_start = _cpu_seconds()
	if _stats_left != INF:
		get_tree().process_frame.connect(_begin_busy_frame)
		get_tree().physics_frame.connect(_begin_busy_frame)
	# Nobody looks at the server's screen: skip bars, plates, model animation
	# and idle particles (see Game.presentation).
	Game.presentation = false
	Engine.physics_ticks_per_second = tick_rate
	# The simulation runs in _process, so cap frames to the tick rate. Without
	# this a headless server spins as fast as it can and uses a whole core.
	Engine.max_fps = tick_rate
	# Tick after the simulation has run this frame (see _process).
	process_priority = 1000
	if share_replays:
		_share = ReplayShare.new()
		_share.name = "ReplayShare"
		add_child(_share)
		_share.key_check = comp.is_admin_password
		_share.listen(port, replay_dir)
	print("DedicatedServer: listening on UDP %d, up to %d players and %d spectators, %d ticks/s, protocol %d, %s %dv%d"
		% [port, max_players, max_spectators, tick_rate, PROTOCOL_VERSION, MatchSetup.map_title(current_map()),
		seats_per_team(), seats_per_team()])
	return OK


## Starts the idle countdown (--exit-when-idle) over, so time spent warming
## up maps after the port opened doesn't count as idle.
func restart_idle_clock() -> void:
	_occupied_ms = Time.get_ticks_msec()


func _read_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a: String = args[i]
		if not a.begins_with("--"):
			continue
		var key := a.substr(2)
		var value := ""
		if "=" in key:
			value = key.substr(key.find("=") + 1)
			key = key.get_slice("=", 0)
		elif i + 1 < args.size() and not args[i + 1].begins_with("--"):
			value = args[i + 1]
		if comp.read_arg(key, value):
			continue
		match key:
			"port":
				port = clampi(value.to_int(), 1, 65535)
			"max-players":
				max_players = clampi(value.to_int(), 1, 32)
			"max-spectators":
				max_spectators = clampi(value.to_int(), 0, 16)
			"record":
				record_replays = value != "false"
			"status-file":
				status_file = value
			"exit-when-idle":
				idle_timeout = maxi(value.to_int(), 0)
			"match-name":
				match_name = value
			"ranked-match":
				_ranked_id = value
			"unranked-queue":
				_queue_flag = "false" if value == "false" else "true"
			"decision-log":
				record_decisions = value != "false"
			"replay-dir":
				replay_dir = value if value != "" else replay_dir
				record_replays = true
			"replay-share":
				share_replays = true
			"replay-keep":
				replay_keep = maxi(value.to_int(), 0)
			"team-size":
				team_size = clampi(value.to_int(), 0, 5)
			"map":
				map_id = value.strip_edges().to_lower()
				if map_id != "" and not map_id in MatchSetup.MAPS:
					push_warning("DedicatedServer: unknown map '%s' (try %s); using the default" % [value, ", ".join(MatchSetup.MAPS)])
					map_id = ""
			"tick-rate":
				tick_rate = clampi(value.to_int(), 10, 60)
			"quick-draft", "autoplay-bots":
				autoplay_bots = autoplay_bots or key == "autoplay-bots"
				# For testing: near-instant countdown, bots and final look.
				draft_rules = DRAFT_RULES.duplicate()
				draft_rules.lobby_countdown = 0.5
				draft_rules.final_time = 0.5
				draft_rules.spire_personal_time = 0.5
				draft_rules.bot_pick_delay = 0.0
				# No bot bans either: a test client's Voyager (often a strong
				# one, like the autopilot's Flashpoint) must never be banned.
				draft_rules.bot_ban_top = 0
				draft_rules.results_time = minf(draft_rules.results_time, 10.0)
	_lobby_defaults = {"map": map_id, "size": team_size, "draft": comp.draft_format, "series": comp.series_length,
		"team_names": comp.team_names.duplicate(), "pauses": comp.pauses_always,
		"spectator_delay": spectator_delay, "first_team": comp.first_team}


## A temporary custom lobby must not take a shared server out of the queue.
func _restore_empty_lobby() -> void:
	if captain_draft.is_loaded() and phase == PHASE_LOBBY and not _account_replacement and _peers.is_empty() \
			and not _spectators.keys().any(func(id: int) -> bool: return captain_draft.side_of(_account_of(id)) >= 0):
		captain_draft.clear()
		_stop_countdown()  # whoever still watches didn't ask for another match
	if phase == PHASE_SELECTION and ranked == null and not _account_replacement \
			and _peers.is_empty() and _spectators.is_empty() and _held_seats.is_empty():
		_selection.clear()
		_selection_bots_only = false
		_watch_bots = false
		phase = PHASE_LOBBY
	if phase != PHASE_LOBBY or ranked != null or _account_replacement or not _peers.is_empty() or not _spectators.is_empty() \
			or not _held_seats.is_empty() or not _referees.is_empty() or comp.event_match != "" \
			or _lobby_defaults.is_empty() or accounts == null or not _takes_queue():
		return
	comp.reset_overrides()
	comp.set_rules(_lobby_defaults)
	comp.first_team = _lobby_defaults.first_team
	_selected_first = -1
	comp.reset_series()
	Game.team_labels = comp.team_names.duplicate()
	map_id = _lobby_defaults.map
	team_size = _lobby_defaults.size
	_build_seats()


## Called by server_main.gd every time its scene is ready (at boot, and after
## each reload between matches). The server is in the lobby then.
func world_ready(w) -> void:
	_scene = w
	world = null
	_units_by_id.clear()
	_roster_seen.clear()
	_new_effects.clear()
	_new_fx_events.clear()
	_live_effects.clear()
	_restart_left = -1.0
	if _seats.is_empty():
		_build_seats()
	if _remaking:
		_remaking = false
		_begin_drafted_match()
		return
	if phase != PHASE_LOBBY:
		phase = PHASE_LOBBY
	_broadcast_lobby()


## Champions per team in this server's matches (The Delta takes at most
## MatchSetup.THREE_TEAM_SIZE).
func seats_per_team() -> int:
	var n := clampi(team_size if team_size > 0 else SETUP.team_size, 1, MAX_TEAM_SIZE)
	if map_id == MatchSetup.MAP_DELTA:
		n = MatchSetup.THREE_TEAM_SIZE if team_size <= 0 else mini(n, MatchSetup.max_size_on(MatchSetup.MAP_DELTA))
	return n


## Teams in the next match: three on The Delta, otherwise two.
func team_count() -> int:
	return MatchSetup.teams_on(current_map())


## The map the next match plays on (a MatchSetup.MAP_* id).
func current_map() -> String:
	return MatchSetup.checked_map(map_id, seats_per_team())


func _build_seats() -> void:
	_seats.clear()
	for t in team_count():
		var row: Array = []
		row.resize(seats_per_team())
		row.fill(0)
		_seats.append(row)


## Called once a match's units exist (server_main.gd built the drafted
## champions). Every seated player gets their seat's champion.
func attach_world(w) -> void:
	_load_round += 1
	_next_load_update = 0
	_sent_load_progress.clear()
	world = w
	_units_by_id.clear()
	_roster_seen.clear()
	_new_effects.clear()
	_live_effects.clear()
	_restart_left = -1.0
	_roster_left = 0.0
	if not Game.match_ended.is_connected(_on_match_ended):
		Game.match_ended.connect(_on_match_ended)
	if not Game.team_eliminated.is_connected(_on_team_eliminated):
		Game.team_eliminated.connect(_on_team_eliminated)
	if not Game.unit_died.is_connected(_on_unit_died):
		Game.unit_died.connect(_on_unit_died)
	if not Game.fx.is_connected(_on_game_fx):
		Game.fx.connect(_on_game_fx)
	_new_fx_events.clear()
	_combat_text.clear()
	w.child_entered_tree.connect(_on_world_child)
	Pings.ensure().pinged.connect(_on_ping_placed)
	Pings.ensure().stroked.connect(_on_stroke_placed)
	if not Game.gate_rebuilt.is_connected(_on_gate_rebuilt):
		Game.gate_rebuilt.connect(_on_gate_rebuilt)
	var reactor := Game.reactor()
	if reactor != null:
		reactor.opened.connect(func(): _notice_all(CaptureReactor.open_notice(reactor.rules, reactor.site), ThreeLaneMap.PIT_GLOW))
		reactor.captured.connect(func(t): _reactor_captures[t] += 1)
		reactor.captured.connect(func(t): Game.story.on_objective(Game.match_time, t, reactor.rules.display_name))
		reactor.captured.connect(func(t): _notice_all(CaptureReactor.capture_notice(t, reactor.rules, reactor.waves_left[t] > 0), Game.team_color(t)))
		reactor.opening_soon.connect(func(): _notice_all(CaptureReactor.soon_notice(reactor.rules, reactor.site), ThreeLaneMap.PIT_GLOW))
	var ts = Game.team_systems
	if ts != null:
		_connect_objective_sounds(ts)
		ts.drones_spawned.connect(func(_n): _notice_all(TeamSystems.drone_wave_notice(Game.team_count), ThreeLaneMap.PIT_GLOW))
		ts.hauler_notice.connect(func(message): _notice_all(message, ThreeLaneMap.PIT_GLOW))
		ts.gate_ready.connect(func(): _notice_all(TeamSystems.gate_ready_notice(), ThreeLaneMap.PIT_GLOW))
		ts.gate_fight_started.connect(func(t, who): _notice_all(TeamSystems.gate_engaged_notice(who), Game.team_color(t)))
		ts.gate_fight_ended.connect(func(w):
			if w < 0:
				_notice_all(TeamSystems.gate_timeout_notice(), ThreeLaneMap.PIT_GLOW)
			else:
				_notice_all(TeamSystems.gate_won_notice(w, ts), Game.team_color(w)))
		ts.cell_stored.connect(func(t, kind, count, kept): _notice_team(t, TeamCells.stored_notice(kind, count, kept), TeamCells.color(kind)))
		ts.cell_spent.connect(func(who, action): _notice_team(who.team, TeamCells.spent_notice(who, action), TeamCells.color("signal" if action == "plant" else "power")))
		ts.cell_missed.connect(func(who, kind): _notice_champ(who, TeamCells.missed_notice(kind), TeamCells.color(kind)))
		ts.objective_soon.connect(func(kind): _notice_all(TeamSystems.soon_notice(kind, ts.rules.objective_warning_seconds, Game.team_count), ThreeLaneMap.PIT_GLOW))
		ts.siege_started.connect(func(t): _notice_all(TeamSystems.siege_notice(t, ts.rules), Game.team_color(t)))
		ts.drones_taken.connect(func(t, n): _notice_all("%s took the salvage (%d / %d)" % [
			Game.team_name(t), n, Game.rules.packs_to_unlock], Game.team_color(t)))
		ts.pool_items_unlocked.connect(func(t): _notice_all("%s can now buy items with pool gold"
			% Game.team_name(t), Game.team_color(t)))
	for p in _peers.values():
		p.loaded = false
		p.erase("awaiting_control")
		p.load_pct = 0
	_shared_views.clear()
	for peer_id in _peers.keys():
		var p: Dictionary = _peers[peer_id]
		p.champ = null
		p.known = {}
		p.erase("view")
		p.private_last = {}
		p.erase("private_changed")
		_assign_champion(peer_id, true)
	# Looks are final now: someone who takes over a bot later plays it as is,
	# because everyone's screen has already built it.
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and not u.has_meta("skin"):
			u.set_meta("skin", "")
	_slow_effects = []
	for peer_id in _spectators.keys():
		_welcome_spectator(peer_id)
	if record_replays or _tournament():
		_start_recording()
	if record_decisions:
		_start_decisions()


func _start_decisions() -> void:
	if DirAccess.make_dir_recursive_absolute(replay_dir) != OK and not DirAccess.dir_exists_absolute(replay_dir):
		push_warning("Cannot create decision-log directory: " + replay_dir)
		return
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	var stem := replay_dir.path_join("replay_%s_%s-%d" % [stamp, current_map(), port])
	if _rec != null:
		stem = _rec.path.get_basename()
	var path := stem + ".dlog"
	var suffix := 2
	while FileAccess.file_exists(path) or FileAccess.file_exists(path + ".part"):
		path = "%s-%d.dlog" % [stem, suffix]
		suffix += 1
	_decisions = DecisionLog.new()
	if not _decisions.open(path + ".part", PROTOCOL_VERSION, BuildInfo.label(), current_map(), seats_per_team(), team_count()):
		_decisions = null
	else:
		_decision_part = path + ".part"


func _close_decisions(winner := -1) -> void:
	_decisions.close(winner)
	if _decision_part != "":
		ReplayRecorder.publish(_decision_part)
		_decision_part = ""


## Starts a replay file for the match that just started (--record).
func _start_recording() -> void:
	_stop_recording()
	_rec = ReplayRecorder.new()
	var header := {"protocol": PROTOCOL_VERSION, "build": BuildInfo.label(), "map": current_map(),
		"map_name": MatchSetup.map_title(current_map()), "team_size": seats_per_team(),
		"team_count": team_count(), "team_names": comp.team_names.duplicate(),
		"started_at": Time.get_datetime_string_from_system(true)}
	_rec.reel = TopPlaysReel.new()
	if not _rec.open(replay_dir, header, port, true):
		_rec = null
		return
	# Only a tournament's referees can rewind (_can_review).
	if _tournament():
		_rec.enable_seeking()
	if _tournament() or ranked != null:
		_orders = PlayerOrderLog.new()
		if not _orders.open(_rec.path, header, comp.event_match if ranked == null else ranked.mode + ":" + ranked.id):
			_orders = null
	_rec_view = _new_spectator("Replay", Time.get_ticks_msec())
	_send(RECORDER_ID, &"_lobby", [_lobby_state(RECORDER_ID)])
	_rec_view.welcomed = true
	_send(RECORDER_ID, &"_welcome", [0, -1])
	print("DedicatedServer: recording a replay to %s" % ProjectSettings.globalize_path(_rec.path))
	if _share != null:
		_share.recording_path = _rec.path


## Orders stop at match end. Use the exact result key, even in a best-of series.
func _finish_order_log(result_path := "") -> void:
	if _orders == null:
		return
	var order_path := _orders.path
	_orders.close()
	_orders = null
	var seats: Array = _lobby_state(RECORDER_ID).seats if result_path != "" else []
	TournamentIntegrityReport.write_report(order_path, result_path, seats)


func _stop_recording() -> void:
	_finish_order_log()
	if _reel != null:
		_reel.cancel()
		_reel = null
	if _decisions != null:
		_close_decisions()
		_decisions = null
		if replay_keep > 0:
			var files := []
			for filename in DirAccess.get_files_at(replay_dir):
				if filename.begins_with("replay_") and filename.get_extension() == "dlog":
					files.append(filename)
			files.sort()
			for i in maxi(0, files.size() - replay_keep):
				DirAccess.remove_absolute(replay_dir.path_join(files[i]))
	if _rec != null:
		_rec.close()
		print("DedicatedServer: replay saved (%d messages)" % _rec.count)
		_prune_replays()
	if _share != null:
		_share.recording_path = ""
		_share.decisions_path = ""
	_rec = null
	_rec_view = {}


## Deletes the oldest replays beyond replay_keep.
func _prune_replays() -> void:
	if replay_keep <= 0:
		return
	var files := ReplayRecorder.list(replay_dir)
	for f in files.slice(replay_keep):
		if DirAccess.remove_absolute(f.path) == OK:
			for extension in [".orders.jsonl", ".integrity.json"]:
				var sidecar: String = f.path.get_basename() + extension
				if FileAccess.file_exists(sidecar):
					DirAccess.remove_absolute(sidecar)


func _begin_busy_frame() -> void:
	if _busy_start_us == 0:
		_busy_start_us = Time.get_ticks_usec()


## Buy times and gold by minute for the match result file (MatchEconomyLog).
var _economy := MatchEconomyLog.new()


## Held seats protect reconnects, but cannot keep an empty box busy forever.
func _abandoned_tournament(now: int) -> bool:
	return not _held_seats.is_empty() and _human_count() == 0 and _spectators.is_empty() \
		and _referees.is_empty() and now - _occupied_ms >= EMPTY_TOURNAMENT_GRACE_MS


func _idle_exit_seconds() -> int:
	if idle_timeout <= 0 or _human_count() > 0 or not _spectators.is_empty() or not _referees.is_empty() or not _held_seats.is_empty():
		return 0
	if comp.event_match != "" and comp.series_over:
		return mini(60, idle_timeout) if _pending.is_empty() else 0
	return idle_timeout


# Save the note and append the log before acknowledgement. Rebuild the
# derived HTML off the tick thread, coalescing bursts behind a single writer.
var _index_task := -1
var _pending_indexes := {}


func _poll_indexes(stopping := false) -> void:
	if _index_task >= 0:
		if not stopping and not WorkerThreadPool.is_task_completed(_index_task):
			return
		WorkerThreadPool.wait_for_task_completion(_index_task)
		_index_task = -1
	for dir in _pending_indexes.keys():
		_pending_indexes.erase(dir)
		if stopping:
			PlaytestReports._write_index(dir)
		else:
			_index_task = WorkerThreadPool.add_task(PlaytestReports._write_index.bind(dir))
			break


func _exit_tree() -> void:
	_poll_indexes(true)


## The server tick runs at the end of each frame (process_priority, set in
## start_server, puts this node after every unit), so a snapshot already
## carries the orders that arrived this frame and the simulation step they
## caused. Before, the tick ran in _physics_process, ahead of the simulation,
## and every answer waited a whole extra tick. Packets are flushed right
## away instead of waiting for the next frame's poll. On a client this node
## only flushes, so orders sent this frame leave now, not a frame later.
func _process(delta: float) -> void:
	if _index_task >= 0 or not _pending_indexes.is_empty():
		_poll_indexes()
	if not is_server:
		_flush()
		return
	var t0 := Time.get_ticks_usec()
	_server_tick(delta)
	if phase == PHASE_MATCH and world != null and not Game.game_over:
		_economy.tick(Game.units, Game.match_time)
	if _decisions != null:
		_decisions.tick()
	_flush()
	net_usec = Time.get_ticks_usec() - t0
	var now := Time.get_ticks_msec()
	if _human_count() > 0 or not _spectators.is_empty() or not _referees.is_empty():
		_occupied_ms = now
	elif not _held_seats.is_empty():
		if _abandoned_tournament(now):
			_occupied_ms = now
			draft = null
			_back_to_lobby()
			return
	elif ranked != null:
		pass  # it ends by itself (_ranked_process)
	elif _sending_results_chat:
		pass # Let the last results request finish before idle shutdown.
	elif _is_draining():
		# Empty for a second first, so refusals already sent (and pending
		# handshakes) reach their clients before the socket closes.
		if now - _occupied_ms >= 1000 and _pending.is_empty():
			print("DedicatedServer: drained, exiting")
			_quit_clean()
	else:
		var timeout := _idle_exit_seconds()
		if timeout > 0 and now - _occupied_ms >= timeout * 1000:
			print("DedicatedServer: idle for %d s, exiting" % timeout)
			_quit_clean()
	# The queue sends players here once the status is out, so not before the
	# server knows who they are.
	if status_file != "" and (ranked == null or ranked.is_loaded) and (now >= _status_due or phase != _reported_phase):
		_write_status()
		_reported_phase = phase
		_status_due = now + 2000
	if _stats_left != INF and _last_frame_us > 0:
		_frame_ms.append((t0 - _last_frame_us) / 1000.0)
		if _busy_start_us > 0:
			_busy_ms.append((Time.get_ticks_usec() - _busy_start_us) / 1000.0)
	_busy_start_us = 0
	_last_frame_us = t0
	_stats_left -= delta
	if _stats_left <= 0.0:
		_stats_left = STATS_INTERVAL
		_print_stats()


## Benchmarks only (tests/bench_server.gd): when on, every snapshot, private,
## roster, props, spawn, gone and effects message adds its encoded size to
## wire_bytes[kind] (before ENet and RPC headers).
var count_bytes := false
var wire_bytes := {}


func _tally(kind: String, payload) -> void:
	if count_bytes:
		wire_bytes[kind] = wire_bytes.get(kind, 0) + var_to_bytes(payload).size()


## Sends whatever ENet has queued now instead of at the next poll.
func _flush() -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	# A closed peer (connection failed or ended) has no host, and asking for
	# it logs an engine error every frame.
	if enet != null and enet.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED and enet.host != null:
		enet.host.flush()


func _server_tick(delta: float) -> void:
	_kick_silent_peers(delta)
	captain_draft.tick(delta)
	if ranked != null:
		_ranked_process(delta)
	if not _spec_queue.is_empty():
		_flush_spec_queue()
	for peer_id in _peers:
		var p: Dictionary = _peers[peer_id]
		p.tokens = minf(ORDER_BURST, p.tokens + ORDER_RATE * delta)
	for peer_id in _spectators:
		var sp: Dictionary = _spectators[peer_id]
		sp.tokens = minf(ORDER_BURST, sp.tokens + ORDER_RATE * delta)
	match phase:
		PHASE_LOBBY:
			_lobby_process(delta)
			return
		PHASE_DRAFT:
			_draft_process(delta)
			return
		PHASE_SELECTION:
			_selection_process(delta)
			return
		PHASE_RESULTS:
			# Shorter again once no delayed viewer is left to wait for.
			_restart_left -= delta
			_send_top_plays(delta)
			var limit := _results_wait(draft_rules.results_time)
			if _restart_left > limit:
				_restart_left = limit
				_broadcast_lobby()
			if _restart_left < 0.0:
				_back_to_lobby()
				return
	if world == null or Game.world == null:
		return
	_tick_load_gate(delta)
	if comp.paused:
		_pause_process(delta)
	elif _load_left < 0.0:
		_surrender_process(delta)
	_tick += 1
	Game.story.tick(Game.match_time, Scoreboard.team_gold)
	_assign_ids()
	var effects := _collect_effects()
	_roster_left -= delta
	var roster := []
	if _roster_left <= 0.0:
		_roster_left = ROSTER_INTERVAL
		roster = _roster_rows()
	var send_props := _tick % PRIVATE_EVERY == 0
	var props := _props_state() if send_props else {}
	var team_props := {}
	_build_tick_view()
	for peer_id in _peers:
		_send_view(peer_id, effects)
		if not roster.is_empty() and _peers[peer_id].champ != null:
			var rd := _roster_delta(_peers[peer_id], _roster_for(_peers[peer_id], roster))
			if not rd.is_empty():
				_roster.rpc_id(peer_id, rd)
				_tally("roster", rd)
		if send_props and _peers[peer_id].champ != null:
			var pp := _props_for(_peers[peer_id], props, team_props)
			if _props_changed(_peers[peer_id], pp):
				_props.rpc_id(peer_id, pp)
				_tally("props", pp)
	var watch := _watch_state() if not _spectators.is_empty() and _tick % PRIVATE_EVERY == 0 else {}
	if _has_slow_viewers():
		_slow_effects.append_array(effects)
	var look := _tick % RECORD_EVERY == 0
	for peer_id in _watchers():
		var sp: Dictionary = _rec_view if peer_id == RECORDER_ID else _spectators[peer_id]
		if not sp.get("welcomed", false):
			continue
		if peer_id == RECORDER_ID or sp.get("caster", false):
			# These look every RECORD_EVERY ticks, with every effect since
			# the last look (the roster and props below still go out on
			# their own ticks).
			if look:
				_send_spectator_view(peer_id, sp, _slow_effects)
				if peer_id == RECORDER_ID and watch.is_empty() and _tick % (RECORD_EVERY * 3) == 0:
					_send(peer_id, &"_watch", [_watch_state()])
		else:
			_send_spectator_view(peer_id, sp, effects)
		if not roster.is_empty():
			var srd := _roster_delta(sp, roster)
			if not srd.is_empty():
				_send(peer_id, &"_roster", [srd])
				_tally("roster", srd)
		if send_props:
			var pp := _props_for_watcher(sp, props)
			if _props_changed(sp, pp):
				_send(peer_id, &"_props", [pp])
		if not watch.is_empty():
			_send(peer_id, &"_watch", [watch])
	if look:
		_slow_effects = []


## True while the recorder or a caster watches: they look every RECORD_EVERY ticks.
func _has_slow_viewers() -> bool:
	if _rec != null:
		return true
	for id in _spectators:
		if _spectators[id].get("caster", false):
			return true
	return false


## Sends rpc `method` with `args` to `peer_id`. Spectators' messages wait
## spectator_delay seconds during a match (and behind any still waiting);
## the replay recorder's go to the replay file.
func _send(peer_id: int, method: StringName, args: Array) -> void:
	if peer_id == RECORDER_ID:
		if _rec != null:
			_rec.add(method, args)
		return
	if spectator_delay > 0.0 and _spectators.has(peer_id) and not _sees_live(peer_id) \
			and (phase == PHASE_MATCH or phase == PHASE_RESULTS or not _spec_queue.is_empty()):
		_spec_queue.append([Time.get_ticks_msec() + int(spectator_delay * 1000.0), peer_id, method, args])
		return
	callv("rpc_id", [peer_id, method] + args)


## Sends the spectators' messages whose delay is up.
func _flush_spec_queue(force := false) -> void:
	var now := Time.get_ticks_msec()
	while not _spec_queue.is_empty() and (force or _spec_queue[0][0] <= now):
		var m: Array = _spec_queue.pop_front()
		if _spectators.has(m[1]):
			callv("rpc_id", [m[1], m[2]] + m[3])


## Every spectator, plus the replay recorder while it records.
func _watchers() -> Array:
	var out: Array = _spectators.keys()
	if _rec != null:
		out.append(RECORDER_ID)
	return out


## While paused: run the pause clock, resume when it says so, and keep every
## client's pause banner in step once a second.
func _pause_process(delta: float) -> void:
	var what := comp.tick(delta)
	if what == "out_of_time":
		_notice_everyone("%s is out of pause time: resuming in %d" % [comp.display_name(comp.paused_team), int(Competition.RESUME_COUNTDOWN)], DarkRelay.UI_LINE)
	elif what == "resumed":
		_set_frozen(false)
		_notice_everyone("Play resumed", DarkRelay.UI_LINE)
		print("DedicatedServer: play resumed")
	_pause_sync_left -= delta
	if what != "" or _pause_sync_left <= 0.0:
		_pause_sync_left = 1.0
		_broadcast_lobby()


## Freezes (or unfreezes) the match world and the clock for a pause.
func _set_frozen(on: bool) -> void:
	Game.paused = on
	if world != null and _load_left < 0.0:
		world.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## A notice to every player and spectator, in or out of a match.
func _notice_everyone(text: String, color: Color) -> void:
	for id in _peers:
		_notice.rpc_id(id, text, color)
	for id in _watchers():
		_send(id, &"_notice", [text, color])


## Pause (on) or ask to resume (off). Players pause for their team within the
## competition limits; referees (and the leader with no referee) at will.
@rpc("any_peer", "call_remote", "reliable")
func rpc_pause(on: bool) -> void:
	if _orders != null:
		_log_player_order("pause", {"on": on})
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var d: Dictionary = _peers.get(peer_id, _spectators.get(peer_id, {}))
	if d.is_empty() or d.tokens < 1.0:
		return
	d.tokens -= 1.0
	var admin := _referees.has(peer_id)
	if phase == PHASE_DRAFT and not on and _is_admin(peer_id) and draft != null and draft.resume_pick():
		_notice_everyone("The %s resumed the draft." % ("referee" if admin else "lobby leader"), DarkRelay.UI_LINE)
		return
	var team: int = int(d.get("team", -1)) if _peers.has(peer_id) else -1
	if not admin and team < 0:
		_notice.rpc_id(peer_id, "Spectators can't pause.", DarkRelay.UI_LINE)
		return
	if phase != PHASE_MATCH or world == null or Game.game_over or _load_left >= 0.0:
		_notice.rpc_id(peer_id, "You can only pause during a match.", DarkRelay.UI_LINE)
		return
	var why := comp.try_pause(team, d.name, admin) if on else _request_resume(peer_id, team)
	if why != "":
		_notice.rpc_id(peer_id, why, DarkRelay.UI_LINE)
		return
	if on:
		_set_frozen(true)
		_notice_everyone("%s paused the match" % d.name, DarkRelay.UI_LINE)
		print("DedicatedServer: %s paused the match" % d.name)
	else:
		_notice_everyone("%s: resuming in %d" % [d.name, int(Competition.RESUME_COUNTDOWN)], DarkRelay.UI_LINE)
	_pause_sync_left = 0.0
	_broadcast_lobby()


## Only the lobby leader can stand in for an absent referee on resume.
func _request_resume(peer_id: int, team: int) -> String:
	var admin := _is_admin(peer_id) if comp.paused_team < 0 else _referees.has(peer_id)
	return comp.try_resume(team, admin)


## Ctrl+F / Ctrl+Shift+F (Settings > Surrender): start a surrender vote for
## the sender's team or vote yes (`yes`), or vote no. Only players seated in
## a running, unpaused match; the rules are data/surrender_rules.tres.
@rpc("any_peer", "call_remote", "reliable")
func rpc_surrender(yes: bool) -> void:
	if _orders != null:
		_log_player_order("surrender", {"yes": yes})
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id):
		return
	var d: Dictionary = _peers[peer_id]
	if d.tokens < 1.0:
		return
	d.tokens -= 1.0
	var team := int(d.get("team", -1))
	if phase != PHASE_MATCH or world == null or Game.game_over or _load_left >= 0.0 or surrender == null \
			or not Game.is_team(team) or Game.is_eliminated(team):
		_notice.rpc_id(peer_id, "You can only surrender during a match.", DarkRelay.UI_LINE)
		return
	if comp.paused:
		_notice.rpc_id(peer_id, "You can't surrender while the match is paused.", DarkRelay.UI_LINE)
		return
	var why := ""
	if surrender.active(team):
		why = surrender.cast(team, peer_id, yes)
	elif yes:
		why = surrender.start(team, peer_id, str(d.name), Game.match_time, _tournament())
		if why == "":
			print("DedicatedServer: %s started a surrender vote for %s" % [d.name, Game.team_name(team)])
	else:
		why = "No surrender vote is running."
	if why != "":
		_notice.rpc_id(peer_id, why, DarkRelay.UI_LINE)
		return
	_settle_surrender(team)


## The players who vote on `team`'s surrender: its connected humans.
func _surrender_voters(team: int) -> Array:
	var out: Array = []
	for id in _peers:
		if int(_peers[id].get("team", -1)) == team:
			out.append(id)
	return out


## Each server tick of a running match: settle votes that are due (time up,
## a voter left) and refresh the vote banner once a second.
func _surrender_process(delta: float) -> void:
	if surrender == null or Game.game_over:
		return
	_surrender_sync_left -= delta
	var resend := _surrender_sync_left <= 0.0
	if resend:
		_surrender_sync_left = 1.0
	for team in Game.teams():
		if not surrender.active(team):
			continue
		if Game.is_eliminated(team):
			# Its core fell during the vote (3v3v3): drop the vote, no result.
			surrender.cancel(team)
			_send_surrender_state(team, _surrender_voters(team))
		else:
			_settle_surrender(team, resend)


## Settles `team`'s vote if it can and tells its players. Passed: the team
## is out (Game.eliminate_team ends a two-team match). `send` also sends the
## current state when nothing was settled.
func _settle_surrender(team: int, send := true) -> void:
	var voters := _surrender_voters(team)
	var t := surrender.tally(team, voters)
	match surrender.evaluate(team, voters, Game.match_time):
		SurrenderVote.Result.PASSED:
			_send_surrender_state(team, voters)
			print("DedicatedServer: %s surrendered (%d of %d yes)" % [Game.team_name(team), t.yes, t.voters])
			_notice_everyone("%s team surrendered." % Game.team_name(team), Game.team_color(team))
			_surrender_result = Game.alive_teams().size() <= 2
			Game.eliminate_team(team, SurrenderVote.winner_credit(team))
			return
		SurrenderVote.Result.FAILED:
			_send_surrender_state(team, voters)
			var line := "Surrender vote failed: %d yes, %d no (%d needed)." % [t.yes, t.no, t.needed]
			for id in voters:
				_notice.rpc_id(id, line, DarkRelay.UI_LINE)
			return
	if send or not surrender.active(team):
		_send_surrender_state(team, voters)


func _send_surrender_state(team: int, voters: Array) -> void:
	var on := surrender.active(team)
	if not on and not _surrender_shown.get(team, false):
		return
	_surrender_shown[team] = on
	for id in voters:
		_surrender_state.rpc_id(id, surrender.view(team, voters, Game.match_time, id))


func _match_referee() -> bool:
	return _tournament() and phase == PHASE_MATCH and not _remaking and is_instance_valid(world) and not Game.game_over and _referees.has(_admin_sender())


# The admin credential alone does not grant replay access to a seated player.
# Keep this separate from pause state so review survives a live resume.
func _can_review(peer_id: int) -> bool:
	return is_server and _tournament() and phase == PHASE_MATCH and not _remaking \
		and is_instance_valid(world) and not Game.game_over \
		and _referees.has(peer_id) and not _peers.has(peer_id) \
		and _spectators.get(peer_id, {}).get("welcomed", false)


@rpc("any_peer", "call_remote", "reliable", 3)
func rpc_review_chunk(request: int, seconds: float) -> void:
	var peer_id := _admin_sender()
	if not _can_review(peer_id):
		return
	var sp: Dictionary = _spectators[peer_id]
	var now := Time.get_ticks_msec()
	if now < sp.get("review_after", 0):
		return
	sp.review_after = now + 250
	# One bounded answer to the authenticated sender, on its own channel.
	if _rec == null:
		# A failed open uses the same unavailable response as an unreadable chunk.
		_review_chunk.rpc_id(peer_id, request, 0.0, PackedByteArray())
		return
	_review_chunk.rpc_id(peer_id, request, _rec.duration, _rec.chunk_at(seconds))


@rpc("authority", "call_remote", "reliable", 3)
func _review_chunk(request: int, duration: float, packet: PackedByteArray) -> void:
	if not is_server and RefereeReplay.eligible(lobby, spectating, replaying):
		referee_chunk.emit(request, duration, packet)


@rpc("any_peer", "call_remote", "reliable")
func rpc_remake(reason := "") -> void:
	if not _match_referee():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not Competition.remake_allowed(Game.match_time, _voyager_killed, reason):
		_notice.rpc_id(peer_id, "A late remake requires the game-breaking bug reason.", DarkRelay.UI_LINE)
		return
	if reason == "bug":
		var info := _result_info(-1, MatchStats.summary_rows(-1))
		if not comp.write_bug_remake(info, _sender_name(peer_id)):
			_notice.rpc_id(peer_id, "The remake could not be recorded.", DarkRelay.UI_LINE)
			return
	_notice_everyone("The referee remade the match. Picks and sides stay the same.", DarkRelay.UI_LINE)
	_remaking = true
	_stop_recording()
	_spec_queue.clear()
	# Clearing the delay queue dropped the remake notice for delayed spectators.
	if spectator_delay > 0.0:
		for id in _spectators:
			if id != RECORDER_ID and not _sees_live(id):
				_notice.rpc_id(id, "The referee remade the match. Picks and sides stay the same.", DarkRelay.UI_LINE)
	world = null
	_load_left = -1.0
	get_tree().reload_current_scene()


@rpc("any_peer", "call_remote", "reliable")
func rpc_set_winner(team: int) -> void:
	if _match_referee() and team >= 0 and team < team_count():
		_referee_result = true
		Game.end_match(team)


## Tournament settings from a referee (or the leader with no referee): any of
## {draft, series, team_names, pauses} (Competition.set_rules). Lobby only.
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_rules(rules: Dictionary) -> void:
	var peer_id := _admin_sender()
	if peer_id == 0:
		return
	var delay_only := rules.size() == 1 and rules.has("spectator_delay")
	if phase == PHASE_RESULTS or (phase != PHASE_LOBBY and not delay_only) or _draft_locks_lobby(peer_id):
		return
	if (rules.has("spectator_delay") or rules.has("fearless") or rules.has("official")) and not _referees.has(peer_id):
		return
	var selection := rules.has("swap_sides") or rules.has("first_team") or rules.has("selection_team")
	if selection and (not _referees.has(peer_id) or not _tournament() or team_count() != 2):
		return
	if rules.has("first_team") and (not rules.first_team is int or rules.first_team not in [0, 1]):
		return
	if rules.has("selection_team") and (not rules.selection_team is int or rules.selection_team not in [0, 1]):
		return
	if rules.get("draft", "") == Competition.FORMAT_TOURNAMENT and not _tournament():
		for id in _peers.keys() + _spectators.keys():
			if not _verified_builds.has(id):
				_notice.rpc_id(peer_id, "Every participant needs the matching tournament build and game data.", DarkRelay.UI_LINE)
				return
	var previous_delay := spectator_delay
	var changed := comp.set_rules(rules)
	if selection:
		if is_same(rules.get("swap_sides"), true):
			_swap_sides()
			_notice_everyone("Sides swapped: %s is now Blue" % comp.display_name(0), DarkRelay.UI_LINE)
			changed = true
		if rules.has("first_team"):
			comp.first_team = rules.first_team
			changed = true
		if rules.has("selection_team"):
			comp.selection_team = rules.selection_team
			changed = true
	if changed:
		if previous_delay != spectator_delay:
			for message in _spec_queue:
				message[0] += int((spectator_delay - previous_delay) * 1000.0)
			_flush_spec_queue(spectator_delay == 0.0)
			for id in _spectators:
				_delay_setting.rpc_id(id, _delay_shown(id))
		if delay_only:
			_broadcast_lobby()
			return
		Game.team_labels = comp.team_names.duplicate()
		_forced_start = false
		for id in _peers:
			_peers[id].ready = false
		_update_countdown()
		_broadcast_lobby()
		_notice_everyone("%s changed the match rules" % _sender_name(peer_id), DarkRelay.UI_LINE)


func _swap_sides() -> void:
	for sides in [_seats, comp.team_names, comp.series_wins, comp.start_wins, comp.used_voyagers, comp.pauses_used, comp.pause_seconds_used]:
		var blue = sides[0]
		sides[0] = sides[1]
		sides[1] = blue
	for player in _peers.values():
		if player.team in [0, 1]:
			player.team = 1 - player.team
	for seat in _held_seats.values():
		seat[0] = 1 - seat[0]
	if comp.selection_team in [0, 1]:
		comp.selection_team = 1 - comp.selection_team


func _draft_first_team() -> int:
	if _tournament():
		if team_count() == 3:
			return 0
		if comp.first_team >= 0:
			return comp.first_team
		if _selected_first >= 0:
			return _selected_first
	if _first_team < 0:
		_first_team = randi() % team_count()
	return _first_team % team_count()


## Starts the series over (0-0). Lobby only, admins only.
@rpc("any_peer", "call_remote", "reliable")
func rpc_series_reset() -> void:
	var peer_id := _admin_sender()
	if peer_id == 0 or phase != PHASE_LOBBY or _draft_locks_lobby(peer_id):
		return
	comp.reset_series()
	_broadcast_lobby()
	_notice_everyone("%s reset the series" % _sender_name(peer_id), DarkRelay.UI_LINE)


## Picks and bans of a finished draft as Voyager names, for the result file.
static func _draft_summary(d: Draft) -> Dictionary:
	var picks: Array = []
	for row in d.picks():
		picks.append(row.map(func(c): return c.display_name if c != null else ""))
	var bans: Array = []
	for row in d.bans:
		bans.append(row.map(func(c): return c.display_name if c != null else ""))
	return {"format": Competition.FORMAT_TOURNAMENT if d.tournament else Competition.FORMAT_STANDARD,
		"picks": picks, "bans": bans}


## A drain marker only counts if it was made after this process started, so
## a marker left behind (an older service file that doesn't delete it, or a
## rollback) can't make a fresh server refuse everyone and exit at once.
func _is_draining() -> bool:
	if status_file == "":
		return false
	var marker := status_file.get_basename() + ".drain"
	return FileAccess.file_exists(marker) and FileAccess.get_modified_time(marker) >= _started_at


const GUEST_TICKET := "guest:"


static func _return_key(account: String, nm: String, proof := "") -> String:
	if not account.is_empty():
		return "account:" + account
	if proof.length() == 32:
		return "proof:" + proof
	return "guest:" + PlayerProfile.sanitize(nm).to_lower()


func _remember_departure(p: Dictionary, watching: bool) -> void:
	if _account_replacement or phase not in [PHASE_DRAFT, PHASE_MATCH, PHASE_RESULTS]:
		return
	# The name they connect with, not the one made unique for the match.
	var key := _return_key(p.get("account", ""), p.get("asked", p.name), p.get("guest_proof", ""))
	if watching:
		_return_watchers[key] = int(_return_watchers.get(key, 0)) + 1
	else:
		_return_seats.get_or_add(key, []).append([p.team, p.seat])
		if key.begins_with("proof:"):
			_return_seats.get_or_add(_return_key("", p.get("asked", p.name)), []).append([p.team, p.seat])


func _return_seat(key: String) -> Array:
	for seat in _return_seats.get(key, []):
		if _seats[seat[0]][seat[1]] == 0:
			return seat
	return []


## A seat that is taken, or whose player is back, admits nobody else.
func _forget_return_seat(seat: Array) -> void:
	for key in _return_seats.keys():
		_return_seats[key].erase(seat)
		if _return_seats[key].is_empty():
			_return_seats.erase(key)


func _refuse_during_drain(peer_id: int, returning: bool) -> bool:
	if not _is_draining() or (returning and phase in [PHASE_DRAFT, PHASE_MATCH, PHASE_RESULTS]):
		return false
	# A refused newcomer must not extend an abandoned tournament's grace.
	if _held_seats.is_empty():
		_occupied_ms = Time.get_ticks_msec()
	_reject.rpc_id(peer_id, "This Match Is Restarting For An Update. Pick Another Match.")
	_flush()
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	transport.get_peer(peer_id).peer_disconnect_later()
	return true


func _reject_version(peer_id: int, version: int) -> void:
	_reject_and_close(peer_id, "Version mismatch: server %d, client %d. Update your client with the launcher." % [PROTOCOL_VERSION, version])


## A peer that can exchange RPCs must receive the reason before disconnection.
func _reject_and_close(peer_id: int, reason: String) -> void:
	if not is_inside_tree() or not multiplayer.has_multiplayer_peer():
		return
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or enet.host == null or peer_id not in multiplayer.get_peers():
		return
	var peer := enet.get_peer(peer_id)
	if peer == null:
		return
	_reject.rpc_id(peer_id, reason)
	enet.host.flush()
	peer.peer_disconnect_later()


func _on_peer_connected(peer_id: int) -> void:
	_pending[peer_id] = 0.0
	# With a normal round trip, unanswered retries can still trigger
	# bot takeover before the maximum timeout.
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null:
		var pp := enet.get_peer(peer_id)
		if pp != null:
			pp.set_timeout(PEER_TIMEOUT_LIMIT, PEER_TIMEOUT_MIN_MS, PEER_TIMEOUT_MS)
			# ENet throttles unreliable packets when a peer's round trip time
			# jumps: after any hitch (the client's match-load frame, a Wi-Fi
			# blip) it silently dropped up to half of our snapshots and
			# private-state updates for the next few seconds, which showed as
			# stutter and as gold, ranks or cooldowns arriving late. We send
			# well under 30 KB/s per player, so there is nothing to throttle:
			# a deceleration of 0 never lowers the throttle.
			pp.throttle_configure(THROTTLE_INTERVAL_MS, THROTTLE_ACCELERATION, 0)
	print("DedicatedServer: peer %d connected, waiting for hello" % peer_id)


func _abandon_draft() -> void:
	draft = null
	phase = PHASE_LOBBY
	# The next lobby may have a different number of teams or seats.
	_return_seats.clear()
	_return_watchers.clear()


func _on_peer_disconnected(peer_id: int) -> void:
	_verified_builds.erase(peer_id)
	if _spectators.has(peer_id):
		_spec_queue = _spec_queue.filter(func(message): return message[1] != peer_id)
	_pending.erase(peer_id)
	_referees.erase(peer_id)
	if _spectators.has(peer_id):
		_remember_departure(_spectators[peer_id], true)
		_spectators.erase(peer_id)
		print("DedicatedServer: spectator %d left" % peer_id)
		# Held tournament seats keep the match for the players reconnecting.
		if ranked == null and not _account_replacement and _human_count() == 0 and _spectators.is_empty() and _held_seats.is_empty():
			if phase == PHASE_DRAFT:
				print("DedicatedServer: nobody left to watch the bot draft; back to the lobby")
				_abandon_draft()
			elif phase == PHASE_MATCH or phase == PHASE_RESULTS:
				print("DedicatedServer: nobody left to watch the bot match; back to the lobby")
				_back_to_lobby.call_deferred()
				return
		_restore_empty_lobby()
		_update_countdown()
		_broadcast_lobby()
		return
	if not _peers.has(peer_id):
		return
	var p: Dictionary = _peers[peer_id]
	var champ = null if p.get("awaiting_control", false) else p.champ
	if phase == PHASE_MATCH and _decisions != null and is_instance_valid(champ):
		_decisions.had_leaver = true
	_remember_departure(p, false)
	_peers.erase(peer_id)
	_free_seat(p.team, p.seat, peer_id)
	if ranked != null and ranked.rules.needs_everyone and phase == PHASE_DRAFT and draft != null:
		# Track even a departure between the final tick and the deferred match start.
		ranked.tick_draft(0.0, _accounts_here())
		# The seat stays a player's: they come back or the match is called off.
		draft.set_human(p.team, p.seat, true, 0, p.name)
		_broadcast_lobby()
		return
	if _tournament() and (phase == PHASE_MATCH or (phase == PHASE_DRAFT and not _account_replacement)):
		var hold: String = "@" + str(p.account) if p.has("account") else p.name
		_held_seats[hold] = [p.team, p.seat]
		_held_labels[hold] = p.name
		if is_instance_valid(champ):
			champ.stop()
			champ.remove_meta("human_peer")
		if phase == PHASE_DRAFT:
			draft.set_human(p.team, p.seat, true, 0, p.name)
		elif not _remaking and not (_seat_handover and comp.paused):
			# A player taking over their own seat still has to load, so live play
			# stops for them too. A pause or countdown that runs stays as it is.
			_pause_for_disconnect(p.name)
		if peer_id == _leader:
			_pick_leader()
		_broadcast_lobby()
		return
	if champ != null and is_instance_valid(champ) and world != null:
		champ.stop()
		champ.player_name = ""
		champ.remove_meta("human_peer")
		champ.remove_meta("card")
		champ.remove_meta("ward_look")
		world.give_bot(champ)
		_roster_left = 0.0  # so everyone sees the bot label straight away
	if draft != null and phase == PHASE_DRAFT:
		if ranked != null:
			draft.seats[p.team][p.seat].reserved = true
		# rpc_hello already admitted the replacement and takes this seat
		# synchronously. Avoid planning a bot turn or clearing the loadout.
		draft.set_human(p.team, p.seat, _seat_handover, 0, p.name)
		if _human_count() == 0 and not _account_replacement:
			print("DedicatedServer: everyone left the draft; back to the lobby")
			_abandon_draft()
	if peer_id == _leader:
		_pick_leader()
	# A match nobody is watching would run to the end with only bots, keeping
	# the next group out of the lobby; drop it straight away instead.
	if ranked == null and not _account_replacement and (phase == PHASE_MATCH or phase == PHASE_RESULTS) and _human_count() == 0 \
			and _spectators.is_empty() and _held_seats.is_empty():
		print("DedicatedServer: everyone left the match; back to the lobby")
		_back_to_lobby.call_deferred()
		return
	_restore_empty_lobby()
	_update_countdown()
	_broadcast_lobby()
	print("DedicatedServer: peer %d left; a bot takes their seat" % peer_id)


func _kick_silent_peers(delta: float) -> void:
	for peer_id in _pending.keys():
		_pending[peer_id] += delta
		if _pending[peer_id] > HELLO_TIMEOUT:
			_pending.erase(peer_id)
			print("DedicatedServer: peer %d never said hello; dropping" % peer_id)
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)


# ------------------------------------------------------------ lobby

## What `peer_id` sees of the lobby. seats[team][seat] is {peer, name, ready}
## (peer 0 = bot).
func _lobby_state(peer_id: int) -> Dictionary:
	var rows: Array = []
	for t in _seats.size():
		var row: Array = []
		for seat in _seats[t].size():
			var id: int = _seats[t][seat]
			var p: Dictionary = _peers.get(id, {})
			var held_name = _held_seats.find_key([t, seat])
			row.append({"held": held_name != null, "peer": id, "name": _held_labels.get(held_name, held_name) if held_name != null else p.get("name", ""), "ready": p.get("ready", false), "card": _card_of(p)})
			if ranked != null:
				_mark_ranked_seat(row[-1], peer_id, t, seat)
		rows.append(row)
	var p: Dictionary = _peers.get(peer_id, {})
	var watchers: Array = []
	for id in _spectators:
		watchers.append(_spectators[id].name)
	return {"phase": phase, "results_left": _restart_left if phase == PHASE_RESULTS and peer_id != RECORDER_ID and not _is_delayed(peer_id) else -1.0,
		"team_size": seats_per_team(), "team_count": team_count(),
		"spectator": _spectators.has(peer_id) or peer_id == RECORDER_ID, "spectators": watchers,
		"max_spectators": max_spectators, "caster": _is_caster(peer_id), "watch_delay": spectator_delay if _is_delayed(peer_id) else 0.0,
		"map": current_map(), "maps": MatchSetup.MAPS.duplicate(), "max_team_size": MAX_TEAM_SIZE,
		"seats": rows, "leader": _leader, "you": peer_id,
		"team": p.get("team", -1), "seat": p.get("seat", -1),
		"countdown": _countdown, "in_match": phase == PHASE_MATCH,
		"first_team": _draft_first_team() if _tournament() else -1,
		"selection_team": _selection_holder() if _tournament() and team_count() == 2 else -1,
		"selection": _selection_state(), "order_fixed": comp.first_team >= 0,
		"referee": _referees.has(peer_id), "comp": comp.state(), "admin": _is_admin(peer_id), "referees": _referee_names(),
		"can_watch_bots": _may_watch_bots(peer_id), "watch_bots": _watch_bots, "ranked": ranked.id if ranked != null else "",
		"queue_mode": ranked.mode if ranked != null else "", "report": _report_state(peer_id),
		"loaded": captain_draft.state(_account_of(peer_id), _is_admin(peer_id))}


## Who a signed-in player can report: {match, people: {net id: [account, name]}}.
## Empty for everyone else, so account ids stay out of replays too.
func _report_state(peer_id: int) -> Dictionary:
	if _match_id == "" or not phase in [PHASE_MATCH, PHASE_RESULTS] or not _peers.get(peer_id, {}).has("account"):
		return {}
	var people := {}
	for who in _match_people:
		if not who.gone:
			people[who.id] = [who.account, who.name]
	return {"match": _match_id, "people": people}


## Keep a guest's seat for XP without sending an account or adding a report target.
func _note_person(p: Dictionary, champ) -> void:
	var id: int = champ.get_meta("net_id")
	var account: String = p.get("account", "")
	_report_accounts[id] = account
	_match_people = _match_people.filter(func(who: Dictionary) -> bool: return who.account != account)
	for who in _match_people:
		if who.id == id:
			who.gone = true
	if account != "":
		_match_people.append({"id": id, "account": account, "name": p.name, "team": champ.team, "voyager": champ.unit_name, "gone": false})
	_broadcast_lobby()


func _mark_report_row(row: Dictionary) -> void:
	var played := _peers.values().any(func(p: Dictionary) -> bool: return not p.get("awaiting_control", false) and is_instance_valid(p.champ) and p.champ.get_meta("net_id", -1) == row.id)
	row["human"] = played
	if _report_accounts.has(row.id):
		if _report_accounts[row.id] != "":
			row["account"] = _report_accounts[row.id]
		row["left"] = not played


## True if spectator `peer_id` may start a match of bots only (Watch Bots):
## the lobby has no player seated, and a referee (when one is online) is the
## only one who can. In a tournament-format lobby the bots run the
## tournament draft (one ban at a time, reserves, fearless locks).
func _may_watch_bots(peer_id: int) -> bool:
	if ranked != null or phase != PHASE_LOBBY or _human_count() > 0 or not _spectators.has(peer_id) or _only_watches(peer_id):
		return false
	return _referees.is_empty() or _referees.has(peer_id)


## True if `peer_id` may change lobby settings, start, and pause or resume
## at will: a referee, or the lobby leader while no referee is online.
func _is_admin(peer_id: int) -> bool:
	if ranked != null:
		return false
	if _referees.has(peer_id):
		return true
	return _referees.is_empty() and peer_id == _leader and peer_id != 0


func _referee_names() -> Array:
	var out: Array = []
	for id in _referees:
		var d: Dictionary = _peers.get(id, _spectators.get(id, {}))
		if not d.is_empty():
			out.append(d.name)
	return out


## The sender if they are a player or spectator with an order token and
## admin rights (_is_admin), else 0.
func _admin_sender() -> int:
	if not is_server:
		return 0
	var peer_id := multiplayer.get_remote_sender_id()
	var d: Dictionary = _peers.get(peer_id, _spectators.get(peer_id, {}))
	if d.is_empty() or d.tokens < 1.0 or not _is_admin(peer_id):
		return 0
	d.tokens -= 1.0
	return peer_id


func _sender_name(peer_id: int) -> String:
	return str(_peers.get(peer_id, _spectators.get(peer_id, {})).get("name", "Someone"))


func _broadcast_lobby() -> void:
	for peer_id in _peers:
		_lobby.rpc_id(peer_id, _lobby_state(peer_id))
	for peer_id in _spectators:
		_send(peer_id, &"_lobby", [_lobby_state(peer_id)])
	if _rec != null:
		_send(RECORDER_ID, &"_lobby", [_lobby_state(RECORDER_ID)])


## A free seat for a newcomer: on the team with fewest players, lowest seat. A
## captain whose draft is loaded gets one on their own side while there is one.
## Returns [team, seat], or [] when every seat has a player.
func _free_seat_for_newcomer(account := "") -> Array:
	var side := captain_draft.side_of(account)
	if side >= 0 and _seats[side].has(0):
		return [side, _seats[side].find(0)]
	var best: Array = []
	var best_humans := 999
	for t in _seats.size():
		var humans := 0
		var free := -1
		for seat in _seats[t].size():
			if _seats[t][seat] != 0:
				humans += 1
			elif free < 0:
				free = seat
		if free >= 0 and humans < best_humans:
			best = [t, free]
			best_humans = humans
	return best


func _take_seat(peer_id: int, team: int, seat: int) -> void:
	var p: Dictionary = _peers[peer_id]
	_free_seat(p.team, p.seat, peer_id)
	_forget_return_seat([team, seat])
	_seats[team][seat] = peer_id
	p.team = team
	p.seat = seat


func _free_seat(team: int, seat: int, peer_id: int) -> void:
	if team >= 0 and team < _seats.size() and seat >= 0 and seat < _seats[team].size() \
			and _seats[team][seat] == peer_id:
		_seats[team][seat] = 0


func _human_count() -> int:
	return _peers.size()


func has_players() -> bool:
	return not _peers.is_empty()


func has_referee() -> bool:
	return not _referees.is_empty()


## True while the lobby counts down to a match.
func is_starting() -> bool:
	return _countdown >= 0.0 or _watch_bots


func _account_of(peer_id: int) -> String:
	return str(_peers.get(peer_id, _spectators.get(peer_id, {})).get("account", ""))


func _pick_leader() -> void:
	_leader = 0
	var first := INF
	for id in _peers:
		if _peers[id].joined_at < first:
			first = _peers[id].joined_at
			_leader = id


## Starts or cancels the lobby countdown to match who is ready.
func _update_countdown() -> void:
	if phase != PHASE_LOBBY or ranked != null:
		_countdown = -1.0
		return
	var all_ready := _human_count() > 0
	for id in _peers:
		if not _peers[id].ready:
			all_ready = false
	if _human_count() == 0:
		_forced_start = false
	else:
		_watch_bots = false
	if _spectators.is_empty():
		_watch_bots = false
	if _tournament() and not _watch_bots and _human_count() < team_count() * seats_per_team():
		if all_ready:
			_notice_everyone("Every seat must be filled for a tournament match", DarkRelay.UI_LINE)
		_countdown = -1.0
		return
	if ((all_ready or _forced_start) and _human_count() > 0) or _watch_bots:
		if _countdown < 0.0:
			_countdown = draft_rules.lobby_countdown
	else:
		_countdown = -1.0


func _lobby_process(delta: float) -> void:
	if autoplay_bots and not _tournament() and _human_count() == 0 and is_instance_valid(_scene) and not _seats.is_empty():
		_start_draft()
		return
	if _countdown < 0.0:
		return
	_countdown -= delta
	if _countdown < 0.0:
		_start_draft()


# ------------------------------------------------------------ ranked

## The queue the match in our lobby came from (RankedMatch.RANKED or UNRANKED),
## "" for every other match. For clients.
func queue_mode() -> String:
	return str(lobby.get("queue_mode", ""))


## Only accounts can queue. Extra matches the lobby service starts close by
## themselves (idle_timeout) and belong to whoever made them.
func _takes_queue() -> bool:
	if accounts.mode != "required" or _queue_flag == "false":
		return false
	return _queue_flag == "true" or accounts.instance_name in ["main", "beta"] and idle_timeout == 0


## True while this server may play matches from the unranked queue at all.
func is_open_to_queue() -> bool:
	return is_server and ranked == null and not _is_draining() and (not _tournament() or (phase == PHASE_LOBBY and _referees.is_empty() and _takes_queue())) and comp.password == "" \
		and comp.event_match == "" and not accounts.tickets.audiences.is_empty()


## True while nobody uses this server: the queue may have it now.
func is_free_for_queue() -> bool:
	return is_open_to_queue() and phase == PHASE_LOBBY and _human_count() == 0 and _spectators.is_empty() \
		and _referees.is_empty() and is_instance_valid(_scene) and not _seats.is_empty()


## True while people sit in the lobby without a draft, and no referee is there.
func is_lobby_waiting() -> bool:
	return is_open_to_queue() and phase == PHASE_LOBBY and _referees.is_empty() and _countdown < 0.0 \
		and (_human_count() > 0 or not _spectators.is_empty())


## Where players reach this server.
func public_address() -> String:
	var host := AccountTickets.audience_host(accounts.tickets.audiences[0])
	return "%s:%d" % ["[%s]" % host if ":" in host else host, port]


func tell_lobby(text: String) -> void:
	_notice_everyone(text, DarkRelay.UI_LINE)


func empty_lobby(why: String) -> void:
	for id in _peers.keys() + _spectators.keys():
		_disconnect_account(id, why)


## Keeps the lobby empty while the players of a found match accept.
func hold_for_queue(seconds: float) -> void:
	if ranked != null or phase != PHASE_LOBBY:
		return
	_queue_hold_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	if seconds > 0.0:
		empty_lobby(QueueHost.TAKEN)


func _refuse_during_hold(peer_id: int) -> bool:
	if ranked != null or phase != PHASE_LOBBY or Time.get_ticks_msec() >= _queue_hold_until:
		return false
	_disconnect_account(peer_id, QueueHost.TAKEN)
	return true


## Plays a match from the unranked queue on this running server.
func take_queue_match(id: String, map: String, size: int) -> void:
	if ranked != null or phase != PHASE_LOBBY:
		return  # someone was quicker; the queue gives the match to another server
	empty_lobby(QueueHost.TAKEN)
	print("DedicatedServer: unranked match %s from the queue" % id)
	apply_lobby_settings(map, size)
	# Nothing the last lobby set up carries over.
	comp.series_length = 1
	comp.team_names = ["", "", ""]
	comp.reset_series()
	Game.team_labels = comp.team_names.duplicate()
	_start_ranked(id, RankedMatch.UNRANKED)
	_update_countdown()


## Prepares the server for a match from a queue. Only accounts can queue, so
## it needs them required.
func _start_ranked(id: String, mode: String) -> bool:
	if accounts.mode != "required":
		push_error("DedicatedServer: matches from a queue need --accounts=required")
		return false
	ranked = RankedMatch.new(mode)
	ranked.name = "RankedMatch"
	ranked.id = id
	ranked.accounts = accounts
	add_child(ranked)
	comp.reset_overrides()
	comp.draft_format = Competition.FORMAT_STANDARD
	comp.pauses_always = false
	comp.spectator_delay = maxf(comp.spectator_delay, ranked.rules.spectator_delay)
	draft_rules = ranked.rules.draft_rules(draft_rules)
	ranked.fetch.call_deferred()
	return true


## Accounts connected now. In a match only those who have loaded count.
func _accounts_here(playing := false) -> Array:
	var out := []
	for p in _peers.values():
		if p.has("account") and (not playing or p.loaded):
			out.append(p.account)
	return out


func _ranked_process(delta: float) -> void:
	if ranked.over and phase != PHASE_RESULTS:
		if not ranked.is_loaded and not _closing:
			_end_ranked("Your match could not start.")
		return
	if not ranked.is_loaded:
		return
	match phase:
		PHASE_LOBBY:
			if not is_instance_valid(_scene) or _seats.is_empty():
				return
			var missing := ranked.tick_lobby(delta, _accounts_here())
			if _human_count() == ranked.players.size():
				_start_draft()
			elif not missing.is_empty() and not ranked.rules.needs_everyone and _human_count() > 0:
				_start_draft()
			elif not missing.is_empty():
				_call_off("no_show", missing, "The match was called off because a player didn't connect.")
		PHASE_DRAFT:
			if not ranked.rules.needs_everyone:
				return
			var gone := ranked.tick_draft(delta, _accounts_here())
			if not gone.is_empty():
				_call_off("draft", gone, "The match was called off because a player left the draft.")
		PHASE_MATCH:
			if ranked.rules.needs_everyone:
				# Reconnecting ends draft absence. Control still waits for rpc_loaded.
				var gone := ranked.tick_draft(delta, _accounts_here(), true)
				if not gone.is_empty():
					_call_off("draft", gone, "The match was called off because a player left the draft.")
					return
			if world == null or _load_left >= 0.0 or Game.game_over or comp.paused:
				return
			match ranked.tick_match(delta, _accounts_here(true), Game.match_time):
				"no_show":
					_call_off("no_show", ranked.never_arrived(), "The match was called off because a player never loaded in. Nobody else loses points.")
				"empty":
					_call_off("empty", [], "The match was called off because everyone left.")


## Ends a ranked match without a result.
func _call_off(reason: String, who: Array, message: String) -> void:
	print("DedicatedServer: %s match called off (%s, %d players)" % [ranked.mode, reason, who.size()])
	ranked.call_off(reason, who)
	_end_ranked(message)


var _closing := false

## Sends everyone back to the main menu and exits once the account service has
## what it needs. `message` is "" after a normal finish.
func _end_ranked(message: String) -> void:
	if _closing:
		return
	_closing = true
	ranked.over = true
	draft = null
	_stop_recording()
	for id in _peers:
		_ranked_over.rpc_id(id, message)
	for id in _spectators:
		_ranked_over.rpc_id(id, message)
	print("DedicatedServer: %s match over, exiting" % ranked.mode)
	await get_tree().create_timer(3.0, true, false, true).timeout
	var waited := 0.0
	while (_sending_results_chat or accounts.is_sending() or ranked.is_calling_off()) and waited < 50.0:
		await get_tree().create_timer(1.0, true, false, true).timeout
		waited += 1.0
	_quit_clean()


## Hides who plays until the match loads, then adds their rank.
func _mark_ranked_seat(row: Dictionary, viewer: int, team: int, seat: int) -> void:
	var p := ranked.at(team, seat)
	if p.is_empty():
		return
	if phase in [PHASE_MATCH, PHASE_RESULTS]:
		if ranked.mode == RankedMatch.RANKED:
			row.merge({"rank": p.rank, "step": p.step}, true)
	elif row.name != "":
		var shown := ranked.hidden_name(str(_peers.get(viewer, {}).get("account", "")), team, seat)
		if shown != p.name:
			row.card = []  # the badge would give the player away
		row.name = shown


func _mark_ranked_draft(state: Dictionary, account: String) -> void:
	if not ranked.rules.hide_names:
		return
	for t in state.teams.size():
		for s in state.teams[t].size():
			state.teams[t][s].name = ranked.hidden_name(account, t, s)
	state["held"] = ranked.held_paths(ChampionSelect.find_champions())


# ------------------------------------------------------------ draft

func _start_draft() -> void:
	_countdown = -1.0
	_forced_start = false
	var bots_only := _watch_bots and _human_count() == 0
	_watch_bots = false
	if _tournament() and not bots_only and _human_count() != team_count() * seats_per_team():
		_notice_everyone("Every seat must be filled for a tournament match", DarkRelay.UI_LINE)
		return
	_return_seats.clear()
	_return_watchers.clear()
	comp.on_draft_start()
	if _needs_selection():
		_begin_selection(bots_only)
		return
	_begin_draft()


## True when this draft opens with First Selection: a two-team tournament
## whose draft order nobody fixed (a referee's First Pick or --first-team,
## as the event service sets after its own First Selection).
func _needs_selection() -> bool:
	return _tournament() and team_count() == 2 and comp.first_team < 0 and _selected_first < 0


## The team holding First Selection: the series loser, a referee's choice,
## or (game 1 with neither) a coin flip, kept so the lobby can show it.
func _selection_holder() -> int:
	if comp.selection_team not in [0, 1]:
		comp.selection_team = randi() % 2
	return comp.selection_team


func _begin_selection(bots_only: bool) -> void:
	_selection_bots_only = bots_only
	_selection = {"holder": _selection_holder(), "stage": 1, "first": "", "left": SELECTION_TIME}
	phase = PHASE_SELECTION
	print("DedicatedServer: First Selection starts (%s chooses)" % comp.display_name(_selection.holder))
	_broadcast_lobby()


## The team choosing now, or -1.
func _selection_chooser() -> int:
	if _selection.is_empty():
		return -1
	return _selection.holder if _selection.stage == 1 else 1 - int(_selection.holder)


## What the choosing team may pick: a side or an order first, then the other.
func _selection_options() -> Array:
	if _selection.is_empty():
		return []
	if _selection.stage == 1:
		return ["blue", "red", "first", "second"]
	return ["first", "second"] if _selection.first in ["blue", "red"] else ["blue", "red"]


func _selection_state() -> Dictionary:
	if _selection.is_empty():
		return {}
	return {"holder": _selection.holder, "stage": _selection.stage, "first": _selection.first,
		"left": _selection.left, "chooser": _selection_chooser(), "options": _selection_options()}


## A team with no player on it (bots, or everyone left) chooses on its own.
func _team_has_human(team: int) -> bool:
	for p in _peers.values():
		if p.team == team:
			return true
	return false


func _selection_process(delta: float) -> void:
	if _selection.is_empty():
		phase = PHASE_LOBBY
		return
	_selection.left -= delta
	var chooser := _selection_chooser()
	var bots := not _team_has_human(chooser)
	if _selection.left <= 0.0 or (bots and _selection.left <= SELECTION_TIME - SELECTION_BOT_DELAY):
		_choose_selection(chooser, _selection_default())
	elif int(ceil(_selection.left)) != int(ceil(_selection.left + delta)) and int(ceil(_selection.left)) % 5 == 0:
		_broadcast_lobby()


## The pick a team gets when its time runs out (or it is all bots): the
## holder drafts first; the other team keeps its side, or drafts first.
func _selection_default() -> String:
	if _selection.stage == 1:
		return "first"
	if _selection.first in ["blue", "red"]:
		return "first"
	return "blue" if _selection_chooser() == 0 else "red"


## Team `team` picks `choice`. Returns false if it isn't theirs to make.
func _choose_selection(team: int, choice: String) -> bool:
	if _selection.is_empty() or phase != PHASE_SELECTION or team != _selection_chooser() or choice not in _selection_options():
		return false
	var label := {"blue": "Blue side", "red": "Red side", "first": "to draft first", "second": "to draft second"}
	_notice_everyone("First Selection: %s %s %s" % [comp.display_name(team), "takes" if choice in ["blue", "red"] else "chooses", label[choice]],
		Game.team_color(team))
	if _selection.stage == 1:
		_selection.first = choice
		_selection.stage = 2
		_selection.left = SELECTION_TIME
		_broadcast_lobby()
		return true
	_finish_selection(choice)
	return true


func _finish_selection(second: String) -> void:
	var holder: int = _selection.holder
	var first: String = _selection.first
	var holder_side := holder
	var holder_first := true
	if first in ["blue", "red"]:
		holder_side = 0 if first == "blue" else 1
		holder_first = second != "first"
	else:
		holder_first = first == "first"
		holder_side = 1 if second == "blue" else 0
	_selection = {}
	if holder_side != holder:
		_swap_sides()
		Game.team_labels = comp.team_names.duplicate()
	_selected_first = holder_side if holder_first else 1 - holder_side
	_notice_everyone("%s is Blue, %s is Red. %s drafts first." % [comp.display_name(0), comp.display_name(1), comp.display_name(_selected_first)],
		DarkRelay.UI_LINE)
	print("DedicatedServer: First Selection done (%s drafts first)" % comp.display_name(_selected_first))
	if _tournament() and not _selection_bots_only and _human_count() != team_count() * seats_per_team():
		# Someone left during First Selection: back to the lobby (the choice stands).
		phase = PHASE_LOBBY
		_notice_everyone("Every seat must be filled for a tournament match", DarkRelay.UI_LINE)
		_broadcast_lobby()
		return
	_begin_draft()


## A player (or a referee, for the team choosing) makes the First Selection
## choice: "blue", "red", "first" or "second".
@rpc("any_peer", "call_remote", "reliable")
func rpc_first_selection(choice: String) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if phase != PHASE_SELECTION:
		return
	var team := -1
	if _peers.has(peer_id):
		team = _peers[peer_id].team
	if _referees.has(peer_id):
		team = _selection_chooser()
	if team < 0 or not _choose_selection(team, choice):
		return


func _begin_draft() -> void:
	var tournament: bool = comp.draft_format == Competition.FORMAT_TOURNAMENT or ranked != null and ranked.rules.tournament_draft
	var use_spire: bool = current_map() == MatchSetup.MAP_SPIRE and not tournament
	draft = preload("res://net/spire_draft.gd").new() if use_spire else Draft.new()
	draft.jammer_enabled = JammerRules.enabled(current_map(), seats_per_team(), team_count())
	draft.tournament = tournament
	draft.fearless = comp.fearless
	draft.team_locks = comp.used_voyagers.duplicate(true)
	var first := _draft_first_team()
	draft.random_on_timeout = ranked != null
	var champions := ChampionSelect.find_champions()
	if ranked != null:
		champions = ranked.pool(champions)
	draft.setup(draft_rules, team_count(), seats_per_team(), champions, first)
	if captain_draft.is_loaded():
		# Watching bots, there is nothing to choose.
		captain_draft.fill(draft, captain_draft.choose_time if _human_count() > 0 else minf(draft_rules.final_time, draft_rules.final_time_bots))
	if tournament and team_count() == 3:
		_first_team = 0
	elif not tournament or comp.first_team < 0:
		_first_team = (first + 1) % team_count()
	for id in _peers:
		var p: Dictionary = _peers[id]
		draft.set_human(p.team, p.seat, true, id, p.name)
		_apply_locks(id)
	draft.pick_paused.connect(func(player_name: String): _notice_everyone("Draft paused: %s has nothing hovered" % player_name, DarkRelay.UI_LINE))
	draft.changed.connect(func() -> void: _draft_dirty = true)
	draft.finished.connect(_on_draft_finished, CONNECT_DEFERRED)
	phase = PHASE_DRAFT
	captain_draft.touch()
	print("DedicatedServer: draft starts (%d players)" % _human_count())
	_broadcast_lobby()
	draft.start()
	_send_draft()


func _draft_process(delta: float) -> void:
	if draft == null:
		return
	draft.tick(delta)
	_draft_sync_left -= delta
	if _draft_dirty or _draft_sync_left <= 0.0:
		_send_draft()


func _send_draft() -> void:
	_draft_dirty = false
	_draft_sync_left = DRAFT_SYNC_INTERVAL
	if draft == null:
		return
	for id in _peers:
		var state := draft.state_for_seat(_peers[id].team, _peers[id].seat)
		if ranked != null:
			_mark_ranked_draft(state, _peers[id].get("account", ""))
		_draft.rpc_id(id, state)
	# Spectators watch as no team: no hovers, and bans stay hidden until the
	# ban turn ends, so a stream can't leak them to a team.
	var neutral := draft.state_for_seat(-1, -1) if not _spectators.is_empty() else {}
	if ranked != null and not neutral.is_empty():
		_mark_ranked_draft(neutral, "")
	for id in _spectators:
		_send(id, &"_draft", [neutral])


func _on_draft_finished() -> void:
	if draft == null or phase != PHASE_DRAFT:
		return
	_match_jammers = {0: draft.jammer_spots[0], 1: draft.jammer_spots[1]} if draft.jammer_enabled else {}
	_match_picks = draft.picks()
	_match_spells = draft.spells()
	_match_reactor_pages = draft.reactor_pages()
	_match_draft = _draft_summary(draft)
	draft = null
	_begin_drafted_match()


func _tournament() -> bool:
	return comp.draft_format == Competition.FORMAT_TOURNAMENT


func _pause_for_disconnect(player_name: String) -> void:
	var reason := player_name + " disconnected"
	if not comp.paused:
		comp.try_pause(-1, player_name, true)
	else:
		comp.paused_team = -1
		comp.paused_by = player_name
		comp.resume_left = -1.0
	comp.pause_reason = "disconnect"
	_set_frozen(true)
	_notice_everyone(reason, DarkRelay.UI_LINE)


func _on_team_eliminated(team: int, by_team: int) -> void:
	_eliminated_at[team] = Game.match_time
	var credit := _core_credit(team)
	Game.story.on_core(Game.match_time, credit if credit >= 0 else by_team)
	Game.story.on_out(Game.match_time, team)


func _drafted_setup() -> Dictionary:
	# Keep the draft's choices intact for a referee remake.
	return {"jammer_spot": _match_jammers.duplicate()}


func _begin_drafted_match() -> void:
	_eliminated_at.clear()
	_structure_damage = [{}, {}, {}]
	_reactor_captures = [0, 0, 0]
	_referee_result = false
	_voyager_killed = false
	surrender = SurrenderVote.new()
	_surrender_result = false
	_surrender_shown = {}
	comp.on_match_start()
	captain_draft.note_present((_peers.keys() + _spectators.keys()).map(_account_of))
	Game.paused = false
	draft = null
	phase = PHASE_MATCH
	_match_id = GameAccountService.new_match_id() if accounts != null and accounts.mode != "off" else ""
	_match_people.clear()
	_match_chat.clear()
	_broadcast_lobby()
	var built_at := Time.get_ticks_msec()
	Game.picked_match_setup = _drafted_setup()
	_load_left = draft_rules.load_timeout if _human_count() > 0 else -1.0
	_scene.start_drafted_match(seats_per_team(), _match_picks, _match_spells, current_map(), _match_reactor_pages)
	print("DedicatedServer: match built in %d ms" % (Time.get_ticks_msec() - built_at))
	if _human_count() > 0:
		# Hold the world still until every player has loaded the match.
		world.process_mode = Node.PROCESS_MODE_DISABLED
	if not _held_seats.is_empty():
		_pause_for_disconnect(str(_held_labels.get(_held_seats.keys()[0], _held_seats.keys()[0])))
		_broadcast_lobby()
	print("DedicatedServer: draft done, match starts on %s" % MatchSetup.map_title(current_map()))


func _tick_load_gate(delta: float) -> void:
	if _load_left < 0.0:
		return
	_load_left -= delta
	if _load_left < 0.0 or _all_loaded():
		# Send the last seat values before the release on the same ordered channel.
		_broadcast_load_progress(false)
		_load_left = -1.0
		_broadcast_load_progress(true)
		world.process_mode = Node.PROCESS_MODE_DISABLED if comp.paused else Node.PROCESS_MODE_INHERIT
	elif Time.get_ticks_msec() >= _next_load_update:
		_broadcast_load_progress(false)


func _all_loaded() -> bool:
	for id in _peers:
		if not _peers[id].loaded:
			return false
	return true


# ------------------------------------------------------------ match

## Gives `peer_id` the champion in their seat, taking it over from its bot.
func _assign_champion(peer_id: int, initial := false) -> void:
	if world == null or not _peers.has(peer_id):
		return
	var p: Dictionary = _peers[peer_id]
	var champ = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == p.team \
				and u.get_meta("bot_slot", -1) == p.seat:
			champ = u
			break
	if champ == null:
		_reject_and_close(peer_id, "The match is full.")
		return
	p.champ = champ
	p.roster_last = {}
	p.erase("last_props")
	_assign_ids()
	# Send snapshots while a returning client loads, but leave its bot in control.
	if initial:
		_take_control(peer_id)
	else:
		p.loaded = false
		p.awaiting_control = true
	_welcome.rpc_id(peer_id, champ.get_meta("net_id"), champ.team, _load_round, _load_left >= 0, _seat_loads())


func _take_control(peer_id: int) -> void:
	var p: Dictionary = _peers[peer_id]
	var champ = p.champ
	world.take_bot(champ)
	champ.stop()
	champ.player_name = p.name
	champ.set_meta("card", _card_of(p, champ.data))
	champ.set_meta("ward_look", p.get("progress", {}).get("ward", ""))
	# Set once, at the start: a Voyager never changes looks mid-match.
	if not champ.has_meta("skin") and champ.data != null:
		champ.set_meta("skin", p.get("progress", {}).get("skins", {}).get(champ.data.resource_path.get_file().get_basename(), ""))
	# A person picks their own relic after a Relay Gate win (Relics.award).
	champ.set_meta("human_peer", peer_id)
	if _match_id != "":
		_note_person(p, champ)
	_roster_left = 0.0  # so the newcomer gets the scoreboard on the next tick
	print("DedicatedServer: peer %d plays %s (%s team)"
		% [peer_id, champ.unit_name, Game.team_name(champ.team).to_lower()])


func _assign_ids() -> void:
	# Readers check that a unit is still there, so clearing up can wait.
	if _tick % 60 == 0:
		for id in _units_by_id.keys():
			if not is_instance_valid(_units_by_id[id]):
				_units_by_id.erase(id)
	for u in Game.units:
		if is_instance_valid(u) and not u.has_meta("net_id"):
			u.set_meta("net_id", _next_id)
			_units_by_id[_next_id] = u
			_next_id += 1


func _id_of(u) -> int:
	if u == null or not is_instance_valid(u) or not u.has_meta("net_id"):
		return 0
	return u.get_meta("net_id")


## Builds this tick's shared view data once for every peer: each unit's
## quantized row, and per team the units it is sent (its own and the enemies
## it sees; team -1, for spectators, every unit). What changed since the last
## tick is worked out once per team too (_view_changes), so ten players cost
## little more than one. Packed rows are shared as well (_packed_row).
func _build_tick_view() -> void:
	_masked_carriers.clear()
	_rows_now.clear()
	_caps_by_team.clear()
	_pack_cache.clear()
	_describe_cache.clear()
	_broods_by_team.clear()
	_buffs_by_team.clear()
	_marks_by_team.clear()
	_team_view.clear()
	# Replace each team's sets instead of clearing them in place. Peers retain
	# previous ticks for spawn/gone comparisons and private delta recovery.
	_visible_ids.clear()
	_private_by_team.clear()
	var teams_wanted := {}
	for peer_id in _peers:
		var c = _peers[peer_id].champ
		if c != null and is_instance_valid(c):
			teams_wanted[-1 if Game.is_eliminated(c.team) else c.team] = true
	# Team -1: spectators see every unit. Casters and the recorder only look
	# every RECORD_EVERY ticks (_server_tick).
	var look := _tick % RECORD_EVERY == 0
	_casters_watch = false
	for peer_id in _spectators:
		var sp: Dictionary = _spectators[peer_id]
		_casters_watch = _casters_watch or sp.get("caster", false)
		if sp.get("welcomed", false) and (look or not sp.get("caster", false)):
			teams_wanted[-1] = true
	if _rec != null and look and _rec_view.get("welcomed", false):
		teams_wanted[-1] = true
	if teams_wanted.is_empty():
		return
	# Game.can_see for every unit and team, with the lookup it ends in up front.
	var seen := {}
	for t in teams_wanted:
		_team_view[t] = []
		_visible_ids[t] = {}
		if t >= 0 and Game.vision is Vision:
			seen[t] = Game.vision.seen_ids(t)
	for u in Game.units:
		if not is_instance_valid(u) or not u.has_meta("net_id"):
			continue
		var id: int = u.get_meta("net_id")
		var row := []
		for t in teams_wanted:
			if t >= 0 and u.team != t:
				if not u.alive:
					continue
				if not seen.has(t):
					if not Game.can_see(t, u):
						continue
				elif not seen[t].has(u.get_instance_id()) or (u is Champion and u.hidden_in_peak_drop()):
					continue
			if row.is_empty():
				row = _quantize_row(id, u)
				_rows_now[id] = row
			if t >= 0 and row[10] & STOW_BIT and u is Minion and (not is_instance_valid(u.stow_rider) or u.stow_rider.team != t):
				var masked := row.duplicate()
				masked[10] &= ~STOW_BIT
				if not _masked_carriers.has(t):
					_masked_carriers[t] = {}
				_masked_carriers[t][id] = masked
			_team_view[t].append(u)
			_visible_ids[t][id] = true
	if not _masked_carriers.is_empty():
		_split_carrier_views()
	if _orders != null:
		_orders.sample_visibility(_team_view, _units_by_id)


## Fork the previous two rows before any teammate advances them. Only
## players in shimmer range need a private delta history. After two ordinary
## ticks the normal sharing rule joins them back to the team.
func _split_carrier_views() -> void:
	for p in _peers.values():
		var champ = p.champ
		if not is_instance_valid(champ) or not _masked_carriers.has(champ.team):
			continue
		var near := {}
		for id in _masked_carriers[champ.team]:
			var m = _units_by_id.get(id)
			if is_instance_valid(m) and StatusFx.in_shimmer_range(m, champ):
				near[id] = true
		var old: SentView = p.get("view")
		if near.is_empty():
			# A tick that left this player out hasn't used its list yet.
			if old != null and old.age == 0:
				old.shimmers.clear()
			continue
		if old != null and old.age == 0 and old.tick == p.view_tick:
			old.shimmers = near
			continue
		var own := SentView.new()
		if old != null and old.tick == p.view_tick:
			own.tick = old.tick
			own.last = old.last.duplicate()
			own.last2 = old.last2.duplicate()
		own.shimmers = near
		p.view = own
		p.view_tick = own.tick


## Sends `peer_id` what its team can see: spawn and gone events (reliable),
## the effects that started where it can see, then the snapshot (unreliable,
## newest wins). Uses the rows _build_tick_view made this tick.
func _send_view(peer_id: int, effects: Array) -> void:
	var p: Dictionary = _peers[peer_id]
	var champ = p.champ
	if champ == null or not is_instance_valid(champ):
		return
	_send_units(peer_id, p, -1 if Game.is_eliminated(champ.team) else champ.team, effects)
	if _tick % COMBAT_TEXT_EVERY == 0:
		_send_combat_text(peer_id)
	# Teams take turns, so ten players' own data never falls on one tick, and
	# teammates still share what their team knows.
	if (_tick + maxi(champ.team, 0)) % PRIVATE_EVERY == 0 or p.get("private_now", false):
		p.private_now = false
		_send_private(peer_id, p, champ)


## A spectator's view: every unit and every effect, as if no fog.
func _send_spectator_view(peer_id: int, sp: Dictionary, effects: Array) -> void:
	_send_units(peer_id, sp, -1, effects)


## What viewers of one team were last sent, and what changed for them this tick.
## Teammates are sent the same units, so those who have followed the match for
## the same ticks hold the same SentView and it is worked out only once.
class SentView:
	var team := -2
	var shimmers := {}
	## The tick it was last brought up to date, and the one before that.
	var tick := -1
	var before := -1
	## Ticks in a row it has followed this team.
	var age := 0
	## Net id -> the unit's row on the last tick and the one before it.
	var last := {}
	var last2 := {}
	var spawns := []
	var gone := PackedInt32Array()
	var packets: Array[PackedByteArray] = []


## Spawn, gone, effect and snapshot messages for `peer_id` seeing what
## `team` sees (-1: everything, for spectators). `p` holds what this peer
## was sent before (known, view).
func _send_units(peer_id: int, p: Dictionary, team: int, effects: Array) -> void:
	var view := _view_changes(p, team)
	if not view.spawns.is_empty():
		_send(peer_id, &"_spawn", [view.spawns])
		_tally("spawn", view.spawns)
	var seen_fx := _effects_for(peer_id, team, effects, p.known)
	if not view.gone.is_empty():
		# A cast that blinded its audience must sound before _gone hides
		# the caster. Leave all other events in their usual order.
		if team >= 0 and not seen_fx.is_empty():
			var early := seen_fx.filter(func(fx): return fx.get("e") == "cast" and view.gone.has(fx.get("u", 0)))
			if not early.is_empty():
				for fx in early:
					seen_fx.erase(fx)
				_send(peer_id, &"_effects", [early])
				_tally("effects", early)
		_send(peer_id, &"_gone", [view.gone])
		_tally("gone", view.gone)
	if not seen_fx.is_empty():
		_send(peer_id, &"_effects", [seen_fx])
		_tally("effects", seen_fx)
	for packet in view.packets:
		_send(peer_id, &"_snapshot", [_tick, packet])
		_tally("snapshot", packet)


## What `p` has to be sent this tick to see what `team` sees.
func _view_changes(p: Dictionary, team: int) -> SentView:
	var view: SentView = p.get("view")
	var shared: SentView = _shared_views.get(team)
	if view == null and p.known.is_empty() and shared != null and shared.tick == _tick and shared.age == 1 and shared.before == -1:
		# Joined on the same tick as a teammate: the same first view.
		view = shared
	elif view == null or p.view_tick != (view.before if view.tick == _tick else view.tick) \
			or (view.tick == _tick and view.team != team):
		# New here, or left out of a tick its teammates were sent.
		view = SentView.new()
	elif view != shared and view.team == team and view.age >= 2:
		# Both followed the last two ticks, so both hold the same rows by now.
		if shared != null and shared.age >= 2 and (shared.before if shared.tick == _tick else shared.tick) == view.tick:
			view = shared
		elif shared == null or shared.tick < view.tick:
			_shared_views[team] = view
	if view.tick != _tick:
		_advance_view(view, p.known, team)
		if view.age > 0 and view.before == -1 and p.known.is_empty() and (shared == null or shared.tick < _tick - 1):
			_shared_views[team] = view
	p.view = view
	p.view_tick = _tick
	p.known = _visible_ids.get(team, {})
	return view


## Brings `view` from its last tick to this one. `known`: the units its
## viewers have on their screens.
func _advance_view(view: SentView, known: Dictionary, team: int) -> void:
	view.age = view.age + 1 if view.team == team and view.tick == _tick - 1 else 1
	view.team = team
	view.before = view.tick
	view.tick = _tick
	# New containers: delayed viewers and the recorder keep the old ones.
	view.spawns = []
	view.gone = PackedInt32Array()
	view.packets = []
	var buf := PackedByteArray()
	var full := _tick % FULL_EVERY == 0
	if _casters_watch:
		# A caster looks only every few ticks: whole rows on their first look
		# after each mark. The recorder loses no packets and does without, to
		# keep replays small, unless it shares a caster's view.
		full = _tick / FULL_EVERY != view.before / FULL_EVERY
	var masked: Dictionary = _masked_carriers.get(team, {})
	var last_rows := view.last
	var last2_rows := view.last2
	for u in _team_view.get(team, []):
		var id: int = u.get_meta("net_id")
		if not known.has(id):
			view.spawns.append(_describe_once(id, u))
		var hide := not masked.is_empty() and masked.has(id) and not view.shimmers.has(id)
		var row: Array = masked[id] if hide else _rows_now[id]
		var last = last_rows.get(id)
		var last2 = last2_rows.get(id)
		var mask := ROW_ALL
		if not full and last != null and last2 != null:
			# A field goes out on the tick it changes and the two after, so
			# one lost packet can't leave the client with a stale value
			# until the next full row.
			mask = 0 if row == last and last == last2 else _changed_mask(row, last, last2)
		if mask != 0:
			var bytes := _pack_row(row, mask) if hide else _packed_row(row, mask)
			if buf.size() + bytes.size() > SNAPSHOT_BYTES:
				view.packets.append(buf)
				buf = PackedByteArray()
			buf.append_array(bytes)
		last2_rows[id] = last if last != null else row
		last_rows[id] = row
	if not view.shimmers.is_empty():
		view.age = 0
		view.shimmers.clear()
	var now_known: Dictionary = _visible_ids.get(team, {})
	for id in known:
		if not now_known.has(id):
			view.gone.append(id)
			last_rows.erase(id)
			last2_rows.erase(id)
	view.packets.append(buf)


## _pack_row, shared by every peer this tick that needs the same fields of
## the same row (teammates usually do).
func _packed_row(row: Array, mask: int) -> PackedByteArray:
	var key: int = row[0] * (ROW_ALL + 1) + mask
	var bytes: PackedByteArray = _pack_cache.get(key, PackedByteArray())
	if bytes.is_empty():
		bytes = _pack_row(row, mask)
		_pack_cache[key] = bytes
	return bytes


## _describe, made once per unit per tick however many peers first see it.
func _describe_once(id: int, u) -> Dictionary:
	var d: Dictionary = _describe_cache.get(id, {})
	if d.is_empty():
		d = _describe(u)
		_describe_cache[id] = d
	return d


## A visible impact can outlive sight of its source. Only edit the copy
## for this viewer, never the event shared with allies and the recorder.
func _visible_sources(fx: Dictionary, team: int) -> Dictionary:
	if team < 0:
		return fx
	var out := fx
	for key in ["src", "u", "s", "t", "dst"]:
		if not fx.has(key):
			continue
		var source = _units_by_id.get(fx[key])
		if is_instance_valid(source) and source is Champion and source.team != team and not Game.can_see(team, source):
			if is_same(out, fx):
				out = fx.duplicate()
			out[key] = 0
	return out


## The effect messages from `effects` (_collect_effects) that `peer_id`, on
## `team`, should get this tick: its own team's, any marked "all", and the
## rest where its team sees the spot (either end of a corridor) or the unit
## behind it. A shot in flight goes to each player once, the first tick it
## is seen; that send is recorded here.
func _effects_for(peer_id: int, team: int, effects: Array, known := {}) -> Array:
	var seen_fx := []
	for e in effects:
		if e.has("sound_peer"):
			if e.sound_peer == peer_id:
				seen_fx.append(e.fx)
			continue
		if e.has("sound_teams"):
			if team < 0 or e.sound_teams & (1 << team):
				seen_fx.append(e.fx)
			continue
		var tr = e.get("tracker")
		# A stop goes only to viewers who received this effect, even if it
		# has since swept out of sight. The recorder uses the same history.
		if e.fx.get("k") in ["beam_end", "effect_end"]:
			if tr.sent.has(peer_id):
				# Where a shot stopped, only to a team that sees that spot.
				if e.fx.has("x") and team >= 0 and not _point_seen(team, Vector3(e.fx.x, 0.0, e.fx.z)):
					seen_fx.append({"k": e.fx.k, "eid": e.fx.eid})
				else:
					seen_fx.append(e.fx)
			continue
		var revision: int = tr.get("revision", 0) if tr != null else 0
		if tr != null and tr.sent.get(peer_id, -1) == revision:
			# A tip can arrive before the caster. Bind it once, without replaying the start.
			if tr.has("hidden_beam_peers") and tr.hidden_beam_peers.has(peer_id) and known.has(e.fx.src):
				var source = _units_by_id.get(e.fx.src)
				if is_instance_valid(source) and Game.can_see(team, source):
					seen_fx.append({"k": "beam_source", "eid": tr.eid, "src": e.fx.src})
					tr.hidden_beam_peers.erase(peer_id)
			continue
		if e.has("visible_target"):
			var target = e.visible_target
			if is_instance_valid(target) and target.alive:
				if team < 0 or target.team == team or Game.can_see(team, target):
					seen_fx.append(_visible_sources(e.fx, team))
			elif team < 0 or e.get("target_team", -1) == team or _point_seen(team, Vector3(e.x, 0.0, e.z)):
				# Gone may arrive first. Render at the authorized event position.
				var ground_fx: Dictionary = e.fx.duplicate()
				ground_fx["t"] = 0
				ground_fx["tt"] = e.get("target_team", -1)
				seen_fx.append(_visible_sources(ground_fx, team))
			continue
		var cast: Dictionary = e.fx
		if team >= 0 and cast.get("e") == "bond":
			var public_bond := cast.duplicate()
			for key in ["u", "s", "t"]:
				var participant = e.bond_units[key]
				if not is_instance_valid(participant) or not Game.can_see(team, participant):
					public_bond[key] = 0
			# A bond's position belongs to its target, or to its actor when untargeted.
			var anchor_key: String = e.bond_anchor
			if public_bond[anchor_key] == 0 or (e.bond_units[anchor_key].team != team and not _point_seen(team, Vector3(e.x, 0, e.z))):
				public_bond.erase("x")
				public_bond.erase("z")
			seen_fx.append(public_bond)
			continue
		if cast.get("k") == "tangle":
			if known.has(cast.src) and known.has(cast.dst):
				seen_fx.append(cast)
				if tr != null:
					tr.sent[peer_id] = revision
			continue
		var style: String = cast.get("st", "")
		var leap := style in ["bivouac:E", "summit:E"]
		if team >= 0 and team != e.team and cast.get("e") == "cast" and cast.has("px") and (leap or style == "summit:Q"):
			var land := Vector3(float(cast.px), 0.0, float(cast.pz))
			if not leap:
				var origin := Vector3(e.x, 0.0, e.z)
				land = origin + (land - origin).limit_length(cast.rng)
			if not _point_seen(team, land):
				continue
		var u = e.get("unit")
		if team >= 0 and team != e.team and GeyserFx.is_ground_event(cast):
			if GeyserFx.is_crackline(cast):
				seen_fx.append_array(GeyserFx.visible_lines(cast, team, u))
				continue
			if not _point_seen(team, Vector3(e.x, 0.0, e.z)):
				continue
			# Only the warning survives a hidden or dead caster. Never send
			# the historical start just because the caster is visible now.
			var warning := cast.duplicate()
			if not is_instance_valid(u) or not u.alive or not Game.can_see(team, u):
				for key in ["u", "s", "t", "sx", "sz"]:
					warning.erase(key)
			elif cast.has("sx") and not _point_seen(team, Vector3(cast.sx, 0.0, cast.sz)):
				warning.erase("sx")
				warning.erase("sz")
			seen_fx.append(warning)
			continue
		var visible: bool
		if e.has("cast_teams"):
			visible = team < 0 or (e.cast_teams & (1 << team)) != 0
		elif FxDirector.needs_unit_sight(cast.get("e", ""), u):
			visible = Game.can_see(team, u)
		else:
			visible = team < 0 or e.get("all", false) or e.team == team or _effect_seen(team, e)
		if cast.has("witnesses"):
			var jump := FxDirector.jump_for(cast, team, visible)
			if not jump.is_empty():
				seen_fx.append(jump)
			continue
		if visible:
			var payload := cast
			if team >= 0 and team != e.team and cast.get("e") == "cast" and cast.get("ak") == "blink" and cast.has("land_x"):
				if not _point_seen(team, Vector3(cast.land_x, 0.0, cast.land_z)):
					payload = cast.duplicate()
					for key in ["px", "pz", "land_x", "land_z"]:
						payload.erase(key)
			if team >= 0 and cast.get("pe") == "prefire" and cast.has("t"):
				var victim = _units_by_id.get(cast.t)
				if not is_instance_valid(victim) or not Game.can_see(team, victim):
					payload = payload.duplicate()
					payload.erase("t")
			if team >= 0 and team != e.team and cast.get("k") == "dstrike" and not _point_seen(team, Vector3(cast.ox, 0.0, cast.oz)):
				payload = cast.duplicate()
				payload.ox = cast.x
				payload.oz = cast.z
				payload.src = 0
			if team >= 0 and style in ["drone_druid:E1", "drone_druid:E2", "drone_druid:E3"] and cast.has("t"):
				var prey = _units_by_id.get(cast.t)
				if not is_instance_valid(prey) or not Game.can_see(team, prey):
					payload = payload.duplicate()
					payload.erase("t")
			if team >= 0 and cast.has("fol"):
				var target = _units_by_id.get(cast.fol)
				if not is_instance_valid(target) or not Game.can_see(team, target):
					payload = payload.duplicate()
					payload.erase("fol")
			if tr != null:
				if cast.get("k") == "dstrike" and tr.sent.has(peer_id):
					payload = payload.duplicate()
					payload["retime"] = true
				tr.sent[peer_id] = revision
			if not e.has("cast_teams"):
				payload = _visible_sources(payload, team)
			if tr != null and tr.has("hidden_beam_peers") and payload.src == 0:
				tr.hidden_beam_peers[peer_id] = true
			seen_fx.append(payload)
		elif cast.get("e") == "cast" and leap:
			# A visible destination gets only the marker when the caster is hidden.
			seen_fx.append({"k": "bound_marker" if style == "summit:E" else "bounce_marker", "x": cast.px, "z": cast.pz,
				"team": cast.tm, "air": cast.dur, "r": cast.r})
	return seen_fx


## True if `team` sees where effect `e` happens or the unit behind it. Kept on
## `e`, which lasts one tick, under the team's number for its other players.
func _effect_seen(team: int, e: Dictionary) -> bool:
	if e.has(team):
		return e[team]
	var u = e.get("unit")
	e[team] = _point_seen(team, Vector3(e.x, 0.0, e.z)) \
		or (e.fx.get("k") == "dome" and _dome_seen(team, Vector3(e.x, 0.0, e.z), e.fx.r)) \
		or (e.has("x2") and _point_seen(team, Vector3(e.x2, 0.0, e.z2))) \
		or (u != null and is_instance_valid(u) and Game.can_see(team, u))
	return e[team]


## Sends `peer_id` the keys of its private state that changed since the last
## send, or all of it every PRIVATE_FULL_EVERY sends (marked "_whole").
func _send_private(peer_id: int, p: Dictionary, champ) -> void:
	var team: int = champ.team
	var state := _private_state(champ, _tick_sight_caps(-1 if Game.is_eliminated(team) else team), _tick_team_kit_state(team))
	state["charge_ack"] = p.get("charge_ack", 0)
	if state.has("druid_brood"):
		state["druid_shift_ack"] = p.get("druid_shift_ack", 0)
	var out := _private_changes(p, state)
	if _private_needs_reliable(out):
		# Transport only. A large delta still merges by key, never as a whole.
		_private_full.rpc_id(peer_id, out)
	else:
		_private.rpc_id(peer_id, out)
	_tally("private", out)


## The keys of `state` that `p` has to be sent, and remembers `state` as sent.
static func _private_changes(p: Dictionary, state: Dictionary) -> Dictionary:
	var sends: int = p.get("private_sends", 0)
	p.private_sends = sends + 1
	var last: Dictionary = p.get("private_last", {})
	var changed := {}
	for k in state:
		var v = state[k]
		var old = last.get(k)
		if typeof(old) != typeof(v) or old != v or (old == null and not last.has(k)):
			changed[k] = true
	var out := {}
	# A delta cannot remove an optional key. Close the last recast with a
	# reliable whole state, without sending empty windows on ordinary ticks.
	var closed := last.has("recasts") and not state.has("recasts")
	if closed or last.is_empty() or not p.has("private_changed") or sends % PRIVATE_FULL_EVERY == 0:
		out = state.duplicate()
		out["_whole"] = true
	else:
		# Keys that changed in the last two sends go out again, so one lost
		# packet can't leave the client with a stale value until a whole one.
		var before: Dictionary = p.private_changed
		for k in state:
			if changed.has(k) or before.has(k):
				out[k] = state[k]
	# The first send has nothing before it, so the second goes out whole too.
	if not last.is_empty():
		p.private_changed = changed
	p.private_last = state
	out["_seq"] = sends
	return out


## Allow for RPC framing even before the node path is cached. Encoding the
## path, method and argument as Variants overestimates the compact RPC header.
const PRIVATE_MTU := 1392


func _private_needs_reliable(out: Dictionary) -> bool:
	return out.has("_whole") or var_to_bytes([get_path(), &"_private", out]).size() > PRIVATE_MTU


## A snapshot row rounded to what the wire carries:
## [id, x, z, facing, hp, max_hp, flags, shield, level, mana, flags2, appearance]. Health and
## shield are whole points, rounded up so a living unit never shows 0. Mana
## is the share of a champion's mana left, in 1/255ths (0 for other units).
static func _quantize_row(id: int, u) -> Array:
	if (u is Minion or not (u is Champion or u is Pet)) and StatusFx.is_plain(u):
		var m := u as Unit
		var at := m.global_position
		return [id, roundi(at.x * POS_SCALE), roundi(at.z * POS_SCALE),
			roundi(wrapf(m.rotation.y, -PI, PI) * ANGLE_SCALE), _points(m.hp), maxi(1, roundi(m.max_hp)),
			FLAG_ALIVE | (FLAG_TARGETABLE if m.targetable else 0) | (FLAG_WINDING_UP if m.is_winding_up() else 0) | (0 if u is Minion else _mode_flag(m)),
			_points(m.shield), 0, 0, StatusFx.TELEPORT_PARITY_BIT if m.teleport_parity else 0, 0]
	return _full_row(id, u)


## The row for any unit, asking about every status it could have.
static func _full_row(id: int, u) -> Array:
	return [id, roundi(u.global_position.x * POS_SCALE), roundi(u.global_position.z * POS_SCALE),
		roundi(wrapf(u.rotation.y, -PI, PI) * ANGLE_SCALE), _points(u.hp), maxi(1, roundi(u.max_hp)), _flags_of(u),
		_points(u.shield), u.level if u.is_champion else 0, _mana_byte(u), StatusFx.extra_flags2(u), _appearance_byte(u)]


## Health or shield as whole points for the wire (rounded up, 0..65535).
static func _points(v: float) -> int:
	return clampi(ceili(v - 0.001), 0, 65535)


static func _shows_stacks(u: Champion) -> bool:
	return FxCatalog.champion_id(u) in ["accretor", "kessler", "quasar"]


static func _appearance_byte(u) -> int:
	if u is Champion:
		if u.jump_time > 0.0 and u.jump_origin != Champion.JumpOrigin.LEGACY:
			return u.jump_origin
		if VelaKit.owns(u):
			return int(u.vela_sail_ready) | (int(VelaKit.solar_on(u)) << 1)
		if RocheKit.owns(u):
			return clampi(roundi(u.roche_bank), 0, 255)
		if _shows_stacks(u):
			return clampi(u.passive_stacks, 0, 255)
	return 0


static func _mana_byte(u) -> int:
	if not u.is_champion or u.max_mana <= 0.0:
		return 0
	return clampi(roundi(u.mana / u.max_mana * 255.0), 0, 255)


## Include fields that differ from either retained snapshot in one pass.
static func _changed_mask(row: Array, last: Array, last2: Array = []) -> int:
	var mask := 0
	var two := not last2.is_empty()
	for i in range(1, ROW_SIZE):
		if row[i] != last[i] or (two and row[i] != last2[i]):
			mask |= 1 << (i - 1)
	return mask


## Bytes for one row: the id (u16 below 32768, otherwise two u16 with the
## top bit set on the first), u16 mask, then the masked fields: x and z as
## s16 (1/32 m), facing s16 (1/10000 rad), hp and max_hp u16, flags u32,
## shield u16, level u8, mana u8 (share of max in 1/255ths), flags2 u32, appearance u8.
static func _pack_row(row: Array, mask: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(29)
	var id: int = row[0]
	var at := 0
	if id < 0x8000:
		b.encode_u16(0, id); at = 2
	else:
		b.encode_u16(0, 0x8000 | ((id >> 16) & 0x7FFF))
		b.encode_u16(2, id & 0xFFFF); at = 4
	b.encode_u16(at, mask); at += 2
	if mask & 1:
		b.encode_s16(at, clampi(row[1], -32768, 32767)); at += 2
	if mask & 2:
		b.encode_s16(at, clampi(row[2], -32768, 32767)); at += 2
	if mask & 4:
		b.encode_s16(at, row[3]); at += 2
	if mask & 8:
		b.encode_u16(at, clampi(row[4], 0, 65535)); at += 2
	if mask & 16:
		b.encode_u16(at, clampi(row[5], 0, 65535)); at += 2
	if mask & 32:
		b.encode_u32(at, row[6]); at += 4
	if mask & 64:
		b.encode_u16(at, clampi(row[7], 0, 65535)); at += 2
	if mask & 128:
		b.encode_u8(at, row[8]); at += 1
	if mask & 256:
		b.encode_u8(at, row[9]); at += 1
	if mask & 512:
		b.encode_u32(at, row[10]); at += 4
	if mask & 1024:
		b.encode_u8(at, row[11]); at += 1
	b.resize(at)
	return b


func _dome_seen(team: int, center: Vector3, radius: float) -> bool:
	for source in Game.vision.sight_sources(team):
		var offset := Vector2(source.global_position.x - center.x, source.global_position.z - center.z)
		if offset.length() <= radius:
			return true
		if offset.length() > radius + source.effective_sight():
			continue
		# Test just outside the boundary so an Oasis cannot conceal its own rim.
		var edge := Vector2(center.x, center.z) + offset.normalized() * (radius + 0.001)
		if Game.vision.point_seen(team, edge):
			return true
	return false


## True if `team` sees any part of a pad or impact circle, not just its center.
func _launchpad_zone_seen(team: int, zone) -> bool:
	return Game.vision == null or _dome_seen(team, zone.global_position, zone.radius)


## True if `team` sees the ground point `pos`, with the same terrain, cloud
## and true sight rules as units (Vision.point_seen), so effect events
## behind a wall or inside a cloud stay hidden.
func _point_seen(team: int, pos: Vector3) -> bool:
	if Game.vision == null:
		return true
	return Game.vision.point_seen(team, Vector2(pos.x, pos.z))


## What a client needs to build a unit the first time it sees it.
func _describe(u) -> Dictionary:
	var d := {"id": u.get_meta("net_id"), "team": u.team, "name": u.unit_name, "kind": "unit",
		"x": u.global_position.x, "z": u.global_position.z}
	if u is Champion:
		d.kind = "champion"
		d.data = u.data.resource_path if u.data != null else ""
		d.spawn = Vector2(u.spawn_point.x, u.spawn_point.z)
		# Seconds of recall left (-1: none), so a champion that comes into
		# sight mid-recall shows how far it has charged.
		d.rl = u.recall_left
		# The player's name over its head ("" for a bot).
		d.ign = u.player_name
	elif u is Decoy:
		# Mirage's decoys look like the Voyager they copy.
		d.kind = "decoy"
		d.data = u.data.resource_path if u.data != null else ""
		d.max_hp = u.max_hp
		d.lv = u._level
		d.label = u._name
		d.mana_share = u.mana_share
		d.badges = u.bond_badges
	elif u is GeminiTwin:
		d.kind = "twin"
		d.owner = _id_of(u.pilot)
		d.max_hp = u.max_hp
		d.sight = u.sight_radius
	elif u is Pet:
		d.kind = "pet"
		d.owner = _id_of(u.owner_champ)
		d.data = u.owner_champ.data.resource_path if u.owner_champ != null and is_instance_valid(u.owner_champ) else ""
	elif u is SiegeWalker:
		d.kind = "siege_walker"
		d.max_hp = u.max_hp
	elif u is SupplyPod:
		d.kind = "supply_pod"
		d.life = u.life
		d.max_hp = u.max_hp
	elif u is AlliedHauler:
		d.kind = "allied_hauler"
		d.max_hp = u.max_hp
	elif u is Minion:
		d.kind = "minion"
		d.minion = u.kind
		# Optional key: older clients ignore it, and a missing one reads as 0.
		if u.look > 0:
			d.look = u.look
		if is_instance_valid(u.druid_spawn_owner):
			d.druid_owner = _id_of(u.druid_spawn_owner)
	elif u is FountainTurret:
		d.kind = "fountain_turret"
	elif u is Tower:
		d.kind = "tower"
		d.tier = u.tier
		if u.is_recaptured:
			# Brought back at a ruin: not counted in the top bar's tower pips.
			d.recaptured = true
	elif u is CoreStructure:
		d.kind = "core"
	elif u is SalvageDrone:
		d.kind = "drone"
		if u.is_last:
			d.last = true
	elif u is Monster:
		d.kind = "monster"
		d.radius = u.radius
		d.max_hp = u.max_hp
		d.model = u.model_id()
		d.lead = u.is_lead()
	elif u is LaneGate:
		d.kind = "gate"
		d.max_hp = u.max_hp
		# Its facing places the pylons (LaneGate.walk_circles). Optional key:
		# older clients ignore it, and a missing one reads as 0.
		d.rot = u.rotation.y
	elif u is ScanProbe:
		d.kind = "probe"
		d.life = u.life
		d.max_life = u.max_life
		d.scan = u.scan_radius
	elif u is KitProp:
		# A breakable thing from abilities/kits/: its kit builds it.
		d.kind = "kit_prop"
		d.kit = u.kit_id
		d.prop = u.kind
		d.life = u.life
		d.max_life = u.max_life
		d.sight = u.sight_radius
		d.max_hp = u.max_hp
		d.info = u.info
	elif u is MooringBuoy:
		# Lagrange's Mooring: seen by both teams, a target for Transfer Orbit.
		d.kind = "mooring"
		d.life = u.life
		d.max_life = u.max_life
		d.sight = u.sight_radius
		d.max_hp = u.max_hp
	elif u is TrussBuild:
		# Truss's Arc Turret or Keystone pylon: attackable, seen like any unit.
		d.kind = "truss"
		d.role = u.role
		d.max_hp = u.max_hp
		d.life = u.life if u.life < INF else -1.0
		d.fr = u.ability.field_radius if u.ability != null else 0.0
		d.sight = u.sight_radius
	elif u is TripwireMine:
		# Truss's mine: hidden from enemies like a ward (the snapshot only
		# carries units the receiving team can see).
		d.kind = "mine"
		d.life = u.life
		d.max_life = u.max_life
		d.tr = u.ability.trigger_radius if u.ability != null else 1.2
	elif u is ShelterDome:
		d.kind = "shelter"
		d.max_hp = u.max_hp
		d.radius = u.shelter_radius
		d.life = u.remaining
	elif u is SignalBeacon:
		# A planted Signal Cell: its mast, and its team's 16 m fog reveal.
		d.kind = "beacon"
		d.life = u.life
		d.sight = u.sight_radius
		d.max_hp = u.max_hp
	elif u is NullBuoy:
		d.kind = "null_buoy"
		d.sight = u.sight_radius
		d.max_hp = u.max_hp
	elif u is Ward:
		d.kind = "ward"
		d.life = u.life
		d.max_life = u.max_life
		d.sight = u.sight_radius
	elif u is Afterimage:
		# Redshift's Lag: a decoy with its owner's look (and name).
		d.kind = "afterimage"
		d.lv = u._level
		d.label = u._name
		d.mana_share = u.mana_share
		d.data = u._data.resource_path if u._data != null else ""
		d.life = u.life
	else:
		d.radius = u.radius
		d.max_hp = u.max_hp
	# The skin a Voyager, a copy of one, or a ward wears. Left out for the default look.
	var skin := VoyagerSkins.worn(u)
	if skin != "":
		d.skin = skin
	return d


## FLAG_UNIT_MODE if `u` is in the one special state its kind has, or 0.
static func _mode_flag(u) -> int:
	var on := false
	if u is Monster:
		on = (u.model_id() == "prism_koi" and Game.match_time < u.koi_flee_until) \
			or (u is RelayBeast and u.enraged) or (u is SalvageDrone and u.is_last)
	elif u is Tower:
		on = u.overload_time > 0.0
	elif u is Champion:
		on = u.second_wind_active
	elif u is ScanProbe:
		on = u.sight_radius > 0.0
	return FLAG_UNIT_MODE if on else 0


static func _flags_of(u) -> int:
	var f := _mode_flag(u)
	if u.alive:
		f |= FLAG_ALIVE
	if u.targetable:
		f |= FLAG_TARGETABLE
	if u.is_winding_up():
		f |= FLAG_WINDING_UP
	if u.is_stunned() or u.knocked:
		f |= FLAG_STUNNED
	if u.is_slowed():
		f |= FLAG_SLOWED
	if u.is_silenced():
		f |= FLAG_SILENCED
	if u.blind_time > 0.0:
		f |= FLAG_BLINDED
	if u.in_stasis():
		f |= FLAG_STASIS
	f |= StatusFx.extra_flags(u)
	if u.is_champion:
		if u.is_recalling():
			f |= FLAG_RECALLING
		if u.dashing:
			f |= FLAG_DASHING
	return f


static func _item_ids(c) -> Array:
	var items := []
	if c.inventory != null:
		for slot in Inventory.ITEM_SLOTS + 1:
			var it = c.inventory.get_slot(slot)
			items.append(it.id if it != null else "")
	return items


func _wave_collision_teams(c) -> int:
	var mask := 0
	if not c.alive or c.stealthed:
		return mask
	# Report only teams with a visible minion near our collision grid cells.
	for u in Game.visible_enemies_near(c.team, c.global_position, 2.0 * Minion.SPREAD_CELL):
		if u is Minion and u.alive and Game.is_team(u.team) and c.can_bump_enemy_wave(u.team):
			mask |= 1 << u.team
	return mask


func _tick_team_kit_state(team: int) -> Dictionary:
	if not _private_by_team.has(team):
		_private_by_team[team] = _team_kit_state(team)
	return _private_by_team[team]


# Only team-filtered data belongs here. Viewer-dependent fields such as
# Zerus must still be computed separately for each recipient.
func _team_kit_state(team: int) -> Dictionary:
	# Eliminated players watch the full map, but economy and orders
	# still belong to their original team.
	var view := -1 if Game.is_eliminated(team) else team
	return {
		"sharkbite": _sharkbite_state(view), "coupler": _coupler_state(view),
		"orbit_windups": _orbit_windups(view), "geyser": _geyser_state(view), "hawser": _hawser_state(view),
		"breach_surges": _breach_surges(view),
		"reactor_effects": _reactor_effects(view),
		"cells": Game.pool.cell_counts(team) if Game.pool != null else [],
		"teleports": _teleport_spots(team),
		"objectives": ObjectiveTimers.known(team), "jammers": _jammer_states(view),
		"reactor": Game.reactor().state_dict() if Game.reactor() != null else {},
		"walkers": Game.team_systems.walker_markers() if Game.team_systems != null else [],
		"kits": _kits_state(team),
	}


## Other recasts have their own counters, targets or form state.
static func own_recast(c: Champion, key: String) -> bool:
	if c.kit != null or c.sapper != null or c.flyby != null or c.gemini != null:
		return false
	return not ((key == "Q" and (PayloadKit.owns(c) or c.shark != null)) \
		or (key == "W" and c.hawser != null) or (key in ["W", "R"] and StowawayKit.owns(c)))


## Only the owning player sees their own gold, mana, cooldowns, skill points
## and quest progress.
func _private_state(c, caps: Variant = null, shared: Dictionary = {}) -> Dictionary:
	if shared.is_empty():
		shared = _team_kit_state(c.team)
	var view: int = -1 if Game.is_eliminated(c.team) else c.team
	var inv: Inventory = c.inventory
	var burst := {}
	for key in c._burst_until:
		if c.is_burst_recast(key):
			burst[key] = [c.burst_window_left(key), c.burst_gap_left(key)]
	var state := {
		"burst": burst, "stealthed": c.stealthed, "collision_teams": _wave_collision_teams(c),
		"gold": c.gold, "level": c.level, "xp": c.xp, "mana": c.mana, "max_mana": c.max_mana,
		"kits": shared.kits, "flyby": _flyby_state(view), "launchpad": _launchpad_state(view), "airlock": _airlock_marks(c.team), "airlock_doors": _airlock_doors(), "gemini": _gemini_state(view), "sapper": _sapper_state(view), "sharkbite": shared.sharkbite, "coupler": shared.coupler, "orbit_windups": shared.orbit_windups, "geyser": shared.geyser, "hawser": shared.hawser, "broods": _brood_state(view), "marks": _mark_state(view), "zerus": _zerus_state(view, c), "inactive_cooldowns": c.inactive_cooldowns.duplicate(),
		"cooldowns": c.cooldowns.duplicate(), "charges": c.charges.duplicate(), "respawn_left": c.respawn_left,
		"recap": c.last_recap if not c.alive else {},
		"recall_left": c.recall_left, "kills": c.kills, "deaths": c.deaths, "assists": c.assists, "cs": c.cs,
		"items": _item_ids(c), "ranks": c.ranks.duplicate(), "skill_points": c.skill_points,
		"talents": c.talent_picks.duplicate(), "stat_points": c.stat_point_picks.duplicate(),
		"forge": [c.forge_picks.duplicate(), c.forge_over.duplicate(), c.forge_bought, c.forge_offer.duplicate(true)], "target": _id_of(c.attack_target),
		"ward_charges": inv.ward_charges if inv != null else 0,
		"active_cooldowns": inv.active_cooldowns.duplicate() if inv != null else {},
		"counts": inv.counts.duplicate() if inv != null else [],
		"pool_paid": inv.pool_paid.duplicate() if inv != null else [],
		"restores": _restores_state(inv),
		"spells": Spells.ids_of(c.spells), "spell_cooldowns": c.spell_cooldowns.duplicate(),
		"quest_gold": inv.quest_gold if inv != null else 0.0,
		"can_undo": inv != null and inv.can_undo(),
		"undo_label": inv.undo_label() if inv != null else "",
		"match_time": Game.match_time,
		"eliminated": Game.eliminated.duplicate(),
		"channel_left": c.channel_left, "channel_time": c.channel_time, "channel_label": c.channel_label,
		"move_speed": c.current_move_speed(),
		"pool_gold": Game.pool.gold[c.team] if Game.pool != null else 0.0,
		"pool_unlocked": Game.pool != null and Game.pool.items_unlocked[c.team],
		# Stored Power and Signal Cells, this team's own only.
		"cells": shared.cells,
		"teleport": _teleport_state(c, shared.teleports),
		"samples": c.samples_collected,
		"breach_surges": shared.breach_surges, "reactor_effects": shared.reactor_effects,
		"module_ready_at": _module_ready_at(c),
		"rush": [c.sample_rush_stacks, snappedf(c.sample_rush_left, 0.1)],
		"chord": c.passive_alternate,
		"crate": c.supply_next,
		"stacks": c.passive_stacks,
		"sleft": snappedf(c.passive_stack_left, 0.1),
		"acount": c.attack_counter,
		"pcd": snappedf(c.passive_cooldown_left, 0.1),
		"beam_left": c.beam_channel_left,
		"orbit_left": c.orbit_windup,
		"objectives": shared.objectives, "jammers": shared.jammers,
		"reactor": shared.reactor,
		"relic": _relic_state(c),
		"buffs": _buff_state(c),
		"walkers": shared.walkers,
		"bonds": Game.synergies.hud_rows(c) if Game.synergies != null else [],
		"sweep_until": Game.vision.reveal_all_until[c.team] if Game.vision is Vision else 0.0,
		"caps": _sight_caps(view) if caps == null else caps,
	}
	state.merge(_status_buff_state(view))

	# Mutable dictionaries must not change the previous private delta baseline.
	state["timed_stats"] = c.timed_stats.duplicate(true)
	if is_instance_valid(c.pet):
		state["pet_respawn"] = snappedf(c.pet.respawn_left, 0.1)
	if StrafeKit.owns(c):
		state["tally"] = c.strafe_tally
		state["gun"] = c.strafe_next_gun
		state["reload"] = c.strafe_reload_until
	if VelaKit.owns(c):
		state["sail"] = c.vela_sail_ready
		state["solar"] = c.vela_solar_stacks
	if RightOfWay.owns(c):
		state["way"] = snappedf(c.way_time, 0.1)
	if RocheKit.owns(c):
		state["tide_bank"] = snappedf(c.roche_bank, 1.0)
	if c.kit != null:
		state["kit_own"] = c.kit.private_state()
		var open := {}
		for k in c._recast_until:
			if c._recast_until[k] > Game.match_time:
				open[k] = c._recast_until[k]
		state["kit_recasts"] = open
	if c.sapper != null and not c.is_borrower():
		state["sapper_recasts"] = [c._recast_until.get("Q", 0.0), c._recast_until.get("E", 0.0)]
	if c.flyby != null:
		state["flyby_recast"] = c.flyby.second_until
	for key in c._recast_until:
		if c.alive and c._recast_until[key] > Game.match_time and own_recast(c, key):
			if not state.has("recasts"):
				state["recasts"] = {}
			state.recasts[key] = c._recast_until[key]
	if PayloadKit.owns(c):
		# Laser Designator pips: attacks toward the next paint.
		state["paint_n"] = c.attack_counter
		# Paint's recast window and spots left, so the client lets Q recast.
		state["paint_rc"] = c._recast_until.get("Q", 0.0)
		state["paint_left"] = c.payload_paint_left
	if TorqueKit.owns(c):
		state["spin"] = roundi(c.spin)
	if KlaxonKit.owns(c) or c.kit is WiretapKit:
		state["alert_time"] = c.alert_time
	if DrogueKit.owns(c):
		state["orbit_ready"] = DrogueKit.orbit_ready(c)
		state["blackout"] = c.drogue_blackout and Game.match_time <= c.drogue_blackout_until
	if StowawayKit.owns(c):
		# Stow's recast window (hop or leave), the Free Ride crit, and
		# Breakout's mark (shown to her alone online) and its recast window.
		state["stow_rc"] = c._recast_until.get("W", 0.0)
		state["stow_crit"] = c.stow_crit_until
		var mt = StowawayKit.mark_target(c)
		state["bo_t"] = _id_of(mt) if mt != null else -1
		state["bo_rc"] = c._recast_until.get("R", 0.0) if mt != null and c.stow_bursts_left > 0 else 0.0
	if not c.data.brood_variants.is_empty():
		state["druid_brood"] = c.druid_brood
		state["druid_q_cooldowns"] = c.druid_q_cooldowns.duplicate()
	return state


static func _torque_spins() -> Dictionary:
	var spins := {}
	for u in Game.voyagers:
		if TorqueKit.owns(u) and u.has_meta("net_id"):
			spins[u.get_meta("net_id")] = [roundi(u.spin), TorqueKit.cap(u)]
	return spins


static func _jammer_states(viewer: int) -> Array:
	var rows := []
	for j in Game.jammers:
		if viewer == -1 or viewer == j.team or j.active or j.captured or j.enemy_unlocked:
			rows.append(j.snapshot())
	return rows


## Send the active Module deadline only to its owner. Modules
## without cooldowns can store other kinds of state under their IDs.
static func _module_ready_at(c: Champion) -> float:
	var m := ReactorPage.module_of(c)
	if m == null or m.cooldown <= 0.0:
		return 0.0
	return float(ReactorPage.state(c).get(m.id, 0.0))


## Full replacement per team (or every team for watchers). Copy mutable
## stacks and aura deadlines so later ticks cannot change a delta baseline.
static func _reactor_effects(team: int) -> Dictionary:
	var rows := {}
	for u in Game.voyagers:
		if not u.has_meta("net_id") or (team >= 0 and u.team != team):
			continue
		var stats: Dictionary = ReactorPage.state(u).get("stats", {})
		var timed := {}
		for key in ReactorPage.TIMED_KEYS:
			if u.timed_stats.has(key):
				timed[key] = u.timed_stats[key].duplicate(true)
		if not stats.is_empty() or not timed.is_empty():
			rows[u.get_meta("net_id")] = {"stats": stats.duplicate(), "timed": timed}
	return rows


## Expiry times change only on a cast or expiry, so private deltas stay small.
static func _breach_surges(team: int) -> Dictionary:
	var result := {}
	for u in Game.voyagers:
		if not u.breach_surge_ends.is_empty() and u.has_meta("net_id"):
			if team < 0 or u.team == team or (u.alive and Game.can_see(team, u)):
				result[u.get_meta("net_id")] = u.breach_surge_ends.duplicate()
	return result


## Only snapshot sends share this dictionary. A team with no caps also counts
## as scanned. Clearing the outer cache preserves previous private-state deltas.
func _tick_sight_caps(team: int) -> Dictionary:
	if not _caps_by_team.has(team):
		_caps_by_team[team] = _sight_caps(team)
	return _caps_by_team[team]


## Sight caps on the team's units (net id -> meters), so the client draws
## their fog as tight as the server's (Hush, Wane): the snapshot flag alone
## only says a cap is on.
static func _sight_caps(team: int) -> Dictionary:
	var out := {}
	for u in Game.units:
		if is_instance_valid(u) and (team < 0 or u.team == team) and u.sight_cap_time > 0.0 and u.has_meta("net_id"):
			out[u.get_meta("net_id")] = snappedf(u.effective_sight(), 0.1)
	return out


## The champion's relic for the HUD: id, tier, when the active is ready,
## the pick window, and the loadout (relic ids).
static func _relic_state(c) -> Dictionary:
	var loadout := []
	for r in c.relic_loadout:
		loadout.append(r.id)
	return {"id": c.relic.id if c.relic != null else "", "tier": c.relic_tier,
		"ready": c.relic_ready_at, "pending": c.relic_choice_pending,
		"until": c.relic_choice_until, "loadout": loadout}


## The Ordnance strip state for c's HUD, trimmed for the wire: the pool total
## already rides in "pool_gold", and lockout goes in whole seconds, so this
## key only changes when the strip itself does. (Sending the pool here made the
## key change on every gold tick and pushed delta packets past the MTU.)
static func _buff_state(c) -> Dictionary:
	if Game.team_systems == null or Game.pool == null:
		return {}
	var st: Dictionary = Game.team_systems.calldown_state(c)
	st.erase("pool")
	if st.has("lockout"):
		st["lockout"] = ceili(st.lockout)
	return st


## What the client needs for T (5v5): why it can't base-teleport now ("" if
## it can) and the destinations it would pick from (_teleport_spots).
func _teleport_state(c, dests: Array) -> Dictionary:
	var ts = Game.team_systems
	return {"why": ts.why_cannot_teleport(c) if ts != null else "Base Teleport is unavailable on this map", "dests": dests}


## Where `team` can base-teleport to, as [x, z, label].
static func _teleport_spots(team: int) -> Array:
	var dests := []
	if Game.team_systems != null:
		for d in Game.team_systems.teleport_destinations(team):
			dests.append([d.pos.x, d.pos.z, d.label])
	return dests


## The consumables working on a champion: item id -> seconds left (for the HUD).
static func _restores_state(inv: Inventory) -> Dictionary:
	var out := {}
	if inv != null:
		for r in inv.restores:
			out[r.id] = r.left
	return out


## The units `team` is sent this tick (_build_tick_view): its own, dead or
## alive, and the enemies it sees. Worked out here if the tick has no such list.
func _units_seen_by(team: int) -> Array:
	if _team_view.has(team):
		return _team_view[team]
	return Game.units.filter(func(u) -> bool: return is_instance_valid(u) and Game.can_see(team, u))


func _brood_state(team: int) -> Dictionary:
	if _broods_by_team.has(team):
		return _broods_by_team[team]
	var rows := {}
	for unit in _units_seen_by(team):
		if not is_instance_valid(unit) or not unit.alive:
			continue
		if unit is Champion and unit.data != null and not unit.data.brood_variants.is_empty():
			rows[_id_of(unit)] = [unit.druid_brood]
		elif unit is Minion and (unit.druid_buff_until > Game.match_time or unit.druid_claim_until > Game.match_time or unit.druid_focus_until > Game.match_time \
				or (unit.druid_guard_until > Game.match_time and unit.druid_guard_pct > 0.0)):
			var focus = unit.druid_focus_target
			var owner = unit.druid_claim_owner
			# Additive (older clients read the first five): Brood Shift's guard,
			# and which W/E variant is on (1 Iron Herd, 2 Hornet Sting,
			# 4 Trample) for the buff icons (StatusFx.BroodIcons).
			var bits := (1 if unit.druid_iron_herd else 0) | (2 if unit.druid_hornet_sting else 0) | (4 if unit.druid_trample else 0)
			rows[_id_of(unit)] = [unit.druid_buff_until, unit.druid_claim_until, unit.druid_focus_until, _id_of(focus) if is_instance_valid(focus) and Game.can_see(team, focus) else 0, _id_of(owner) if is_instance_valid(owner) and Game.can_see(team, owner) else 0,
				unit.druid_guard_until if unit.druid_guard_pct > 0.0 else 0.0, bits]
	_broods_by_team[team] = rows
	return rows


## Lasting buffs that have no snapshot flag, per visible Voyager: net id ->
## StatusFx.SX_* bits ("status_buffs": damage cut, bonus resists, lifesteal surge, ice), for their
## status looks. Only active rings on visible units share their reach, never talent picks.
func _status_buff_state(team: int) -> Dictionary:
	if _buffs_by_team.has(team):
		return _buffs_by_team[team]
	var rows := {}
	var reaches := {}
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or (team >= 0 and not Game.can_see(team, u)):
			continue
		var bits := 0
		if u.damage_cut_time > 0.0:
			bits |= StatusFx.SX_FORTIFIED
		if u.resist_bonus_time > 0.0:
			bits |= StatusFx.SX_REINFORCED
		if u is Champion and u.surge_time > 0.0:
			bits |= StatusFx.SX_SURGING
		bits |= _cold_bits(u)
		if bits != 0:
			rows[_id_of(u)] = bits
		if u is Champion:
			if u.flare_time > 0.0 and u.flare_ability != null:
				reaches[_id_of(u)] = u.flare_ability.radius
			elif u.broadcast_time > 0.0 and u.has_meta("broadcast_radius"):
				reaches[_id_of(u)] = u.get_meta("broadcast_radius")
	# A copy that stayed bare in the ice would give itself away.
	for u in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(Decoy.GROUP):
		if u.alive and not u.is_queued_for_deletion() and (team < 0 or Game.can_see(team, u)):
			var bits := _cold_bits(u)
			if bits != 0:
				rows[_id_of(u)] = bits
	_buffs_by_team[team] = {"status_buffs": rows, "status_reach": reaches}
	return _buffs_by_team[team]


## Whether the slow or stun on `u` is ice, as StatusFx.SX_* bits.
static func _cold_bits(u) -> int:
	match StatusBody.cold_of(u):
		StatusBody.Cold.FROZEN:
			return StatusFx.SX_FROZEN
		StatusBody.Cold.CHILLED:
			return StatusFx.SX_CHILLED
	return 0


## Stacking marks on every unit `team` can see (visuals/mark_fx.gd): unit ->
## [[kind, count, full count, match time it ends at or -1, who put it there],
## ...]. The last
## is 0 when `team` can't see them, so a mark never says who is in the fog.
func _mark_state(team: int) -> Dictionary:
	if _marks_by_team.has(team):
		return _marks_by_team[team]
	var out := {}
	for u in _units_seen_by(team):
		if not is_instance_valid(u) or not u.alive or u.is_structure:
			continue
		# Most minions and monsters carry no mark, so skip building their rows.
		if not u.is_champion and u.marks_time <= 0.0 and u.flock_stacks <= 0 and u.shred_time <= 0.0 \
				and u.signal_marks.is_empty() and not u.has_meta("target_overlay") and not u.has_meta(VoyagerKit.MARKS):
			continue
		var rows := MarkFx.rows(u)
		if rows.is_empty():
			continue
		for r in rows:
			var src = r[4]
			# When it ends, not how long is left, so the row stays the same (and
			# isn't sent again) until something happens to the mark.
			r[3] = -1.0 if r[3] >= MarkFx.LASTS else snappedf(Game.match_time + r[3], 0.1)
			r[4] = _id_of(src) if src != null and is_instance_valid(src) and (team < 0 or Game.can_see(team, src)) else 0
		out[_id_of(u)] = rows
	_marks_by_team[team] = out
	return out


## All 32 FLAGS2 bits are allocated. Hawser uses a separate status mask in
## the per-view kit snapshot, alongside its tether endpoints and expiry.
func _sharkbite_state(team: int) -> Dictionary:
	var swimmers := {}
	for c in Game.voyagers:
		if not is_instance_valid(c) or c.shark == null:
			continue
		var hidden := team >= 0 and not Game.can_see(team, c)
		var row := {} if hidden else {"form": c.shark_form, "spent": c.shark.spent_left, "ride": c.shark.ride_left, "full": c.shark.full_left}
		var until: float = c._recast_until.get("Q", 0.0)
		if until > Game.match_time:
			var stuck = c.shark.stuck
			var point: Vector3 = stuck.global_position if is_instance_valid(stuck) and stuck.alive else c.shark.stick_point
			if team < 0 or (Game.can_see(team, stuck) if is_instance_valid(stuck) and stuck.alive else _point_seen(team, point)):
				row["stick"] = point
				row["target"] = _id_of(stuck) if is_instance_valid(stuck) and stuck.alive else 0
			if team < 0 or team == c.team or row.has("stick"):
				row["until"] = until
		# A Sharkbite in fog only sends a javelin the team can see.
		if hidden and not row.has("stick"):
			continue
		swimmers[_id_of(c)] = row
	return swimmers


func _sapper_state(team: int) -> Array:
	var mats := []
	for c in Game.units:
		if c is Champion and c.sapper != null and c.alive and c.sapper.mat_left > 0 and (team < 0 or Game.can_see(team, c)):
			mats.append([_id_of(c), c.rotation.y, c.sapper.mat_left])
	return mats


func _gemini_state(team: int) -> Dictionary:
	var states := {}
	for c in Game.units:
		if not is_instance_valid(c) or not c is Champion or c.gemini == null:
			continue
		if team >= 0 and c.team != team and not Game.can_see(team, c):
			continue
		var twin: GeminiTwin = c.gemini.half
		var twin_id := -1
		if is_instance_valid(twin) and (team < 0 or team == c.team or Game.can_see(team, twin)):
			twin_id = _id_of(twin)
		var until: float = c._recast_until.get("R", 0.0) if twin_id >= 0 else 0.0
		states[_id_of(c)] = [c.gemini.far, twin_id, until]
	return states


func _airlock_marks(team: int) -> Array:
	var ids := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and AirlockKit.marked_for(team, u):
			ids.append(_id_of(u))
	return ids


func _airlock_doors() -> Array:
	var rows := []
	for door in AirlockKit.doors:
		if door.active():
			rows.append(door.describe(_id_of(door.caster)))
	return rows


func _launchpad_state(team: int) -> Dictionary:
	var riders := {}
	for c in Game.units:
		if not c is Champion or not c.alive or not c.pad_locked():
			continue
		if team >= 0 and c.team != team and not Game.can_see(team, c):
			continue
		riders[_id_of(c)] = [is_instance_valid(c.launchpad.countdown) if c.launchpad != null else false, c.pad_flight.get("left", 0.0), c.pad_flight.get("total", 0.0)]
	var zones := {}
	for zone in LaunchpadZone.active:
		if zone.visual_only or zone.is_queued_for_deletion():
			continue
		if team >= 0 and team != zone.team and zone.mode != "countdown" and not _launchpad_zone_seen(team, zone):
			continue
		var info := _launchpad_zone(zone)
		var used_ids := []
		for id in zone.used:
			var u = instance_from_id(id)
			if is_instance_valid(u) and (team < 0 or team == u.team or Game.can_see(team, u)):
				used_ids.append(_id_of(u))
		info.used = used_ids
		zones[info.id] = info
	return {"riders": riders, "zones": zones}


func _launchpad_zone(n: LaunchpadZone) -> Dictionary:
	return {"k": "launchpad", "id": n.get_instance_id(), "mode": n.mode, "team": n.team, "st": n.fx_style,
		"x": n.global_position.x, "z": n.global_position.z, "dir": n.dir, "r": n.radius, "total": n.delay, "left": n.time_left()}


## What `team` may know of the kits in abilities/kits/ (-1: everything): "v"
## each Voyager's public_state, "c" who is carried by whom, "s" who is
## frightened or asleep (seconds left), "z" the zones,
## "p" the props' extra state. Empty parts are left out.
func _kits_state(team: int) -> Dictionary:
	var out := {}
	var kits := {}
	var carried := {}
	var states := {}
	var props := {}
	for u in Game.units:
		if not is_instance_valid(u) or not u.has_meta("net_id"):
			continue
		if not u is Champion and not u is KitProp and u.fright_time <= 0.0 and u.sleep_time <= 0.0:
			continue
		if team >= 0 and u.team != team and not Game.can_see(team, u):
			continue
		if u.fright_time > 0.0 or u.sleep_time > 0.0:
			states[_id_of(u)] = [snappedf(u.fright_time, 0.01), snappedf(u.sleep_time, 0.01)]
		if u is KitProp and not u.info.is_empty():
			props[_id_of(u)] = u.info.duplicate()
		if not u is Champion:
			continue
		if u.carry != null:
			var h = u.carry.host
			carried[_id_of(u)] = u.carry.describe(_id_of, is_instance_valid(h) and (team < 0 or h.team == team or Game.can_see(team, h)))
		if u.kit != null:
			var row: Dictionary = u.kit.public_state(team, _id_of)
			if not row.is_empty():
				kits[_id_of(u)] = row
	var zones := KitZone.rows(team, _id_of)
	if not kits.is_empty():
		out.v = kits
	if not carried.is_empty():
		out.c = carried
	if not states.is_empty():
		out.s = states
	if not zones.is_empty():
		out.z = zones
	if not props.is_empty():
		out.p = props
	return out


func _flyby_state(team: int) -> Array:
	var rows := []
	for c in Game.units:
		if c is Champion and c.flyby != null and c.alive and (team < 0 or Game.can_see(team, c)):
			var u = c.flyby.orbit_target
			var target_id := -1
			if is_instance_valid(u) and (team < 0 or Game.can_see(team, u)):
				target_id = _id_of(u)
			rows.append([_id_of(c), c.flyby.loop_left, c.flyby.assist_left, target_id, c.flyby.kick_dir])
	return rows


func _coupler_state(team: int) -> Array:
	var pairs := []
	for c in Game.voyagers:
		if not is_instance_valid(c) or c.coupler == null or not c.alive:
			continue
		# Chains reveal only visible endpoints. The owner ID carries no location.
		for link in CouplerKit.links_of(c):
			if not CouplerKit.valid_pair(link.a, link.b):
				continue
			if team >= 0 and (not Game.can_see(team, link.a) or not Game.can_see(team, link.b)):
				continue
			pairs.append([_id_of(c), _id_of(link.a), _id_of(link.b), link.left])
	return pairs


func _orbit_windups(team: int) -> Dictionary:
	var winding := {}
	for c in Game.voyagers:
		if is_instance_valid(c) and c.alive and c.orbit_windup > 0.0:
			if team < 0 or c.team == team or Game.can_see(team, c):
				winding[_id_of(c)] = c.orbit_windup
	return winding


## Crackline's warning line reaches clients through the kit's fx events
## (GeyserFx), filtered by vision like any other event, so only the Steam
## Mantle / Blowhole timers ride here.
func _geyser_state(team: int) -> Dictionary:
	var hulls := {}
	for c in Game.voyagers:
		if not is_instance_valid(c) or c.geyser == null or not c.alive:
			continue
		if team < 0 or c.team == team or Game.can_see(team, c):
			hulls[_id_of(c)] = [c.geyser.mantle_left, c.jump_time]
	return {"hulls": hulls}


func _hawser_state(team: int) -> Dictionary:
	var out := {}
	for c in Game.voyagers:
		if not is_instance_valid(c) or c.hawser == null or not c.alive:
			continue
		if team >= 0 and c.team != team and not Game.can_see(team, c):
			continue
		var u: Unit = c.hawser.snagged
		var mask := HawserKit.BELAY_BIT if c.belay_time > 0.0 else 0
		var target := -1
		if c.hawser.snag_in_flight and (team < 0 or c.team == team):
			mask |= HawserKit.FLIGHT_BIT
		if is_instance_valid(u) and (team < 0 or Game.can_see(team, u)):
			mask |= HawserKit.SNAG_BIT
			target = _id_of(u)
		out[_id_of(c)] = [mask, target, c._recast_until.get("W", 0.0) if target >= 0 or team == c.team else 0.0, c.hawser.windup, c.hawser.fling_dir]
	return out


func _zerus_state(team: int, viewer) -> Dictionary:
	var out := {}
	for c in Game.voyagers:
		if not is_instance_valid(c) or c.zerus == null:
			continue
		out[_id_of(c)] = c.zerus.snapshot(c, team, viewer, _id_of, _point_seen)
	return out


static func _props_changed(view: Dictionary, props: Dictionary) -> bool:
	if props.is_empty() or view.get("last_props") == props:
		return false
	view["last_props"] = props
	return true


## 5v5: where the tower ruins are (and whether a tower stands on each), and
## the salvage drop if one is on the ground. Empty on the single lane.
func _props_state() -> Dictionary:
	var ts = Game.team_systems
	if ts == null:
		# No team systems (The Spire): only the Reactor minimap marks.
		return {"reactor_marks": _reactor_marks()}
	var ruins := []
	for r in ts.ruins:
		if is_instance_valid(r):
			ruins.append([r.global_position.x, r.global_position.z, r.flips, r.has_tower(), r.holder])
	var drop := []
	if ts.drop != null and is_instance_valid(ts.drop):
		drop = [ts.drop.global_position.x, ts.drop.global_position.z, ts.drop.time_left]
	var koi := []
	for c in Game.map_info.get("koi", []):
		koi.append([c.owner_team, c.current_until, c.beacon_until, c.death_spot])
	# Repair Nodes: the match time each one lights up (static spots, so the
	# client matches them by order with its own Game.map_info list).
	var repair := []
	for n in Game.map_info.get("repair_nodes", []):
		repair.append(n.ready_at if is_instance_valid(n) else 0.0)
	return {"ruins": ruins, "drop": drop, "koi": koi, "repair": repair, "reactor_marks": _reactor_marks()}


## Reactor Strain Loud Engine: Voyagers enemies see on their minimap only,
## as [x, z, team] rows (each peer gets the other teams' rows).
func _reactor_marks() -> Array:
	var marks := []
	for u in Game.voyagers:
		if is_instance_valid(u) and not u.reactor_page.is_empty() \
				and ReactorPageNodes.minimap_revealed(u, Game.TEAM_RED if u.team != Game.TEAM_RED else Game.TEAM_BLUE):
			marks.append([snappedf(u.global_position.x, 0.1), snappedf(u.global_position.z, 0.1), u.team])
	return marks


## A ping was placed on the server (a player's, or a bot's answer): send it
## to that team's players only, except the one who sent it (they drew it
## when they pinged).
func _on_ping_placed(ping: Dictionary) -> void:
	if not is_server:
		return
	var pos := Vector2(ping.pos.x, ping.pos.z)
	for peer_id in _peers:
		var c = _peers[peer_id].champ
		if peer_id == ping.get("peer", 0) or c == null or not is_instance_valid(c) or c.team != ping.team:
			continue
		_ping.rpc_id(peer_id, ping.type, pos, ping.sender, ping.label, _id_of(ping.get("target")))


## A minimap stroke was drawn on the server: send it to that team's other
## players (the drawer drew it already).
func _on_stroke_placed(stroke: Dictionary) -> void:
	if not is_server:
		return
	for peer_id in _team_peers(stroke.team):
		if peer_id != stroke.get("peer", 0):
			_stroke.rpc_id(peer_id, stroke.points, stroke.sender)


## Peers whose Voyager is on `team`.
func _team_peers(team: int) -> Array:
	var out := []
	for peer_id in _peers:
		var c = _peers[peer_id].champ
		if c != null and is_instance_valid(c) and c.team == team:
			out.append(peer_id)
	return out


## `props` for one peer, plus the field samples only its team can see
## (sent while there are any, and once more when the last one goes).
## `shared` keeps a team's part for its other players this tick.
func _props_for(peer: Dictionary, props: Dictionary, shared := {}) -> Dictionary:
	var champ = peer.champ
	if champ == null or not is_instance_valid(champ):
		return props
	if Game.is_eliminated(champ.team):
		return _props_for_watcher(peer, props)
	if not shared.has(champ.team):
		shared[champ.team] = {"repair": _repair_for(champ.team), "samples": FieldSample.positions_for(champ.team)}
	var mine: Dictionary = shared[champ.team]
	var out := props
	var drop: Array = props.get("drop", [])
	if not drop.is_empty() and not _point_seen(champ.team, Vector3(drop[0], 0, drop[1])):
		out = props.duplicate()
		out["drop"] = []
	if props.has("repair"):
		if out == props:
			out = props.duplicate()
		out["repair"] = mine.repair
	if not props.get("reactor_marks", []).is_empty():
		if out == props:
			out = props.duplicate()
		out["reactor_marks"] = props["reactor_marks"].filter(func(m: Array) -> bool: return int(m[2]) != champ.team)
	var smp: Array = mine.samples
	if smp.is_empty() and not peer.get("had_samples", false):
		return out
	peer["had_samples"] = not smp.is_empty()
	if out == props:
		out = props.duplicate()
	out["samples"] = smp
	return out


## Repair Node relight times as `team` last saw them (fog-honest).
func _repair_for(team: int) -> Array:
	var out := []
	for n in Game.map_info.get("repair_nodes", []):
		out.append(n.known_for(team) if is_instance_valid(n) else 0.0)
	return out


## `props` for a spectator or the recorder: every team's field samples, each
## with its team (sent while there are any, and once more when the last goes).
func _props_for_watcher(sp: Dictionary, props: Dictionary) -> Dictionary:
	var out := props.duplicate()
	if not props.get("repair", []).is_empty():
		var by_team := []
		for team in Game.teams():
			by_team.append(_repair_for(team))
		out["repair_by_team"] = by_team
	var smp := FieldSample.positions_all()
	if not smp.is_empty() or sp.get("had_samples", false):
		sp["had_samples"] = not smp.is_empty()
		out["samples"] = smp
	return out


## A notice only `team`'s players get.
func _notice_team(team: int, text: String, color: Color) -> void:
	for peer_id in _team_peers(team):
		_notice.rpc_id(peer_id, text, color)


## A notice only the player of `champ` gets.
func _notice_champ(champ, text: String, color: Color) -> void:
	for peer_id in _team_peers(champ.team):
		if _peers[peer_id].champ == champ:
			_notice.rpc_id(peer_id, text, color)


func _on_gate_rebuilt(t: int) -> void:
	_notice_all(LaneGate.rebuilt_notice(t), Game.team_color(t))


func _notice_all(text: String, color: Color) -> void:
	for peer_id in _peers:
		if _peers[peer_id].champ != null:
			_notice.rpc_id(peer_id, text, color)
	for peer_id in _watchers():
		if peer_id == RECORDER_ID or _spectators[peer_id].get("welcomed", false):
			_send(peer_id, &"_notice", [text, color])


## Every champion's public score line, for the scoreboard and top bar. Sent
## to everyone, including champions hidden in the fog. Utility spells are
## public (the scoreboard shows them); a spell's cooldown is sent once it has
## been used (seen_spells), as {slot: seconds left}.
func _roster_rows() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.has_meta("net_id"):
			var seen_cd := {}
			for slot in u.seen_spells:
				seen_cd[slot] = u.spell_cooldown(slot)
			out.append([u.get_meta("net_id"), u.team, u.data.resource_path if u.data != null else "",
				u.level, u.kills, u.deaths, u.cs, u.gold, _item_ids(u),
				Vector2(u.spawn_point.x, u.spawn_point.z), Spells.ids_of(u.spells), seen_cd, u.assists, u.bounty,
				u.player_name, u.bond_badges, u.reactor_page, u.get_meta("card", []), u.get_meta("skin", "")])
	return out


## A returning player starts with an empty delta cache but shares the
## team's sightings. Keep only the four private scoreboard fields.
func _roster_for(peer: Dictionary, rows: Array) -> Array:
	var team: int = peer.champ.team
	if Game.is_eliminated(team):
		return rows
	var seen: Dictionary = _roster_seen.get_or_add(team, {})
	var result := []
	for row in rows:
		var unit = _units_by_id.get(row[0])
		var view: Array = row
		if row[1] != team:
			if is_instance_valid(unit) and Game.can_see(team, unit):
				seen[row[0]] = [row[3], row[6], row[7], row[8]]
			else:
				view = row.duplicate()
				var old: Array = seen.get(row[0], [1, 0, 0, []])
				view[3] = old[0]
				view[6] = old[1]
				view[7] = old[2]
				view[8] = old[3]
		# Public countdown only. A client may still be loading when the
		# first roster arrives, so keep it current until the respawn.
		if is_instance_valid(unit) and not unit.alive:
			if is_same(view, row):
				view = row.duplicate()
			view.append(snappedf(unit.respawn_left, 0.1))
		result.append(view)
	return result


## What `peer` needs of `rows` (_roster_rows) given what it was sent before:
## {"full": rows it has never had, "diff": [[net id, field, value, field,
## value...]...] for rows where only some fields changed}, or {} when nothing
## changed. The roster is reliable, so each change goes out once; the client
## merges it into its copy (_roster). Mostly gold and cs change, so this is a
## few bytes a second instead of every row with its file paths.
static func _roster_delta(peer: Dictionary, rows: Array) -> Dictionary:
	var last: Dictionary = peer.get("roster_last", {})
	var full := []
	var diff := []
	for r in rows:
		var old = last.get(r[0])
		if old == null or old.size() != r.size():
			full.append(r)
		else:
			var d := [r[0]]
			for i in range(1, r.size()):
				if typeof(old[i]) != typeof(r[i]) or old[i] != r[i]:
					d.append(i)
					d.append(r[i])
			if d.size() > 1:
				diff.append(d)
		last[r[0]] = r
	peer["roster_last"] = last
	if full.is_empty() and diff.is_empty():
		return {}
	return {"full": full, "diff": diff}


## Client: merges a roster message (_roster_delta) into `rows` and returns
## the result, keeping the order rows first arrived in.
static func merge_roster(rows: Array, msg: Dictionary) -> Array:
	var out := rows.duplicate()
	var at := {}
	for i in out.size():
		at[out[i][0]] = i
	for r in msg.get("full", []):
		if at.has(r[0]):
			out[at[r[0]]] = r
		else:
			at[r[0]] = out.size()
			out.append(r)
	for d in msg.get("diff", []):
		if not at.has(d[0]):
			continue
		var r: Array = out[at[d[0]]].duplicate()
		for k in range(1, d.size() - 1, 2):
			if d[k] >= 1 and d[k] < r.size():
				r[d[k]] = d[k + 1]
		out[at[d[0]]] = r
	return out


## The client has no TeamSystems. Forward its cues alongside the gate events.
func _connect_objective_sounds(ts: TeamSystems) -> void:
	ts.drones_spawned.connect(func(_n): _on_game_fx("drones_spawn", null, Vector3.ZERO, {}))
	ts.drones_taken.connect(func(t, _n): _on_game_fx("salvage_pickup", null, Vector3.ZERO, {"team": t}))
	ts.pool_items_unlocked.connect(func(t): _on_game_fx("pool_unlock", null, Vector3.ZERO, {"team": t}))


## Casts, hits, buffs and passives clients draw effects for (visuals/fx_director.gd).
## Capture only the cast audience before a hit can reduce its viewers' sight.
func _cast_audience(caster: Champion) -> int:
	var mask := 0
	for team in Game.team_count:
		if Game.can_see(team, caster):
			mask |= 1 << team
	return mask


func _on_game_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if is_server and world != null and kind in ["drones_spawn", "salvage_pickup", "pool_unlock", "relay_gate_spawn", "relay_gate_taken"]:
		var owner := int(info.get("team", -1))
		_new_fx_events.append({"e": kind, "team": owner, "x": pos.x, "z": pos.z,
			"sound_teams": (1 << owner) if kind == "pool_unlock" else -1})
		return
	if is_server and world != null and kind == "hit" and current_map() == MatchSetup.MAP_DELTA and (unit is Tower or unit is LaneGate or unit is CoreStructure):
		var source = info.get("source")
		if is_instance_valid(source) and Game.is_team(source.team) and source.team != unit.team and unit.team < _structure_damage.size() and unit.team >= 0:
			var totals: Dictionary = _structure_damage[unit.team]
			totals[source.team] = totals.get(source.team, 0.0) + info.get("amount", 0.0)
	if is_server and world != null and CombatText.FX_KINDS.has(kind):
		_queue_combat_text(kind, unit, pos, info)
	if is_server and world != null and is_instance_valid(unit):
		if kind in FxDirector.PERSONAL_SOUNDS or kind in ["ward_place", "hit_champion"]:
			_queue_sound(kind, unit, pos)
		elif kind == "hit" and not unit is Monster and not unit.is_ward:
			# CampFx already sounds monster hits from their synced health.
			var source = info.get("source")
			var quiet: bool = is_instance_valid(source) and not Audio.sounds_like_voyager(source)
			if Audio.sounds_like_voyager(unit):
				_queue_sound("hit_champion", unit, pos)
				if info.get("shield_broke", false):
					_queue_sound("shield_break", unit, pos)
			elif unit.is_structure:
				_queue_sound("hit_structure", unit, pos)
			else:
				_queue_sound("hit", unit, pos, quiet)
	if is_server and world != null and (kind in FxCatalog.CALLDOWNS or kind in FxDirector.KINDS or kind in FxDirector.NET_KINDS \
			or (kind in FxDirector.SOUND_KINDS and unit != null and is_instance_valid(unit) and (Audio.sounds_like_voyager(unit) or unit is Minion or unit is Monster))):
		var event := FxDirector.describe(kind, unit, pos, info)
		if kind == "cast" and unit is Champion:
			event["cast_teams"] = _cast_audience(unit)
		_new_fx_events.append(event)


## Keep routing information server-side. No attacker id or inventory details
## are needed. A ward can be hidden even on ground the viewer sees.
func _queue_sound(kind: String, unit, pos: Vector3, quiet := false) -> void:
	var ev := {"e": kind, "unit": unit, "x": pos.x, "z": pos.z, "st": "lane" if quiet else ""}
	if kind in FxDirector.PERSONAL_SOUNDS:
		var peer := int(unit.get_meta("human_peer", 0))
		if peer == 0:
			return
		ev["sound_peer"] = peer
	else:
		var mask := 0
		for team in Game.team_count:
			if Game.can_see(team, unit):
				mask |= 1 << team
		ev["sound_teams"] = mask
	_new_fx_events.append(ev)


## Queues a combat text event for each player it concerns (the same rule as
## offline, CombatText.relevant): who dealt or took the damage, who gave or
## got the heal or shield, who landed the last hit. Most events (minions
## and towers trading blows) concern nobody and stop at the first check.
func _queue_combat_text(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	var k: int = CombatText.FX_KINDS[kind]
	var src = info.get("champ") if k == CombatText.KIND_GOLD else info.get("source")
	var owner = CombatText.owner_of(src)
	var target_champ: bool = unit != null and is_instance_valid(unit) and unit.is_champion
	var owner_champ: bool = owner != null and owner.get("is_champion") == true
	if not target_champ and not owner_champ:
		return
	var amount := float(info.get("amount", 0.0))
	if amount < CombatText.MIN_AMOUNT and k != CombatText.KIND_GOLD:
		return
	for peer_id in _peers:
		var c = _peers[peer_id].champ
		if c == null or (c != unit and c != owner):
			continue
		if not CombatText.relevant(k, unit, src, c):
			continue
		var buf: PackedInt32Array = _combat_text.get(peer_id, PackedInt32Array())
		CombatText.pack(buf, k, int(info.get("damage_type", 0)), int(info.get("crit", 0)), _id_of(unit), amount, pos)
		_combat_text[peer_id] = buf


## Sends `peer_id` its combat text since the last send.
func _send_combat_text(peer_id: int) -> void:
	var buf = _combat_text.get(peer_id)
	if buf == null or buf.is_empty():
		return
	_combat_text.erase(peer_id)
	_combat_text_rpc.rpc_id(peer_id, buf)
	_tally("combat_text", buf)


func _on_world_child(node: Node) -> void:
	if node is AirlockKit and node.ability.kind == "outer_door":
		_new_effects.append(node)
		return
	# Flash's cone is the cast itself. It hits on its first process tick.
	if node is ConeEffect and node.ability != null and node.ability.sight_cap_radius > 0.0 and node.caster is Champion:
		node.set_meta("cast_teams", _cast_audience(node.caster))
	if node is Projectile or node is Skillshot or node is AreaEffect or node is FieldEffect or node is CorridorEffect or node is Construct or node is ConeEffect or node is LineHazard or node is Pickup \
			or node is AllyStorm or node is TrailZone \
			or node is Entangle or node is SignalHop or node is PlanetOrbiter or node is Mirror or node is LightBeam or node is VisionDome:
		_new_effects.append(node)
	elif node is DelayedStrike or node is BeamEffect or node is LensEffect:
		_new_effects.append(node)


func _ground_effect(n) -> Dictionary:
	var pos: Vector3 = n.global_position
	var fx := {}
	var team := -1
	if n is Construct:
		team = n.team
		fx = {"k": "cons", "kind": n.kind, "team": team, "x": pos.x, "z": pos.z,
			"x1": n.a.x, "z1": n.a.z, "x2": n.b.x, "z2": n.b.z, "r": n.radius,
			"delay": maxf(0.0, n.delay - n._time), "dur": n.duration - maxf(0.0, n._time - n.delay), "st": n.fx_style,
			"src": _id_of(n.caster), "dst": _id_of(n.target),
			"sr": n.ability.radius if n.ability != null else 0.0}
		if n.kind == "blast" and n.spent:
			fx["sp"] = true
		if n.kind in ["wall", "ring", "star", "fence", "blast"]:
			# Built things show to both teams (counterplay).
			return {"team": team, "x": pos.x, "z": pos.z, "fx": fx, "all": true}
		if is_instance_valid(n.target):
			return {"team": team, "x": pos.x, "z": pos.z, "unit": n.target, "fx": fx}
	elif n is Pickup:
		# Crates and debris: drawn by a visual_only Pickup on the client,
		# removed by its "pickup" effect events (take / pull).
		team = n.team
		fx = {"k": "pick", "id": n.pid, "kind": n.kind, "team": team, "x": pos.x, "z": pos.z,
			"delay": maxf(0.0, n.delay - n._time), "dur": n.time_left(), "r": n.pickup_radius,
			"pw": n.power, "st": n.fx_style, "src": _id_of(n.dropper)}
		if not n.is_landed() and is_instance_valid(n.homing_target) and is_instance_valid(n.homing_tag):
			fx["fol"] = _id_of(n.homing_target)
			fx["homing_left"] = n.homing_tag.time_left()
	elif n is AllyStorm:
		# Gyre's storms follow their target on the client.
		team = n.team
		fx = {"k": "storm", "team": team, "x": pos.x, "z": pos.z, "r": n.radius, "dur": n.time_left(),
			"pe": n.push_every, "st": n.fx_style, "src": _id_of(n.caster), "dst": _id_of(n.target)}
	elif n is TrailZone:
		# Burn and frost trails: seen from either end, like corridors.
		team = n.team
		fx = {"k": "trail", "team": team, "x": n.a.x, "z": n.a.z, "x2": n.b.x, "z2": n.b.z, "w": n.width,
			"dur": n.time_left(), "lk": n.look, "st": n.fx_style, "src": _id_of(n.caster)}
		return {"team": team, "x": n.a.x, "z": n.a.z, "x2": n.b.x, "z2": n.b.z, "fx": fx}
	elif n is Mirror:
		# Photon's mirrors show to both teams (counterplay); a refresh
		# re-sends the same id and the client restarts its copy.
		fx = {"k": "mirror", "team": n.team, "x": pos.x, "z": pos.z, "id": n.mirror_id,
			"dur": n.time_left(), "st": n.fx_style, "src": _id_of(n.caster), "ev": n.evicted_ids}
		return {"team": n.team, "x": pos.x, "z": pos.z, "fx": fx, "all": true}
	elif n is LightBeam:
		# Beams (and their telegraph) show to both teams.
		fx = {"k": "light_beam", "team": n.team, "x": n.start.x, "z": n.start.z, "x2": n.end.x, "z2": n.end.z,
			"w": n.width, "delay": maxf(0.0, n.delay - n._time), "st": n.fx_style, "fo": n.flash_only}
		return {"team": n.team, "x": n.start.x, "z": n.start.z, "x2": n.end.x, "z2": n.end.z, "fx": fx, "all": not n.flash_only}
	elif n is VisionDome:
		fx = {"k": "dome", "team": n.team, "x": pos.x, "z": pos.z, "r": n.radius, "dur": n.time_left(),
			"st": n.fx_style, "bl": n.blind, "cc": n.conceal, "slow": n.ability != null and n.ability.slow_pct > 0.0}
		return {"team": n.team, "x": pos.x, "z": pos.z, "fx": fx}
	elif n is Entangle:
		# Ansible's Quantum Pair: the braided beam between the pair.
		team = n.team
		fx = {"k": "tangle", "team": team, "src": _id_of(n.caster), "dst": _id_of(n.target),
			"dur": n.time_left(), "st": n.fx_style}
	elif n is PlanetOrbiter:
		# Orrery's planets, on whoever carries them.
		team = n.team
		fx = {"k": "planet", "team": team, "src": _id_of(n.owner_unit), "dst": _id_of(n.host),
			"dur": n.time_left(), "st": n.fx_style}
	elif n is ConeEffect:
		team = n.team
		fx = {"k": "cone", "team": team, "x": pos.x, "z": pos.z, "dx": n.dir.x, "dz": n.dir.z,
			"len": n.length, "ang": n.angle, "bw": n.ability.band_width if n.ability != null else 0.0, "st": n.fx_style, "slow": n.ability != null and n.ability.slow_pct > 0.0}
	elif n is LineHazard:
		team = n.team
		fx = {"k": "line", "team": team, "x1": n.a.x, "z1": n.a.z, "x2": n.b.x, "z2": n.b.z,
			"w": n.width, "dur": n.time_left(), "look": n.look, "st": n.fx_style, "src": _id_of(n.caster)}
		# Seen from either end, like a corridor.
		return {"team": team, "x": n.a.x, "z": n.a.z, "x2": n.b.x, "z2": n.b.z, "fx": fx}
	elif n is DelayedStrike:
		# Tachyon's late shots: a spot (Lead Shot) or an echo following its
		# target (Echo Round, Causality Loop).
		team = n.team
		fx = {"k": "dstrike", "team": team, "x": pos.x, "z": pos.z, "ox": n.origin.x, "oz": n.origin.z,
			"unit": n.mode == "unit", "dst": _id_of(n.target), "r": n.radius, "dl": n.time_left(),
			"st": n.fx_style, "src": _id_of(n.caster), "loop": n.loop, "sid": n.get_instance_id()}
		if n.mode == "point" and not n.visual_only:
			fx["lands"] = true  # clients sound it when it falls
	elif n is BeamEffect:
		# Quasar's beams: a line (two or three points; three when a lens
		# bent it) or a channel that follows its caster's facing.
		team = n.team
		var pts := []
		for p in n.points:
			pts.append(p.x)
			pts.append(p.z)
		fx = {"k": "beam", "team": team, "x": pos.x, "z": pos.z, "pts": pts, "w": n.width, "dl": n.time_left(), "st": n.fx_style,
			"src": _id_of(n.caster), "ch": n.channel, "len": n.length, "dur": n.duration,
			"dx": n.dir.x, "dz": n.dir.z}
		if n.channel:
			fx["dur"] = maxf(0.0, n.duration - maxf(0.0, n._time - n.delay))
		var last: Vector3 = n.points[n.points.size() - 1] if n.points.size() > 0 else pos
		return {"team": team, "x": pos.x, "z": pos.z, "x2": last.x, "z2": last.z, "fx": fx}
	elif n is LensEffect:
		team = n.team
		fx = {"k": "lens", "team": team, "x": pos.x, "z": pos.z, "dur": n.time_left(), "st": n.fx_style,
			"src": _id_of(n.caster)}
	elif n is CorridorEffect:
		team = n.team
		fx = {"k": "corridor", "team": team, "x": n.start.x, "z": n.start.z, "x2": n.end.x, "z2": n.end.z,
			"w": n.width, "dur": maxf(0.0, n.duration - n._time), "st": n.fx_style, "until_end": true}
		# Seen from either end: enemies can ride it too.
		return {"team": team, "x": n.start.x, "z": n.start.z, "x2": n.end.x, "z2": n.end.z, "fx": fx}
	return {"team": team, "x": pos.x, "z": pos.z, "fx": fx}


## Remember the original lifetime, even if the ability later shortens it.
## A node can leave between network ticks, so sample its own clock on exit.
func _effect_exiting(tr: Dictionary) -> void:
	var n = tr.node
	if n is Skillshot:
		# It hit someone or a wall short of its range: clients stop it there.
		tr.send_end = n._traveled < n.max_range or (n.ability != null and n.ability.kind == "pin_shot")
		tr.end_x = n.global_position.x
		tr.end_z = n.global_position.z
		return
	# A corridor closes to new riders on time, but only the server knows
	# when the last rider leaves. Always send its end to previous viewers.
	tr.send_end = n is CorridorEffect or n._time < tr.expiry or (n is LensEffect and n.used)


## True when every one of `viewers` already has the effect `tr` tracks as it is.
static func _sent_to_all(tr: Dictionary, viewers: Array) -> bool:
	var sent: Dictionary = tr.sent
	var revision: int = tr.get("revision", 0)
	for id in viewers:
		if sent.get(id, -1) != revision or (tr.has("hidden_beam_peers") and tr.hidden_beam_peers.has(id)):
			return false
	return true


## Turns the effect nodes and effect events since the last tick into messages:
## {team, x, z, fx} where fx is what the client needs to draw it.
## Positions are read now, a tick after they were added, once they are placed.
func _collect_effects() -> Array:
	var out := []
	for n in _new_effects:
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		if n is AirlockKit:
			if n.active():
				out.append({"all":true, "team":n.caster.team, "x":n.global_position.x, "z":n.global_position.z, "fx":n.describe(_id_of(n.caster))})
			continue
		if n is LightBeam or n is ConeEffect or (n is BeamEffect and not n.channel):
			var ground := _ground_effect(n)
			if n.has_meta("cast_teams"):
				ground["cast_teams"] = n.get_meta("cast_teams")
			out.append(ground)
		elif n is AreaEffect and n._fired and not n.visual_only and not n.wait_for_result:
			# No delay: it fell before this tick, so clients only hear it land.
			# Clients that don't know "landed" skip it.
			var at: Vector3 = n.global_position
			out.append({"team": n.team, "x": at.x, "z": at.z, "fx": {"k": "landed", "team": n.team, "x": at.x, "z": at.z, "st": n.fx_style}})
		else:
			# Mirror.refresh re-enters the world with the same id. Keep one
			# tracker and send its new lifetime once, including to late peers.
			if n is Mirror:
				var refreshed := false
				for existing in _live_effects:
					if existing.node == n:
						existing.revision = int(existing.get("revision", 0)) + 1
						refreshed = true
						break
				if refreshed:
					continue
			var tracker := {"node": n, "sent": {}}
			if n is BeamEffect:
				tracker["eid"] = n.get_instance_id()
				tracker["hidden_beam_peers"] = {}
			_live_effects.append(tracker)
	_new_effects.clear()
	# Moving shots and zones are described from their current position each tick;
	# _send_view sends each to a player once, the first tick it is seen.
	var live := []
	var viewers := _peers.keys() + _watchers()
	# On the first tick after a look, _slow_effects needs every one again, for
	# a caster who joins before the next look.
	var skip_sent := not viewers.is_empty() and (_tick % RECORD_EVERY != 1 or not _has_slow_viewers())
	for tr in _live_effects:
		var n = tr.node
		var gone: bool = not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion()
		if tr.has("hidden_beam_peers") and (gone or n.ended):
			out.append({"tracker": tr, "fx": {"k": "beam_end", "eid": tr.eid}})
			continue
		if gone:
			if tr.has("eid"):
				if is_instance_valid(n) and n.is_inside_tree():
					_effect_exiting(tr) # Queued, but still in the tree this frame.
				if tr.get("send_end", false):
					var stop := {"k": "effect_end", "eid": tr.eid}
					if tr.has("end_x"):
						stop["x"] = tr.end_x
						stop["z"] = tr.end_z
					out.append({"tracker": tr, "fx": stop})
			continue
		if (n is AreaEffect and n._fired) or (n is DelayedStrike and n._landed):
			continue
		if n is DelayedStrike and n.resync:
			n.resync = false
			tr.revision = int(tr.get("revision", 0)) + 1
		if skip_sent and _sent_to_all(tr, viewers):
			live.append(tr)
			continue
		var e: Dictionary
		if n is AreaEffect or n is FieldEffect:
			e = _zone_effect(n)
		elif n is Projectile or n is Skillshot or n is SignalHop:
			e = _shot_effect(n)
		else:
			e = _ground_effect(n)
		if e.is_empty():
			continue
		if n is BeamEffect:
			e.fx.eid = tr.eid
		elif e.fx.k in ["area", "field", "cons", "storm", "dome", "lens", "trail", "line", "planet", "tangle", "corridor"]:
			if not tr.has("eid"):
				tr.eid = n.get_instance_id()
				if n is AreaEffect:
					tr.expiry = n.delay
				elif n is FieldEffect:
					tr.expiry = n.ability.delay + n.ability.duration
				elif n is Construct:
					tr.expiry = n.delay + n.duration
				else:
					tr.expiry = n.duration
				n.tree_exiting.connect(_effect_exiting.bind(tr), CONNECT_ONE_SHOT)
			e.fx.eid = tr.eid
		elif n is Skillshot:
			if not tr.has("eid"):
				tr.eid = n.get_instance_id()
				n.tree_exiting.connect(_effect_exiting.bind(tr), CONNECT_ONE_SHOT)
			e.fx.eid = tr.eid
		live.append(tr)
		e["tracker"] = tr
		out.append(e)
	_live_effects = live
	for ev in _new_fx_events:
		if ev.has("sound_peer") or ev.has("sound_teams"):
			var routing := "sound_peer" if ev.has("sound_peer") else "sound_teams"
			var audience: int = ev[routing]
			ev.erase(routing)
			var sound := {"fx": FxDirector.encode(ev, _id_of)}
			sound[routing] = audience
			out.append(sound)
			continue
		var audience := int(ev.get("cast_teams", -1))
		ev.erase("cast_teams")
		var u = ev.get("unit")
		var team := int(ev.get("team", -1)) if ev.e in FxCatalog.CALLDOWNS or ev.e == "cell_stored" else -1
		if u != null and is_instance_valid(u):
			team = u.team
		elif ev.e == "kit":
			# On a bare spot (a shell far out in the fog): the caster's own team
			# always gets it, enemies by sight of the spot.
			team = int(ev.get("tm", -1))
		var e := {"team": team, "x": ev.x, "z": ev.z, "fx": FxDirector.encode(ev, _id_of)}
		if audience >= 0:
			e["cast_teams"] = audience
		if ev.e == "bond":
			e.bond_units = {"u": u, "s": ev.get("src"), "t": ev.get("tgt")}
			e.bond_anchor = "t" if typeof(ev.get("tgt")) == TYPE_OBJECT else "u"
		if ev.e in ["bond", "ruin_recapture", "red_alert_result"] or ev.e in FxCatalog.GLOBAL_CALLDOWNS:
			e["all"] = true
		elif ev.e == "passive" and ev.get("st") == "passive:epoch" and ev.get("pe") in ["clock", "strike"]:
			var marked = ev.get("tgt")
			e["team"] = marked.team if is_instance_valid(marked) else -1
			e["unit"] = marked
		elif FxDirector.target_passive(ev):
			var victim = ev.get("tgt")
			e["visible_target"] = victim
			e["target_team"] = victim.team if is_instance_valid(victim) else ev.get("tt", -1)
		elif (ev.e == "npc_move" and ev.get("mv") == "dive") or (
				ev.e in ["npc_move", "npc_impact"] and ev.get("mv") == "hauler_slam" and u is SalvageHauler):
			# Only sight of the landing spot can reveal a distant fighter.
			pass
		elif team >= 0 and ev.e != "shelter_end" and not (ev.e == "monolith_cue" and ev.get("st") == "q_hum"):
			# A unit's own effect (a cast, a hit) shows wherever the unit is seen.
			e["unit"] = u
		if ev.e.begins_with("teleport_"):
			if ev.get("tk", "") == "base":
				# A base teleport's landing marker shows to both teams (counterplay).
				e["all"] = true
			elif ev.has("px"):
				# Relay Transit: seen where the champion stands or where it lands.
				e["x2"] = ev.px
				e["z2"] = ev.pz
		out.append(e)
	_new_fx_events.clear()
	return out


## Describe the zone at its current position and remaining lifetime.
func _zone_effect(n) -> Dictionary:
	if n is LaunchpadZone:
		return {"team": n.team, "x": n.global_position.x, "z": n.global_position.z, "fx": _launchpad_zone(n), "all": n.mode == "countdown"}
	var team: int = n.team
	var pos: Vector3 = n.global_position
	var fx := {}
	if n is AreaEffect:
		var stuns: bool = n.ability != null and n.ability.stun_duration > 0.0
		fx = {"k": "area", "x": pos.x, "z": pos.z, "r": n.radius,
			"delay": maxf(0.0, n.delay - n._time), "stun": stuns, "st": n.fx_style}
		fx["team"] = team
		if not n.visual_only:
			fx["lands"] = true  # a real landing: clients sound it when it falls
		# Its rim (hazard dashes for silences and other hard CC, dots for
		# slows), so clients draw what it does. Additive: older clients
		# fall back to "stun".
		var area_rim: int = AbilityFx.rim_for(n.ability)[1]
		if area_rim != 0:
			fx["rim"] = area_rim
		if n.ability != null and n.ability.inner_radius > 0.0:
			fx["ir"] = n.ability.inner_radius
		if n.warning_lead > 0.0:
			fx["warn"] = n.warning_lead
		if n.follow_unit != null and is_instance_valid(n.follow_unit):
			# Transfer Orbit's ring rides on its target during the wind-up.
			fx["fol"] = _id_of(n.follow_unit)
			fx["fu"] = maxf(0.0, n.follow_time - n._time)
			fx["fox"] = n.follow_offset.x
			fx["foz"] = n.follow_offset.z
		if n.wait_for_result:
			fx["ring_id"] = n.get_instance_id()
		if n.show_all:
			fx["sa"] = true
			fx["src"] = _id_of(n.caster)
			return {"team": team, "x": pos.x, "z": pos.z, "fx": fx, "all": true}
	elif n is FieldEffect:
		fx = {"k": "field", "team": team, "x": pos.x, "z": pos.z, "r": n.ability.radius,
			"delay": maxf(0.0, n.ability.delay - n._time),
			"dur": maxf(0.0, n.ability.duration - maxf(0.0, n._time - n.ability.delay)), "st": n.fx_style}
		if n.ability.follow_caster and is_instance_valid(n.caster):
			fx["fol"] = _id_of(n.caster)
		var field_rim: int = AbilityFx.rim_for(n.ability)[1]
		if field_rim != 0:
			fx["rim"] = field_rim
	return {"team": team, "x": pos.x, "z": pos.z, "fx": fx}


## The effect message for a moving shot, empty once its target is gone.
func _shot_effect(n) -> Dictionary:
	var pos: Vector3 = n.global_position
	if n is Projectile:
		var src_id := _id_of(n.source)
		var dst_id := _id_of(n.target)
		if dst_id == 0:
			return {}
		var team: int = n.source.team if src_id != 0 else -1
		var proj := {"k": "proj", "src": src_id, "dst": dst_id,
			"speed": n.speed, "col": n.color, "x": pos.x, "y": pos.y, "z": pos.z}
		# A ramping tower bolt (stage, and its splash radius at the cap).
		# Additive keys: an older client draws a plain bolt.
		if n.ramp_stage >= 0:
			proj["rs"] = n.ramp_stage
		if n.splash_radius > 0.0:
			proj["spl"] = n.splash_radius
		# Which of Strafe's guns fired it: each has its own look.
		if n.strafe_gun != "":
			proj["sg"] = n.strafe_gun
		return {"team": team, "x": pos.x, "z": pos.z, "fx": proj}
	if n is SignalHop:
		# Homing hops (Beepis's Long Haul, Cadence's Carrier, Orrery's planet
		# shots): seen where the bolt is now or on the unit it flies at, so
		# a slug fired from fog still warns the team it is about to hit.
		var hop_dst := _id_of(n.target)
		if hop_dst == 0:
			return {}
		return {"team": n.team, "x": pos.x, "z": pos.z, "unit": n.target,
			"fx": {"k": "hop", "team": n.team, "x": pos.x, "y": pos.y, "z": pos.z, "dst": hop_dst,
				"speed": n.speed, "st": n.fx_style, "heal": n.mode == "heal"}}
	var range_left: float = n.max_range - n._traveled
	if n.ability != null and n.ability.kind == "pin_shot":
		range_left += n.ability.pin_distance
		if n._pinned != null:
			range_left = minf(range_left, n._pin_left)
	if range_left <= 0.0:
		return {}
	var shot := {"k": "shot", "team": n.team,
		"x": pos.x, "y": pos.y, "z": pos.z, "dx": n.dir.x, "dz": n.dir.z, "speed": n.speed,
		"range": range_left, "width": n.width, "st": n.fx_style, "src": _id_of(n.caster)}
	# Additive keys: how many enemies it can still hit, and if by a talent.
	if n.hits > 1:
		if n.voyager_targets_only:
			shot["vo"] = true
		shot["hits"] = n.hits if n.hits == Skillshot.EVERY else maxi(n.hits - n._hit.size(), 1)
	if n.talent_pierce:
		shot["tp"] = true
	return {"team": n.team, "x": pos.x, "z": pos.z, "fx": shot}


## Champion kills and destroyed structures go to everyone (kill feed).
func _on_unit_died(u, killer) -> void:
	if not is_server or not is_instance_valid(u):
		return
	if u.is_ward:
		_queue_sound("ward_destroyed", u, u.global_position)
		return
	if not (u.is_champion or u.is_structure):
		return
	if u.is_champion:
		_voyager_killed = true
	var vid := _id_of(u)
	if vid == 0:
		return
	var shutdown: int = u.last_shutdown if u.is_champion else 0
	for peer_id in _peers:
		if _peers[peer_id].champ != null:
			_died.rpc_id(peer_id, vid, _id_of(killer), shutdown)
	for peer_id in _watchers():
		if peer_id == RECORDER_ID or _spectators[peer_id].get("welcomed", false):
			_send(peer_id, &"_died", [vid, _id_of(killer), shutdown])


func _on_match_ended(team: int) -> void:
	if not is_server or phase != PHASE_MATCH:
		return
	print("DedicatedServer: %s team wins; back to the lobby in %d s"
		% [Game.team_name(team), int(_results_wait(draft_rules.results_time))])
	# Post-game stats come from the server's simulation, scored once here so
	# every client shows the same MVP.
	var rows := MatchStats.summary_rows(team)
	var duration := Game.match_time
	if _decisions != null:
		_close_decisions(team)
	_last_result = [team, rows, duration]
	var wait := _results_wait(draft_rules.results_time)
	for id in _peers:
		_match_over.rpc_id(id, team, rows, wait, duration, _rec != null)
	for id in _watchers():
		# A delayed viewer gets this that much later, with that much less left.
		var left := wait - spectator_delay if _is_delayed(id) else wait
		if id == RECORDER_ID:
			left = draft_rules.results_time
		_send(id, &"_match_over", [team, rows, left, duration, _rec != null and id != RECORDER_ID])
	phase = PHASE_RESULTS
	if _rec != null:
		_rec.flush()
		_reel = _rec.reel
		_reel.start(_rec.writing_path)
	var series_line := comp.on_match_won(team, _match_picks)
	if comp.event_match != "" and comp.series_over:
		restart_idle_clock()
	if series_line != "":
		_notice_everyone(series_line, Game.team_color(team))
	elif captain_draft.is_loaded():
		_notice_everyone("The result goes back to the captain draft.", Game.team_color(team))
	var result_rows := rows.duplicate(true)
	_economy.annotate(result_rows, Game.units)
	var result := _result_info(team, result_rows)
	if _referee_result:
		result.decided_by = "referee"
	elif _surrender_result:
		result.decided_by = "surrender"
	# A referee can end the match during a pause: lift it so the pause banner
	# doesn't cover the results screen.
	comp.paused = false
	comp.paused_team = -1
	comp.paused_by = ""
	comp.pause_reason = ""
	comp.resume_left = -1.0
	Game.paused = false
	var path := comp.write_result(result)
	_finish_order_log(path if comp.event_match != "" or ranked != null else "")
	if accounts != null and accounts.mode != "off":
		var report := result.duplicate(true)
		report.match_id = _match_id
		for side in report.teams:
			for row in side.players:
				_mark_report_row(row)
		if ranked != null:
			report["ranked"] = ranked.report()
			ranked.over = true
		# People whose seat went to someone else have no row of their own.
		var seated := _report_accounts.values()
		report["replaced"] = _match_people.filter(func(who: Dictionary) -> bool: return who.gone and not who.account in seated).map(
			func(who: Dictionary) -> Dictionary: return {"account": who.account, "name": who.voyager, "team": who.team})
		if captain_draft.is_loaded():
			report["captain_draft"] = captain_draft.report()
		if not _match_chat.is_empty():
			report["chat"] = _match_chat.duplicate()
		# Match History (ui/match_history_screen.gd) offers it while the server has it.
		if _rec != null:
			report["replay"] = _rec.path.get_file()
		accounts.submit(report)
		_match_chat.clear() # The results screen gets its own bounded batch.
	if path != "":
		print("DedicatedServer: result written to %s" % ProjectSettings.globalize_path(path))
	_restart_left = wait
	_broadcast_lobby()


## The match's Top Plays, a piece at a time, once they're cut.
func _send_top_plays(delta: float) -> void:
	if _reel == null:
		return
	var piece := _reel.next(delta)
	if piece.is_empty():
		return
	for id in _peers:
		_send(id, &"_top_play", piece)
	for id in _spectators:
		_send(id, &"_top_play", piece)


## Client: seconds of the results left now. The match ending uses up some of
## them before the results open.
func results_left() -> float:
	return maxf(0.0, results_time - (Time.get_ticks_msec() - _results_from) / 1000.0) if results_time > 0.0 else results_time


func _is_delayed(peer_id: int) -> bool:
	return spectator_delay > 0.0 and _spectators.has(peer_id) and not _sees_live(peer_id)


## Referees, and approved casters outside the queues, watch without the
## spectator delay. A queue match is late for everyone else, casters included.
func _sees_live(peer_id: int) -> bool:
	return _referees.has(peer_id) or (ranked == null and _is_caster(peer_id))


## A caster who came in without the server's password takes no seat and starts
## nothing.
func _only_watches(peer_id: int) -> bool:
	return _spectators.get(peer_id, {}).get("watch_only", false)


func _is_caster(peer_id: int) -> bool:
	return _spectators.get(peer_id, {}).get("caster", false)


## The delay this viewer's screen names. A referee sees the match's setting.
func _delay_shown(peer_id: int) -> float:
	return 0.0 if ranked == null and _is_caster(peer_id) else spectator_delay


## A tournament match may be watched live only by its referees and approved
## casters, on a server that knows who is signed in.
func _may_watch(peer_id: int, caster: bool) -> bool:
	return caster or _referees.has(peer_id) or ranked != null or comp.event_match == "" \
			or accounts == null or accounts.mode == "off"


func _results_wait(normal: float) -> float:
	# Allow delayed viewers to see the final play and read the result.
	for id in _spectators:
		if _is_delayed(id):
			return maxf(normal, spectator_delay + minf(normal, 5.0))
	return normal


## Everything a bracket or stats site needs about the match that just ended.
func _result_info(winner: int, rows: Array) -> Dictionary:
	var teams: Array = []
	for t in team_count():
		var players: Array = []
		for r in rows:
			if int(r.get("team", -1)) == t:
				players.append(r)
		teams.append({"team": t, "name": comp.display_name(t), "color": Game.TEAM_NAMES[t],
			"series_wins": comp.series_wins[t], "players": players})
		if Game.pool != null:
			teams[t].pool_gold_by_source = MatchStats.whole_gold(Game.pool.gained[t])
	var result := {"game": "Ryan's Relay", "build": BuildInfo.label(), "protocol": PROTOCOL_VERSION,
		"finished_at": Time.get_datetime_string_from_system(true), "map": current_map(),
		"map_name": MatchSetup.map_title(current_map()), "team_size": seats_per_team(),
		"duration_seconds": Game.match_time, "winner": winner, "winner_name": comp.display_name(winner),
		"fearless": comp.fearless, "used_voyagers": comp.used_voyagers.duplicate(true),
		"draft": _match_draft, "series": {"length": comp.series_length, "game": comp.games_played,
			"wins": comp.series_wins.duplicate(), "over": comp.series_over},
		"pauses": {"used": comp.pauses_used.duplicate(), "seconds": comp.pause_seconds_used.duplicate()},
		"teams": teams}
	if comp.event_match != "":
		result.event_match = comp.event_match
	if current_map() == MatchSetup.MAP_DELTA:
		var placement := [winner]
		for t in team_count():
			if t != winner and t not in Game.eliminated:
				placement.append(t)
		var out := Game.eliminated.duplicate()
		out.reverse()
		placement.append_array(out.filter(func(t): return t not in placement))
		result.placement = placement
		for t in team_count():
			teams[t].reactor_captures = _reactor_captures[t]
			teams[t].eliminated_at = _eliminated_at.get(t)
			teams[t].cores_credited = _cores_credited()[t]
	return result


## The Delta: how many knocked-out teams each team did the most damage to.
func _cores_credited() -> Array:
	var cores := [0, 0, 0]
	for defender in Game.eliminated:
		var credit := _core_credit(defender)
		if credit >= 0:
			cores[credit] += 1
	return cores


## The team that did the most damage to `defender`'s buildings, or -1.
func _core_credit(defender: int) -> int:
	var highest := 0.0
	var credit := -1
	for t in team_count():
		var damage: float = _structure_damage[defender].get(t, 0.0)
		if damage > highest:
			highest = damage
			credit = t
	return credit


## The match may still be in flight when the last players leave together.
## Older services reject this optional call. Never retry the match as a result.
func _send_results_chat(id: String, lines: Array) -> void:
	_sending_results_chat = true
	var pending := accounts.pending_dir.path_join(id + ".json")
	while accounts.is_sending() and FileAccess.file_exists(pending):
		await get_tree().create_timer(0.25, true, false, true).timeout
	await accounts.fetch("/v1/matches/chat", JSON.stringify({"match_id": id, "instance": accounts.instance_name, "chat": lines}))
	_sending_results_chat = false


## Ends the results screen: everyone keeps their seat, ready flags clear, and
## the scene reloads (server_main.gd then calls world_ready).
func _back_to_lobby() -> void:
	if phase == PHASE_RESULTS and not _match_chat.is_empty() and accounts != null and accounts.mode != "off":
		_send_results_chat(_match_id, _match_chat.duplicate())
		_match_chat.clear()
	if ranked != null:
		_end_ranked("")
		return
	_return_seats.clear()
	_return_watchers.clear()
	_held_seats.clear()
	_held_labels.clear()
	_report_accounts.clear()
	_match_chat.clear()
	_match_people.clear()
	_match_id = ""
	_selection = {}
	_selected_first = -1
	_last_result = []
	# Delayed packets from the old match would fire in the new lobby, and new
	# lobby packets would queue behind them.
	_spec_queue.clear()
	_stop_recording()
	_watch_bots = false
	Game.paused = false
	comp.on_match_start()
	world = null
	_load_left = -1.0
	phase = PHASE_LOBBY
	captain_draft.clear()
	_shared_views.clear()
	for peer_id in _peers:
		var p: Dictionary = _peers[peer_id]
		p.champ = null
		p.known = {}
		p.erase("view")
		p.private_last = {}
		p.erase("private_changed")
		p.ready = false
		p.loaded = false
	for peer_id in _spectators:
		_reset_spectator(_spectators[peer_id])
	# A Watch Bots series plays on by itself until it is decided.
	_watch_series = _watch_series and not comp.series_over and _human_count() == 0 and not _spectators.is_empty()
	_watch_bots = _watch_series
	if _watch_bots:
		print("DedicatedServer: Watch Bots series continues (game %d)" % (comp.games_played + 1))
	_restore_empty_lobby()
	_update_countdown()
	get_tree().reload_current_scene()


## Exits with code 0 after removing the status file, so the lobby service
## stops listing this match straight away.
func _quit_clean() -> void:
	if status_file != "":
		DirAccess.remove_absolute(status_file)
		status_file = ""
	get_tree().quit(0)


func _write_status() -> void:
	# Publish only after reserving the ports. A draining extra removes its
	# marker on exit, so restore missing markers with the next status.
	if single_match_box(OS.get_executable_path(), status_file):
		reserve_extra_ports(status_file.get_base_dir())
	var pending := status_file + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		push_warning("Cannot write server status: " + pending)
		return
	var status := {"port": port, "name": match_name, "phase": phase, "players": _human_count(),
		"spectators": _spectators.size(), "max_players": mini(max_players, team_count() * seats_per_team()),
		"map": current_map(), "team_size": seats_per_team(), "protocol": PROTOCOL_VERSION,
		"build": BuildInfo.label(), "pid": OS.get_process_id(), "started_at": _started_at,
		"updated": int(Time.get_unix_time_from_system())}
	status.event_match = comp.event_match if ranked == null else ranked.mode
	var written := file.store_string(JSON.stringify(status))
	file.close()
	if not written or DirAccess.rename_absolute(pending, status_file) != OK:
		push_warning("Cannot publish server status: " + status_file)


static func _cpu_seconds() -> float:
	if OS.get_name() != "Linux":
		return -1.0
	var file := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if file == null:
		return -1.0
	var line := file.get_line()
	var fields := line.substr(line.rfind(")") + 2).split(" ")
	if fields.size() < 13:
		return -1.0
	return (fields[11].to_float() + fields[12].to_float()) / 100.0


func _print_stats() -> void:
	var line := "DedicatedServer: tick %d, %d players, %d units, %.0f fps" % [
		_tick, _peers.size(), Game.units.size(), Engine.get_frames_per_second()]
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.host != null:
		var sent := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
		line += ", %.1f KB/s sent" % (sent / 1024.0 / STATS_INTERVAL)
		if spectator_delay > 0.0 and not _spectators.is_empty():
			line += ", spectators %.0f s behind (%d messages held)" % [spectator_delay, _spec_queue.size()]
	if not _frame_ms.is_empty():
		_frame_ms.sort()
		var total := 0.0
		for sample in _frame_ms:
			total += sample
		line += ", frame avg %.2f ms, p99 %.2f ms, max %.2f ms" % [total / _frame_ms.size(),
			_frame_ms[ceili(_frame_ms.size() * 0.99) - 1], _frame_ms[-1]]
		var slow := 0
		for sample in _frame_ms:
			if sample > 40.0:
				slow += 1
		line += ", slow frames %d/%d" % [slow, _frame_ms.size()]
		_frame_ms.clear()
	if not _busy_ms.is_empty():
		_busy_ms.sort()
		var busy_sum := 0.0
		for sample in _busy_ms:
			busy_sum += sample
		line += ", processing avg %.3f ms, p99 %.3f ms, max %.3f ms" % [
			busy_sum / _busy_ms.size(), _busy_ms[ceili(_busy_ms.size() * 0.99) - 1], _busy_ms[-1]]
		_busy_ms.clear()
	var now_us := Time.get_ticks_usec()
	var cpu := _cpu_seconds()
	if cpu >= 0 and _cpu_start >= 0:
		line += ", cpu %.1f%%" % ((cpu - _cpu_start) * 1e8 / maxi(1, now_us - _stats_start_us))
	_stats_start_us = now_us
	_cpu_start = cpu
	print(line)


## Loads a champion the client asked for, accepting only ChampionData
## resources directly inside res://data/.
static func load_champion(path: String) -> ChampionData:
	if not path.begins_with(CHAMPION_DIR) or not path.ends_with(".tres") or ".." in path:
		return null
	if path.substr(CHAMPION_DIR.length()).contains("/"):
		return null
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	return res if res is ChampionData else null


# ---------------------------------------------------- orders (client -> server)
# Every order is checked here before it reaches the simulation. The sender can
# only ever command the champion the server gave them.

## The sender's champion if they may give an order now, else null.
func _order_champ(answer_private := true):
	if not is_server:
		return null
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id) or phase != PHASE_MATCH or Game.game_over or comp.paused:
		return null
	var p: Dictionary = _peers[peer_id]
	if p.get("awaiting_control", false) or p.tokens < 1.0:
		return null
	p.tokens -= 1.0
	# Answer with private state (cooldowns, mana...) on this tick, not up to
	# PRIVATE_EVERY ticks later. Moves and stops change nothing in it, and a
	# held mouse button sends them many times a second, so they wait for the
	# regular send instead of doubling the private traffic.
	if answer_private:
		p.private_now = true
	var c = p.champ
	if c == null or not is_instance_valid(c):
		return null
	return c


static func _ground(pos: Vector2) -> Vector3:
	return Game.clamp_to_map(Vector3(pos.x, 0.0, pos.y))


static func _ok_pos(pos: Vector2) -> bool:
	return pos.is_finite()


@rpc("any_peer", "call_remote", "reliable")
func rpc_hello(version: int, player_name := "", pw := "", build := "", data_hash := "", ticket := "", match_id := "") -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _pending.has(peer_id):
		return
	_pending.erase(peer_id)
	if version != PROTOCOL_VERSION:
		_reject_version(peer_id, version)
		return
	if match_id != "" and (ranked == null or ranked.id != match_id or ranked.over):
		_disconnect_account(peer_id, MATCH_GONE)
		return
	if not _check_join_build(peer_id, build, data_hash) or not _password_ok(peer_id, pw):
		return
	# A guest has no ticket. Its client sends "guest:" and the random proof that
	# gives it its own seat back after a dropped connection.
	var guest_proof := ""
	if ticket.begins_with(GUEST_TICKET):
		guest_proof = ticket.trim_prefix(GUEST_TICKET)
		ticket = ""
	var identity := _admit_account(peer_id, ticket)
	if identity.has("error"):
		return
	var account: String = identity.get("account", "")
	if not account.is_empty():
		player_name = identity.name
		guest_proof = ""
	elif guest_proof.length() != 32 or not guest_proof.is_valid_hex_number() or guest_proof[0] in ["+", "-"]:
		guest_proof = ""
	var previous := _account_peer(_peers, account)
	if not guest_proof.is_empty():
		for id in _peers:
			var peer: Dictionary = _peers[id]
			if not peer.has("account") and peer.get("guest_proof") == guest_proof:
				previous = id
				break
	var seat := _free_seat_for_newcomer(account)
	if previous != 0:
		seat = [_peers[previous].team, _peers[previous].seat]
	var held_name := "@" + account if not account.is_empty() else _held_name_for(PlayerProfile.sanitize(player_name))
	if previous != 0 and account.is_empty():
		# The synchronous tournament disconnect holds the old unique label.
		held_name = _peers[previous].name
	var rejoining := false
	if _tournament() and phase != PHASE_LOBBY:
		rejoining = _held_seats.has(held_name) and phase in [PHASE_MATCH, PHASE_DRAFT]
		if rejoining:
			seat = _held_seats[held_name]
		elif previous == 0 or phase not in [PHASE_DRAFT, PHASE_MATCH]:
			seat = []
	if ranked != null:
		seat = ranked.seat_of(account)
		if seat.is_empty():
			_disconnect_account(peer_id, "This %s match is over." % ranked.mode if ranked.over else "This %s match is for other players." % ranked.mode)
			return
	var key := _return_key(account, player_name, guest_proof)
	var returning := []
	if not _tournament() and ranked == null and previous == 0:
		returning = _return_seat(key)
		# A guest who restarted the game has a new proof. While the server
		# waits to update, only returning players get in, so a name will do.
		if returning.is_empty() and account.is_empty() and _is_draining():
			returning = _return_seat(_return_key("", player_name))
	if _refuse_during_drain(peer_id, ranked != null or rejoining or previous != 0 or not returning.is_empty()):
		return
	if _refuse_during_hold(peer_id):
		return
	# Keep legacy name-only returns confined to the existing drain path.
	if not returning.is_empty() and (_is_draining() or not key.begins_with("guest:")):
		seat = returning
	if seat.is_empty():
		_reject_and_close(peer_id, "The match is full.")
		return
	# Preserve peer-keyed rights before retiring the old connection. A real
	# departure (including switching to spectator) still elects a new leader.
	if previous != 0:
		if _leader == previous:
			_leader = peer_id
		if phase == PHASE_MATCH and surrender != null and surrender.active(seat[0]):
			var vote: Dictionary = surrender._votes[seat[0]]
			for ballots in [vote.yes, vote.no]:
				if ballots.erase(previous):
					ballots[peer_id] = true
	if previous != 0 and account.is_empty():
		_handover_peer(previous, "Reconnected from another place.", true)
	else:
		_replace_account(identity)
	# Replacement disconnects the previous peer synchronously and may create a hold.
	rejoining = rejoining or (previous != 0 and _held_seats.has(held_name))
	var asked := player_name
	if rejoining:
		player_name = identity.get("name", _held_labels.get(held_name, held_name))
		_held_labels.erase(held_name)
		_held_seats.erase(held_name)
	_players_joined += 1
	_peers[peer_id] = {"champ": null, "team": -1, "seat": -1, "ready": false, "loaded": false,
		"name": _unique_name(player_name, "Player %d" % _players_joined), "known": {}, "tokens": ORDER_BURST,
		"asked": asked, "joined_at": Time.get_ticks_msec()}
	_peers[peer_id]["guest_proof"] = guest_proof
	_peers[peer_id].merge(identity, true)
	if rejoining:
		_notice_everyone(str(_peers[peer_id].name) + " reconnected", DarkRelay.UI_LINE)
	_take_seat(peer_id, seat[0], seat[1])
	# No leader, or one who is no longer here: the newcomer leads.
	if _leader == 0 or not _peers.has(_leader):
		_leader = peer_id
	print("DedicatedServer: peer %d joins the %s team, seat %d (%s)" % [peer_id,
		Game.team_name(seat[0]).to_lower(), seat[1] + 1, phase])
	_update_countdown()
	_broadcast_lobby()
	match phase:
		PHASE_DRAFT:
			draft.set_human(seat[0], seat[1], true, peer_id, _peers[peer_id].name)
			_apply_locks(peer_id)
			_send_draft()
		PHASE_MATCH:
			_assign_champion(peer_id)
			# A pause that was running is only kept when the takeover worked.
			if previous != 0 and _tournament() and not _remaking and not is_instance_valid(_peers[peer_id].champ):
				_pause_for_disconnect(_peers[peer_id].name)
				_broadcast_lobby()


## Join as a spectator (the main menu's Spectate button). Same version check
## as rpc_hello; refused when every spectator slot is taken.
@rpc("any_peer", "call_remote", "reliable")
func rpc_spectate(version: int, player_name := "", pw := "", build := "", data_hash := "", ticket := "") -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _pending.has(peer_id):
		return
	_pending.erase(peer_id)
	if version != PROTOCOL_VERSION:
		_reject_version(peer_id, version)
		return
	if not _check_join_build(peer_id, build, data_hash):
		return
	var identity := _admit_account(peer_id, ticket)
	if identity.has("error"):
		return
	var caster: bool = identity.get("caster", false)
	if not _password_ok(peer_id, pw, caster):
		return
	if not _may_watch(peer_id, caster):
		_disconnect_account(peer_id, CASTERS_ONLY)
		return
	if identity.has("name"):
		player_name = identity.name
	var account: String = identity.get("account", "")
	var previous := _account_peer(_spectators, account)
	var key := _return_key(account, player_name)
	if _refuse_during_drain(peer_id, previous != 0 or _return_watchers.has(key)):
		return
	if _refuse_during_hold(peer_id):
		return
	if _spectators.size() >= max_spectators and previous == 0:
		_reject_and_close(peer_id, "No spectator slots left on this server.")
		return
	_replace_account(identity, false)
	_players_joined += 1
	var nm := _unique_name(player_name, "Spectator %d" % _players_joined)
	if _return_watchers.has(key):
		_return_watchers[key] -= 1
		if _return_watchers[key] <= 0:
			_return_watchers.erase(key)
	_spectators[peer_id] = _new_spectator(nm, Time.get_ticks_msec())
	_spectators[peer_id]["asked"] = player_name
	_spectators[peer_id].merge(identity, true)
	# In without the password: watching is all they may do (_only_watches).
	_spectators[peer_id]["watch_only"] = comp.check_password(pw) == "wrong"
	print("DedicatedServer: peer %d (%s) spectates (%s)" % [peer_id, nm, phase])
	var joining_match := (phase == PHASE_MATCH or phase == PHASE_RESULTS) and world != null
	if joining_match:
		# Straight away, not through the delay queue: otherwise a delayed
		# newcomer waits on the main menu for the whole delay.
		_lobby.rpc_id(peer_id, _lobby_state(peer_id))
	_broadcast_lobby()
	match phase:
		PHASE_DRAFT:
			_send_draft()
		PHASE_MATCH, PHASE_RESULTS:
			if world != null:
				_welcome_spectator(peer_id, true)


func _disconnect_account(peer_id: int, why: String) -> void:
	_reject.rpc_id(peer_id, why)
	# Remove authorization immediately. ENet drains the reliable rejection before closing.
	_on_peer_disconnected(peer_id)
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if transport != null and peer_id in multiplayer.get_peers():
		var connection := transport.get_peer(peer_id)
		if connection != null:
			connection.peer_disconnect_later()


func _admit_account(peer_id: int, ticket: String) -> Dictionary:
	if accounts == null or accounts.mode == "off":
		return {}
	var identity := accounts.tickets.verify(ticket, int(Time.get_unix_time_from_system()))
	if identity.has("error"):
		if accounts.mode == "optional" and identity.error != "banned":
			return {}
		var message := "Your sign-in expired. Restart the game from the launcher." if identity.error == "expired" else "Sign in with Discord in the launcher to play online."
		if identity.error == "banned":
			message = "This account is banned."
		elif identity.error == "dev_required":
			message = "DEV is for DEV Testers. Ask for the DEV Tester role in the Relay Discord."
		_disconnect_account(peer_id, message)
	return identity


func _account_peer(peers: Dictionary, account: String) -> int:
	if not account.is_empty():
		for id in peers:
			if peers[id].get("account") == account:
				return id
	return 0


func _handover_peer(other: int, reason: String, taking_seat: bool) -> void:
	_account_replacement = true
	_seat_handover = taking_seat and _peers.has(other)
	_disconnect_account(other, reason)
	_seat_handover = false
	_account_replacement = false


func _replace_account(identity: Dictionary, taking_seat := true) -> void:
	if not identity.has("account"):
		return
	for peers in [_peers, _spectators]:
		for other in peers.keys():
			var current: Dictionary = peers[other]
			if current.get("account") == identity.account:
				_handover_peer(other, "Signed in from another place.", taking_seat)
			elif str(current.name).to_lower() == str(identity.name).to_lower():
				current.name = _unique_name(current.name, "Guest")
				if is_instance_valid(current.get("champ")):
					current.champ.player_name = current.name


func _kick_revoked_accounts() -> void:
	for peers in [_peers, _spectators]:
		for id in peers.keys():
			var entry: Dictionary = peers[id]
			if entry.has("account") and accounts.tickets.revoked(entry.account, entry.issued):
				_disconnect_account(id, "This account is banned." if accounts.tickets.banned.has(entry.account) else "You were signed out. Restart the game from the launcher.")


func _check_join_build(peer_id: int, build: String, data_hash: String) -> bool:
	if TournamentFingerprint.matches(TournamentFingerprint.identity(), build, data_hash):
		_verified_builds[peer_id] = true
		return true
	if not _tournament() or not comp.require_event_build:
		return true
	_reject.rpc_id(peer_id, "Tournament build or game data differs. Install the matching event build.")
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if multiplayer.multiplayer_peer != null and multiplayer.get_peers().has(peer_id) and not _peers.has(peer_id) and not _spectators.has(peer_id):
			multiplayer.multiplayer_peer.disconnect_peer(peer_id))
	return false


## Checks a newcomer's password (Competition.check_password): refuses them
## on a wrong one, unless they are an approved caster at a tournament match, and
## marks them a referee on the admin password.
func _password_ok(peer_id: int, pw: String, caster := false) -> bool:
	var verdict := comp.check_password(pw)
	if verdict == "wrong" and not (caster and comp.event_match != ""):
		print("DedicatedServer: peer %d gave a wrong password" % peer_id)
		_reject.rpc_id(peer_id, "Wrong password for this server.")
		# Give the refusal a moment to arrive before the connection closes.
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if multiplayer.multiplayer_peer != null and multiplayer.get_peers().has(peer_id) and not _peers.has(peer_id) and not _spectators.has(peer_id):
				multiplayer.multiplayer_peer.disconnect_peer(peer_id))
		return false
	if verdict == "admin":
		_referees[peer_id] = true
		print("DedicatedServer: peer %d joins as a referee" % peer_id)
	return true


func _new_spectator(nm: String, joined_at: float) -> Dictionary:
	var sp := {"name": nm, "joined_at": joined_at, "tokens": ORDER_BURST}
	_reset_spectator(sp)
	return sp


func _reset_spectator(sp: Dictionary) -> void:
	sp.known = {}
	sp.erase("view")
	# The welcome clears the client's roster, so the next one goes out whole.
	sp.roster_last = {}
	sp.erase("last_props")
	sp.welcomed = false


## Sends a spectator into the running match: a welcome with no champion
## (net id 0, team -1); the full view starts on the next tick.
## `newcomer`: just joined, so the welcome (and, on the results screen, the
## result) skips the delay queue; the match view itself still arrives late.
func _welcome_spectator(peer_id: int, newcomer := false) -> void:
	_delay_setting.rpc_id(peer_id, _delay_shown(peer_id))
	var sp: Dictionary = _spectators[peer_id]
	_reset_spectator(sp)
	sp.welcomed = true
	_assign_ids()
	var holding := _load_left >= 0 and (spectator_delay <= 0.0 or _sees_live(peer_id))
	if newcomer:
		_welcome.rpc_id(peer_id, 0, -1, _load_round, holding, _seat_loads())
		if phase == PHASE_RESULTS and _last_result.size() == 3:
			_match_over.rpc_id(peer_id, _last_result[0], _last_result[1], maxf(_restart_left, 0.0), _last_result[2])
	else:
		_send(peer_id, &"_welcome", [0, -1, _load_round, holding, _seat_loads()])
	_roster_left = 0.0


## Seats spectator `peer_id` at `seat` ([team, seat]) as a player (lobby only).
func _spectator_to_player(peer_id: int, seat: Array) -> void:
	var sp: Dictionary = _spectators[peer_id]
	_spectators.erase(peer_id)
	_peers[peer_id] = {"champ": null, "team": -1, "seat": -1, "ready": false, "loaded": false,
		"name": sp.name, "known": {}, "tokens": sp.tokens,
		"asked": sp.get("asked", sp.name), "joined_at": Time.get_ticks_msec()}
	if sp.has("account"):
		_peers[peer_id].merge({"account": sp.account, "issued": sp.issued, "progress": sp.get("progress", {}), "caster": sp.get("caster", false)})
	_take_seat(peer_id, seat[0], seat[1])
	if _leader == 0:
		_leader = peer_id
	_update_countdown()
	_broadcast_lobby()
	print("DedicatedServer: %s stops spectating and takes a seat" % sp.name)


## What every spectator gets every PRIVATE_EVERY ticks: the clock, knocked
## out teams (The Delta) and each team's pool gold.
func _watch_state() -> Dictionary:
	var pool := []
	var unlocked := []
	var cells := []
	for t in Game.TEAMS.size():
		pool.append(Game.pool.available(t) if Game.pool != null and t < Game.pool.gold.size() else 0)
		unlocked.append(Game.pool.items_unlocked[t] if Game.pool != null and t < Game.pool.items_unlocked.size() else false)
		cells.append(Game.pool.cell_counts(t) if Game.pool != null else [])
	var reveals := {}
	var respawns := {}
	var voyagers := {}
	for u in Game.units:
		if not is_instance_valid(u) or not u.has_meta("net_id"):
			continue
		if u.is_champion and not u.is_pet:
			voyagers[_id_of(u)] = u
		if u.revealed_until > Game.match_time:
			reveals[_id_of(u)] = u.reveal_team_until.duplicate()
		if u is Champion and not u.alive:
			respawns[_id_of(u)] = u.respawn_left
	var out := {"caps": _sight_caps(-1), "reveals": reveals, "respawns": respawns,
		"reactor_effects": _reactor_effects(-1),
		"sweep": Game.vision.reveal_all_until.duplicate() if Game.vision is Vision else [],
		"ward_sweep": Game.vision.reveal_wards_until.duplicate() if Game.vision is Vision else [],
		"match_time": Game.match_time, "eliminated": Game.eliminated.duplicate(),
		"jammers": _jammer_states(-1), "torque_spins": _torque_spins(), "pool_gold": pool, "pool_unlocked": unlocked, "breach_surges": _breach_surges(-1), "kits": _kits_state(-1), "flyby": _flyby_state(-1), "launchpad": _launchpad_state(-1), "airlock": [], "airlock_doors": _airlock_doors(), "gemini": _gemini_state(-1), "sapper": _sapper_state(-1), "sharkbite": _sharkbite_state(-1), "coupler": _coupler_state(-1), "orbit_windups": _orbit_windups(-1), "geyser": _geyser_state(-1), "hawser": _hawser_state(-1), "broods": _brood_state(-1), "marks": _mark_state(-1), "zerus_watch": _zerus_state(-1, null),
		# The capture objective (The Delta's Reactor, The Spire's Beacon):
		# players get it in their private state; spectators and replays here.
		"reactor": Game.reactor().state_dict() if Game.reactor() != null else {}}
	out.merge(_status_buff_state(-1))
	# In turns, not together: this message is already a large one.
	if _tick % WatchFeed.STATS_EVERY == 0:
		out["stats"] = WatchFeed.stats(voyagers, _tick / WatchFeed.STATS_EVERY, _cores_credited(), _reactor_captures)
	elif _tick % WatchFeed.EVERY == 0:
		out["cooldowns"] = WatchFeed.cooldowns(voyagers)
		out["objectives"] = WatchFeed.objectives()
	return out


## The held tournament seat a reconnecting `name` takes: its own, or one
## held under that name with a " 2", " 3"... suffix (_unique_name gave it
## one because the name was taken). Returns `name` when none is held.
func _held_name_for(nm: String) -> String:
	if nm == "" or _held_seats.has(nm):
		return nm
	var want := nm.to_lower()
	for held in _held_seats:
		if str(held).to_lower() == want:
			return str(held)
	for held in _held_seats:
		var h := str(held).to_lower()
		var cut := h.rfind(" ")
		if cut <= 0 or not h.substr(cut + 1).is_valid_int():
			continue
		var base := h.left(cut)
		# A long name may have been shortened to fit the suffix.
		if want == base or (h.length() >= PlayerProfile.MAX_LENGTH - 1 and want.begins_with(base)):
			return str(held)
	return nm


## `raw` cleaned up (PlayerProfile.sanitize), or `fallback` if it isn't a
## valid name; a name another player already has gets " 2", " 3"... added.
func _unique_name(raw: String, fallback: String) -> String:
	var base := PlayerProfile.sanitize(raw)
	if base == "":
		base = fallback
	var taken := {}
	for id in _peers:
		taken[str(_peers[id].get("name", "")).to_lower()] = true
	for id in _spectators:
		taken[str(_spectators[id].get("name", "")).to_lower()] = true
	for held_name in _held_seats:
		taken[str(_held_labels.get(held_name, held_name)).to_lower()] = true
	var candidate := base
	var n := 2
	while taken.has(candidate.to_lower()):
		var suffix := " %d" % n
		candidate = base.left(PlayerProfile.MAX_LENGTH - suffix.length()).strip_edges() + suffix
		n += 1
	return candidate


## The sender if they are a known player with an order token to spend, else 0.
func _lobby_sender() -> int:
	if not is_server:
		return 0
	var peer_id := multiplayer.get_remote_sender_id()
	return peer_id if _spend_lobby_token(_peers.get(peer_id, {})) else 0


static func _spend_lobby_token(entry: Dictionary) -> bool:
	if entry.get("tokens", 0.0) < 1.0:
		return false
	entry.tokens -= 1.0
	return true


## Move to a free seat (lobby only).
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_seat(team: int, seat: int) -> void:
	if ranked != null:
		return
	if is_server and _spectators.has(multiplayer.get_remote_sender_id()):
		# A spectator clicking a free seat stops watching and plays.
		var sid := multiplayer.get_remote_sender_id()
		if not _spend_lobby_token(_spectators[sid]) or _only_watches(sid):
			return
		if phase == PHASE_LOBBY and team >= 0 and team < _seats.size() and seat >= 0 \
				and seat < _seats[team].size() and _seats[team][seat] == 0:
			_spectator_to_player(sid, [team, seat])
		return
	var peer_id := _lobby_sender()
	if peer_id == 0 or phase != PHASE_LOBBY:
		return
	if team < 0 or team >= _seats.size() or seat < 0 or seat >= _seats[team].size():
		return
	if _seats[team][seat] != 0:
		return
	_take_seat(peer_id, team, seat)
	_broadcast_lobby()


## Lobby only: `on` moves the sender from their seat to the spectators (a bot
## takes the seat); off takes the free seat a newcomer would get.
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_spectate(on: bool) -> void:
	if ranked != null:
		return
	if not is_server or phase != PHASE_LOBBY:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _spend_lobby_token(_peers.get(peer_id, {}) if on else _spectators.get(peer_id, {})):
		return
	if on and _peers.has(peer_id):
		if _spectators.size() >= max_spectators:
			_notice.rpc_id(peer_id, "No spectator slots left on this server.", DarkRelay.UI_LINE)
			return
		if not _may_watch(peer_id, _peers[peer_id].get("caster", false)):
			_notice.rpc_id(peer_id, CASTERS_ONLY, DarkRelay.UI_LINE)
			return
		var p: Dictionary = _peers[peer_id]
		_peers.erase(peer_id)
		_free_seat(p.team, p.seat, peer_id)
		_spectators[peer_id] = _new_spectator(p.name, p.joined_at)
		_spectators[peer_id].tokens = p.tokens
		_spectators[peer_id]["asked"] = p.get("asked", p.name)
		if p.has("account"):
			_spectators[peer_id].merge({"account": p.account, "issued": p.issued, "progress": p.get("progress", {}), "caster": p.get("caster", false)})
		if peer_id == _leader:
			_pick_leader()
		_restore_empty_lobby()
		_update_countdown()
		_broadcast_lobby()
		print("DedicatedServer: %s moves to the spectators" % p.name)
	elif not on and _spectators.has(peer_id) and not _only_watches(peer_id):
		var seat := _free_seat_for_newcomer(_account_of(peer_id))
		if seat.is_empty():
			_notice.rpc_id(peer_id, "Every seat has a player.", DarkRelay.UI_LINE)
			return
		_spectator_to_player(peer_id, seat)


@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_ready(on: bool) -> void:
	if ranked != null:
		return
	var peer_id := _lobby_sender()
	if peer_id == 0 or phase != PHASE_LOBBY:
		return
	_peers[peer_id].ready = on
	_update_countdown()
	_broadcast_lobby()


## The lobby leader starts the countdown without waiting for everyone. With
## no player seated, a spectator's Start is Watch Bots (_may_watch_bots): an
## all-bot match with the full draft, for the spectators to watch.
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_start() -> void:
	if ranked != null:
		return
	if is_server and phase == PHASE_LOBBY and _human_count() == 0:
		var watcher := multiplayer.get_remote_sender_id()
		var sp: Dictionary = _spectators.get(watcher, {})
		if not _may_watch_bots(watcher) or sp.tokens < 1.0 or _watch_bots:
			return
		sp.tokens -= 1.0
		_watch_bots = true
		_watch_series = comp.series_length > 1
		_update_countdown()
		_broadcast_lobby()
		_notice_everyone("%s started a match of bots to watch" % sp.name, DarkRelay.UI_LINE)
		print("DedicatedServer: %s starts Watch Bots" % sp.name)
		return
	var peer_id := _admin_sender()
	if peer_id == 0 or phase != PHASE_LOBBY or _human_count() == 0:
		return
	if _tournament():
		if not _referees.has(peer_id):
			return
		if _human_count() != team_count() * seats_per_team():
			print("DedicatedServer: tournament start refused for empty seats")
			_notice.rpc_id(peer_id, "Every seat must be filled for a tournament match", DarkRelay.UI_LINE)
			return
	_forced_start = true
	_update_countdown()
	_broadcast_lobby()


## A captain, here as a spectator, loads their drafted game into the lobby
## (net/loaded_draft.gd), or comes in after the other captain did. `play` seats
## them on their own side. Whoever can't is told why and sent back.
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_draft(code: String, play: bool) -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _spend_lobby_token(_spectators.get(peer_id, {})) or _only_watches(peer_id):
		return
	var why := await captain_draft.open(code.to_upper().left(6), _account_of(peer_id), not play)
	if not _spectators.has(peer_id):
		_restore_empty_lobby()  # they left while the service answered
		_broadcast_lobby()
		return
	if why != "":
		_disconnect_account(peer_id, why)
		return
	if not play:
		_broadcast_lobby()
		return
	var seat := _free_seat_for_newcomer(_account_of(peer_id))
	if seat.is_empty():
		_disconnect_account(peer_id, "Every seat has a player.")
	else:
		_spectator_to_player(peer_id, seat)


## Remove Draft: either captain, or whoever runs the lobby.
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_draft_remove() -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var entry: Dictionary = _peers.get(peer_id, _spectators.get(peer_id, {}))
	if not is_server or phase != PHASE_LOBBY or not _spend_lobby_token(entry) \
			or not captain_draft.state(_account_of(peer_id), _is_admin(peer_id)).get("can_remove", false):
		return
	remove_captain_draft("%s removed the captain draft." % _sender_name(peer_id))


func remove_captain_draft(why: String) -> void:
	captain_draft.clear()
	_stop_countdown()
	_broadcast_lobby()
	_notice_everyone(why, DarkRelay.UI_LINE)


## Nobody is ready for a match that just changed.
func _stop_countdown() -> void:
	_forced_start = false
	_watch_bots = false
	for id in _peers:
		_peers[id].ready = false
	_update_countdown()


## A loaded captain draft sets the map, the size and the rules.
func _draft_locks_lobby(peer_id: int) -> bool:
	if not captain_draft.is_loaded() or phase != PHASE_LOBBY:
		return false
	_notice.rpc_id(peer_id, LoadedDraft.LOCKED, DarkRelay.UI_LINE)
	return true


## The lobby leader picks the next match's map (a MatchSetup.MAP_* id) and
## champions per team. Everyone's Ready clears, so nobody starts a match they
## didn't agree to; players keep their team, and their seat where it still
## exists. A team size too small for the players in the lobby is refused.
@rpc("any_peer", "call_remote", "reliable")
func rpc_lobby_settings(map: String, size: int) -> void:
	var peer_id := _admin_sender()
	if peer_id == 0 or phase != PHASE_LOBBY or _draft_locks_lobby(peer_id):
		return
	if apply_lobby_settings(map, size):
		var n := seats_per_team()
		var size_text := ("%dv%dv%d" % [n, n, n]) if team_count() == 3 else ("%dv%d" % [n, n])
		var text := "%s changed the next match to %s on %s" % [_sender_name(peer_id),
			size_text, MatchSetup.map_title(current_map())]
		for id in _peers:
			_notice.rpc_id(id, text, DarkRelay.UI_LINE)


## Sets the next match's map and team size (see rpc_lobby_settings). Returns
## true if anything changed.
func apply_lobby_settings(map: String, size: int) -> bool:
	if not map in MatchSetup.MAPS or size < 1 or size > MatchSetup.max_size_on(map):
		return false
	if size * MatchSetup.teams_on(map) < _human_count():
		return false
	if map == current_map() and size == seats_per_team():
		return false
	var teams_before := team_count()
	var size_before := seats_per_team()
	map_id = map
	team_size = size
	if size != size_before or team_count() != teams_before:
		_reseat()
	_forced_start = false
	for id in _peers:
		_peers[id].ready = false
	_update_countdown()
	_broadcast_lobby()
	print("DedicatedServer: next match is %dv%d on %s" % [size, size, MatchSetup.map_title(current_map())])
	return true


## Rebuilds the seats for a new team size. Players keep their seat if it
## still exists, else move to a free seat on their team, else to the team
## with fewest players.
func _reseat() -> void:
	_build_seats()
	var moved: Array = []
	var order: Array = _peers.keys()
	order.sort_custom(func(a, b): return _peers[a].joined_at < _peers[b].joined_at)
	for id in order:
		var p: Dictionary = _peers[id]
		if p.team >= 0 and p.team < _seats.size() and p.seat >= 0 and p.seat < _seats[p.team].size() \
				and _seats[p.team][p.seat] == 0:
			_seats[p.team][p.seat] = id
		else:
			moved.append(id)
	for id in moved:
		var p: Dictionary = _peers[id]
		var seat := -1
		if p.team >= 0 and p.team < _seats.size():
			seat = _seats[p.team].find(0)
		if seat >= 0:
			_seats[p.team][seat] = id
			p.seat = seat
		else:
			var spot := _free_seat_for_newcomer()
			if spot.is_empty():
				continue
			_seats[spot[0]][spot[1]] = id
			p.team = spot[0]
			p.seat = spot[1]


## Show teammates which champion we're thinking of ("" clears it).
@rpc("any_peer", "call_remote", "reliable")
func rpc_draft_hover(path: String) -> void:
	var peer_id := _lobby_sender()
	if peer_id == 0 or phase != PHASE_DRAFT or draft == null:
		return
	var champ: ChampionData = null if path == "" else load_champion(path)
	if path != "" and champ == null:
		return
	draft.hover(_peers[peer_id].team, _peers[peer_id].seat, champ)


## Lock a ban or a pick, whichever the draft asks of us now.
@rpc("any_peer", "call_remote", "reliable")
func rpc_draft_lock(path: String) -> void:
	var peer_id := _lobby_sender()
	if peer_id == 0 or phase != PHASE_DRAFT or draft == null:
		return
	var why := draft.lock(_peers[peer_id].team, _peers[peer_id].seat, load_champion(path))
	if why != "":
		_notice.rpc_id(peer_id, why, Color(1.0, 0.8, 0.6))


## The player opened a Voyager with a Key during the draft: a fresh ticket
## for the same account shows what they own now.
@rpc("any_peer", "call_remote", "reliable")
func rpc_new_ticket(ticket: String) -> void:
	var peer_id := _lobby_sender()
	if peer_id == 0 or accounts == null or accounts.mode == "off" or not _peers[peer_id].has("account"):
		return
	var identity := accounts.tickets.verify(ticket, int(Time.get_unix_time_from_system()))
	if identity.get("account", "") != _peers[peer_id].account:
		return
	_peers[peer_id].progress = identity.progress
	if phase == PHASE_DRAFT and draft != null:
		_apply_locks(peer_id)
	_broadcast_lobby()


## What others see of a player's account: [badge id, badge note, level, title
## id, banner id, mastery rank with Voyager `d`], or [] for a guest.
static func _card_of(p: Dictionary, d: ChampionData = null) -> Array:
	var progress: Dictionary = p.get("progress", {})
	if progress.is_empty():
		return []
	var rank: int = progress.get("mastery", {}).get(d.resource_path.get_file().get_basename(), 0) if d != null else 0
	return [progress.badge, progress.note, progress.level, progress.get("title", ""), progress.get("banner", ""), rank]


## Tells the draft and the player which Voyagers they still have to unlock.
## Everything is open on The Spire (its Voyagers are dealt at random) and in
## event matches and drafts a referee runs.
func _apply_locks(peer_id: int) -> void:
	var p: Dictionary = _peers[peer_id]
	var locks := {}
	if accounts != null and draft != null and not draft.has_method("choices") and comp.event_match == "" and _referees.is_empty() and not captain_draft.is_loaded():
		locks = accounts.locks_for(p.get("progress", {}))
	draft.set_locked(p.team, p.seat, locks)
	_voyager_locks.rpc_id(peer_id, PackedStringArray(locks.keys()))


@rpc("any_peer", "call_remote", "reliable")
func rpc_draft_jammer(spot: int, confirm: bool) -> void:
	var id := _lobby_sender()
	if id != 0 and phase == PHASE_DRAFT and draft != null and _peers.has(id):
		draft.place_jammer(_peers[id].team, _peers[id].seat, spot, confirm)


@rpc("any_peer", "call_remote", "reliable")
func rpc_draft_jammer_ping(spot: int) -> void:
	var id := _lobby_sender()
	if id == 0 or phase != PHASE_DRAFT or draft == null:
		return
	var team: int = _peers[id].team
	var ping := draft.jammer_ping(team, _peers[id].seat, spot)
	if ping.is_empty():
		return
	for peer in _peers:
		if _peers[peer].team == team:
			var state := draft.state_for_seat(team, _peers[peer].seat)
			if ranked != null:
				_mark_ranked_draft(state, _peers[peer].get("account", ""))
			state["jammer"]["ping"] = ping
			_draft.rpc_id(peer, state)


@rpc("any_peer", "call_remote", "reliable")
func rpc_draft_reactor_page(page: Dictionary) -> void:
	var peer_id := _lobby_sender()
	if peer_id == 0 or phase != PHASE_DRAFT or draft == null:
		return
	var why := draft.set_reactor_page(_peers[peer_id].team, _peers[peer_id].seat, page)
	if why != "":
		_notice.rpc_id(peer_id, why, Color(1.0, 0.8, 0.6))
	else:
		_draft_dirty = true


## Our two utility spells (ids, D then F), any time until the draft ends.
@rpc("any_peer", "call_remote", "reliable")
func rpc_draft_spells(ids: Array) -> void:
	var peer_id := _lobby_sender()
	if peer_id == 0 or phase != PHASE_DRAFT or draft == null or ids.size() > 4:
		return
	var why := draft.set_spells(_peers[peer_id].team, _peers[peer_id].seat, ids)
	if why != "":
		_notice.rpc_id(peer_id, why, Color(1.0, 0.8, 0.6))


## One byte per physical seat in team order. Vacant seats play as bots.
func _seat_loads() -> PackedByteArray:
	var values := PackedByteArray()
	values.resize(seats_per_team() * team_count())
	values.fill(100)
	for p in _peers.values():
		if p.team >= 0 and p.seat >= 0 and p.seat < seats_per_team() and p.team < team_count():
			values[p.team * seats_per_team() + p.seat] = 100 if p.loaded else p.get("load_pct", 0)
	return values


func _broadcast_load_progress(released: bool) -> void:
	_next_load_update = Time.get_ticks_msec() + 250
	var values := _seat_loads()
	if not released and values == _sent_load_progress:
		return
	_sent_load_progress = values
	for id in _peers:
		_load_progress.rpc_id(id, _load_round, values, not released)
	for id in _spectators:
		if id != RECORDER_ID:
			var holding := not released and (spectator_delay <= 0.0 or _sees_live(id))
			_send(id, &"_load_progress", [_load_round, values, holding])


@rpc("any_peer", "call_remote", "unreliable")
func rpc_load_progress(round_id: int, percent: int) -> void:
	if not is_server or _load_left < 0 or round_id != _load_round:
		return
	var p: Dictionary = _peers.get(multiplayer.get_remote_sender_id(), {})
	if not p.is_empty() and not p.loaded:
		p.load_pct = clampi(percent, int(p.get("load_pct", 0)), 99)


@rpc("authority", "call_remote", "reliable")
func _load_progress(round_id: int, values: PackedByteArray, holding: bool) -> void:
	if round_id == load_round:
		seat_load_progress = values
		load_holding = holding
		loading_changed.emit()


func send_load_progress(percent: int) -> void:
	var now := Time.get_ticks_msec()
	if not replaying and not spectating and load_holding and now >= _next_load_send:
		_next_load_send = now + 250
		rpc_load_progress.rpc_id(1, load_round, clampi(percent, 0, 99))


## The client has loaded the match scene.
@rpc("any_peer", "call_remote", "reliable")
func rpc_loaded() -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if _peers.has(peer_id):
		_peers[peer_id].loaded = true
		_peers[peer_id].load_pct = 100
		if phase == PHASE_MATCH and _peers[peer_id].erase("awaiting_control"):
			_take_control(peer_id)


## Log receipt before order validation (paused, throttled and otherwise rejected
## requests still matter to the referee). Never record spectator or lobby traffic.
func _log_player_order(order: String, args: Dictionary) -> void:
	if _orders == null or phase != PHASE_MATCH or not is_server:
		return
	var peer := multiplayer.get_remote_sender_id()
	if _peers.has(peer):
		var player: Dictionary = _peers[peer]
		var target_visible = null
		if order == "attack":
			var target = _units_by_id.get(args.target_id)
			if is_instance_valid(target):
				target_visible = target.team == player.team or (target.alive and Game.can_see(player.team, target))
		_orders.record(peer, player.team, player.seat, order, args, Game.match_time, target_visible)


@rpc("any_peer", "call_remote", "reliable")
func rpc_move(pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("move", {"pos": pos})
	var c = _order_champ(false)
	if c != null and _ok_pos(pos):
		c.order_move(_ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_attack(target_id: int) -> void:
	if _orders != null:
		_log_player_order("attack", {"target_id": target_id})
	var c = _order_champ()
	if c == null:
		return
	var t = _units_by_id.get(target_id)
	# Same rule as PlayerController: only enemies your team can see.
	if t == null or not is_instance_valid(t) or not t.alive or not t.targetable:
		return
	if t.team == c.team or not Game.can_see(c.team, t):
		return
	c.order_attack(t)


## Attack-move to a ground point: the server walks the champion there and
## picks up enemies in attack range on the way (Champion.order_attack_move).
@rpc("any_peer", "call_remote", "reliable")
func rpc_attack_move(pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("attack_move", {"pos": pos})
	var c = _order_champ()
	if c != null and _ok_pos(pos):
		c.order_attack_move(_ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_stop() -> void:
	if _orders != null:
		_log_player_order("stop", {})
	var c = _order_champ(false)
	if c != null:
		c.stop()


@rpc("any_peer", "call_remote", "reliable")
func rpc_cast(key: String, pos: Vector2, shift_request := 0, charge_request := 0) -> void:
	if _orders != null:
		_log_player_order("cast", {"key": key, "pos": pos, "shift_request": shift_request})
	# A rejected shift also needs an acknowledgement, including while paused.
	if is_server and (shift_request > 0 or charge_request > 0):
		var peer_id := multiplayer.get_remote_sender_id()
		if _peers.has(peer_id):
			if shift_request > 0:
				_peers[peer_id]["druid_shift_ack"] = shift_request
			if charge_request > 0:
				_peers[peer_id]["charge_ack"] = charge_request
	var c = _order_champ()
	if c != null and _ok_pos(pos) and c.abilities.has(key):
		c.cast(key, _ground(pos))


## Direction updates are disposable. The server still owns the release time.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func rpc_charge_aim(key: String, pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("charge_aim", {"key": key, "pos": pos})
	var c = _order_champ(false)
	if c != null and not key.is_empty() and c.charging_key == key and _ok_pos(pos):
		c.update_charge_aim(_ground(pos))


## A hold-to-charge ability's key came up (Reel In): fire the charge,
## aimed at `pos`. Pressing it was an ordinary rpc_cast.
@rpc("any_peer", "call_remote", "reliable")
func rpc_release_charge(key: String, pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("release_charge", {"key": key, "pos": pos})
	var c = _order_champ()
	if c != null and _ok_pos(pos) and c.charging_key == key:
		c.release_charge(_ground(pos))


## Use the held active at `index` in inventory.active_items().
@rpc("any_peer", "call_remote", "reliable")
func rpc_use_active(index: int, pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("use_active", {"index": index, "pos": pos})
	var c = _order_champ()
	if c != null and _ok_pos(pos) and index >= 0 and index < Shop.rules().max_active_items:
		c.use_active(index, _ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_level_ability(key: String) -> void:
	if _orders != null:
		_log_player_order("level_ability", {"key": key})
	var c = _order_champ()
	if c != null and c.base_abilities.has(key):
		c.order_level_ability(key)


@rpc("any_peer", "call_remote", "reliable")
func rpc_pick_talent(index: int) -> void:
	if _orders != null:
		_log_player_order("pick_talent", {"index": index})
	var c = _order_champ()
	if c != null:
		c.order_pick_talent(index)


## Spends a leftover skill point on a stat (data/stat_points.tres).
@rpc("any_peer", "call_remote", "reliable")
func rpc_stat_point(index: int) -> void:
	if _orders != null:
		_log_player_order("stat_point", {"index": index})
	var c = _order_champ()
	if c != null:
		c.order_stat_point(index)


## Takes stat `index` (0 or 1) offered by the last Forge Core.
@rpc("any_peer", "call_remote", "reliable")
func rpc_forge_pick(index: int) -> void:
	if _orders != null:
		_log_player_order("forge_pick", {"index": index})
	var c = _order_champ()
	if c != null and index >= 0 and index < 2:
		c.order_forge_pick(index)


## G: recapture a ruin, use a stored relay cell or pick up the salvage. The answer comes back
## as a notice when it didn't work.
@rpc("any_peer", "call_remote", "reliable")
func rpc_interact() -> void:
	if _orders != null:
		_log_player_order("interact", {})
	var c = _order_champ()
	if c == null:
		return
	if KitZone.use_near(c):
		return
	var why := "Nothing to interact with here"
	if Game.team_systems != null:
		why = Game.team_systems.interact(c)
	if why != "":
		_notice.rpc_id(multiplayer.get_remote_sender_id(), why, Color(0.85, 0.87, 0.92))


## Pay for a calldown after server-side validation of the caller and target.
## Answers with a notice if it didn't start.
@rpc("any_peer", "call_remote", "reliable")
func rpc_team_buff(index: int, point := Vector3.INF, lane_index := -1) -> void:
	if _orders != null:
		_log_player_order("team_buff", {"index": index})
	var c = _order_champ()
	if c == null:
		return
	var ts = Game.team_systems
	var why := "Ordnance is only available on Relay Prime"
	if ts != null:
		why = "Unknown Ordnance option" if index < 0 or index >= ts.buffs.size() else ts.activate_buff(c, ts.buffs[index], point, lane_index)
	if why != "":
		_notice.rpc_id(multiplayer.get_remote_sender_id(), why, Color(0.85, 0.87, 0.92))


## 5: use the relic's active. The server always answers with Relics.use_active's
## line ("" when it fired), as the HUD does offline.
@rpc("any_peer", "call_remote", "reliable")
func rpc_relic_active() -> void:
	if _orders != null:
		_log_player_order("relic_active", {})
	var c = _order_champ()
	if c == null:
		return
	var why := Relics.use_active(c)
	if why != "":
		_notice.rpc_id(multiplayer.get_remote_sender_id(), why, Color(0.85, 0.87, 0.92))


## Picks relic `index` from the loadout during the pick window after a
## first Relay Gate win.
@rpc("any_peer", "call_remote", "reliable")
func rpc_pick_relic(index: int) -> void:
	if _orders != null:
		_log_player_order("pick_relic", {"index": index})
	var c = _order_champ()
	if c != null and c.relic_choice_pending:
		c.order_pick_relic(index)


@rpc("any_peer", "call_remote", "reliable")
func rpc_place_ward(pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("place_ward", {"pos": pos})
	var c = _order_champ()
	if c != null and _ok_pos(pos):
		c.order_place_ward(_ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_place_null_buoy(pos: Vector2, item_id: String) -> void:
	if _orders != null:
		_log_player_order("place_null_buoy", {"pos": pos, "item_id": item_id})
	var c = _order_champ()
	if c != null and _ok_pos(pos):
		c.order_place_null_buoy(_ground(pos), item_id)


## T then a click (5v5): base teleport to the destination nearest `pos`.
## The server checks everything (open, in the fountain, no cell, a
## destination) and answers with a notice if it didn't start.
@rpc("any_peer", "call_remote", "reliable")
func rpc_base_teleport(pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("base_teleport", {"pos": pos})
	var c = _order_champ()
	if c == null or not _ok_pos(pos):
		return
	var why := "Base Teleport is unavailable on this map"
	if Game.team_systems != null:
		why = Game.team_systems.start_teleport(c, _ground(pos))
	if why != "":
		_notice.rpc_id(multiplayer.get_remote_sender_id(), why, Color(0.85, 0.87, 0.92))


@rpc("any_peer", "call_remote", "reliable")
func rpc_recall() -> void:
	if _orders != null:
		_log_player_order("recall", {})
	var c = _order_champ()
	if c != null:
		c.start_recall()


@rpc("any_peer", "call_remote", "reliable")
func rpc_buy(item_id: String) -> void:
	if _orders != null:
		_log_player_order("buy", {"item_id": item_id})
	var c = _order_champ()
	if c != null and item_id.length() <= MAX_ITEM_ID_LENGTH:
		c.order_buy(item_id)


@rpc("any_peer", "call_remote", "reliable")
func rpc_sell(slot: int) -> void:
	if _orders != null:
		_log_player_order("sell", {"slot": slot})
	var c = _order_champ()
	if c != null and slot >= 0 and slot <= Inventory.WARD_SLOT:
		c.order_sell(slot)


## Number key on a consumable's slot: drink one.
@rpc("any_peer", "call_remote", "reliable")
func rpc_use_consumable(item_id: String) -> void:
	if _orders != null:
		_log_player_order("use_consumable", {"item_id": item_id})
	var c = _order_champ()
	if c != null and item_id.length() <= MAX_ITEM_ID_LENGTH:
		c.order_use_consumable(item_id)


## Dragging an item on the item bar: swap two item slots (0-5).
@rpc("any_peer", "call_remote", "reliable")
func rpc_swap_slots(a: int, b: int) -> void:
	if _orders != null:
		_log_player_order("swap_slots", {"a": a, "b": b})
	var c = _order_champ()
	if c != null and a >= 0 and b >= 0 and a < Inventory.ITEM_SLOTS and b < Inventory.ITEM_SLOTS:
		c.order_swap_slots(a, b)


@rpc("any_peer", "call_remote", "reliable")
func rpc_undo() -> void:
	if _orders != null:
		_log_player_order("undo", {})
	var c = _order_champ()
	if c != null:
		c.order_undo()


# ================================================================ hosting

## "Host game": starts a dedicated server in the background, as a second copy
## of this game (headless, so no window). The host then joins it on 127.0.0.1
## like everyone else. Returns the process id, or 0 if it couldn't start.
## `map` is a MatchSetup.MAP_* id ("" picks by team size).
## `record`: save each match as a replay in this game's replays folder.
func host_local_server(server_port: int, size: int, map := "", record := false) -> int:
	stop_local_server()
	var args := PackedStringArray()
	if OS.has_feature("editor") or not OS.has_feature("template"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	# Its own log: two games writing one godot.log garble it.
	args.append_array(["--log-file", ProjectSettings.globalize_path("user://logs/hosted_server.log")])
	args.append_array(["--headless", "--", "--server", "--port=%d" % server_port, "--team-size=%d" % size])
	if map != "":
		args.append("--map=" + map)
	if record:
		args.append("--record")
	var pid := OS.create_process(OS.get_executable_path(), args)
	hosted_pid = maxi(pid, 0)
	return hosted_pid


## Stops the server started by host_local_server, if any.
func stop_local_server() -> void:
	if hosted_pid > 0:
		OS.kill(hosted_pid)
		hosted_pid = 0


func _notification(what: int) -> void:
	# Don't leave a hosted server running after the game closes.
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		stop_local_server()
		# A server closing mid-match still saves the replay so far.
		_stop_recording()


# ===================================================================== client

var _join_generation := 0
const MATCH_GONE := "That match is no longer running."
var expected_match := ""
## A captain draft to load once we are in the lobby: {code, play}. Set it after
## start_client, with want_spectate on. No lobby shows before it is loaded.
var want_draft := {}
var _draft_asked := false
var _join_ticket := ""
## host:port of the server we joined, for a fresh ticket (refresh_ticket).
var _joined := ""
# A guest can reconnect during this client session. Never reuse a proof
# with a different server or expose it in lobby or spectator messages.
var _guest_proofs := {}


## Connects to a server. Listen for `lobby_received` and `draft_received`
## (send_ready, send_lock...), then wait for `welcomed`.
func start_client(address: String, server_port := DEFAULT_PORT) -> Error:
	leave()
	_joined = "%s:%d" % [address.to_lower(), server_port]
	if AccountSession.signed_in():
		_connect_with_ticket(address, server_port, _join_generation)
		return OK
	return _dial(address, server_port)


func _connect_with_ticket(address: String, server_port: int, generation: int) -> void:
	var ticket := await AccountSession.join_ticket(self, "%s:%d" % [address.to_lower(), server_port])
	if generation != _join_generation:
		return
	_join_ticket = ticket
	if _dial(address, server_port) != OK:
		_on_server_gone()


func _dial(address: String, server_port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := open_client(peer, address, server_port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
		multiplayer.server_disconnected.connect(_on_server_gone)
		multiplayer.connection_failed.connect(_on_server_gone)
	return OK


## Disconnects (if connected) and forgets everything the server sent.
func leave() -> void:
	if is_server:
		return
	_join_generation += 1
	expected_match = ""
	want_draft = {}
	_draft_asked = false
	_join_ticket = ""
	replaying = false
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_clear_client_state()


func _clear_client_state() -> void:
	tape = null
	load_holding = false
	load_round = 0
	_next_load_send = 0
	seat_load_progress.clear()
	replay_reset.emit()
	display_spectator_delay = 0.0
	my_champ_id = 0
	my_team = -1
	Game.team_labels = ["", "", ""]
	Game.paused = false
	spectating = false
	watch_ready = false
	lobby = {}
	draft_state = {}
	voyager_locks = {}
	_reset_world_messages(false)
	known_units.clear()
	_snap_rows.clear()
	_private_whole = {}
	_private_seq = -1
	_private_key_seq = {}
	_private_have_whole = false
	last_roster = []
	winner_team = -1
	final_match_seconds = 0.0
	surrender_state = {}
	final_stats = []


func _on_connected() -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null:
		var server := enet.get_peer(1)
		if server != null:
			server.set_timeout(PEER_TIMEOUT_LIMIT, SERVER_TIMEOUT_MIN_MS, SERVER_TIMEOUT_MS)
	var ticket := _join_ticket
	_join_ticket = ""
	connected_to_server.emit()
	var fingerprint := TournamentFingerprint.identity()
	var name_hint := AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()
	if want_spectate:
		rpc_spectate.rpc_id(1, PROTOCOL_VERSION, name_hint, join_password, fingerprint[0], fingerprint[1], ticket)
	elif expected_match != "":
		rpc_hello.rpc_id(1, PROTOCOL_VERSION, name_hint, join_password, fingerprint[0], fingerprint[1], ticket, expected_match)
	elif ticket.is_empty():
		if not _guest_proofs.has(_joined):
			_guest_proofs[_joined] = Crypto.new().generate_random_bytes(16).hex_encode()
		rpc_hello.rpc_id(1, PROTOCOL_VERSION, name_hint, join_password, fingerprint[0], fingerprint[1], GUEST_TICKET + _guest_proofs[_joined])
	else:
		rpc_hello.rpc_id(1, PROTOCOL_VERSION, name_hint, join_password, fingerprint[0], fingerprint[1], ticket)


## Shows the server what our account owns now (after opening a Voyager with a
## Key in Voyager select).
func refresh_ticket() -> bool:
	var generation := _join_generation
	var ticket := await AccountSession.join_ticket(self, _joined)
	if ticket != "" and generation == _join_generation and is_client():
		rpc_new_ticket.rpc_id(1, ticket)
		return true
	return false


## ENet's smoothed round trip to the server in milliseconds (0 offline).
func round_trip_ms() -> float:
	return _peer_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)


## Client: the round trip without its slow moments, in ms. ENet sets this once
## every few seconds to the lowest that round_trip_ms reached meanwhile, so one
## hitch such as loading doesn't raise it, and a connection that really gets
## slower shows here some seconds later.
func steady_round_trip_ms() -> float:
	return _peer_statistic(ENetPacketPeer.PEER_LAST_ROUND_TRIP_TIME)


func _peer_statistic(what: ENetPacketPeer.PeerStatistic) -> float:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or is_server:
		return 0.0
	var peer := enet.get_peer(1)
	return float(peer.get_statistic(what)) if peer != null else 0.0


func _on_server_gone() -> void:
	_clear_client_state()
	disconnected.emit()


## Order helpers for client code (NetChampion). Positions are on the ground
## plane: x along the lane, y = world z.
func send_seat(team: int, seat: int) -> void: rpc_lobby_seat.rpc_id(1, team, seat)
func send_spectate(on: bool) -> void: rpc_lobby_spectate.rpc_id(1, on)
func send_pause(on: bool) -> void: rpc_pause.rpc_id(1, on)
func send_surrender(yes: bool) -> void: rpc_surrender.rpc_id(1, yes)
func send_lobby_rules(rules: Dictionary) -> void: rpc_lobby_rules.rpc_id(1, rules)
func send_first_selection(choice: String) -> void: rpc_first_selection.rpc_id(1, choice)
func send_series_reset() -> void: rpc_series_reset.rpc_id(1)
func send_ready(on: bool) -> void: rpc_lobby_ready.rpc_id(1, on)
func send_draft_remove() -> void: rpc_lobby_draft_remove.rpc_id(1)
func send_start() -> void: rpc_lobby_start.rpc_id(1)
func send_lobby_settings(map: String, size: int) -> void: rpc_lobby_settings.rpc_id(1, map, size)
func send_jammer_spot(spot: int) -> void: rpc_draft_jammer.rpc_id(1, spot, true)
func send_jammer_hover(spot: int) -> void: rpc_draft_jammer.rpc_id(1, spot, false)
func send_jammer_ping(spot: int) -> void: rpc_draft_jammer_ping.rpc_id(1, spot)
func send_hover(champion_path: String) -> void: rpc_draft_hover.rpc_id(1, champion_path)
func send_lock(champion_path: String) -> void: rpc_draft_lock.rpc_id(1, champion_path)
func send_spells(ids: Array) -> void: rpc_draft_spells.rpc_id(1, ids)
func send_reactor_page(page: Dictionary) -> void: rpc_draft_reactor_page.rpc_id(1, page)
func send_loaded() -> void: rpc_loaded.rpc_id(1)
func send_move(p: Vector3) -> void: rpc_move.rpc_id(1, Vector2(p.x, p.z))
func send_attack(target_id: int) -> void: rpc_attack.rpc_id(1, target_id)
func send_attack_move(p: Vector3) -> void: rpc_attack_move.rpc_id(1, Vector2(p.x, p.z))
func send_stop() -> void: rpc_stop.rpc_id(1)
func send_cast(key: String, p: Vector3, shift_request := 0, charge_request := 0) -> void:
	rpc_cast.rpc_id(1, key, Vector2(p.x, p.z), shift_request, charge_request)
func send_release_charge(key: String, p: Vector3) -> void: rpc_release_charge.rpc_id(1, key, Vector2(p.x, p.z))
func send_use_active(index: int, p: Vector3) -> void: rpc_use_active.rpc_id(1, index, Vector2(p.x, p.z))
func send_use_spell(index: int, p: Vector3) -> void: rpc_use_spell.rpc_id(1, index, Vector2(p.x, p.z))
func send_level_ability(key: String) -> void: rpc_level_ability.rpc_id(1, key)
func send_pick_talent(index: int) -> void: rpc_pick_talent.rpc_id(1, index)
func send_stat_point(index: int) -> void: rpc_stat_point.rpc_id(1, index)
func send_forge_pick(index: int) -> void: rpc_forge_pick.rpc_id(1, index)
func send_interact() -> void: rpc_interact.rpc_id(1)
func send_place_ward(p: Vector3) -> void: rpc_place_ward.rpc_id(1, Vector2(p.x, p.z))
func send_place_null_buoy(p: Vector3, item_id: String) -> void: rpc_place_null_buoy.rpc_id(1, Vector2(p.x, p.z), item_id)
func send_recall() -> void: rpc_recall.rpc_id(1)
func send_team_buff(index: int, point := Vector3.INF, lane_index := -1) -> void: rpc_team_buff.rpc_id(1, index, point, lane_index)
func send_relic_active() -> void: rpc_relic_active.rpc_id(1)
func send_pick_relic(index: int) -> void: rpc_pick_relic.rpc_id(1, index)
func send_base_teleport(p: Vector3) -> void: rpc_base_teleport.rpc_id(1, Vector2(p.x, p.z))
func send_buy(item_id: String) -> void: rpc_buy.rpc_id(1, item_id)
func send_sell(slot: int) -> void: rpc_sell.rpc_id(1, slot)
func send_undo() -> void: rpc_undo.rpc_id(1)
func send_use_consumable(item_id: String) -> void: rpc_use_consumable.rpc_id(1, item_id)
func send_swap_slots(a: int, b: int) -> void: rpc_swap_slots.rpc_id(1, a, b)


func send_ping(type: int, p: Vector3, target_id := 0) -> void: rpc_ping.rpc_id(1, type, Vector2(p.x, p.z), target_id)
func send_announce(kind: int, index: int, label: String) -> void: rpc_announce.rpc_id(1, kind, index, label)
func send_stroke(points: PackedVector2Array) -> void: rpc_draw_stroke.rpc_id(1, points)
func send_playtest_note(text: String, jpg: PackedByteArray, details: Dictionary) -> void:
	rpc_playtest_note.rpc_id(1, text, jpg, details)


## F3: a playtest note (ui/playtest_note.gd). The server adds what it knows
## (player name, Voyager, team, map, match clock, its own build), saves the
## note and screenshot with PlaytestReports (/opt/moba/main/playtest_reports
## on the VPS), prints one line to the log and tells the sender it arrived.
## One note per peer every PlaytestReports.COOLDOWN seconds (a little slack for
## lag); the client details are capped and only a few keys are kept.
@rpc("any_peer", "call_remote", "reliable")
func rpc_playtest_note(text: String, jpg: PackedByteArray, details: Dictionary) -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id):
		return
	var p: Dictionary = _peers[peer_id]
	var now := Time.get_ticks_msec()
	if p.has("note_at") and now - int(p.note_at) < int((PlaytestReports.COOLDOWN - 2.0) * 1000.0):
		_notice.rpc_id(peer_id, "Playtest note not saved: one every %d seconds." % int(PlaytestReports.COOLDOWN), Color(1.0, 0.8, 0.6))
		return
	var body := PlaytestReports.clean_text(text)
	if body == "":
		return
	p.note_at = now
	var d := {"Player": p.get("name", "?")}
	var c = p.get("champ")
	if c != null and is_instance_valid(c):
		d["Voyager"] = c.data.display_name
	if int(p.get("team", -1)) >= 0:
		d["Team"] = Game.team_name(int(p.team))
	d["Map"] = MatchSetup.map_title(current_map()) if phase != PHASE_MATCH else Game.map_name()
	if phase == PHASE_MATCH:
		d["Match time"] = PlaytestReports.clock_text(Game.match_time)
		d["Phase"] = "post-game" if Game.game_over else "match"
	else:
		d["Phase"] = str(phase)
	d["Server build"] = FeedbackReport.game_version()
	for k in ["Client build", "Client OS"]:
		if details.has(k):
			d[k] = str(details[k]).left(120)
	var path := PlaytestReports.save(body, d, jpg, false)
	if path == "":
		_notice.rpc_id(peer_id, "The server couldn't save your playtest note.", Color(1.0, 0.6, 0.5))
		return
	_pending_indexes[path.get_base_dir()] = true
	print("DedicatedServer: playtest note from %s (%s, %s, %s): %s -> %s" % [d.Player, d.get("Voyager", "no Voyager"),
		d.Map, d.get("Match time", d.Phase), body.replace("\n", " "), path.get_file()])
	_notice.rpc_id(peer_id, "Playtest note sent. Thanks!", DarkRelay.UI_LINE)


## V / Alt + click: a ping for the sender's team. It has its own spam limit
## (data/ping_rules.tres), not the order budget, and is passed on to that
## team only (_on_ping_placed). Dead players can ping too. `target_id`: an
## enemy unit the ping follows (0 for none; dropped unless the team sees it).
@rpc("any_peer", "call_remote", "reliable")
func rpc_ping(type: int, pos: Vector2, target_id := 0) -> void:
	if _orders != null:
		_log_player_order("ping", {"type": type, "pos": pos, "target_id": target_id})
	if not is_server or phase != PHASE_MATCH or Game.game_over:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id) or not Pings.valid_type(type) or not _ok_pos(pos):
		return
	var c = _peers[peer_id].champ
	if c == null or not is_instance_valid(c):
		return
	var pings := Pings.ensure()
	if not pings.take_token(c, pings.rules.server_slack):
		return
	pings.place(c.team, type, _ground(pos), c.unit_name, false, c, peer_id, _units_by_id.get(target_id) if target_id > 0 else null)


## Alt + left-click on a HUD box (core/smart_pings.gd): the server words the
## announcement from its own Champion and sends it to the whole team, the
## sender included. Shares the ping spam limit.
@rpc("any_peer", "call_remote", "reliable")
func rpc_announce(kind: int, index: int, label: String) -> void:
	if _orders != null:
		_log_player_order("announce", {"kind": kind, "index": index})
	if not is_server or phase != PHASE_MATCH or Game.game_over:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id) or not SmartPings.valid_kind(kind) or label.length() > 64:
		return
	var c = _peers[peer_id].champ
	if c == null or not is_instance_valid(c):
		return
	var text := SmartPings.describe(c, kind, index, label)
	if text == "" or not Pings.ensure().take_token(c, Pings.ensure().rules.server_slack):
		return
	for p in _team_peers(c.team):
		_announce.rpc_id(p, c.unit_name, text)


## Ctrl + left-drag on the minimap: a stroke for the sender's team, with its
## own spam bucket (data/ping_rules.tres), passed on by _on_stroke_placed.
@rpc("any_peer", "call_remote", "reliable")
func rpc_draw_stroke(points: PackedVector2Array) -> void:
	if not is_server or phase != PHASE_MATCH or Game.game_over:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var pings := Pings.ensure()
	if not _peers.has(peer_id) or points.size() < 2 or points.size() > pings.rules.stroke_max_points:
		return
	var c = _peers[peer_id].champ
	if c == null or not is_instance_valid(c):
		return
	points = Pings.clean_stroke(points, pings.rules.stroke_max_points)
	if points.size() < 2 or not pings.take_token(c, pings.rules.server_slack, true):
		return
	pings.place_stroke(c.team, points, c.unit_name, peer_id)


## D / F: utility spell `index` (0 or 1). Revive works while dead. The
## server says why if the spell did nothing.
@rpc("any_peer", "call_remote", "reliable")
func rpc_use_spell(index: int, pos: Vector2) -> void:
	if _orders != null:
		_log_player_order("use_spell", {"index": index, "pos": pos})
	var c = _order_champ()
	if c == null or not _ok_pos(pos) or index < 0 or index >= c.spells.size():
		return
	if not c.use_spell(index, _ground(pos)) and c.last_spell_error != "":
		_notice.rpc_id(multiplayer.get_remote_sender_id(), c.last_spell_error, Color(1.0, 0.8, 0.6))


# ------------------------------------------------- server -> client messages

## Asks the lobby for the captain draft we came to load, and holds back what
## the lobby says until it is there.
func _waits_for_draft(info: Dictionary) -> bool:
	if want_draft.is_empty():
		return false
	if info.get("phase", "") != PHASE_LOBBY:
		rejected.emit(LoadedDraft.PLAYING)
		return true
	var there: bool = info.get("loaded", {}).get("code", "") == want_draft.code and info.get("spectator", false) != want_draft.play
	if there:
		want_draft = {}
	elif not _draft_asked:
		_draft_asked = true
		rpc_lobby_draft.rpc_id(1, want_draft.code, want_draft.play)
	return not there


@rpc("authority", "call_remote", "reliable")
func _lobby(info: Dictionary) -> void:
	if tape != null and tape.holds(&"_lobby", [info]):
		return
	if _waits_for_draft(info):
		return
	lobby = info
	if info.get("results_left", -1.0) >= 0.0:
		results_time = info.results_left
	spectating = info.get("spectator", false)
	var c: Dictionary = info.get("comp", {})
	Game.team_labels = c.get("team_names", ["", "", ""]).duplicate()
	if tape == null or not tape.on_air:
		Game.paused = bool(c.get("paused", false))
	if info.get("phase", "") == PHASE_LOBBY:
		# Back in the lobby: the last match and draft are over.
		my_champ_id = 0
		watch_ready = false
		draft_state = {}
		_reset_world_messages(false)
		known_units.clear()
		_snap_rows.clear()
		_private_whole = {}
		_private_seq = -1
		_private_key_seq = {}
		_private_have_whole = false
		winner_team = -1
		final_match_seconds = 0.0
		final_stats = []
	lobby_received.emit(info)


## Broadcast metadata is live even while the game feed is buffered.
@rpc("authority", "call_remote", "reliable")
func _delay_setting(seconds: float) -> void:
	display_spectator_delay = seconds


@rpc("authority", "call_remote", "reliable")
func _draft(state: Dictionary) -> void:
	draft_state = state
	draft_received.emit(state)


@rpc("authority", "call_remote", "reliable")
func _voyager_locks(paths: PackedStringArray) -> void:
	voyager_locks = {}
	for path in paths:
		voyager_locks[path] = true
	draft_received.emit(draft_state)


@rpc("authority", "call_remote", "reliable")
func _welcome(champ_id: int, team: int, round_id := 0, holding := false, progress := PackedByteArray()) -> void:
	tape = LiveTape.new() if champ_id == 0 and not replaying and SpectatorApp.on() else null
	load_round = round_id
	load_holding = holding
	seat_load_progress = progress
	_next_load_send = 0
	replay_reset.emit()
	# A new match (first join, or the server restarted): drop the old one's units.
	_reset_world_messages(true)
	known_units.clear()
	_snap_rows.clear()
	_private_whole = {}
	_private_seq = -1
	_private_key_seq = {}
	_private_have_whole = false
	last_roster = []
	winner_team = -1
	final_match_seconds = 0.0
	surrender_state = {}
	final_stats = []
	my_champ_id = champ_id
	my_team = team
	# No champion: we watch this match as a spectator.
	watch_ready = champ_id == 0
	welcomed.emit(champ_id, team)


@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	rejected.emit(reason)


## The ranked match is over or was called off, and the server closes.
@rpc("authority", "call_remote", "reliable")
func _ranked_over(message: String) -> void:
	ranked_over.emit(message)


@rpc("authority", "call_remote", "reliable")
func _spawn(spawns: Array) -> void:
	if tape != null and tape.holds(&"_spawn", [spawns]):
		return
	for d in spawns:
		known_units[d.id] = d
	units_spawned.emit(spawns)


@rpc("authority", "call_remote", "reliable")
func _gone(ids: PackedInt32Array) -> void:
	if tape != null and tape.holds(&"_gone", [ids]):
		return
	for id in ids:
		known_units.erase(id)
		_snap_rows.erase(id)
	units_gone.emit(ids)


## Rows may mention a unit whose spawn event hasn't arrived yet (different
## channels); skip those rows until it does. One tick can come in several
## messages; each holds whole rows. `me` is empty except in private updates.
@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(tick: int, packed: PackedByteArray) -> void:
	if tape != null and tape.holds(&"_snapshot", [tick, packed]):
		return
	last_snapshot_tick = tick
	snapshot_received.emit(tick, unpack_rows(packed, _snap_rows), {})


## Reads rows packed by _pack_row. A row that only carries some fields is
## filled in from `cache` (net id -> last whole row), which is updated; a
## partial row for a unit with no cached row is skipped until a whole one.
static func unpack_rows(packed: PackedByteArray, cache: Dictionary) -> Array:
	var rows := []
	var at := 0
	while at + 4 <= packed.size():
		var id := packed.decode_u16(at)
		at += 2
		if id & 0x8000:
			if at + 4 > packed.size():
				break
			id = ((id & 0x7FFF) << 16) | packed.decode_u16(at)
			at += 2
		var mask := packed.decode_u16(at)
		at += 2
		if mask & ~ROW_ALL:
			break
		# Most packets have space for a full payload. Only check field
		# widths near the end, before decoding or touching the cache.
		if packed.size() - at < 23:
			var needed := 0
			for bit in 11:
				if mask & (1 << bit):
					needed += ROW_WIDTHS[bit]
			if at + needed > packed.size():
				break
		var r: Array = cache.get(id, [])
		var whole := mask == ROW_ALL
		if r.is_empty():
			r = [id, 0.0, 0.0, 0.0, 0.0, 1.0, 0, 0.0, 0, 0, 0, 0]
		else:
			r = r.duplicate()
		if mask & 1:
			r[1] = packed.decode_s16(at) / POS_SCALE; at += 2
		if mask & 2:
			r[2] = packed.decode_s16(at) / POS_SCALE; at += 2
		if mask & 4:
			r[3] = packed.decode_s16(at) / ANGLE_SCALE; at += 2
		if mask & 8:
			r[4] = float(packed.decode_u16(at)); at += 2
		if mask & 16:
			r[5] = float(packed.decode_u16(at)); at += 2
		if mask & 32:
			r[6] = packed.decode_u32(at); at += 4
		if mask & 64:
			r[7] = float(packed.decode_u16(at)); at += 2
		if mask & 128:
			r[8] = packed.decode_u8(at); at += 1
		if mask & 256:
			r[9] = packed.decode_u8(at); at += 1
		if mask & 512:
			r[10] = packed.decode_u32(at); at += 4
		if mask & 1024:
			r[11] = packed.decode_u8(at); at += 1
		if whole or cache.has(id):
			cache[id] = r
			rows.append(r)
	return rows


@rpc("authority", "call_remote", "unreliable_ordered")
func _private(me: Dictionary) -> void:
	var seq := int(me.get("_seq", _private_seq + 1))
	me.erase("_seq")
	if me.get("_whole", false):
		me.erase("_whole")
		# Give an absent window a sequence too, so a late delta cannot reopen it.
		if not me.has("recasts"):
			me["recasts"] = {}
		# Whole states come reliably on their own channel, so one can land
		# after newer changed-keys updates. Take its value for every key no
		# newer update has set (steady keys such as items or ranks may only
		# be in this whole state), and keep the newer values for the rest.
		var merged := {}
		for k in me:
			if int(_private_key_seq.get(k, -1)) <= seq:
				merged[k] = me[k]
				_private_key_seq[k] = seq
			else:
				merged[k] = _private_whole.get(k, me[k])
		for k in _private_whole:
			if not merged.has(k) and int(_private_key_seq.get(k, -1)) > seq:
				merged[k] = _private_whole[k]
		_private_whole = merged
		_private_have_whole = true
	else:
		# Changed keys: a key already set by a newer update (a whole state can
		# overtake this one) keeps its newer value.
		var changed := false
		for k in me:
			if int(_private_key_seq.get(k, -1)) < seq:
				_private_whole[k] = me[k]
				_private_key_seq[k] = seq
				changed = true
		if not _private_have_whole or not changed:
			return
	_private_seq = maxi(_private_seq, seq)
	snapshot_received.emit(0, [], _private_whole.duplicate())


## Whole private states and oversized deltas share the reliable channel.
@rpc("authority", "call_remote", "reliable")
func _private_full(me: Dictionary) -> void:
	_private(me)


## Spectators: the clock, knocked out teams and pool gold (_watch_state).
@rpc("authority", "call_remote", "unreliable_ordered")
func _watch(state: Dictionary) -> void:
	if tape != null and tape.holds(&"_watch", [state]):
		return
	last_watch_state = state
	watch_received.emit(state)


@rpc("authority", "call_remote", "reliable")
func _roster(msg: Dictionary) -> void:
	if tape != null and tape.holds(&"_roster", [msg]):
		return
	last_roster = merge_roster(last_roster, msg)
	roster_received.emit(last_roster)


@rpc("authority", "call_remote", "reliable")
func _effects(effects: Array) -> void:
	if tape != null and tape.holds(&"_effects", [effects]):
		return
	if _awaiting_world:
		_remember_world_event(&"effects", [effects])
	effects_received.emit(effects)


## This player's own combat text (visuals/combat_text.gd). Reliable, so
## the last-hit gold cue never goes missing.
@rpc("authority", "call_remote", "reliable")
func _combat_text_rpc(data: PackedInt32Array) -> void:
	if _awaiting_world:
		_remember_world_event(&"combat_text", [data])
	combat_text_received.emit(data)


@rpc("authority", "call_remote", "reliable")
func _died(victim_id: int, killer_id: int, shutdown: int) -> void:
	if tape != null and tape.holds(&"_died", [victim_id, killer_id, shutdown]):
		return
	if _awaiting_world:
		_remember_world_event(&"died", [victim_id, killer_id, shutdown])
	unit_died.emit(victim_id, killer_id, shutdown)


@rpc("authority", "call_remote", "reliable")
func _props(props: Dictionary) -> void:
	if tape != null and tape.holds(&"_props", [props]):
		return
	last_props = props
	props_received.emit(props)


@rpc("authority", "call_remote", "reliable")
func _notice(text: String, color: Color) -> void:
	if tape != null and tape.holds(&"_notice", [text, color]):
		return
	if _awaiting_world:
		_remember_world_event(&"notice", [text, color])
	notice_received.emit(text, color)


## Our team's surrender vote (SurrenderVote.view()), sent when it changes and
## once a second while it runs.
@rpc("authority", "call_remote", "reliable")
func _surrender_state(state: Dictionary) -> void:
	surrender_state = state
	surrender_received.emit(state)


@rpc("authority", "call_remote", "reliable")
func _ping(type: int, pos: Vector2, sender: String, label: String, target_id := 0) -> void:
	if _awaiting_world:
		_remember_world_event(&"ping", [type, Vector3(pos.x, 0.0, pos.y), sender, label, target_id])
	ping_received.emit(type, Vector3(pos.x, 0.0, pos.y), sender, label, target_id)


@rpc("authority", "call_remote", "reliable")
func _announce(sender: String, text: String) -> void:
	announce_received.emit(sender, text)


@rpc("authority", "call_remote", "reliable")
func _stroke(points: PackedVector2Array, sender: String) -> void:
	stroke_received.emit(points, sender)


@rpc("authority", "call_remote", "reliable")
func _match_over(team: int, stats: Array, results_seconds: float, duration: float, plays := false) -> void:
	if tape != null:
		tape.end()
	top_plays_coming = plays
	final_match_seconds = duration
	final_stats = stats
	results_time = results_seconds
	winner_team = team
	# Channel 3 can beat the result on channel 0. A welcome clears the
	# entire pieces dictionary, including anything waiting for this result.
	var early: Array = _top_play_pieces.get("early", [])
	_top_play_pieces.erase("early")
	if plays:
		for piece in early:
			_top_play(piece[0], piece[1], piece[2], piece[3], piece[4])
	match_over.emit(team)


## One piece of play `index` (of `count`), out of `parts`, on its own channel
## (net/top_plays_reel.gd). A `count` of 0: the match had none.
@rpc("authority", "call_remote", "reliable", 3)
func _top_play(index: int, count: int, part: int, parts: int, bytes: PackedByteArray) -> void:
	if replaying or bytes.size() > TopPlaysReel.PIECE:
		return
	if winner_team < 0:
		var early: Array = _top_play_pieces.get_or_add("early", [])
		if early.size() < TopPlays.COUNT * TopPlaysReel.MAX_PIECES:
			early.append([index, count, part, parts, bytes])
		return
	if count <= 0:
		top_plays_coming = false
		top_plays_changed.emit()
		return
	if count > TopPlays.COUNT or index != _next_top_play or index >= count or parts <= 0 or parts > TopPlaysReel.MAX_PIECES:
		return
	var got: Array = _top_play_pieces.get_or_add(index, [])
	if part != got.size():
		return
	got.append(bytes)
	if got.size() < parts:
		return
	var whole := PackedByteArray()
	for b in got:
		whole.append_array(b)
	_top_play_pieces.erase(index)
	var clip := TopPlays.unpack(whole)
	_next_top_play += 1
	if not clip.is_empty():
		top_plays.append(clip)
	top_plays_coming = _next_top_play < count
	top_plays_changed.emit()


## Enter / Shift+Enter in a match (ui/chat_box.gd): a chat line for the
## sender's team (Chat.TEAM) or every player (Chat.ALL). `quick` >= 0 sends
## quick chat line `quick` (Chat.QUICK) and ignores `text`. The server cleans
## the text, keeps the spam limit (Chat.take_token; a refused line gets a
## notice), logs it, and passes it to the players Chat.recipients() picks,
## the sender included. Spectators and the replay never get chat. Works
## while dead and after the match ends (results too).
@rpc("any_peer", "call_remote", "reliable")
func rpc_chat(scope: int, text: String, quick: int) -> void:
	if _closing or not is_server or (phase != PHASE_MATCH and phase != PHASE_RESULTS) or not Chat.valid_scope(scope):
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id):
		return
	var d: Dictionary = _peers[peer_id]
	var team := int(d.get("team", -1))
	if not Game.is_team(team):
		return
	var line := Chat.quick_line(quick) if quick >= 0 else Chat.clean_text(text)
	if line == "":
		return
	if not d.has("chat"):
		d["chat"] = {}
	# A little slack for lag, like pings.
	if not Chat.take_token(d.chat, Time.get_ticks_msec() / 1000.0, 0.2):
		_notice.rpc_id(peer_id, "Slow down: chat is limited to %d quick lines, then one every %.1f s." % [Chat.BURST, Chat.REFILL], Color(1.0, 0.8, 0.6))
		return
	var c = d.get("champ")
	var voyager: String = c.data.display_name if c != null and is_instance_valid(c) else ""
	var sender := str(d.get("name", "?"))
	print("DedicatedServer: chat [%s] %s (%s, %s): %s" % [Chat.scope_tag(scope), sender, voyager, Game.team_name(team), line])
	if quick < 0 and d.has("account") and _match_chat.size() < MATCH_CHAT_MAX:
		_match_chat.append({"t": snappedf(Game.match_time, 0.1), "all": scope == Chat.ALL, "account": d.account, "text": line})
	var teams := {}
	for id in _peers:
		teams[id] = int(_peers[id].get("team", -1))
	for id in Chat.recipients(scope, team, teams):
		_chat.rpc_id(id, scope, team, sender, voyager, line)


func send_chat(scope: int, text: String, quick := -1) -> void: rpc_chat.rpc_id(1, scope, text, quick)


@rpc("authority", "call_remote", "reliable")
func _chat(scope: int, team: int, sender: String, voyager: String, text: String) -> void:
	if _awaiting_world:
		_remember_world_event(&"chat", [scope, team, sender, voyager, text])
	chat_received.emit(scope, team, sender, voyager, text)
