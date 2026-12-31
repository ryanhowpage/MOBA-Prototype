# Voyager Kit Files

_How to give a Voyager its own rules in one file, without new branches in Champion, AbilityRunner, the bots or the netcode. The code is `abilities/kits/voyager_kit.gd`; its comments are the full list of hooks. `tests/voyager_kits_smoke.gd` has a tiny kit that uses most of them._

A Voyager in `data/<id>.tres` whose file `abilities/kits/<id>_kit.gd` exists gets one in `Champion.kit`. Nothing registers it. Voyagers without a file have `kit == null` and work as before.

## The Files Of One Voyager

| What | Where | Found by |
| --- | --- | --- |
| Rules, bots, what clients are sent | `abilities/kits/<id>_kit.gd` | id |
| Stats, numbers, tooltips, talents | `data/<id>.tres` | id |
| Effects | `visuals/fx_kits/<id>.gd` and `.gdshader` | id |
| Sounds | `audio/sfx/champions/<id>_<name>.wav` | id |
| Tests | `tests/<id>_smoke.gd` and `.tscn` | name |

## Numbers

Abilities keep using the usual fields (`damage`, `cooldown`, `cast_range`, `radius`, `slow_pct`...). Anything else goes in `kit_nums`: one number, or one per rank.

```
kind = "kit"
kit_flags = PackedStringArray("damage", "at_cursor")
kit_nums = {"candles": 3, "heal": [40.0, 65.0, 90.0, 115.0], "share": 0.3}
kit_text = "Place a candle that heals {heal} every second. Holds {candles}. {share%} goes to you."
```

- Read them in the kit with `a.num("heal")` (the copy handed to `cast` is already at the caster's rank with talents) or `num("Q", "heal")`.
- `kind = "kit"` sends the ability to the kit file. Any other kind runs as it always has, so a plain skillshot needs no code. Don't add new kinds.
- `kit_flags`: `damage` (it deals damage), `moves` (it moves the caster, so Grounded blocks it), `recast_moves` (its second press does), `area` (it hits everyone in an area, for item effects that care), `at_cursor` (it lands on a spot, not in a direction). For the aim drawn while the key is held: `aim_line` (a strip `width` wide out to `cast_range`), `aim_cone` (`cone_angle`), `aim_back` (turned around). `at_cursor` draws a circle of `radius`. For anything else, `static func aim_shapes(a)` returns the shapes.
- `hold_free` in `kit_flags`, with a `charge_time`: a tap casts as usual, and holding the key that long calls `hold_done(a, point)` for no mana and no cooldown, also while the ability is on cooldown. `hold_ready(key)` says when there is something to hold for; otherwise a press casts at once.
- `farm` in `kit_flags`: bots also use it on waves and camps, like a skillshot (`aim_line`), a cone (`aim_cone`), or a field or area (`at_cursor`).
- `innate` in `kit_flags`: known from level 1, never leveled. Give it `rank_levels = PackedInt32Array(1)`, and the other abilities the points it leaves over.
- `cost_label = "{cost%} Health"` replaces the mana cost in the tooltip and on the key.
- Talents raise kit numbers by name in `ability_mods`, like any field: `ability_mods = {"Q": {"candles": 1}}`.
- Passives have `kit_nums` too: a number, or `[value, per level after 1]`. Read with `pnum("glow")`. Talents raise them in `passive_mods`. A passive with `effect = "kit"` calls `passive_fired(t)` when its trigger goes off (every `count`-th attack, for one).
- Tooltips fill in `{name}` and `{name%}` in `kit_text` and in the passive's `description`, for kit numbers and for fields.

## Casting

```gdscript
class_name KnellKit
extends VoyagerKit

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			for u in Game.units.duplicate():
				if u.alive and u.targetable and u.team != c.team and Game.flat_dist(u.global_position, point) <= a.radius + u.radius:
					AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
			moment("toll", "Q", null, point, {"r": a.radius})
			open_recast("Q", a.num("window"))

func recast(a: AbilityData, point: Vector3) -> bool:
	return true
```

- Mana and cooldown are already spent when `cast` runs. `can_use` greys the key out, `why_not` refuses one cast with a reason, `can_pay` and `pay` handle costs that aren't mana.
- `AbilityRunner.hit` applies damage, the ability's slow, stun and the rest, and the hooks for items and talents. Use it for every ability hit.
- The shared effect nodes (`Skillshot`, `AreaEffect`, `ConeEffect`, `FieldEffect`, `Construct`...) can be used from a kit and already sync.
- `open_recast` and `close_recast` control the second press; clients are told. `recast_in_stasis(key)` lets it work while the Voyager's own ability holds it in stasis.
- The flag `kit_recast` gives an ability of a built-in kind a second press that the kit's `recast` runs.
- `cast_done(a, point)` hears of every cast of its own after it went off, built-in kinds too: add to a dash or a field here. `move_ordered(to)` hears a move order.
- `c.bend_dash(point)` turns the rest of a dash toward `point`.
- `cast_shown(key)` runs on the player's own client when a cast is drawn before the server answered.
- `casts_in_dash(key)` returning true lets that key be cast in the middle of a dash, which goes on.
- `shot_hit(shot, target)` hears of each enemy one of its skillshots hits, and of a wall (target null) when the ability has the `stops_at_walls` flag.
- `set_marks(target, kind, n, full, seconds)` and `marks_on(target, kind)` put its own marks on another unit. `kind` is a row in `MarkFx.KINDS`, which draws them for both teams, online too.
- The flag `looks_haste` (or another built-in kind) gives a kit ability that kind's cast effect. `{names}` in `kit_text` are filled in for built-in kinds too.
- `move_locked()` returning true stops orders, attacks and casts, and the usual walking. Move the Voyager in `tick`. An open second press still works, so a roll can be ended early.
- `can_use`, `can_pay`, `why_not` and `move_locked` also run on the player's client. They may only read what `apply_public` or `apply_private` set.

## Hooks In The Fight

`tick`, `can_attack` (false holds fire, for a reload; also runs on clients), `attack_damage`, `attack_released`, `attack_landed`, `ability_hit`, `outgoing_mult`, `incoming`, `damaged`, `shield_took`, `survive`, `died`, `respawned`, `controlled`, `unit_died`, `takedown`, `voyager_cast`, `ally_hit`, `ally_attack_landed`, `move_mult`, `add_stats`. They run on the server and offline, never on clients. Call `c.recalculate_stats()` when `add_stats` would answer differently.

`c.revive_at(point, hp_share, mana_share, safe_seconds)` brings a dead Voyager back on a spot. `apply_damage_boost(pct, seconds)` gives any Voyager more damage for a while. `worth_share` with `worth_until` (match time) makes its next death pay less.

## Two Forms

One Voyager with two sets of abilities (`hoo_ahn_kit.gd` on the branch `voyager/batch12` uses all of this):

- Put the second form's ability in the first one's `form_variant`, with its own `form_label` ("Cannon"). Both share the key and the ranks. The tooltip shows both, and talents reach the second one as `CQ`, `CE` and `CR`, which are also its keys in `visuals/fx_catalog.gd` and its icon and sound names (`hoo_ahn_cq.png`).
- `second_form()` says which form is out. Call `swap_form()` when its answer changes. Each form keeps its own cooldowns; `splits_cooldown(key)` returning false makes both share one.
- `reach_bonus()` and `sight_bonus()` add meters to its attack range and its sight.
- `form_text()` names the form over the ability bar.
- `form_attack_range` in `data/<id>.tres` is the second form's attack range.
- `tune(a)` has the last word on an ability in its slot, after ranks and talents. Call `c._refresh_ability(key)` when its answer changes.
- `final_stats(b)` has the last word on the stats, after items and percent bonuses. `attack_rate(rate)` does the same for attacks per second.
- `planted()` returning true stops walking and nothing else, unlike `move_locked()`.
- All of these also run on clients, so they may only read what `apply_public` sets.

## Fright And Sleep

```gdscript
target.apply_fright(c, 1.25)                # runs away from c
target.apply_fright(c, 1.0, dir)            # runs along dir
target.apply_sleep(c, 2.0, func(u, by): AbilityRunner.hit(c, u, bonus, a))
```

- Tenacity shortens both. Cleanse ends both. Both return true when they took hold.
- `target.fright_frail = 0.1` after `apply_fright` makes it take 10% more damage from everyone until the fright ends.
- A frightened unit can't attack or cast. It never runs onto an enemy fountain.
- Sleep counts as a stun. The next hit wakes the target, and then runs the callable for the bonus. Damage over time doesn't wake it. Bots leave a sleeping Voyager alone unless they can finish it. After waking, nothing puts that unit to sleep again for 4 seconds.

`target.apply_energy_cut(share, seconds)` lowers Energy Resist for everyone who hits the target, as `apply_shred` does for Kinetic Resist.

## Carrying

```gdscript
var k := Carry.start(ally, c, Carry.RIDE, 4.0, Vector3(0, 0, -0.8))   # rider, holder, mode, seconds, seat
if k != null:
	k.leave_after = 0.5      # the rider may step off after this
	k.max_jump = 12.0        # a longer jump leaves them behind
	k.on_end = func(reason): ...
```

| Mode | Rider |
| --- | --- |
| `INSIDE` | Hidden, untargetable, can't act. Only `only_by` can damage them |
| `RIDE` | Visible, attacks and casts, can't walk |
| `CLING` | The same, but holding on by choice: let go when the holder goes into stasis |
| `PATH` | `Carry.walk(who, by, points, seconds)`: a forced walk along points |
| `TUNNEL` | `Carry.tunnel(who, points, seconds)`: its own way underground along points. Hidden, untargetable, can't act |

It ends by itself when time runs out or either Voyager dies. A cleanse ends a `PATH` walk, and System Purge can be used during one. Nobody can ride someone who is being carried. A rider who may leave does so with any ability key, or by walking when they are `RIDE` or `CLING`. `Carry.riders_of(c)` lists who `c` holds.

## Things On The Ground

Extend `KitZone` (`abilities/kits/kit_zone.gd`) for a candle, a ring, a cloud or a cube:

```gdscript
var z := CandleZone.new()
z.kind = "candle"
z.radius = a.radius
z.place(c, point, 8.0)
```

- `simulate(delta)` holds the rules (server and offline). `present(delta)` draws, everywhere there is a picture. `finish()` ends it.
- It syncs by itself. The kit needs `static func make_zone(kind) -> KitZone` so clients build the right class. Put small extra state in `info`.
- `unsteady(u)` returning true says the zone moves `u` about by itself, so that player's client doesn't walk ahead of the server.
- `always_seen = true` shows it to both teams. Otherwise enemies need sight of the spot.
- `host` makes it move with a unit.
- `solid = true` (set in `_init`) with `walk_circles()` blocks walking for everyone, like a Blast Wall. Shots and dashes pass.
- `use_text(champ)` offers something on the interact key (G) and is the prompt, `use(champ)` does it, and `bot(ai)` lets every bot decide about it.
- `set_veil(sight)` before `place` hides every Voyager inside from everyone outside, and those inside see only `sight` meters. The cloud itself stays in sight.
- `throws_off(by, target)` returning true makes a basic attack miss. It is asked as the attack is fired. Check the attacker, the target and the distance, and call the kit's `moment` so players see the miss.
- `guards(u, what)` returning true keeps `u` where it is when an enemy would push, pull or carry it off. `stops_dash(who, from, to)` returning true ends an enemy's dash on the spot. Both run on the server only.
- `stops_shot(from, to, damage, attack)` returning true stops an enemy skillshot or basic attack crossing it, like a wall that isn't there to walk into. It also runs on clients, for the picture of the shot, so change nothing when `visual_only`.
- `saves(u, killer)` returning true keeps `u` alive at 1 health when a hit would knock it out.
- `shelters(u)` returning true tells hurt allied bots inside to stay there instead of running home.

Enemies can break a `KitProp` (`abilities/kits/kit_prop.gd`) with basic attacks, one hit each. Place it with `prop.place(c, point, seconds, hits)`. Override `build()`, `simulate(delta)`, `present(delta)` and `ended(killer)`, and give the kit `static func make_prop(kind) -> KitProp`. It pays nothing.

## What Players See

- `public_state(team, id_of)` is what anyone who sees this Voyager may know (stacks, a shield's strength). Keep it to a few numbers. `apply_public` sets the same fields on the client. When the state stops coming, it gets `{}` once.
- `private_state` and `apply_private` are for the owner only (a hidden timer, a recorded ultimate).
- `present(delta)` runs every frame offline and on clients. Draw rings and counters there, from the fields `apply_public` sets. `plate_text()` adds a few words to the name plate. `counter_text()` puts a count on the passive's icon and the scoreboard. `score_text()` replaces the class line on the scoreboard. `owed_health()` darkens the end of the health bar. `gauge()` draws a meter of its own beside the owner's mana bar.
- `moment("pop", "Q", target, point, {"r": 2.0})` shows one thing once, for everyone who sees it, online too. `visuals/fx_kits/<id>.gd` draws it in `moment(what, ev, u, target, root, rec)`, and `audio/sfx/champions/<id>_pop.wav` plays. Extra numbers may be `r`, `dur`, `n`, `px`, `pz`.
- Poses: the model plays a cast by its key as always. A moment reaches it as `act` and `act_t` (its name, and the seconds since). A pose that lasts comes from `held_pose()` or a zone's `pose_of(u)` ("door", "prone") and reaches the model as `hold`, `hold_w` (fading in and out) and `hold_t`. `cast_yaw` is where the last cast was aimed. All of it works online.
- The cast itself already sends its effect and sound. Don't send a moment for it.

## Bots

`bot(ai, hp_ratio)` is asked before the usual ability code. Return true after casting. `ai.enemy`, `ai._enemy_valid()` and `ai._predict(seconds)` give the target. `bot_support(ai)` is for heals, shields and saves: it is asked at the pace bots help each other, also while they retreat. `bot_urgent(ai)` runs before anything else, also while `move_locked()`: use it to let go early or steer. While `bot_hurry()` returns true it is asked every frame.
`bot_keeps(ai, key)` keeps a built-in ability (a dash, a skillshot) for later when the usual code is about to cast it.

## Checks To Write

Every ability and talent, death in the middle of each one, a stun in the middle of each one, and what a client is sent (`test_online` in `tests/voyager_kits_smoke.gd` shows how). Add no protocol numbers.
