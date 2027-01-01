class_name ReactorRules
extends Resource
## Numbers for the capture reactor (entities/capture_reactor.gd), the
## objective at the center of The Delta: stand in its ring with no enemy
## champion there to charge it for your team; the first team to fill it wins
## gold and stronger minion waves, and it reforms a few minutes later.
## Edit data/reactor_rules.tres to retune.

@export var display_name := "Reactor"
## Where it stands, for the feed line when it opens ("at the center").
@export var where := "at the center"
## How it looks: "reactor" (The Delta's caged column) or "beacon" (The
## Spire's mast with halo rings and a light beam for its holder).
@export_enum("reactor", "beacon") var look := "reactor"
## Sounds (audio/sfx/<name>.wav) when it opens and when a team captures it.
@export var open_sound := "relay_gate_spawn"
@export var captured_sound := "relay_gate_taken"
## Match time at which the reactor first opens.
@export var open_seconds := 480.0
## Radius of the capture ring, in meters.
@export var radius := 6.0
## Seconds of uncontested standing in the ring to capture it.
@export var capture_seconds := 20.0
## Each Voyager after the first that a team has alone in the ring charges it
## this much faster (0.25: two Voyagers x1.25, three x1.5).
@export var charge_per_extra_voyager := 0.0
## Charge a team loses per second while it isn't charging (nobody in the
## ring, or another team charging). Contested rings (two or more teams in
## it) freeze every team's charge.
@export var decay_per_second := 1.5
## Seconds after a capture until the reactor opens again.
@export var reform_seconds := 180.0
## Every team gets a feed line this many seconds before it opens (0: none).
@export var warning_seconds := 0.0

## It opens on the side of the team that has lost more towers, where that
## team's outer tower stood (CaptureReactor.sites, from the map), and in its
## usual place while both have lost as many. The spot is picked when the
## warning goes out, so everyone hears where to go.
@export var opens_by_trailing_team := false

@export_group("Reward")
## Gold paid to every champion of the capturing team (not skimmed into the pool).
@export var gold_each := 150
## Personal income per second from capture until reform.
@export var gold_per_sec := 0.0
## Gold added to the capturing team's pool.
@export var pool_gold := 150
## The capturing team's next minion waves (every lane) come out stronger.
@export var waves := 3
@export var minion_hp_mult := 1.35
@export var minion_damage_mult := 1.35
## Only a team that has lost more towers than the other gets those waves; a
## team that is level or ahead still gets the gold.
@export var waves_for_trailing_team_only := false
## While the captor holds it (until it opens again), the captor's units deal
## this much more damage to towers, gates and cores (0.15: +15%).
@export var structure_damage_bonus := 0.0
## While the captor holds it (until it opens again), enemy units within this
## many meters of it are revealed. 0: no reveal.
@export var reveal_radius := 0.0
