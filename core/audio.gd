extends Node
## Sound for the match. Autoloaded as "Audio".
##
## Listens to Game.fx (presentation events the simulation reports), Game's
## unit_died and match_ended, and the team systems' objective signals, and
## plays the matching sound from res://audio/sfx/<name>.wav (made by
## tools/sfx_gen/gen.py). Nothing here changes game state, so a dedicated
## server can run without it.
##
## Buses: Master, with SFX (world sounds), UI (clicks, gold, level-up),
## Music and Voice under it. Volumes are saved to user://audio_settings.cfg
## and edited in the F10 panel (ui/audio_settings.gd).
##
## World sounds play in 3D from where they happen. The listener sits on the
## ground under the middle of the screen, so what's on screen is loud and
## what's off screen fades. Enemy sounds hidden in the fog of war are not
## played, so sound never gives away what you can't see.
##
## Music and voice are hooks for now: drop files into res://audio/music/ and
## res://audio/voice/ (see the README in each) and they play.

## A sound started (tests and debug overlays listen).
signal played(sound: String)

const SFX_DIR := "res://audio/sfx/"
const MUSIC_DIR := "res://audio/music/"
const VOICE_DIR := "res://audio/voice/"
const SETTINGS_PATH := "user://audio_settings.cfg"
const AUDIO_EXT := ["ogg", "wav", "mp3"]

const BUSES := ["Master", "SFX", "UI", "Music", "Voice"]
const DEFAULT_VOLUME := {"Master": 0.8, "SFX": 1.0, "UI": 0.8, "Music": 0.6, "Voice": 1.0}

## A tower that keeps shooting you only warns again after this long without a shot.
const TOWER_WARNING_GAP_MS := 3000

var _tower_aim_ms := -100000

## Full volume within this many meters of the listener, then it falls off.
const NEAR_DISTANCE := 11.0
## Sounds farther away than this are not played at all.
const MAX_DISTANCE := 42.0
## Most sounds playing at once, and how long one voice line blocks the next
## from the same champion.
const MAX_VOICES := 40
const VOICE_COOLDOWN := 4.0
## A sound that has played this long (seconds) is only its tail, and gives
## up its voice when a new one needs it (_make_room).
const TAIL_AFTER := 0.7

## Per-sound mix: volume in dB, random pitch spread, and how many copies may
## play at once (extra copies are skipped, so a big teamfight stays clear).
const MIX := {
	"cast_skillshot": [-4.0, 0.06, 4], "cast_dash": [-4.0, 0.06, 4],
	"cast_area": [-5.0, 0.04, 4], "cast_empower": [-6.0, 0.05, 3],
	"cast_shield": [-6.0, 0.03, 3], "cast_ally_shield": [-6.0, 0.03, 3],
	"cast_ally_heal": [-7.0, 0.03, 3], "cast_engage_dash": [-4.0, 0.05, 3],
	"cast_hook": [-4.0, 0.05, 3], "cast_field": [-6.0, 0.04, 3],
	"cast_haste": [-7.0, 0.05, 3], "cast_repulse": [-3.0, 0.05, 3],
	"cast_blink": [-5.0, 0.06, 3], "cast_ally_amplify": [-7.0, 0.04, 3],
	"cast_stasis": [-7.0, 0.03, 2], "cast_ally_stasis": [-7.0, 0.03, 2],
	"cast_ally_dash": [-5.0, 0.05, 3], "cast_grapple": [-5.0, 0.05, 3],
	"cast_reveal": [-8.0, 0.03, 2], "cast_global_sight_cap": [-6.0, 0.02, 2],
	"cast_ult": [-3.0, 0.02, 2],
	# Passives that fire (the mix row for a Voyager's own
	# champions/<id>_passive[_<effect>] sound; passive_proc.wav is the soft
	# generic chime), roots, knock-ups, cleanses and cooldown resets (BETA reworks).
	"passive_proc": [-7.0, 0.04, 3], "root_hit": [-5.0, 0.05, 3], "knockup_hit": [-4.0, 0.05, 3],
	"silence_hit": [-6.0, 0.05, 2], "taunt_hit": [-5.0, 0.05, 2],
	"blind_hit": [-7.0, 0.05, 2], "grounded_hit": [-6.0, 0.05, 2],
	"cleanse": [-8.0, 0.03, 3], "cooldown_reset": [-6.0, 0.02, 2],
	"area_land": [-4.0, 0.08, 4], "stun_hit": [-6.0, 0.05, 3],
	"hook_hit": [-3.0, 0.05, 2], "shield_break": [-6.0, 0.06, 3],
	"attack_melee": [-12.0, 0.12, 6], "attack_ranged": [-13.0, 0.1, 6],
	"hit": [-15.0, 0.15, 6], "hit_champion": [-9.0, 0.1, 5],
	"hit_structure": [-10.0, 0.1, 3], "tower_shot": [-1.0, 0.03, 3],
	# A siege crawler (cannon minion) firing its shell.
	"cannon_shot": [-9.5, 0.06, 4],
	"tower_shot_ramp": [0.5, 0.03, 3], "tower_shot_max": [1.5, 0.03, 3], "tower_splash": [-3.0, 0.05, 3],
	"structures/fountain_shot": [-2.0, 0.03, 3], "structures/core_open": [-1.0, 0.0, 1],
	"crit_attack": [-5.0, 0.06, 3], "crit_spell": [-6.0, 0.06, 3],
	# Lore bond stings (visuals/bond_fx.gd), one row for all 8 templates.
	"bonds/setup": [-4.0, 0.03, 4],
	"bonds/callout": [-4.0, 0.03, 4],
	"bonds/rescue": [-4.0, 0.03, 4],
	"bonds/relay": [-4.0, 0.03, 4],
	"bonds/crew": [-4.0, 0.03, 4],
	"bonds/echo": [-4.0, 0.03, 4],
	"bonds/rival": [-4.0, 0.03, 4],
	"bonds/squad": [-4.0, 0.03, 4],
	"minion_death": [-8.0, 0.12, 4], "champion_death": [-2.0, 0.03, 2],
	"structure_destroyed": [1.0, 0.0, 2],
	"structures/gate_destroyed": [1.0, 0.0, 2], "structures/core_destroyed": [2.0, 0.0, 1],
	"minions/walker_attack": [-6.0, 0.05, 2], "minions/walker_death": [-3.0, 0.03, 2],
	"ward_place": [-8.0, 0.03, 2],
	"ward_destroyed": [-8.0, 0.05, 2], "drone_death": [-8.0, 0.08, 3],
	"recall_start": [-9.0, 0.0, 4], "recall_done": [-6.0, 0.0, 3], "recall_depart": [-6.0, 0.03, 3],
	"teleport_lock": [-7.0, 0.02, 2],
	"ruin_recapture": [-1.0, 0.0, 2],
	# UI bus (heard the same wherever the camera is).
	"gold": [-12.0, 0.04, 3], "gold_big": [-6.0, 0.0, 2],
	# Your last hit: a bright coin, loud enough to cut through a fight.
	"last_hit_coin": [-5.0, 0.05, 3],
	"level_up": [-5.0, 0.0, 1], "skill_learn": [-9.0, 0.0, 2],
	"item_buy": [-7.0, 0.0, 2], "item_sell": [-8.0, 0.0, 2],
	"respawn": [-6.0, 0.0, 1], "kill_enemy": [-6.0, 0.0, 2],
	"kill_ally": [-6.0, 0.0, 2], "objective_alert": [-6.0, 0.0, 1],
	"drones_spawn": [-6.0, 0.0, 1], "salvage_pickup": [-3.0, 0.0, 1],
	"pool_unlock": [-4.0, 0.0, 1], "relay_gate_spawn": [-4.0, 0.0, 1],
	"relay_gate_taken": [-1.0, 0.0, 1], "beacon_open": [-3.0, 0.0, 1], "beacon_captured": [-2.0, 0.0, 1], "match_victory": [-2.0, 0.0, 1],
	"match_defeat": [-2.0, 0.0, 1], "ui_click": [-10.0, 0.04, 3],
	"ui_open": [-10.0, 0.0, 2],
	"ui_close": [-10.0, 0.0, 2], "ui_error": [-10.0, 0.0, 1],
	"tower_warning": [0.0, 0.0, 1],
	# Team pings (core/pings.gd): heard anywhere, two of a kind at most.
	"ping_alert": [-7.0, 0.0, 2], "ping_danger": [-6.0, 0.0, 2],
	"ping_on_my_way": [-8.0, 0.0, 2], "ping_missing": [-7.0, 0.0, 2],
	"ping_assist": [-7.0, 0.0, 2], "ping_objective": [-7.0, 0.0, 2],
	# Each map's quiet ambient loop (play_loop, tools/sfx_gen/kits/maps.py),
	# structure rubble (kits/structures.py), and the menu sounds
	# (tools/sfx_gen/world.py): the 3D menu's gate hum and Voyager swap, and
	# Voyager select's pedestal reveal.
	"world/atmo_prime": [-15.0, 0.0, 1], "world/atmo_delta": [-15.0, 0.0, 1],
	"world/atmo_spire": [-15.0, 0.0, 1],
	"world/rubble_crumble": [-3.0, 0.05, 3], "world/rubble_settle": [-9.0, 0.06, 3],
	"world/menu_gate_hum": [-27.0, 0.0, 1], "world/menu_swap": [-14.0, 0.02, 1],
	"world/pedestal_reveal": [-13.0, 0.03, 2],
}
## Mix rows for the monsters' and minions' own sounds
## (audio/sfx/monsters/<model>_<event>.wav, play_monster): one row per
## event, shared by every model. Kept out of MIX, whose every key is a file.
const MONSTER_MIX := {
	"monster_attack": [-8.0, 0.08, 4], "monster_hit": [-12.0, 0.12, 4],
	"monster_aggro": [-4.0, 0.03, 2], "monster_death": [-3.0, 0.05, 3],
	"monster_spawn": [-4.0, 0.02, 2], "monster_pulse": [-3.0, 0.03, 2],
	"monster_scatter": [-5.0, 0.06, 2], "monster_overclock": [-3.0, 0.0, 1],
	# The Relay Leviathan's and Salvage Hauler's moves: the warning and the blow.
	"monster_wind": [-3.0, 0.0, 3], "monster_move": [0.0, 0.02, 3],
	# Lane minions (minions/<kind>_<event>): many at once, so they stay low.
	"minion_attack": [-15.0, 0.1, 6],
	"monster_frenzy": [-4.0, 0.04, 2],
}
## Mix rows for the Voyager moment sounds (tools/sfx_gen/kits/) that
## don't borrow an older row: a ranged basic attack's head landing, and beat
## two of a Voyager's death (its body vanishing). Kept out of MIX, whose
## every key is a file.
const MOMENT_MIX := {"attack_spark": [-16.0, 0.06, 4], "death_vanish": [-4.0, 0.0, 3],
	# Relay Gate relics share one row, and so do item passives (they go off a lot).
	"relic": [-4.0, 0.03, 3], "item_proc": [-5.0, 0.06, 3],
	# An ability's own landing (champions/<id>_<key>_land) and its hit on a
	# body (_impact), and a Voyager's body and gear dropping as it dies
	# (_fall): tools/sfx_gen/kits/.
	"ability_land": [-2.0, 0.03, 4], "ability_impact": [-6.0, 0.05, 4], "champion_fall": [-6.0, 0.02, 2]}
## How long a channel's sound plays when its event doesn't say (an older server).
const CHANNEL_SECONDS := 3.0
## How much louder or softer (dB) one play of a world sound may be than the next.
const VOLUME_SPREAD := 1.2
## What a Voyager's body is made of, for the sound of it being hit
## (audio/sfx/hits/<material>.wav, tools/sfx_gen/kits/body_hits.py). A Voyager
## not listed wears a suit: hit_champion.
const BODY_HITS := {
	"accretor": "hull", "ballast": "hull", "breach": "hull", "bulkhead": "hull", "coupler": "hull", "crucible": "hull",
	"drydock": "hull", "flashpoint": "hull", "klaxon": "hull", "regolith": "hull", "rivet": "hull", "rover": "hull",
	"salvor": "hull", "torque": "hull", "keel": "hull", "vigil": "hull", "coil": "hull",
	"chorus": "frame", "corvid": "frame", "epoch": "frame", "kessler": "frame", "kite": "frame", "lumen": "frame",
	"orrery": "frame", "truss": "frame",
	"comet": "ice", "geyser": "ice", "oort": "ice", "rime": "ice",
	"ferrite": "stone", "monolith": "stone", "roche": "stone",
	"albedo": "glass", "glass": "glass", "photon": "glass",
	"corona": "energy", "gyre": "energy", "magnetar": "energy", "null": "energy", "quasar": "energy", "umbra": "energy", "wane": "energy",
	"bivouac": "cloth", "bloom": "cloth", "drone_druid": "cloth", "hawser": "cloth", "mirage": "cloth", "sable": "cloth",
	"stowaway": "cloth", "vela": "cloth"}
## Two landings of one ability this close together (an inner circle and its
## outer ring) make one sound.
const LANDING_GAP_MS := 120
## Utility spell kinds (data/spells/) that borrow an ability's cast sound.
const SPELL_SOUNDS := {
	# Any ability run by a file in abilities/kits/ (its own sound plays first).
	"kit": "cast_area",
	"close_pass": "cast_dash", "delta_v": "cast_haste", "retroburn": "cast_shield", "escape_velocity": "cast_engage_dash",
	"pressure_cut": "cast_skillshot", "overpressure": "cast_repulse", "vent_drag": "cast_engage_dash", "outer_door": "cast_field",
	"splitter": "cast_skillshot", "rendezvous": "cast_shield", "crossover": "cast_empower", "undock": "cast_ult",
	"shaped_charge": "cast_area", "blast_jump": "cast_dash", "blast_mat": "cast_shield", "controlled_demolition": "cast_ult",
	"flame_trench": "cast_area", "pad_down": "cast_field", "ignition": "cast_engage_dash", "go_for_launch": "cast_engage_dash",
	# Sharkbite and Jarvis (their own sharkbite_* files play first; these are the generic fallbacks).
	"javelin_of_jarvis": "cast_skillshot", "circling": "cast_haste", "fin_hop": "cast_dash", "blood_trail": "cast_skillshot",
	"chomp": "cast_engage_dash", "thrash": "cast_area", "deep_dive": "cast_engage_dash", "last_bite": "cast_ult",
	# Zerus's kinds borrow the nearest generic cast sound (his own sounds play first).
	"dust_bank": "cast_area", "veil_ring": "cast_field", "inversion": "cast_repulse",
	"wick": "cast_hook", "seep": "cast_blink", "crystallize": "cast_area", "phase_change": "cast_empower","medkit": "cast_ally_heal", "team_shield": "cast_ally_shield",
	"burn": "cast_skillshot", "jammer": "cast_hook", "cleanse": "cast_shield", "ally_cleanse": "cast_ally_shield",
	"salvage_claw": "cast_empower", "transit": "recall_start", "revive": "respawn",
	# Astronaut's new kinds borrow the nearest generic cast sound.
	"ally_pull": "cast_hook", "pin_shot": "cast_skillshot", "corridor": "cast_dash",
	# Goobler's pet orders.
	"pet_leap": "cast_engage_dash", "pet_frenzy": "cast_haste", "pet_heel": "cast_shield", "pet_grow": "cast_area",
	# Lodestar, Corvid and Drydock.
	"ally_link": "cast_hook", "beacon": "cast_area", "scatter": "cast_dash", "reform": "cast_dash",
	"flock_strike": "cast_engage_dash", "wall": "cast_shield", "dock_ring": "cast_repulse",
	# Comet, Magnetar and Meridian.
	"trail_charge": "cast_engage_dash", "route_line": "cast_haste", "waypoint": "cast_blink", "meridian_line": "cast_field",
	# Ansible, Cadence and Orrery.
	"ally_swap": "cast_blink", "quantum_pair": "cast_ally_shield", "bounce_signal": "cast_skillshot",
	"broadcast": "cast_haste", "planet_align": "cast_skillshot", "planet_spin": "cast_haste", "grand_orrery": "cast_area",
	# Keel's Last Line.
	"guard_allies": "cast_ally_shield",
	# Ion's Static Fan and Ion Storm.
	"cone": "cast_area", "wave": "cast_skillshot",
	# Capcom, Accretor and Q.U.I.N.N. (each also has its own sound per ability).
	"supply_drop": "cast_ally_heal", "homing_beacon": "cast_ally_shield", "fortify": "cast_shield",
	"ram": "cast_engage_dash", "anchor": "cast_repulse", "gather": "cast_hook",
	# Oort, Gyre and Cinder.
	"belt_lend": "cast_ally_shield", "belt_grow": "cast_field", "storm": "cast_field",
	"flashover": "cast_area", "burnout": "cast_engage_dash",
	# Perihelion, Equinox and Parsec.
	"orbit_lock": "cast_hook", "parry": "cast_shield", "even_scales": "cast_field",
	"long_jump": "cast_engage_dash", "flare_aura": "cast_area",
	"lock_point": "cast_area", "co_orbit": "cast_ally_shield", "mooring_line": "cast_hook", "transfer_orbit": "cast_engage_dash",
	# Strafe (her own strafe_q/w/e/r files play first; these are the generic fallbacks).
	"slide_step": "cast_dash", "hot_mags": "cast_haste", "pin_down": "cast_skillshot", "twin_overclock": "cast_empower",
	# Photon, Albedo and Mirage.
	"mirror": "cast_shield", "mirror_step": "cast_blink", "laser": "cast_skillshot",
	"mirror_plate": "cast_shield", "dome": "cast_field", "decoy": "cast_blink",
	# Tachyon, Quasar and Solstice.
	"delayed_shot": "cast_skillshot", "beam": "cast_skillshot", "lens": "cast_area",
	"channel_beam": "cast_area", "replay": "cast_haste", "dual_stance": "cast_haste",
	# Sable, Ferrite and Redshift.
	"mark_step": "cast_blink", "nightfall": "cast_area", "rail_slide": "cast_engage_dash",
	"slip": "cast_dash", "image_swap": "cast_blink", "target_shot": "cast_skillshot", "midnight": "cast_field", "light_delay": "cast_field",
	# Umbra and Kessler (each also has its own sound per ability).
	"totality": "cast_shield", "eclipse_step": "cast_engage_dash", "full_eclipse": "cast_field",
	"clear_orbit": "cast_ally_shield", "kessler_syndrome": "cast_skillshot",
	# Payload and Drogue (their own <id>_q/w/e/r files play first).
	"paint": "cast_area", "overwatch": "cast_haste", "evac": "cast_dash",
	"spanner_swing": "cast_area", "clutch": "cast_shield", "lug_wrench": "cast_hook", "redline": "cast_empower",
	"siren_pulse": "cast_skillshot", "red_light": "cast_shield", "all_hands": "cast_dash", "red_alert": "cast_area",
	"pod_spike": "cast_skillshot", "radar_blackout": "cast_blink", "ripcord": "cast_dash", "drop": "cast_engage_dash",
	# Stowaway (her own <id>_q/w/e/r files play first).
	"gut_hook": "cast_skillshot", "stow": "cast_blink", "jump_ship": "cast_engage_dash", "breakout": "cast_engage_dash",
	# Hawser (her own <id>_q/w/e/r files play first).
	"whipcrack": "cast_area", "snag": "cast_hook", "belay": "cast_shield", "hard_over": "cast_area",
	"hitch_chain": "cast_hook", "buffer": "cast_shield", "drawbar": "cast_dash", "runaway_train": "cast_dash",
	# Geyser (his own <id>_q/w/e/r files play first).
	"crackline": "cast_area", "steam_mantle": "cast_shield", "blowhole": "cast_blink", "cryovolcano": "cast_area",
	# Roche and Vela (their own <id>_q/w/e/r files play first).
	"turn_the_tide": "cast_ally_shield", "tidebind": "cast_skillshot", "roche_limit": "cast_field",
	"unfurl": "cast_haste", "tack": "cast_dash", "solar_sail": "cast_empower",
	# Truss (his own truss_q/w/e/r files play first).
	"arc_turret": "cast_area", "blast_wall": "cast_field", "tripwire": "cast_area", "keystone": "cast_field",
	# The Drone Druid (his own drone_druid_r1..e3/q files play first, by brood).
	"sprout": "cast_area", "hornet_nest": "cast_area", "carapace_hatch": "cast_area",
	"thornhide": "cast_ally_shield", "stinger_frenzy": "cast_haste", "commandeer": "cast_field",
	"overrun": "cast_engage_dash", "crossfire": "cast_skillshot", "bombard": "cast_ally_shield", "brood_shift": "cast_blink"}
## Kits that report an ability's own blast or landing as a passive event. Those
## (champions/<id>_passive_<event>) play as loud as any ability landing.
const ABILITY_EVENTS := {
	"sapper": ["cone_blow", "blast_jump_land", "mat_blow", "demo_blow", "charge_blow"],
	"gemini": ["undock", "rejoin"],
	"airlock": ["vent_blast", "vent_drag", "door_close", "door_open"],
	"launchpad": ["pad_launch", "ignition_land", "countdown", "liftoff", "touchdown"],
	"flyby": ["orbit_loop", "kick", "kick_land", "kick_hit"]}

var enabled := true
## Sounds farther than this from the listener are skipped (tests raise it).
var cull_distance := MAX_DISTANCE
var volumes := DEFAULT_VOLUME.duplicate()
var muted := false
## Tests, renders and captures never play through the speakers, whatever the
## saved volume says. Sounds still start, so tests can check them.
var silent_run := false
## A replay is on its way to another moment (net/replay_player.gd): silent for
## that long, whatever the volume settings do meanwhile.
var hushed := false:
	set(on):
		hushed = on
		_apply_volumes()
## Track names the match asks for; a file must exist in audio/music/ to play.
var music_track := ""

## The hums some Voyagers carry (core/body_sounds.gd).
var bodies: BodySounds
## The running noise of haulers, drones, gates and cores (core/world_hums.gd).
var hums: WorldHums
var _streams := {}
## Extra takes of a sound (<name>_v2.wav, _v3...): name -> [streams, last picked, the one before].
var _takes := {}
var _last_landing := {}  # sound name -> [time ms, position]
var _intro_streams: Array[AudioStream] = []
var _missing := {}
## Reactor Module stings: last time per "<unit id>:<module id>" (play_reactor).
var _reactor_last := {}
## Item passives: last time per "<unit id>:<item id>" (play_item_proc).
var _item_last := {}
const ITEM_GAP := 0.7
const AURA_GAP := 4.0
const ITEM_AURAS := ["scorch_mantle", "leech_furnace"]
var _playing := {}  # sound name -> count
var _voices := 0
var _listener: AudioListener3D
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _voice_ready_at := {}
var _channel_players := {}  # unit instance id -> AudioStreamPlayer3D
var _recall_channels := []  # [player, its Voyager, its volume] (_watch_recalls)
var _charge_players := {}  # unit instance id -> AudioStreamPlayer3D (hold-to-charge sound)
var _team_systems = null
var _was_in_match := false
var _settings_panel = null
var _music_found := false
# Match cues use a separate clock because Audio also runs menus and music.
var _match_clock := Node.new()
var _music_tweens: Array = []
## The champion select screen while it's open (weak, so it can be freed).
var _select_ref: WeakRef = null
## The online lobby screen while it's open (weak), for spectator draft music.
var _lobby_ref: WeakRef = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_match_clock.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_match_clock)
	# No speakers on a dedicated server.
	enabled = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	silent_run = is_silent_run(OS.get_cmdline_args())
	_setup_buses()
	load_settings()
	_listener = AudioListener3D.new()
	add_child(_listener)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	Game.fx.connect(_on_fx)
	Game.unit_died.connect(_on_unit_died)
	Game.match_ended.connect(_on_match_ended)
	get_tree().node_added.connect(_on_node_added)
	if not OS.has_feature("dedicated_server"):
		bodies = BodySounds.new()
		add_child(bodies)
		hums = WorldHums.new()
		add_child(hums)
		add_child(SkinCues.new())
	if enabled:
		_settings_panel = load("res://ui/audio_settings.gd").new()
		add_child(_settings_panel)


func pause_match_cues(frozen: bool) -> void:
	_match_clock.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_PAUSABLE


## The world is leaving. Discard even sounds waiting for their first physics
## tick. Non-positional players (menu, music and announcer) stay with Audio.
func discard_match_cues() -> void:
	for player in get_children():
		if player is AudioStreamPlayer3D:
			player.stop()
			player.queue_free()
	_recall_channels.clear()
	# All pending delays and fades are bound to this clock. Keep it stopped
	# until deletion so no callback can run during the scene change.
	_match_clock.process_mode = Node.PROCESS_MODE_DISABLED
	_match_clock.queue_free()
	_match_clock = Node.new()
	_match_clock.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_match_clock)


func _match_delay(seconds: float) -> Signal:
	var delay := _match_clock.create_tween()
	delay.tween_interval(seconds)
	return delay.finished


func _process(_delta: float) -> void:
	_follow_camera()
	_watch_team_systems()
	_watch_recalls()
	_update_music()


## Whether these launch arguments start a scene or script from tests/ or
## tools/. Movie recordings keep their sound: Godot writes it to the file and
## plays nothing.
static func is_silent_run(args: PackedStringArray) -> bool:
	if OS.has_feature("movie"):
		return false
	for a in args:
		# Windows shells pass backslashes, and some scripts pass full paths.
		var path := ProjectSettings.localize_path(a.replace("\\", "/")).trim_prefix("res://").trim_prefix("./")
		if path.begins_with("tests/") or path.begins_with("tools/"):
			return true
	return false


# --------------------------------------------------------------- buses

func _setup_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	# Keeps a pile-up of sounds from clipping.
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(master, lim)


## Sets a bus volume, 0 (silent) to 1 (full), and applies it.
func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_volumes()


func get_volume(bus: String) -> float:
	return volumes.get(bus, 1.0)


func set_muted(m: bool) -> void:
	muted = m
	_apply_volumes()


func _apply_volumes() -> void:
	for b in BUSES:
		var i := AudioServer.get_bus_index(b)
		if i == -1:
			continue
		var v: float = volumes.get(b, 1.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001 or (b == "Master" and (muted or silent_run or hushed)))


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for b in BUSES:
			volumes[b] = clampf(float(Display.setting(cfg, "volume", b, DEFAULT_VOLUME[b])), 0.0, 1.0)
		muted = bool(Display.setting(cfg, "volume", "muted", false))
	_apply_volumes()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for b in BUSES:
		cfg.set_value("volume", b, volumes[b])
	cfg.set_value("volume", "muted", muted)
	cfg.save(SETTINGS_PATH)


## Opens the F10 volume panel (the main menu's Audio button uses this).
func open_settings() -> void:
	if _settings_panel != null:
		_settings_panel.set_open(true)


func settings_open() -> bool:
	return is_instance_valid(_settings_panel) and _settings_panel.is_open()


## Opens or closes the Settings panel (Esc in a match, F10 anywhere).
func toggle_settings() -> void:
	if _settings_panel != null:
		_settings_panel.toggle()


# --------------------------------------------------------------- playing

## Plays `sound` in 3D at `pos` on the SFX bus. Returns the player or null.
## `mix_key` picks the MIX row (and polyphony group) when it differs from the
## sound, e.g. a champion's own cast uses its ability kind's row.
func play_at(sound: String, pos: Vector3, volume_db := 0.0, mix_key := "") -> AudioStreamPlayer3D:
	var key := mix_key if mix_key != "" else sound
	if not enabled:
		return null
	if _listener.is_inside_tree() and Game.flat_dist(_listener.global_position, pos) > cull_distance:
		return null
	var stream := take_of(sound)
	if stream == null:
		return null
	if not _can_start(key) and not _make_room(key):
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "SFX"
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = NEAR_DISTANCE
	p.max_distance = MAX_DISTANCE
	p.panning_strength = 0.7
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	# Sounds with a fixed pitch (a gate falling, a recall) keep a fixed volume too.
	var spread := VOLUME_SPREAD if float(_mix_row(key)[1]) > 0.0 else 0.0
	_configure(p, key, volume_db + randf_range(-spread, spread))
	if key != sound:
		played.emit(sound)
	add_child(p)
	p.global_position = pos + Vector3(0, 0.5, 0)
	p.play()
	return p


## Plays `sound` without position (UI, announcements) on the UI bus.
func play_ui(sound: String, volume_db := 0.0) -> AudioStreamPlayer:
	if not _can_start(sound):
		return null
	var stream := take_of(sound)
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "UI"
	_configure(p, sound, volume_db)
	add_child(p)
	p.play()
	return p


func _can_start(sound: String) -> bool:
	if not enabled or _voices >= MAX_VOICES:
		return false
	var m := _mix_row(sound)
	return _playing.get(sound, 0) < int(m[2])


## Frees a voice for `key` by ending the world sound that has played longest,
## of its own group when that is full, once only its tail is left. A new hit
## is then always heard over the echo of an old one. False if nothing is old enough.
func _make_room(key: String) -> bool:
	var m := _mix_row(key)
	var group: bool = _playing.get(key, 0) >= int(m[2])
	var oldest: AudioStreamPlayer3D = null
	var age := TAIL_AFTER
	for c in get_children():
		# Only counted sounds (_configure): never a voice line.
		if c is AudioStreamPlayer3D and c.has_meta("mix_key") and not c.has_meta("counted_out") and not c.is_queued_for_deletion() \
				and (not group or c.get_meta("mix_key", "") == key) and c.get_playback_position() > age \
				and not _channel_players.values().has(c) and not _charge_players.values().has(c):
			oldest = c
			age = c.get_playback_position()
	if oldest == null:
		return false
	_on_player_gone(oldest, oldest.get_meta("mix_key", ""))
	oldest.stop()
	oldest.queue_free()
	return _can_start(key)


func _mix_row(sound: String) -> Array:
	return MIX.get(sound, MONSTER_MIX.get(sound, MOMENT_MIX.get(sound, [0.0, 0.0, 3])))


func _configure(p, sound: String, volume_db: float) -> void:
	var m := _mix_row(sound)
	p.set_meta("mix_key", sound)
	p.volume_db = float(m[0]) + volume_db
	p.pitch_scale = 1.0 + randf_range(-m[1], m[1])
	_playing[sound] = _playing.get(sound, 0) + 1
	_voices += 1
	p.finished.connect(_on_player_done.bind(p, sound))
	played.emit(sound)
	p.tree_exiting.connect(_on_player_gone.bind(p, sound))


func _on_player_done(p, _sound: String) -> void:
	p.queue_free()


func _on_player_gone(p, sound: String) -> void:
	if p.has_meta("counted_out"):
		return
	p.set_meta("counted_out", true)
	_playing[sound] = maxi(0, _playing.get(sound, 1) - 1)
	_voices = maxi(0, _voices - 1)


## The champion's own sound for `slot` (q, w, e, r, attack, death) as a
## sound name ("champions/beepis_q"), or "" if it has none. Made by
## tools/sfx_gen/build.py from kits/; the ability-kind sounds are the fallback. `id`:
## another Voyager's sound, for an ultimate Wiretap borrowed.
func champion_sound(champ, slot: String, id := "") -> String:
	if slot == "":
		return ""
	if id == "":
		id = voice_id(champ)
	if id == "":
		return ""
	var name := "champions/%s_%s" % [id, slot]
	var own := skin_sound(VoyagerSkins.worn(champ), slot, id, int(champ.get("team")) if champ.get("team") != null else -1)
	if own != "":
		return own
	return name if _sfx(name) != null else ""


## `skin`'s own sound for `slot`, "skins/<skin>_<slot>", or "" if it has none.
## A skin that changes form (Flagship) may have one for its second and third
## form too, "skins/<skin>_<slot>_2" and "_3"; a form without its own plays the
## one before it. The form is the one `team`'s Voyager `id` shows now.
func skin_sound(skin: String, slot: String, id: String, team: int) -> String:
	if skin == "":
		return ""
	return _skin_sound_for_form(skin, slot, SkinKit.form_of(id, team))


func _skin_sound_for_form(skin: String, slot: String, shown: int) -> String:
	var name := "skins/%s_%s" % [skin, slot]
	for form in range(shown, 1, -1):
		if _sfx("%s_%d" % [name, form]) != null:
			return "%s_%d" % [name, form]
	return name if _sfx(name) != null else ""


## A dying Voyager's body reaching the floor. Sharkbite falls differently off
## Jarvis than on foot, and his model knows which fall it plays: online his
## form may already be reset when the death arrives.
func fall_sound(champ) -> String:
	var model = champ.get("model")
	if is_instance_valid(model) and model.has_method("rides_jarvis") and model.rides_jarvis():
		var own := champion_sound(champ, "fall_jarvis")
		if own != "":
			return own
	return champion_sound(champ, "fall")


## Form Voyagers (Zerus): the sound slot for `slot` in the unit's current
## form. Zerus's `zerus_form` is "shroud" or "condensed" (online puppets
## carry it too). In Condensed Form q/w/e play cq/cw/ce and the basic attack
## plays attack_condensed; R plays r_condense or r_release by the form Zerus
## is switching INTO, so the form must be set before the cast fx fires.
## Shroud Form and every other Voyager keep the plain slot.
func form_slot(unit, slot: String) -> String:
	if is_instance_valid(unit) and unit is Champion and unit.data != null and not unit.data.brood_variants.is_empty() and slot in ["r", "w", "e"]:
		return slot + str(unit.druid_brood + 1)
	if unit == null or not is_instance_valid(unit) or not ("zerus_form" in unit):
		return slot
	if unit is Champion and unit.shark_form == "jarvis":
		if slot in ["q", "w", "e", "r"]:
			return "c" + slot
		if slot == "attack":
			return "attack_jarvis"
	if unit is Champion and unit.kit is VoyagerKit and unit.kit.second_form():
		if slot in ["q", "e", "r"]:
			return "c" + slot
		if slot == "attack":
			return "attack_second"
	if unit.get("zerus") == null and unit is Champion:
		return slot
	var condensed := str(unit.get("zerus_form")) == "condensed"
	match slot:
		"q", "w", "e":
			return "c" + slot if condensed else slot
		"r":
			return "r_condense" if condensed else "r_release"
		"attack":
			return "attack_condensed" if condensed else slot
	return slot


## A neutral creature's own sound for `slot` ("attack", "hit", "aggro",
## "death", "spawn", ...), "monsters/<model>_<slot>", or "" if it has none (the
## caller falls back to the generic sound). Made by tools/sfx_gen/kits/camps.py
## and objectives.py.
func monster_sound(m, slot: String) -> String:
	# The Salvage drones share a camp's data, so their model id isn't theirs.
	var id := "salvage_drone" if m is SalvageDrone else NpcFx.model_of(m)
	if id == "":
		return ""
	var name := "monsters/%s_%s" % [id, slot]
	return name if _sfx(name) != null else ""


## A camp's monsters appearing: the creature's own spawn sound, once per
## camp (the lead monster), where the player's team sees it.
func play_monster_spawn(m, pos: Vector3, lead: bool) -> void:
	if not lead or not _heard_at(m, pos):
		return
	var own := monster_sound(m, "spawn")
	if own != "":
		play_at(own, pos, 0.0, "monster_spawn")


## Keep the intro resources resident until the next match. play_music and
## play_announcer use the same paths and get the cached streams from load().
func warm_match_intro() -> void:
	var streams: Array[AudioStream] = []
	for base in [MUSIC_DIR + "match", VOICE_DIR + "announcer/match_start"]:
		var path := _find_audio(base)
		if not path.is_empty():
			streams.append(load(path))
	_intro_streams = streams

## Include form changes, passive cues and cast variants, which share the
## champion filename prefix. _sfx keeps these in the playback cache.
func warm_voyager_sounds(id: String, abilities: Array, files: PackedStringArray) -> void:
	for own in ["attacks/" + id, "attacks/hit_" + id, BodySounds._hum_file(id), "hits/" + str(BODY_HITS.get(id, ""))]:
		take_of(own)
	for file in files:
		if file.begins_with(id + "_") and file.ends_with(".wav"):
			_sfx("champions/" + file.get_basename())
	for skin: String in SkinKit.in_match(id):
		var slots := ["attack", "death", "fall", "passive", "loop"]
		for file in files:
			if file.begins_with(id + "_") and file.ends_with(".wav") and not file.contains("_v"):
				slots.append(file.get_basename().trim_prefix(id + "_"))
		for slot in slots:
			take_of("skins/%s_%s" % [skin, slot])
			for form in range(2, SkinKit.of(skin).forms + 1):
				take_of("skins/%s_%s_%d" % [skin, slot, form])
	for a in abilities:
		_sfx(cast_mix_key(a.kind))
	for key in ["attack_melee", "attack_ranged", "hit", "hit_champion", "passive_proc", "cast_ult",
			"minions/melee_hit", "minions/caster_hit", "minions/melee_attack", "minions/caster_attack"]:
		take_of(key)

func _sfx(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	if _missing.has(sound):
		return null
	var path := SFX_DIR + sound + ".wav"
	if not ResourceLoader.exists(path):
		_missing[sound] = true
		return null
	_streams[sound] = load(path)
	return _streams[sound]


## `sound`'s stream, or one of its extra takes (<name>_v2.wav, _v3...) at
## random, so swings and hits don't sound like a machine: never the same one
## twice in a row, and with four or more takes never one of the last two.
## Null when there is no such sound.
func take_of(sound: String) -> AudioStream:
	if not _takes.has(sound):
		var all := []
		var first := _sfx(sound)
		if first != null:
			all.append(first)
			while ResourceLoader.exists("%s%s_v%d.wav" % [SFX_DIR, sound, all.size() + 1]):
				all.append(load("%s%s_v%d.wav" % [SFX_DIR, sound, all.size() + 1]))
		_takes[sound] = [all, -1, -1]
	var t: Array = _takes[sound]
	var n: int = t[0].size()
	if n < 2:
		return t[0][0] if n == 1 else null
	var pick: int = randi() % n if t[1] < 0 else (t[1] + 1 + randi() % (n - 1)) % n
	while n > 3 and (pick == t[1] or pick == t[2]):
		pick = randi() % n
	t[2] = t[1]
	t[1] = pick
	return t[0][t[1]]


## The first existing file at `base`.<ogg|wav|mp3>, or "".
func _find_audio(base: String) -> String:
	for ext in AUDIO_EXT:
		if ResourceLoader.exists(base + "." + ext):
			return base + "." + ext
	return ""


# ---------------------------------------------------------- the listener

func _follow_camera() -> void:
	var cam: Camera3D = Game.camera if is_instance_valid(Game.camera) else get_viewport().get_camera_3d()
	if cam == null or not cam.is_inside_tree():
		return
	# The ground point under the middle of the screen, facing the way the camera does.
	var origin := cam.global_position
	var dir := -cam.global_transform.basis.z
	var ground := Vector3(origin.x, 0.0, origin.z)
	if dir.y < -0.05:
		ground = origin + dir * (-origin.y / dir.y)
	var fwd := Vector3(dir.x, 0.0, dir.z)
	if fwd.length() < 0.01:
		fwd = Vector3(0, 0, -1)
	_listener.global_transform = Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), ground)
	if not _listener.is_current():
		_listener.make_current()


## True if the team on screen (the player's, or the one a spectator follows)
## can see `u`; always true with no fog to follow.
func _heard(u) -> bool:
	if u == null or not is_instance_valid(u):
		return true
	var team := Game.viewer_team()
	return team < 0 or Game.can_see(team, u)


## True if the player's team sees `pos` (or `u` is on it).
func _heard_at(u, pos: Vector3) -> bool:
	return RecallFx._seen_point(u, pos)


## For BodySounds and WorldHums: whether the viewer may hear `u`, where the ears are, and
## how many world sounds are playing.
func hears(u) -> bool:
	return _heard(u)


func listener_position() -> Vector3:
	return _listener.global_position if _listener != null and _listener.is_inside_tree() else Vector3.ZERO


func _is_me(u) -> bool:
	return u != null and is_instance_valid(u) and u == Game.player


# ---------------------------------------------------------- game events

func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if not enabled:
		return
	match kind:
		"kit":
			play_kit_moment(FxDirector.describe(kind, unit, pos, info), pos)
		"tower_aim":
			# A tower starts shooting you: warn once, not on every shot.
			var now := Time.get_ticks_msec()
			if now - _tower_aim_ms > TOWER_WARNING_GAP_MS:
				play_ui("tower_warning")
			_tower_aim_ms = now
		"cast":
			var a: AbilityData = info.get("ability")
			var burst := FxDirector.burst_info(unit, a, str(info.get("key", ""))) if a != null and a.burst_window > 0.0 else {}
			play_cast(unit, info.get("key", ""), a.kind if a != null else "", pos, burst)
		"attack":
			play_attack(unit, info.get("ranged", false), info.get("empowered", false), pos, int(info.get("rs", -1)), str(info.get("gun", "")), "", str(info.get("charged", "")))
		"monster_spawn":
			play_monster_spawn(unit, pos, bool(info.get("lead", false)))
		"tower_splash":
			if _heard(info.get("source")):
				play_at("tower_splash", pos)
		"hit", "hit_champion":
			if not _heard(unit):
				return
			var src = info.get("source")
			if sounds_like_voyager(unit):
				play_hit(unit, pos)
				if info.get("shield_broke", false):
					play_at("shield_break", pos)
			elif unit.is_structure:
				play_at("hit_structure", pos)
			elif unit is Monster and monster_sound(unit, "hit") != "":
				play_monster(unit, "hit", pos)
			elif not unit.is_ward:
				var lane_noise: bool = src != null and is_instance_valid(src) and not sounds_like_voyager(src)
				play_hit(unit, pos, -6.0 if lane_noise else 0.0)
		"stunned":
			var sa = info.get("ability")
			var sst := ""
			if sa != null and not (sa is SpellData):
				var who = info.get("source")
				sst = FxCatalog.key_for(who if who != null else FxDirector.owner_of(sa), sa)
			play_stun(unit, sst, pos)
		"monster_aggro", "monster_frenzy", "sentinel_pulse", "scout_scatter", "overclock_granted":
			play_camp_event(kind, unit, pos)
		"npc_move", "npc_impact":
			play_npc_move(kind, unit, pos, info)
		"passive":
			var pe: String = "flock_pop" if info.get("flock_pop", false) else str(info.get("effect", ""))
			if ZerusFx.is_target_passive({"st": "passive:" + FxCatalog.playing_id(unit), "pe": pe}):
				play_zerus_passive(pe, pos, info.get("target"), float(info.get("dur", ZerusFx.SHELL_DELAY)), bool(info.get("decay", false)), true, -1, unit)
			else:
				play_passive(unit, pe, pos, info)
		"band_hit":
			if _heard(unit):
				play_at(_ability_part("null:E", "band", info.get("source")), pos, 0.0, "ability_impact")
		"ability_hit":
			var ability: AbilityData = info.get("ability")
			if ability != null and ability.blink_land_hit and _heard(unit) and FxCatalog.champion_id(info.get("source")) == "hush":
				play_at(_ability_part("hush:E", "hit", info.get("source")), pos, 0.0, "champions/hush_e_hit")
			elif ability != null:
				play_impact(unit, FxCatalog.key_for(info.get("source"), ability, info), pos, info.get("source"))
			elif str(info.get("fx_key", "")).begins_with("item:"):
				play_item_proc(unit, str(info.fx_key), pos)
		"rooted", "knocked_up", "cooldown_reset":
			play_status(kind, unit, pos)
		"relic":
			play_relic(str(info.get("cue", "")), unit, pos)
		"reactor":
			play_reactor(str(info.get("id", "")), unit, pos)
		"parried", "landed":
			play_duel_event(kind, unit, pos)
		"buffed", "healed", "shielded":
			var ba = info.get("ability")
			if kind != "shielded" and ba != null and not (ba is SpellData):
				var bst := FxCatalog.key_for(info.get("source", unit), ba)
				if not play_effect_cue(unit, bst, str(info.get("effect", "")), pos):
					play_heal(unit, bst, pos)
			elif kind == "healed" and str(info.get("fx_key", "")).begins_with("item:"):
				play_item_proc(unit, str(info.fx_key), pos)
			if ba != null and ba.get("cleanses") == true and _heard(unit):
				play_at("cleanse", pos)
			# A shield a Voyager gives itself from a cast (Null's Blink): a
			# soft shield hum under the cast's own sound.
			if kind == "shielded" and info.get("source") == unit and _heard(unit):
				play_at("cast_shield", pos, -6.0)
		"shelter_end":
			if _heard_at(unit, pos):
				play_shelter_end(str(info.fx_key), pos, int(unit.team))
		"truss_bolt", "truss_mine_blast":
			play_truss(kind, unit, pos, int(info.get("team", -1)))
		"monolith_cue":
			play_monolith_cue(unit, str(info.get("fx_key", "")), pos)
		"hooked":
			if _heard(unit):
				var ability = info.get("ability")
				play_hook_hit(ability != null and ability.hook_lunge > 0.0, info.get("source"), pos)
		"shell_burst":
			play_shell_burst(unit, pos)
		"pickup":
			play_pickup(unit, str(info.get("fx_key", "")), str(info.get("act", "")), pos)
		"area_land":
			var ability: AbilityData = info.get("ability")
			var team: int = info.get("team", unit.team if is_instance_valid(unit) else -1)
			if team >= 0 and not Game.viewer_sees_landing(team, pos):
				return
			if (ability == null or ability.warning_lead <= 0.0) and _heard_at(unit, pos):
				play_landing(FxCatalog.key_for(unit, ability, info) if ability != null else "", pos, team)
		"ward_place":
			if _heard(unit):
				play_at("ward_place", pos)
		"recall_start", "channel_start":
			if _heard(unit) and unit != null:
				_stop_channel(unit)
				var p := play_recall(unit, "chan", pos, "recall_start")
				if p != null:
					var id: int = unit.get_instance_id()
					_channel_players[id] = p
					p.tree_exiting.connect(func():
						if _channel_players.get(id) == p:
							_channel_players.erase(id))
					if kind == "channel_start":
						_end_channel_after(p, float(info.get("dur", CHANNEL_SECONDS)))
		"channel_cancel":
			if unit != null:
				_stop_channel(unit)
		"charge_start":
			play_charge(unit, info.get("key", ""))
		"charge_end":
			stop_charge(unit)
		"teleport_start":
			# The landing locks on: heard there by anyone who would see the
			# marker (everyone for a base teleport).
			var land: Vector3 = info.get("point", pos)
			if info.get("kind", "") == "base" or _heard_at(unit, land):
				play_at("teleport_lock", land)
		"recall_depart":
			if unit != null:
				_stop_channel(unit)
			if _heard(unit):
				play_recall(unit, "out", pos, "recall_depart")
		"recall_done":
			if unit != null:
				_stop_channel(unit)
			if _heard(unit):
				play_at("recall_done", pos)
		"ruin_recapture":
			play_at("ruin_recapture", pos)
			if Game.player != null and info.get("team", -1) != Game.player.team:
				play_ui("objective_alert")
		"level_up":
			if _is_me(unit):
				play_ui("level_up")
		"skill_learn":
			if _is_me(unit):
				play_ui("skill_learn")
		"item_buy":
			if _is_me(unit):
				play_ui("item_buy")
		"item_sell":
			if _is_me(unit):
				play_ui("item_sell")
		"consumable_use":
			if _heard(unit):
				play_at("cast_ally_heal", pos, -4.0)
		"order_failed":
			if _is_me(unit):
				play_ui("ui_error")
		"respawn":
			if _is_me(unit):
				play_ui("respawn")
				play_voice_for(unit, "respawn")
		"reactor_open":
			play_ui(info.get("sound", "relay_gate_spawn"))
		"reactor_captured":
			play_ui(info.get("sound", "relay_gate_taken"))
		"relay_gate_spawn":
			play_ui("relay_gate_spawn")
			play_announcer("relay_gate_spawn")
		"relay_gate_taken":
			play_ui("relay_gate_taken")
			_announce_for_team(info.get("team", -1), "relay_gate_taken", "relay_gate_lost")


## Played at the authoritative landing or lunge position, offline or from a net event.
func play_monolith_cue(unit, cue: String, pos: Vector3) -> void:
	if cue == "q_hum":
		if _heard_at(unit, pos):
			play_at(_ability_part("monolith:Q", "hum", unit), pos, 0.0, "champions/monolith_q_hum")
	elif cue == "e_lunge" and _heard(unit):
		var sound := champion_sound(unit, cue)
		if sound != "":
			play_at(sound, pos)


## A hook catching a unit: Monolith's (`lunge`) has its own sound, or that of
## the skin `by` wears.
func play_hook_hit(lunge: bool, by, pos: Vector3) -> void:
	if lunge:
		play_at(_ability_part("monolith:E", "hit", by), pos, 0.0, "champions/monolith_e_hit")
	else:
		play_at("hook_hit", pos)


## Bivouac's dome going: `slot` is r_pop or r_deflate. `team` is the dome's, or
## -1 when nobody here knows it.
func play_shelter_end(slot: String, pos: Vector3, team: int) -> void:
	play_at(_ability_part("bivouac:R", slot.trim_prefix("r_"), null, team), pos, 0.0, "champions/bivouac_" + slot)


## Epoch's own clock counting down its last seconds to `unit`, the Epoch.
func play_clock_tick(unit, last: bool, pos: Vector3) -> void:
	var slot := "tick_fast" if last else "tick"
	play_at(champion_sound(unit, slot), pos, -12.0, "champions/epoch_" + slot)


## The early warning of an area ability `st` about to land (Summit's
## avalanche). Null if it has no landing sound of its own.
func play_landing_warning(st: String, pos: Vector3, team: int) -> AudioStreamPlayer3D:
	return play_at(_ability_part(st, "land", null, team), pos, 0.0, "champions/%s_land" % st.replace(":", "_").to_lower())


## The mix entry (volume, cooldown) and generic sound for an ability `kind`:
## its SPELL_SOUNDS stand-in, else cast_<kind>; no kind counts as a skillshot.
static func cast_mix_key(kind: String) -> String:
	if kind == "":
		return "cast_skillshot"
	return SPELL_SOUNDS.get(kind, "cast_" + kind)


## `burst`: a burst ultimate's charge info (FxDirector.burst_info, or the
## server's event carrying the same bn/bt/qc keys).
func play_cast(unit, key: String, kind: String, pos: Vector3, burst := {}) -> void:
	if not _heard(unit):
		return
	var own := champion_sound(unit, form_slot(unit, key.to_lower()))
	# Solstice by night: her moon spells have casts of their own.
	if is_instance_valid(unit) and unit is Champion and unit.stance_name() == "night":
		var by_night := champion_sound(unit, key.to_lower() + "_night")
		if by_night != "":
			own = by_night
	if burst.has("bn") and key == "R" and voice_id(unit) == "null":
		_play_null_r(unit, burst, pos)
		play_voice_for(unit, "ultimate")
		return
	if kind == "empower" and unit != null and unit.abilities.has(key) and unit.abilities[key].empower_dash_distance > 0.0:
		play_at("cast_dash", pos)
	if voice_id(unit) == "monolith" and key == "W":
		# Mass Shell's rush, from the same set (his or his skin's) as the cast.
		var rush := champion_sound(unit, "w_speed")
		if rush.begins_with("skins/") == own.begins_with("skins/"):
			play_at(rush, pos)
	if own != "":
		# The champion's own cast; its ultimate already has the big swell.
		play_at(own, pos, 0.0, cast_mix_key(kind))
	else:
		if kind != "":
			play_at(cast_mix_key(kind), pos)
		if key == "R":
			play_at("cast_ult", pos)
	if key == "R" or (key.length() == 2 and key[0] == "R" and key[1].is_valid_int()):
		play_voice_for(unit, "ultimate")


## Null's Event Void: the opener's tear, then a recast whose pitch climbs
## with each charge (the white-hot Quick Collapse version on free recasts),
## and the horizon slamming shut on the last charge.
func _play_null_r(unit, burst: Dictionary, pos: Vector3) -> void:
	var bn := int(burst.get("bn", 1))
	var bt := int(burst.get("bt", 1))
	if bn <= 1:
		play_at(champion_sound(unit, "r"), pos, 0.0, cast_mix_key("engage_dash"))
	else:
		var recast := champion_sound(unit, "r_quick" if burst.get("qc", false) else "r_recast")
		var p = play_at(recast if recast != "" else champion_sound(unit, "r"), pos, 0.0, cast_mix_key("engage_dash"))
		if p != null:
			p.pitch_scale = 1.0 + 0.08 * float(bn - 2)
	if bn >= bt and bt > 1:
		var fin := champion_sound(unit, "r_final")
		if fin != "":
			play_at(fin, pos, 0.0, "cast_ult")


## Truss's turret bolt (quiet: it fires every second) and mine blast, `unit`
## or `team`'s own if that Truss wears a skin with its own.
func play_truss(kind: String, unit, pos: Vector3, team := -1) -> void:
	var here := unit != null and is_instance_valid(unit)
	if kind == "truss_bolt":
		if here and _heard(unit):
			play_at(_ability_part("truss:bolt", "", unit, team), pos, -6.0, "champions/truss_bolt")
	elif _heard_at(null, pos):
		play_at(_ability_part("truss:mine", "", unit, team), pos, 0.0, "champions/truss_mine")


## A passive firing on `unit`: its own sound for effect `pe`
## (champions/chorus_passive_damage_enemies), else its passive sound
## (champions/ballast_passive), else nothing: most passives stay quiet.
func play_passive(unit, pe: String, pos: Vector3, info := {}) -> void:
	if pe in ["clock", "strike"] and FxCatalog.playing_id(unit) == "epoch":
		if _heard_at(info.get("target"), pos):
			_play_epoch_clock(unit, pe, pos, info)
		return
	if FxDirector.impact_only({"e": "passive", "pe": pe}):
		var target = info.get("target")
		if is_instance_valid(target):
			pos = target.global_position
		_play_impact(unit, voice_id(unit), pe, target, pos)
		return
	if pe == "double_shot_spent" or not _heard(unit):
		return
	if pe == "off" and voice_id(unit) == "bivouac":
		if (Game.player == null and (Game.viewer_team() < 0 or unit.team == Game.viewer_team())) or (Game.player != null and unit.team == Game.player.team and Game.flat_dist(pos, Game.player.global_position) <= 12.0):
			play_at(champion_sound(unit, "passive_off"), pos, -8.0, "champions/bivouac_passive_off")
		return
	# Geyser: only Thin Crust's crack (soft creak) and eruption sound here;
	# Crackline, Blowhole and Cryovolcano's eruptions are timed into his cast
	# sounds, so their warning and ring events stay quiet.
	var id: String = unit.borrowing if unit is Champion and unit.is_borrower() else voice_id(unit)
	if id == "geyser" and not pe in ["crack", "erupt"]:
		return
	var own := ""
	if id == "sharkbite" and pe in ["surface", "dive", "execute"]:
		own = champion_sound(unit, pe, id)
	elif pe.begins_with("horizon_tick_"):
		own = champion_sound(unit, pe, id)
	elif pe != "":
		own = champion_sound(unit, "passive_" + pe, id)
	if own == "":
		own = champion_sound(unit, "passive", id)
	if own != "":
		var p := play_at(own, pos, 0.0, "ability_land" if pe in ABILITY_EVENTS.get(id, []) and own.ends_with(pe) else "passive_proc")
		if p != null and pe == "feed_core":
			# Quasar in a skin that sings: each charge is a step above the last.
			p.pitch_scale = pow(2.0, 5.0 / 12.0 * maxi(int(unit.get("passive_stacks")) - 1, 0))


## A passive that shows only on its target (FxDirector.impact_only): heard where
## the target is seen, even with Voyager `id` in fog. Online `unit` is null.
func _play_impact(unit, id: String, pe: String, target, pos: Vector3) -> void:
	if not _heard_at(target, pos):
		return
	var slot := "passive_" + pe
	var own := champion_sound(unit, slot)
	if own == "":
		var skin := SkinKit.worn_as(id, null)
		own = _skin_sound_for_form(skin, slot, SkinKit.form_shown(id, null)) if skin != "" else ""
	if own == "":
		own = "champions/%s_%s" % [id, slot]
	if _sfx(own) != null:
		play_at(own, pos, 0.0, "passive_proc")


## Her Strike the Hour clock ticking or chiming, in the sounds of the skin
## `unit` wears. Online `unit` can be null (she is out of sight): the default.
func _play_epoch_clock(unit, pe: String, pos: Vector3, info: Dictionary) -> void:
	var slot := "passive_clock"
	if pe == "strike":
		slot = "r_strike" if float(info.get("mult", 1.0)) > 1.0 else "passive_strike_%d" % int(info.get("n", 1))
	var own := champion_sound(unit, slot)
	play_at(own if own != "" else "champions/epoch_" + slot, pos, 0.0, "passive_proc")


## A pickup (abilities/pickup.gd) taken by `unit`: the dropping Voyager's own
## champions/<id>_pickup (Capcom's crate popping open), named from the
## pickup's recipe key `st` ("capcom:Q" or "passive:accretor"). Pulls make
## no sound of their own (the cast already did).
func play_pickup(unit, st: String, act: String, pos: Vector3) -> void:
	if act != "take" or not _heard(unit):
		return
	var id := st.get_slice(":", 1) if st.begins_with("passive:") else st.get_slice(":", 0)
	# Only the dropper's own team can take one, so `unit`'s team finds the skin.
	var own := _ability_part(id + ":pickup", "", unit)
	play_at(own if own != "" else "cast_ally_heal", pos, 0.0, "pickup")


## A shield bursting as it runs out (Monolith's Mass Shell): the Voyager's
## own champions/<id>_w_burst, else the generic area landing.
func play_shell_burst(unit, pos: Vector3) -> void:
	if not _heard(unit):
		return
	var own := champion_sound(unit, "w_burst")
	play_at(own if own != "" else "area_land", pos)


## champions/<id>_<key>_<part> for the effect key `st` ("keel:E"), if there is
## such a file, else "". Its skin's own comes first: the skin is found by `by`
## (who did it) or, where only that is known, by `team`.
func _ability_part(st: String, part: String, by = null, team := -1) -> String:
	if st == "" or not st.contains(":") or st.begins_with("passive:"):
		return ""
	var slot := (st.get_slice(":", 1).replace("/", "_").to_lower() + "_" + part).trim_suffix("_")
	var id := st.get_slice(":", 0)
	if team < 0 and is_instance_valid(by) and by is Object and by.get("team") != null:
		team = int(by.team)
	var own := skin_sound(SkinKit.worn_by_team(id, team) if team >= 0 else SkinKit.worn_as(id, null), slot, id, team)
	if own != "":
		return own
	own = "champions/%s_%s" % [id, slot]
	return own if _sfx(own) != null else ""


## An area ability `st` landing at `pos` (the caller checks sight): its own
## landing, else the generic one. Offline from Game.fx, online from the
## area's own puppet (abilities/area_effect.gd), so both hear it on the
## frame the circle lands, whatever talents did to its delay.
func play_landing(st: String, pos: Vector3, team := -1) -> void:
	if not enabled:
		return
	var own := _ability_part(st, "land", null, team)
	if own == "":
		play_at("area_land", pos)
		return
	var last: Array = _last_landing.get(own, [])
	var now := Time.get_ticks_msec()
	if not last.is_empty() and now - int(last[0]) < LANDING_GAP_MS and Game.flat_dist(last[1], pos) < 1.0:
		return
	_last_landing[own] = [now, pos]
	play_at(own, pos, 0.0, "ability_land")


## Ability `st` hitting `target`: champions/<id>_<key>_impact, for abilities
## that have one (a shard bursting on a body). The rest stay as they were.
func play_impact(target, st: String, pos: Vector3, src = null) -> void:
	if not enabled or not _heard(target):
		return
	var own := _ability_part(st, "impact", src)
	if own != "":
		play_at(own, pos, 0.0, "ability_impact")


## A stun landing on `unit` from ability effect `st` ("shear:W"): that
## ability's own stun sound (champions/<id>_<key>_stun, Finishing Cut's
## molten clang), else the generic stun hit. Online the server sends every
## stun, so clients hear them too.
func play_stun(unit, st: String, pos: Vector3) -> void:
	if not _heard(unit):
		return
	var own := _ability_part(st, "stun")
	play_at(own if own != "" else "stun_hit", pos, 0.0, "stun_hit")


## A Relay Gate relic's cue (visuals/relic_fx.gd): audio/sfx/relics/<cue>.wav.
func play_relic(cue: String, unit, pos: Vector3) -> void:
	if _heard(unit) and _sfx("relics/" + cue) != null:
		play_at("relics/" + cue, pos, 0.0, "relic")


## An item passive going off on `unit` (visuals/item_proc_fx.gd), from its
## effect key "item:<id>": audio/sfx/items/<id>.wav. Each item is held to one
## sound per ITEM_GAP on the same unit, and burning auras to one per AURA_GAP.
func play_item_proc(unit, st: String, pos: Vector3) -> void:
	if not enabled or not _heard(unit):
		return
	var id := st.trim_prefix("item:")
	if _sfx("items/" + id) == null:
		return
	var gate := "%d:%s" % [unit.get_instance_id() if is_instance_valid(unit) else 0, id]
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_item_last.get(gate, -100.0)) < (AURA_GAP if id in ITEM_AURAS else ITEM_GAP):
		return
	if _item_last.size() >= 256:
		_item_last.clear()
	_item_last[gate] = now
	play_at("items/" + id, pos, 0.0, "item_proc")


## A Reactor page Module's trigger (visuals/reactor_fx.gd): each Module has
## its own sting in audio/sfx/reactor/<id>.wav (tools/sfx_gen/kits/reactor.py).
## Modules that fire often are quieter and share ReactorFx's repeat gap.
func play_reactor(id: String, unit, pos: Vector3) -> void:
	if id == "" or not _heard(unit):
		return
	var key := "reactor/" + id
	var vol := -7.0 if id in ReactorFx.FREQUENT else -3.0
	if id in ReactorFx.FREQUENT and is_instance_valid(unit):
		var gate := "%d:%s" % [unit.get_instance_id(), id]
		var now := Time.get_ticks_msec() / 1000.0
		if now - float(_reactor_last.get(gate, -100.0)) < ReactorFx.REPEAT_GAP:
			return
		if _reactor_last.size() >= 256:
			_reactor_last.clear()
		_reactor_last[gate] = now
	if _sfx(key) != null:
		play_at(key, pos, vol, key)
	else:
		play_at("passive_proc", pos)


## Statuses with a sound of their own when they start on a Voyager. StatusFx
## plays them as it draws the status, so they need no network message.
const STATUS_HITS := {"silence": "silence_hit", "taunted": "taunt_hit", "sight_capped": "blind_hit", "grounded": "grounded_hit"}


## The sting for a status landing: "rooted" (Ballast Plating), "knocked_up"
## (Anchor Drop) or "cooldown_reset" (Scatter on a takedown, the Voyager's
## own champions/<id>_reset if it has one).
func play_status(kind: String, unit, pos: Vector3) -> void:
	if not _heard(unit):
		return
	match kind:
		"rooted":
			play_at("root_hit", pos)
		"knocked_up":
			play_at("knockup_hit", pos)
		"cooldown_reset":
			var own := champion_sound(unit, "reset")
			play_at(own if own != "" else "cooldown_reset", pos, 0.0, "cooldown_reset")
		"silence", "taunted", "sight_capped", "grounded":
			play_at(STATUS_HITS[kind], pos)


## The sound of `unit`'s own body being hit: a lane minion's by its kind
## (minions/<kind>_hit), a Voyager's by what it is made of (BODY_HITS).
func hit_sound(unit) -> String:
	if is_instance_valid(unit):
		if sounds_like_voyager(unit):
			var own := "hits/" + str(BODY_HITS.get(voice_id(unit), ""))
			return own if _sfx(own) != null else "hit_champion"
		if unit is Minion:
			var own := "minions/%s_hit" % ("walker" if unit is SiegeWalker else unit.kind)
			return own if _sfx(own) != null else "hit"
	return "hit"


## `unit` taking a hit (a Voyager or a lane minion; structures and monsters
## have their own).
func play_hit(unit, pos: Vector3, volume_db := 0.0) -> void:
	var own := hit_sound(unit)
	var row := "hit_champion" if own == "hit_champion" or own.begins_with("hits/") else "hit"
	play_at(own, pos, volume_db, row)


## A basic attack by `unit` (towers, minions and monsters have their own).
## `ramp`: a tower's ramp stage on a Voyager (-1 otherwise): stage 1 and the
## cap each have a heavier shot sound (data/tower_rules.gd).
func play_attack(unit, ranged: bool, empowered: bool, pos: Vector3, ramp := -1, gun := "", form := "", charged := "") -> void:
	if not _heard(unit):
		return
	if unit is Tower:
		if ramp >= TowerRules.get_rules().ramp_max_stage:
			play_at("tower_shot_max", pos, 0.0, "tower_shot_max")
		elif ramp >= 1:
			play_at("tower_shot_ramp", pos, 0.0, "tower_shot_ramp")
		else:
			play_at("tower_shot", pos)
	elif unit is SiegeWalker:
		play_at("minions/walker_attack", pos)
	elif unit is Minion and unit.kind == "cannon":
		play_at("cannon_shot", pos)
	elif unit is Monster:
		play_monster(unit, "attack", pos, ranged)
	elif unit is Minion:
		var kind_sound := "minions/%s_attack" % unit.kind
		if _sfx(kind_sound) != null:
			play_at(kind_sound, pos, 0.0, "minion_attack")
		else:
			play_at("attack_ranged" if ranged else "attack_melee", pos, -6.0)
	elif unit is FountainTurret:
		play_at("structures/fountain_shot", pos)
	else:
		var generic := "attack_ranged" if ranged else "attack_melee"
		var slot := form_slot(unit, "attack")
		if form in ["jarvis", "sharkbite"]:
			slot = "attack_jarvis" if form == "jarvis" else "attack"
		var own := champion_sound(unit, slot)
		if own == "":
			own = champion_sound(unit, "attack")
		# Dual-wielders (Strafe): the Left gun and both-guns bursts have their
		# own files; the Right gun is the plain attack sound.
		var hand := {"L": "attack_left", "both": "attack_both"}.get(gun, "") as String
		if hand != "" and champion_sound(unit, hand) != "":
			own = champion_sound(unit, hand)
		var look := voyager_attack_sound(unit)
		if look != "":
			own = look
		play_at(own if own != "" else generic, pos, 2.0 if empowered else 0.0, generic)
		if not ranged:
			play_charged_hit(unit, pos, charged)


## The hit of an attack that ability `key` charged (Null's Void Edge, Vigil's
## Breakwater): it sends no ability hit of its own, so its impact sounds with the
## swing. A Q like that (Rivet Slam) is heard when a skin has its own sound for it.
func play_charged_hit(unit, pos: Vector3, key: String) -> void:
	if not key in ["Q", "W"] or not _heard(unit):
		return
	var hit := champion_sound(unit, key.to_lower() + "_impact")
	if hit != "" and (key == "W" or hit.begins_with("skins/")):
		play_at(hit, pos, 0.0, "ability_impact")


## A jungle monster's own sound for `event` ("attack", "hit", "aggro",
## "death", "pulse", "scatter", "frenzy"; spawns go through
## play_monster_spawn): monster_sound() for its model id, the same online
## (puppets carry the model id). A model without that file gets today's generic sound for
## attacks, hits and deaths, and silence for the rest. `ranged` picks the
## generic attack.
func play_monster(unit, event: String, pos: Vector3, ranged := false) -> void:
	if not enabled or not _heard(unit):
		return
	var own := monster_sound(unit, event)
	if own != "":
		play_at(own, pos, 0.0, "monster_" + event)
		return
	match event:
		"attack":
			play_at("attack_ranged" if ranged else "attack_melee", pos, -6.0)
		"hit":
			play_at("hit", pos, -6.0)
		"death":
			play_at("minion_death", pos)


## A lane minion of `kind` ("melee", "caster", "cannon", or "walker" for a
## Siege Walker) dying at `pos`.
func play_minion_death(kind: String, pos: Vector3) -> void:
	var own := "minions/%s_death" % kind
	if _sfx(own) == null:
		own = "minion_death"
	play_at(own, pos, 0.0, own if MIX.has(own) else "minion_death")


## A move of the Relay Leviathan or a Salvage Hauler (`info.mv`), as its warning
## appears ("npc_move") or as it lands ("npc_impact"), offline and online.
## A move aimed at a distant spot is heard only by who sees that spot, exactly
## like its warning on the ground (FxDirector), so it gives nothing away.
func play_npc_move(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	var mv := str(info.get("mv", ""))
	var at_spot: bool = mv == "dive" or (mv == "hauler_slam" and NpcFx.model_of(unit) == "salvage_hauler")
	if not _heard_at(null if at_spot else unit, pos):
		return
	var own := "monsters/salvage_hauler_slam" if mv == "hauler_slam" else "monsters/relay_beast_" + mv
	if kind == "npc_move" and mv != "enrage":
		play_at(own + "_wind", pos, 0.0, "monster_wind")
	else:
		play_at(own, pos, 0.0, "monster_move")


## Zerus's passive cue `pe` on enemy `target` at `pos`. Residue only sounds
## when stacks are gained, never as they fade (`decay`). Crystallize's glass
## shatter waits for the shell to break, `dur` seconds after it forms, and is
## skipped if the target died, went untargetable, entered stasis or went
## out of sight first (the simulation skips the shatter then too). `check_fog`: whether
## the team on screen must see the target (or the spot, if its puppet is gone).
func play_zerus_passive(pe: String, pos: Vector3, target, dur: float, decay: bool, check_fog: bool, target_team := -1, by = null) -> void:
	if not enabled or (pe == "residue" and decay):
		return
	if pe == "crystallize" and dur > 0.0:
		# The shatter plays where the shell is when it breaks, so it needs a
		# live target to check then; without one it would sound at a stale spot.
		if target == null:
			return
		await _match_delay(dur)
		if not is_instance_valid(target) or not target.alive or not target.targetable or (target.has_method("in_stasis") and target.in_stasis()):
			return
		pos = target.global_position
		# Online too: the server saw the shell form, but the target may have
		# walked into fog during the wait.
		if not _heard(target):
			return
	if check_fog:
		# A despawned target puppet: use sight at the event instead.
		# A target that died on this tick (an execute) arrives without its
		# puppet but with its team: that team always hears it, as it sees it.
		var heard := _heard(target) if target != null and is_instance_valid(target) \
			else (target_team >= 0 and target_team == Game.viewer_team()) or _heard_at(null, pos)
		if not heard:
			return
	play_at(_ability_part("zerus:passive", pe, by), pos, 0.0, "champions/zerus_passive_" + pe)


## A kit's own moment (VoyagerKit.moment): champions/<id>_<name>.wav, if any.
func play_kit_moment(ev: Dictionary, pos: Vector3) -> void:
	var id := str(ev.get("st", "")).trim_prefix("passive:").get_slice(":", 0)
	var src = ev.get("src")
	var side := int(src.team) if is_instance_valid(src) else int(ev.get("tm", -1))
	# The skin's own sound for it, else the Voyager's.
	var own := skin_sound(SkinKit.worn_by_team(id, side), str(ev.get("pe", "")), id, side) if side >= 0 else ""
	if own == "":
		own = "champions/%s_%s" % [id, ev.get("pe", "")]
	if _sfx(own) != null and (int(ev.get("tm", -1)) == Game.viewer_team() or _heard_at(ev.get("unit"), pos)):
		play_at(own, pos, 0.0, "ability_land")


## Online: the sound for an effect event from the server (FxDirector.decode).
## Puppets never emit Game.fx, so without this an online client heard no
## casts or Voyager attacks at all.
func play_net_event(ev: Dictionary) -> void:
	if not enabled:
		return
	var event_pos := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
	match ev.get("e"):
		"drones_spawn":
			_on_drones_spawned(0)
			return
		"salvage_pickup":
			_on_drones_taken(ev.team, 0)
			return
		"pool_unlock":
			if ev.team == Game.viewer_team():
				_on_pool_unlocked(ev.team)
			return
		"relay_gate_spawn", "relay_gate_taken":
			_on_fx(ev.e, null, event_pos, ev)
			return
	if ev.get("e") in FxDirector.PERSONAL_SOUNDS:
		_on_fx(ev.e, ev.get("unit"), event_pos, {})
		return
	if ev.get("e") in FxDirector.POSITIONAL_SOUNDS:
		# Players receive only visible events. A team-fog spectator receives
		# everything, so require a visible puppet there, even after despawn.
		var target = ev.get("unit")
		if Game.spectating and Game.viewer_team() >= 0 and not is_instance_valid(target):
			return
		if _heard(target):
			var quieter := -6.0 if ev.get("st") == "lane" else 0.0
			# A target already gone (a decoy's last hit) keeps the event's plain sound.
			if ev.e in ["hit", "hit_champion"] and is_instance_valid(target):
				play_hit(target, event_pos, quieter)
			else:
				play_at(ev.e, event_pos, quieter)
		return
	if ev.get("e") == "passive" and ev.get("st") == "passive:epoch" and ev.get("pe") in ["clock", "strike"]:
		if _heard_at(ev.get("tgt"), event_pos):
			_play_epoch_clock(ev.get("unit"), ev.pe, event_pos, ev)
		return
	if FxDirector.impact_only(ev):
		_play_impact(ev.get("unit"), str(ev.get("st", "")).trim_prefix("passive:"), str(ev.pe), ev.get("tgt"), event_pos)
		return
	if ev.get("e") == "shelter_end":
		if _heard_at(ev.get("unit"), event_pos):
			play_shelter_end(str(ev.st), event_pos, FxDirector.shelter_team(ev))
		return
	if ZerusFx.is_target_passive(ev):
		# Fog is checked on clients too: spectators get every Zerus event.
		play_zerus_passive(str(ev.pe), event_pos, ev.get("tgt"), float(ev.get("dur", ZerusFx.SHELL_DELAY)), bool(ev.get("decay", false)), true, int(ev.get("tt", -1)), ev.get("unit"))
		return
	if ev.get("e") == "monolith_cue" and ev.get("st") == "q_hum":
		if _heard_at(ev.get("unit"), event_pos):
			play_at(_ability_part("monolith:Q", "hum", ev.get("unit")), event_pos, 0.0, "champions/monolith_q_hum")
		return
	if ev.get("e") == "ruin_recapture":
		_on_fx("ruin_recapture", null, event_pos, ev)
		return
	if ev.get("e") == "kit":
		play_kit_moment(ev, event_pos)
		return
	if ev.get("e") == "relic":
		if _heard_at(ev.get("unit"), event_pos):
			play_relic(str(ev.get("rk", "")), ev.get("unit"), event_pos)
		return
	if ev.get("e") == "reactor":
		if _heard_at(ev.get("unit"), event_pos):
			play_reactor(str(ev.get("mid", "")), ev.get("unit"), event_pos)
		return
	if ev.get("e") in ["truss_bolt", "truss_mine_blast"]:
		var from = ev.get("unit") if is_instance_valid(ev.get("unit")) else ev.get("src")
		play_truss(str(ev.e), from, event_pos)
		return
	if ev.get("e") == "creep_died":
		if _heard_at(null, event_pos):
			play_minion_death(str(ev.get("mk", "")), event_pos)
		return
	if ev.get("e") in ["npc_move", "npc_impact"]:
		play_npc_move(str(ev.e), ev.get("unit"), event_pos, ev)
		return
	if ev.get("e") == "monster_died":
		# The puppet may be gone already, so the event names its model.
		var fell := "monsters/%s_death" % ev.get("mid", "")
		if _heard_at(ev.get("unit"), event_pos):
			# A Salvage drone ("salvage", or "salvage_last" for the gold one)
			# sounds the same as offline (_on_unit_died).
			if str(ev.get("mid", "")) in ["salvage", "salvage_last"]:
				play_at("drone_death", event_pos)
				return
			play_at(fell if _sfx(fell) != null else "minion_death", event_pos, 0.0, "monster_death")
		return
	var u = ev.get("unit")
	if u == null or not is_instance_valid(u):
		return
	var pos := Vector3(float(ev.get("x", u.global_position.x)), u.global_position.y, float(ev.get("z", u.global_position.z)))
	match ev.get("e", ""):
		"channel_start", "channel_cancel":
			_on_fx(ev.e, u, pos, {"team": u.team, "dur": ev.get("dur", CHANNEL_SECONDS)})
		"cast":
			var st: String = ev.get("st", "")
			# A stance variant ("solstice:Q/night") sounds like its key, as offline;
			# brood keys ("drone_druid:R2") keep the digit for their own sounds.
			var key := st.get_slice(":", 1).get_slice("/", 0) if st.contains(":") and not st.begins_with("item:") and not st.begins_with("spell:") else ""
			play_cast(u, key, ev.get("ak", ""), pos, ev)
		"attack":
			# Minions and other units without data carry their own shot speed.
			var d = u.get("data")
			var spd: float = d.projectile_speed if d is ChampionData else float(u.get("projectile_speed"))
			play_attack(u, spd > 0.0, ev.get("emp", false), pos, int(ev.get("rs", -1)), str(ev.get("gun", "")), str(ev.get("form", "")), str(ev.get("ck", "")))
		"passive":
			play_passive(u, str(ev.get("pe", "")), pos, ev)
		"monolith_cue":
			play_monolith_cue(u, str(ev.get("st", "")), pos)
		"hooked":
			if _heard(u):
				play_hook_hit(ev.get("st", "") == "monolith:E", ev.get("src"), pos)
		"monster_spawn":
			play_monster_spawn(u, pos, bool(ev.get("ld", false)))
		"shell_burst":
			play_shell_burst(u, pos)
		"pickup":
			play_pickup(u, str(ev.get("st", "")), str(ev.get("act", "")), pos)
		"stunned":
			play_stun(u, str(ev.get("st", "")), pos)
		"rooted", "knocked_up", "cooldown_reset":
			play_status(ev.get("e", ""), u, pos)
		"band_hit":
			if _heard(u):
				play_at(_ability_part("null:E", "band", ev.get("src")), pos, 0.0, "ability_impact")
		"ability_hit":
			if ev.get("st") == "hush:E_hit" and _heard(u):
				play_at(_ability_part("hush:E", "hit", ev.get("src")), pos, 0.0, "champions/hush_e_hit")
			elif str(ev.get("st", "")).begins_with("item:"):
				play_item_proc(u, str(ev.st), pos)
			else:
				play_impact(u, str(ev.get("st", "")), pos, ev.get("src"))
		"parried", "landed":
			play_duel_event(ev.get("e", ""), u, pos)
		"buffed", "healed", "shielded":
			if ev.get("e", "") != "shielded" and not play_effect_cue(u, str(ev.get("st", "")), str(ev.get("pe", "")), pos):
				play_heal(u, str(ev.get("st", "")), pos)
			if ev.get("cl", false) and _heard(u):
				play_at("cleanse", pos)
			if ev.get("e", "") == "shielded" and ev.get("src") == u and _heard(u):
				play_at("cast_shield", pos, -6.0)
		"charge_start":
			play_charge(u, str(ev.get("key", "")))
		"charge_end":
			stop_charge(u)
		"monster_aggro", "monster_frenzy", "sentinel_pulse", "scout_scatter", "overclock_granted":
			play_camp_event(ev.get("e", ""), u, pos)


## The Relay Prime camp events (offline from Game.fx, online from the
## server): a monster spawning or noticing its attacker, the Raider Pack's
## Pack Frenzy stacking up, the Sentinel's
## Overclock pulse, a Scrap Scout's scatter dash, and the Overclock buff
## landing on a Voyager (heard by everyone who sees them).
func play_camp_event(kind: String, unit, pos: Vector3) -> void:
	match kind:
		"monster_aggro":
			play_monster(unit, "aggro", pos)
		"monster_frenzy":
			play_monster(unit, "frenzy", pos)
		"sentinel_pulse":
			play_monster(unit, "pulse", pos)
		"scout_scatter":
			play_monster(unit, "scatter", pos)
		"overclock_granted":
			if _heard(unit):
				play_at("monsters/overclock_granted", pos, 0.0, "monster_overclock")


## Equinox's Parry blocking a hit ("parried": a ringing clash) and Parsec
## landing his jump ("landed": a ground slam), each the Voyager's own sound.
func play_duel_event(kind: String, unit, pos: Vector3) -> void:
	if not _heard(unit):
		return
	if kind == "parried":
		var clash := champion_sound(unit, "parry")
		play_at(clash if clash != "" else "champions/equinox_parry", pos)
		return
	# Each jumper's own landing ("champions/<id>_land", or its skin's), Parsec's otherwise.
	var own := champion_sound(unit, "land") if unit != null and is_instance_valid(unit) and unit.get("data") != null else ""
	play_at(own if own != "" else "champions/parsec_land", pos)


## A hold-to-charge ability (Reel In) starts charging: the Voyager's own
## charge sound for `key` ("champions/salvor_r_charge"), a rising winch that
## lasts the full charge, or the empower swell if it has none. stop_charge()
## cuts it when the charge fires or drops.
func play_charge(unit, key: String) -> void:
	if unit == null or not is_instance_valid(unit) or not _heard(unit):
		return
	stop_charge(unit)
	var own := champion_sound(unit, key.to_lower() + "_charge")
	var p := play_at(own if own != "" else "cast_empower", unit.global_position, -2.0)
	if p == null:
		return
	var id: int = unit.get_instance_id()
	_charge_players[id] = p
	# Like a recall, a held charge must go quiet while its Voyager is hidden.
	_recall_channels.append([p, unit, p.volume_db])
	p.tree_exiting.connect(func():
		if _charge_players.get(id) == p:
			_charge_players.erase(id))


## A buff or heal that names its effect `pe` (Breach Surge: st "shear:R",
## pe "breach_surge") plays champions/<id>_<key>_<pe> if it exists
## (shear_r_breach_surge). True if it played one.
func play_effect_cue(unit, st: String, pe: String, pos: Vector3) -> bool:
	if not enabled or pe == "":
		return false
	var name := _ability_part(st, pe, unit)
	if name == "":
		return false
	if _heard(unit):
		play_at(name, pos)
	return true


## A heal from ability effect `st` ("shear:E") landing on `unit` (a
## "healed" or "buffed" event): the ability's own heal cue,
## champions/<id>_<key>_heal (Cutting Torch Dash's pass heal), heard by
## whoever sees `unit`. Abilities without one stay quiet.
func play_heal(unit, st: String, pos: Vector3) -> void:
	if not enabled or not _heard(unit):
		return
	if st.begins_with("item:"):
		play_item_proc(unit, st, pos)
		return
	var name := _ability_part(st, "heal", unit)
	if _sfx(name) != null:
		play_at(name, pos)


## A dash trail catching (abilities/trail_zone.gd): its own sound, named
## after the ability's effect key ("shear:R" -> champions/shear_r_trail,
## Molten Breach's seam sizzle), heard by anyone who can see where it is.
## Trails without one stay quiet. The online copy of a trail calls this
## too, so clients hear it from the same "trail" effect message.
func play_trail(caster, fx_style: String, pos: Vector3) -> void:
	if not enabled:
		return
	var name := _ability_part(fx_style, "trail", caster)
	if _sfx(name) == null or not _heard_at(caster, pos):
		return
	play_at(name, pos)


func stop_charge(unit) -> void:
	if unit == null:
		return
	var id: int = unit.get_instance_id()
	var p = _charge_players.get(id)
	_charge_players.erase(id)
	if p != null and is_instance_valid(p):
		p.stop()
		p.queue_free()


## Fades out channel sound `p` after `secs`: no event says that a pickup, a
## Salvage claim or a teleport succeeded, and the sound is as long as a recall.
func _end_channel_after(p: AudioStreamPlayer3D, secs: float) -> void:
	var sound: WeakRef = weakref(p)
	_match_delay(secs).connect(func() -> void:
		var player := sound.get_ref() as AudioStreamPlayer3D
		if player == null:
			return
		_recall_channels = _recall_channels.filter(func(c: Array) -> bool: return c[0] != player)
		var tw := _match_clock.create_tween()
		player.tree_exiting.connect(tw.kill, CONNECT_ONE_SHOT)
		tw.tween_property(player, "volume_db", -60.0, 0.15)
		tw.tween_callback(player.queue_free))


## True while `unit`'s channel sound plays from a channel event.
func has_channel(unit) -> bool:
	return is_instance_valid(_channel_players.get(unit.get_instance_id()))


func _stop_channel(unit) -> void:
	var id: int = unit.get_instance_id()
	var p = _channel_players.get(id)
	_channel_players.erase(id)
	if p != null and is_instance_valid(p):
		p.stop()
		p.queue_free()


func _on_unit_died(u, killer) -> void:
	if not enabled or u == null or not is_instance_valid(u):
		return
	var pos: Vector3 = u.global_position
	# Copies vanish without a kill. Lag emits its impact separately on a hit.
	if u is Afterimage or u is Decoy:
		return
	var mine := _is_me(killer)
	if u.is_champion:
		var own := champion_sound(u, "death")
		# A skin's own death goes before the usual two beats.
		if _heard(u) and (own.begins_with("skins/") or not play_death_moment(u, pos)):
			play_at(own if own != "" else "champion_death", pos, 0.0, "champion_death")
		# Its body and gear hitting the floor, timed to its own death animation.
		var drop := fall_sound(u)
		if drop != "" and _heard(u):
			play_at(drop, pos, 0.0, "champion_fall")
		play_voice_for(u, "death")
		if killer != null and is_instance_valid(killer) and killer.is_champion:
			play_voice_for(killer, "kill")
		if Game.player != null:
			if u.team == Game.player.team:
				play_ui("kill_ally")
				play_announcer("ally_slain")
			else:
				play_ui("kill_enemy")
				play_announcer("enemy_slain")
		if mine:
			play_ui("gold_big")
		_stop_channel(u)
	elif u.is_structure:
		play_ui("structures/core_destroyed" if u is CoreStructure else "structures/gate_destroyed" if u is LaneGate else "structure_destroyed")
		# Our tower falling, or ours taking one; a fight between the other two
		# teams (3v3v3) gets the plain sound only.
		if Game.player != null:
			if u.team == Game.player.team:
				play_announcer("tower_lost")
			elif Game.destroyer_team(u, killer) == Game.player.team or Game.team_count == 2:
				play_announcer("tower_destroyed")
	elif u.is_ward:
		if _heard(u) or mine:
			play_at("ward_destroyed", pos)
	else:
		# Your last hits ring "last_hit_coin" with their "+N gold" popup
		# (visuals/combat_text.gd), offline and online alike.
		if u is Monster and not u is SalvageDrone:
			play_monster(u, "death", pos)
		elif _heard(u):
			if u is SalvageDrone:
				play_at("drone_death", pos)
			else:
				play_minion_death("walker" if u is SiegeWalker else str(u.get("kind")), pos)


func _on_match_ended(winner: int) -> void:
	# The match ending plays it with the winners.
	if not MatchEnding.wanted(get_tree()):
		play_result(winner)


## The announcer and the music for the match's result.
func play_result(winner: int) -> void:
	if not enabled:
		return
	var won: bool = Game.player == null or winner == Game.player.team
	play_announcer("victory" if won else "defeat")
	# The music stinger replaces the short sound effect when it exists.
	if not play_music("victory" if won else "defeat", 0.5, false):
		play_ui("match_victory" if won else "match_defeat")


## Connects to the team systems (objectives) once a 5v5 match builds them.
func _watch_team_systems() -> void:
	var ts = Game.team_systems
	if ts == _team_systems:
		return
	_team_systems = ts
	if ts == null or not is_instance_valid(ts):
		return
	if ts.has_signal("drones_spawned"):
		ts.drones_spawned.connect(_on_drones_spawned)
	if ts.has_signal("drones_taken"):
		ts.drones_taken.connect(_on_drones_taken)
	if ts.has_signal("pool_items_unlocked"):
		ts.pool_items_unlocked.connect(_on_pool_unlocked)


func _on_drones_spawned(_count) -> void:
	play_ui("drones_spawn")
	play_announcer("salvage_spawn")


func _on_drones_taken(team, _packs) -> void:
	var viewer := Game.viewer_team()
	play_ui("salvage_pickup" if viewer < 0 or team == viewer else "objective_alert")
	_announce_for_team(team, "salvage_taken", "salvage_lost")


func _on_pool_unlocked(team) -> void:
	if Game.player == null or team == Game.player.team:
		play_ui("pool_unlock")
		play_announcer("pool_unlocked")


func _announce_for_team(team: int, ours: String, theirs: String) -> void:
	var viewer := Game.viewer_team()
	if viewer < 0 or team == viewer:
		play_announcer(ours)
	else:
		play_announcer(theirs)


# ---------------------------------------------------------- UI clicks

## Every button in the game clicks, without each UI script asking.
func _on_node_added(n: Node) -> void:
	if n is ChampionSelect:
		_select_ref = weakref(n)
	if n is LobbyScreen:
		_lobby_ref = weakref(n)
	if n is ShopPanel:
		n.visibility_changed.connect(func(): play_ui("ui_open" if n.visible else "ui_close"))
	if n is BaseButton and not n.has_meta("no_click_sound"):
		n.pressed.connect(func(): play_ui("ui_click"))
	elif n is Slider and not n.has_meta("no_click_sound"):
		n.drag_ended.connect(func(_changed): play_ui("ui_click"))


# ---------------------------------------------------------- music (hook)

func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


## Fades to the track res://audio/music/<track>.<ogg|wav|mp3>. If there is
## no such file, the current music fades out and nothing else happens.
## `loop` repeats it (ogg and mp3 files; wav files loop as imported).
## Returns true if the track was found (or is already playing).
func play_music(track: String, fade := 1.5, loop := true) -> bool:
	if track == music_track:
		return _music_found
	music_track = track
	_music_found = false
	if not enabled:
		return false
	var path := _find_audio(MUSIC_DIR + track) if track != "" else ""
	for t in _music_tweens:
		if t != null and t.is_valid():
			t.kill()
	_music_tweens.clear()
	# Fade out whatever is playing; the new track goes on the other player.
	var old: AudioStreamPlayer = _music_a if _music_a.playing else (_music_b if _music_b.playing else null)
	var new_p := _music_b if old == _music_a else _music_a
	if old != null:
		var t := create_tween()
		t.tween_property(old, "volume_db", -80.0, fade)
		t.tween_callback(old.stop)
		_music_tweens.append(t)
	if path == "":
		return false
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis or s is AudioStreamMP3:
		s.loop = loop
	new_p.stream = s
	new_p.volume_db = -40.0
	new_p.play()
	_music_tweens.append(create_tween())
	_music_tweens[-1].tween_property(new_p, "volume_db", 0.0, fade)
	_music_found = true
	return true


## Menu, Voyager select (playing or spectating) or match music, whichever
## fits the screen.
func _update_music() -> void:
	var in_match := _player_in_match()
	if in_match and not _was_in_match:
		play_voice_for(Game.player, "pick")
		play_announcer("match_start")
	_was_in_match = in_match
	# Victory/defeat plays out while the finished match is still open; once
	# it's gone (back to the lobby or menu), game_over must not keep the
	# music silent. Game.reset() only clears it when the next match loads.
	var w = Game.world
	if Game.game_over and w != null and is_instance_valid(w) and w.is_inside_tree():
		return
	# Mid scene change (no current scene yet): keep the track that's playing
	# instead of dipping to menu music for a few frames.
	if get_tree().current_scene == null:
		return
	play_music(current_music_track())


## True while the player's own Voyager is in a running match scene (a
## detached Voyager being freed after the match doesn't count).
func _player_in_match() -> bool:
	return is_instance_valid(Game.world) and Game.world.is_inside_tree() \
		and is_instance_valid(Game.player) and Game.world.is_ancestor_of(Game.player)


## Which looping track fits the screen: "match" in a match (players and
## spectators alike, from the online match's loading screen on),
## "spectate_select" while a spectator watches an online Voyager select,
## "champ_select" for players in Voyager select (online or offline),
## otherwise "menu".
func current_music_track() -> String:
	if _player_in_match():
		return "match"
	# The active world is assigned before Voyager models load. Spectators
	# and replays can stay in that world without ever owning a Voyager.
	var w = Game.world
	if is_instance_valid(w) and w.is_inside_tree() and w == get_tree().current_scene:
		return "match"
	var draft := _online_draft_track()
	if draft != "":
		return draft
	var sel = _select_ref.get_ref() if _select_ref != null else null
	if sel != null and is_instance_valid(sel) and sel.is_inside_tree() and sel.visible:
		return "champ_select"
	return "menu"


## The track for an online lobby's Voyager select (every mode): players hear
## "champ_select" like the offline pick screen, spectators "spectate_select".
## Empty when no online Voyager select is on screen.
func _online_draft_track() -> String:
	var lobby = _lobby_ref.get_ref() if _lobby_ref != null else null
	if lobby == null or not is_instance_valid(lobby) or not lobby.is_inside_tree() or not lobby.visible:
		return ""
	var net = lobby.net
	if net == null or not is_instance_valid(net):
		return ""
	# First Selection counts as part of it, and so does the short gap after
	# the last pick before the match scene opens (no menu music in between).
	if net.lobby.get("phase", "") not in [DedicatedServer.PHASE_SELECTION, DedicatedServer.PHASE_DRAFT, DedicatedServer.PHASE_MATCH]:
		return ""
	return "spectate_select" if net.spectating else "champ_select"


# ---------------------------------------------------------- voice (hooks)

## Folder name for a champion's voice lines: the champion file's name
## (data/beepis.tres -> "beepis").
func voice_id(champ) -> String:
	if not is_instance_valid(champ):
		return ""
	var data = champ._data if champ is Afterimage else champ.get("data")
	if data == null:
		return ""
	var path: String = data.resource_path
	if path != "":
		return path.get_file().get_basename()
	return String(data.display_name).to_lower()


## Plays res://audio/voice/<champion>/<line>.<ogg|wav|mp3> from the champion,
## if the file exists and the champion isn't still talking. Lines used by
## the game: pick, ultimate, kill, death, respawn.
func play_voice_for(champ, line: String) -> void:
	if not enabled or champ == null or not is_instance_valid(champ) or not _heard(champ):
		return
	var id := voice_id(champ)
	if id == "" or Time.get_ticks_msec() < _voice_ready_at.get(id, 0):
		return
	var path := _find_audio(VOICE_DIR + id + "/" + line)
	if path == "":
		return
	_voice_ready_at[id] = Time.get_ticks_msec() + int(VOICE_COOLDOWN * 1000.0)
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.bus = "Voice"
	p.unit_size = NEAR_DISTANCE * 1.5
	p.max_distance = MAX_DISTANCE
	p.finished.connect(p.queue_free)
	add_child(p)
	p.global_position = champ.global_position + Vector3(0, 1.5, 0)
	p.play()


var _announcer: AudioStreamPlayer

## Plays res://audio/voice/announcer/<line>.<ogg|wav|mp3> if it exists. A new
## line cuts off the one before it.
func play_announcer(line: String) -> void:
	if not enabled:
		return
	var path := _find_audio(VOICE_DIR + "announcer/" + line)
	if path == "":
		return
	if _announcer == null:
		_announcer = AudioStreamPlayer.new()
		_announcer.bus = "Voice"
		add_child(_announcer)
	_announcer.stream = load(path)
	_announcer.play()


# ------------------------------------------ Voyager moments (tools/sfx_gen/kits/)
# Basic attacks, recall and deaths that match the Lit Hull visuals
# (visuals/attack_fx.gd, visuals/voyager_moments.gd). Picked on the client
# from the Voyager's data file, so they work the same online with no new
# messages. Each falls back to the older sound when its file is missing.

## Use the projectile's launch form even if its owner has since changed.
func _attack_hit_skin_sound(rec: Dictionary) -> String:
	var skin := str(rec.get("skin", ""))
	return _skin_sound_for_form(skin, "hit", int(rec.get("skin_form", 1))) if skin != "" else ""


## Attack sounds a Voyager may switch between (forms, guns): such Voyagers
## keep their own champions/ files so every shot of theirs still matches.
const ATTACK_VARIANTS := ["attack_condensed", "attack_jarvis", "attack_left", "attack_second"]


## Copies keep the Voyager's sounds without counting as Voyagers in combat.
func sounds_like_voyager(unit) -> bool:
	return unit is Decoy or unit is Afterimage or unit.get("is_champion") == true


## `unit`'s basic attack sound from its attack look (attacks/<id>), or "".
func voyager_attack_sound(unit) -> String:
	var id := voice_id(unit)
	if id == "" or not sounds_like_voyager(unit):
		return ""
	for v in ATTACK_VARIANTS:
		if champion_sound(unit, v) != "":
			return ""
	if champion_sound(unit, "attack").begins_with("skins/"):
		return ""
	var name := "attacks/" + id
	return name if _sfx(name) != null else ""


## A Voyager's ranged attack head landing on `target` (Projectile, with the
## look `rec` from AttackFx.look): a small spark in the head's shape.
func play_attack_hit(target, rec: Dictionary) -> void:
	if not enabled or rec.is_empty() or target == null or not is_instance_valid(target) or not _heard(target):
		return
	# A Voyager's own (attacks/hit_<id>), else the one for its shot's shape.
	var own := "attacks/hit_" + str(rec.get("key", "")).trim_prefix("passive:")
	var worn := _attack_hit_skin_sound(rec)
	if worn != "":
		own = worn
	var has_own := _sfx(own) != null
	var p := play_at(own if has_own else "attacks/hit_" + str(rec.get("shape", "")), target.global_position, 0.0, "attack_spark")
	if p != null and not has_own:
		p.pitch_scale *= _moment_pitch(str(rec.get("key", "")))


## The sound for `part` of `unit`'s recall in its own style
## (VoyagerMoments.of): "chan" (its channel) or "out" (its departure), or "".
func recall_moment(unit, part: String) -> String:
	if unit == null or not is_instance_valid(unit) or not unit.get("is_champion") or voice_id(unit) == "":
		return ""
	var st := VoyagerMoments.of(unit)
	var name := "moments/%s_%s" % [part, st.chan if part == "chan" else st.out]
	return name if _sfx(name) != null else ""


## Plays `part` of `unit`'s recall at `pos` (RecallFx calls this online),
## or `fallback` (recall_start, recall_depart) when it has none. `fallback`
## is also its MIX row.
func play_recall(unit, part: String, pos: Vector3, fallback: String) -> AudioStreamPlayer3D:
	var own := recall_moment(unit, part)
	if own == "":
		return play_at(fallback, pos)
	var p := play_at(own, pos, 0.0, fallback)
	if p != null:
		p.pitch_scale *= _moment_pitch(voice_id(unit))
		if part == "chan":
			_recall_channels.append([p, unit, p.volume_db])
	return p


## Keep recalls and held charges quiet while their Voyager is out of sight.
func _watch_recalls() -> void:
	for i in range(_recall_channels.size() - 1, -1, -1):
		var c: Array = _recall_channels[i]
		if not is_instance_valid(c[0]):
			_recall_channels.remove_at(i)
		else:
			c[0].volume_db = c[2] if is_instance_valid(c[1]) and _heard(c[1]) else -80.0


## Champion `u`'s own two-beat death (VoyagerMoments): beat one now, beat
## two as its body vanishes (VoyagerMoments.BODY_GONE). False when its files
## are missing, so the caller plays the older death sound.
func play_death_moment(u, pos: Vector3) -> bool:
	if voice_id(u) == "":
		return false
	var form: String = VoyagerMoments.of(u).death
	var fall := "moments/death_%s_fall" % form
	var gone := "moments/death_%s_gone" % form
	if _sfx(fall) == null or _sfx(gone) == null:
		return false
	var pitch := _moment_pitch(voice_id(u))
	var p := play_at(fall, pos, 0.0, "champion_death")
	if p != null:
		p.pitch_scale *= pitch
	# Skipped if the match was left or reloaded before the body vanished.
	var world_id := Game.world.get_instance_id() if is_instance_valid(Game.world) else 0
	_match_delay(VoyagerMoments.BODY_GONE).connect(func() -> void:
		if not is_instance_valid(Game.world) or Game.world.get_instance_id() != world_id:
			return
		var p2 := play_at(gone, pos, 0.0, "death_vanish")
		if p2 != null:
			p2.pitch_scale *= pitch)
	return true


## A small stable pitch offset per Voyager (within about 7%), so Voyagers
## that share a recall or death form still sound like themselves.
static func _moment_pitch(id: String) -> float:
	if id == "":
		return 1.0
	return 1.0 + float(absi(hash(id)) % 11 - 5) * 0.014


# ------------------------------------------------------------ looping beds

## Looping beds without a position (a map's ambience, the menu's gate hum),
## one player per slot name. They stay out of the voice count and the MIX
## polyphony: one slot holds one bed.
var _loops := {}


## Starts `sound` (a looping file: its .wav.import has loop_mode=2) in
## `slot` on `bus`, fading in over `fade` seconds at its MIX volume, for
## `owner` (the node that asked; stop_loop with the same owner stops it). A
## slot already playing `sound` keeps going and passes to the new owner; one
## playing something else fades out first. Returns the player, or null with
## no sound (headless, missing file).
func play_loop(slot: String, sound: String, bus := "SFX", fade := 1.5, owner: Object = null) -> AudioStreamPlayer:
	if not enabled:
		return null
	var cur = _loops.get(slot)
	if is_instance_valid(cur) and cur.get_meta("loop_sound", "") == sound and not cur.has_meta("stopping"):
		cur.set_meta("loop_owner", owner.get_instance_id() if owner != null else 0)
		return cur
	stop_loop(slot, fade * 0.5)
	var stream := _sfx(sound)
	if stream == null:
		return null
	var target := float(MIX.get(sound, [0.0])[0])
	var p := AudioStreamPlayer.new()
	p.name = "Loop_" + slot
	p.stream = stream
	p.bus = bus
	p.set_meta("loop_sound", sound)
	p.set_meta("loop_owner", owner.get_instance_id() if owner != null else 0)
	p.volume_db = -60.0 if fade > 0.0 else target
	add_child(p)
	p.play()
	if fade > 0.0:
		# On the player, so freeing it ends the fade (stop_loop kills it first).
		var tw := p.create_tween()
		tw.tween_property(p, "volume_db", target, fade)
		p.set_meta("fade_tween", tw)
	_loops[slot] = p
	played.emit(sound)
	return p


## Fades out and frees whatever `slot` is looping. With `owner`, stops it
## only while `owner` still owns the slot (a map or menu leaving after the
## next one took over the same bed must not stop it).
func stop_loop(slot: String, fade := 0.8, owner: Object = null) -> void:
	var p = _loops.get(slot)
	if not is_instance_valid(p):
		_loops.erase(slot)
		return
	if owner != null and p.get_meta("loop_owner", 0) != owner.get_instance_id():
		return
	_loops.erase(slot)
	if p.has_meta("stopping"):
		return
	p.set_meta("stopping", true)
	var old = p.get_meta("fade_tween", null)
	if old is Tween and old.is_valid():
		old.kill()
	if fade <= 0.0 or not p.is_inside_tree():
		p.queue_free()
		return
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, fade)
	tw.tween_callback(p.queue_free)


## The sound `slot` is looping, or "" (tests).
func loop_sound(slot: String) -> String:
	var p = _loops.get(slot)
	return p.get_meta("loop_sound", "") if is_instance_valid(p) else ""
