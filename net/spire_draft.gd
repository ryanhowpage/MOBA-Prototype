extends Draft
## Positionless simultaneous draft for The Spire. Each seat reserves one
## Voyager before its remaining offers become available to its teammates.

var shared := false
var confirmed := {}


func start() -> void:
	shared = false
	confirmed.clear()
	var deck := pool.duplicate()
	# Shuffle once, then deal without replacement to every team.
	for i in range(deck.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var previous = deck[i]
		deck[i] = deck[j]
		deck[j] = previous
	var slots := []
	for t in team_count:
		for s in team_size:
			seats[t][s].pick = null
			seats[t][s].offers = []
			slots.append({"team": t, "seat": s, "ban": -1})
	# Round-robin also gives every seat a pick in a reduced test roster.
	for offer in 3:
		for slot in slots:
			if not deck.is_empty():
				seats[slot.team][slot.seat].offers.append(deck.pop_back())
	turns = [{"phase": PHASE_PICK, "team": -1, "slots": slots}]
	for t in team_count:
		bans[t].clear()
	turn = 0
	phase = PHASE_PICK
	time_left = rules.spire_personal_time
	changed.emit()


func choices(team: int, seat: int) -> Array:
	if not _valid_seat(team, seat) or phase != PHASE_PICK:
		return []
	var mine: Dictionary = seats[team][seat]
	if not shared:
		return mine.offers.duplicate()
	var available := []
	for ally in seats[team]:
		for voyager in ally.offers:
			if voyager == mine.pick or is_free(voyager):
				available.append(voyager)
	return available


func lock(team: int, seat: int, champ: ChampionData) -> String:
	var key := Vector2i(team, seat)
	if confirmed.has(key) or champ == null or not choices(team, seat).has(champ):
		return "That Voyager is unavailable."
	seats[team][seat].pick = champ
	if shared:
		confirmed[key] = true
		if confirmed.size() == team_count * team_size:
			_enter_final()
			return ""
	changed.emit()
	return ""


func hover(_team: int, _seat: int, _champ: ChampionData) -> String:
	return ""


func set_human(team: int, seat: int, human: bool, peer := 0, player_name := "") -> void:
	if not _valid_seat(team, seat):
		return
	var entry: Dictionary = seats[team][seat]
	entry.human = human
	entry.peer = peer if human else 0
	entry.name = player_name if human else ""
	if not human and not entry.get("reserved", false):
		entry.spells = []
		entry.reactor_page = {}
	changed.emit()


func tick(delta: float) -> void:
	if phase != PHASE_PICK:
		super.tick(delta)
		return
	time_left -= delta
	var updated := false
	for t in team_count:
		for s in team_size:
			var entry: Dictionary = seats[t][s]
			if entry.human and time_left > 0.0:
				continue
			if entry.pick == null:
				var options := choices(t, s)
				if not options.is_empty():
					entry.pick = options[_rng.randi_range(0, options.size() - 1)]
					updated = true
			var key := Vector2i(t, s)
			if shared and not confirmed.has(key):
				confirmed[key] = true
				updated = true
	if shared and confirmed.size() == team_count * team_size:
		_enter_final()
	elif not shared and (time_left <= 0.0 or active_slots().is_empty()):
		shared = true
		time_left = rules.spire_pool_time
		changed.emit()
	elif updated:
		changed.emit()


func _slot_open(slot: Dictionary) -> bool:
	if shared:
		return not confirmed.has(Vector2i(slot.team, slot.seat))
	return super._slot_open(slot)


func state_for_seat(team: int, seat: int) -> Dictionary:
	var state := state_for(team)
	if phase == PHASE_PICK:
		for t in team_count:
			if t != team:
				for entry in state.teams[t]:
					entry.pick = ""
	state.spire = true
	state.shared = shared
	state.confirmed = confirmed.has(Vector2i(team, seat))
	state.options = choices(team, seat).map(func(c): return c.resource_path)
	return state
