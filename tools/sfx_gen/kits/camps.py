"""The neutral camps. Files are monsters/<model id>_<event>, and core/audio.gd
finds them by themselves (monster_sound). Each creature has one material that
runs through all of its sounds:

  minor_a      Shardback: crystal plates and hard pincers
  minor_b      Drift Jelly: water, gas and a live sting
  minor_c      Scrap Hound: a tin dog with a steel jaw and a dragging chain
  major        Hollow Warden: a huge hollow shell
  raider       Raiders: an engine cough and blades of scrap
  scrap_scout  Scrap Scouts: small claws, an eye shutter and a fan
  sentinel     Overclock Sentinel: a furnace inside armor
  prism_koi    Prism Koi: glass scales in water

An attack plays as the blow lands (Monster._release_attack), so it has no
wind-up of its own. A death runs 0.8 s, or 1.4 s for the big ones."""
from build import sound
from studio import *
from kits._creatures import *


# ------------------------------------------------------------------ Shardback

def pincer(r, f=1.0):
    return mix(strike(r, "stone", 520 * f, 0.12, 0.95, 1.5), strike(r, "ice", 1500 * f, 0.18, 0.9, 0.6) * 0.5, smack(r, 0.03, 900, 7000, 0.005) * 0.7)


def crystal(r, f=1250, d=0.5):
    return strike(r, "glass", f, d, 0.7, 0.35, 0.01)


@sound("monsters/minor_a_attack", "attack", 3)
def shard_attack(r):  # both pincers clack shut, the plates jolt forward
    f = r.uniform(0.93, 1.07)
    return room(r, mix(pincer(r, f), at(pincer(r, f * 0.86), 0.035) * 0.8, thump(0.2, 150, 62, 0.05) * 0.8,
                       at(shards(r, 0.14, [(0, 50), (0.14, 10)], 2300), 0.02) * 0.5), "tight")


@sound("monsters/minor_a_hit", "soft", 2)
def shard_hit(r):
    return room(r, mix(strike(r, "stone", 380 * r.uniform(0.9, 1.1), 0.12, 0.9, 1.4), crystal(r, 1700 * r.uniform(0.9, 1.1), 0.22) * 0.35), "tight")


@sound("monsters/minor_a_aggro", "cast")
def shard_aggro(r):  # the back plates stand up one after the other, then a chitter
    plates = mix(*[at(mix(strike(r, "stone", f, 0.2, 0.8, 1.6), crystal(r, f * 3.1, 0.5) * 0.5), 0.09 * i) for i, f in enumerate((300, 360, 440))])
    chitter = scatter(r, 0.36, 46, lambda q: strike(q, "stone", q.uniform(900, 1500), 0.04, 0.95, 0.9), [(0, 0.5), (0.2, 1), (0.36, 0.2)], 0.3) * 0.6
    return room(r, mix(plates, at(chitter, 0.26)), "deck")


@sound("monsters/minor_a_death", "ult", 2)
def shard_death(r):  # the shell cracks and the crystals spill
    crack = mix(ice_crack(r, 0.3, 700, 1.4, 9), strike(r, "stone", 190, 0.35, 0.9, 2.0), thump(0.4, 130, 45, 0.11))
    return room(r, mix(crack, at(shards(r, 0.8, [(0, 60), (0.8, 6)], 1700), 0.08) * 0.8, at(thump(0.25, 110, 50, 0.07), 0.42) * 0.7,
                       at(rubble(r, 0.4, 420), 0.42) * 0.6), "deck")


@sound("monsters/minor_a_spawn", "soft")
def shard_spawn(r):  # it digs up out of the deck
    dig = mix(rubble(r, 0.7, 380, [(0, 20), (0.6, 80), (0.7, 20)]), lp(pink(r, 0.7), 320) * bell(0.7, 0.7) * 1.8)
    return room(r, mix(dig, at(crystal(r, 1100, 0.9), 0.62) * 0.4, at(strike(r, "stone", 260, 0.3, 0.8, 1.6), 0.6) * 0.8), "deck")


# ----------------------------------------------------------------- Drift Jelly

@sound("monsters/minor_b_attack", "attack", 3)
def jelly_attack(r):  # the bell squeezes and the arms sting
    push = mix(lp(pink(r, 0.2), 700) * bell(0.2, 0.25) * 2.2, thump(0.16, 190, 80, 0.04, 1.0) * 0.6)
    return room(r, mix(push, at(arc(r, 0.2, 0.4, [(0, 1), (0.2, 0)]), 0.03) * 0.75, at(bubbles(r, 0.18, 34, 420, 1300), 0.03)), "tight")


@sound("monsters/minor_b_hit", "soft", 2)
def jelly_hit(r):  # wet and dull
    return room(r, mix(thump(0.12, 230 * r.uniform(0.9, 1.1), 110, 0.03, 1.0), bp(pink(r, 0.09), 260, 1500) * decay(0.09, 0.02, 0.002) * 2.0,
                       at(bubble(r, r.uniform(420, 640)), 0.02) * 0.5), "tight")


@sound("monsters/minor_b_aggro", "cast")
def jelly_aggro(r):  # it swells, and its light crackles down the arms
    swellup = tone(glide(0.5, 170, 330) * (1 + 0.03 * np.sin(2 * math.pi * 11 * tt(0.5)))) * bell(0.5, 0.6) * 0.7
    return room(r, mix(swellup, bubbles(r, 0.5, 30, 300, 1100) * 0.8, at(arc(r, 0.35, 0.3, [(0, 0), (0.1, 1), (0.35, 0)]), 0.22) * 0.6), "deck")


@sound("monsters/minor_b_death", "ult", 2)
def jelly_death(r):  # the bell bursts, and its gas and water run out
    pop = mix(thump(0.3, 240, 70, 0.07), bp(white(r, 0.12), 300, 3000) * decay(0.12, 0.025, 0.001) * 2.2)
    sag = tone(glide(0.6, 300, 95) * slow(r, 0.6, 12, 0.93, 1.07)) * decay(0.6, 0.2, 0.01) * 0.6
    return room(r, mix(pop, at(sag, 0.03), at(bubbles(r, 0.75, [(0, 50), (0.75, 6)], 240, 1100, [(0, 1), (0.75, 0.2)]), 0.04),
                       gas(r, 0.7, 1900, 0.7, [(0, 0.6), (0.1, 0.8), (0.7, 0)]) * 0.45), "deck")


@sound("monsters/minor_b_spawn", "soft")
def jelly_spawn(r):  # it sinks in from above, trailing bubbles
    hum = (tone(glide(0.95, 420, 210)) + 0.5 * tone(glide(0.95, 634, 316))) * bell(0.95, 0.5) * 0.45
    return room(r, mix(hum, bubbles(r, 0.9, 20, 350, 1500) * 0.8, lp(pink(r, 0.95), 500) * bell(0.95, 0.6) * 0.9), "cave")


# ----------------------------------------------------------------- Scrap Hound

def bark(r, f=1.0, d=0.2):
    """A dog's bark made by a machine: the voice comes out of a tin body."""
    v = throat(r, d, line(d, (0, 210 * f), (0.05, 300 * f), (d, 150 * f)), [(620 * f, 480 * f, 1.0), (1500 * f, 1150 * f, 0.6)], 0.9, 0.5, [(0, 0), (0.012, 1), (d * 0.55, 0.8), (d, 0)])
    return mix(v, strike(r, "plate", 520 * f, 0.16, 0.6, 0.2) * 0.25)


def jaw(r, f=1.0):
    return mix(strike(r, "steel", 760 * f, 0.2, 0.95, 0.10), strike(r, "plate", 340 * f, 0.18, 0.8, 0.25) * 0.8, smack(r, 0.03, 900, 8000, 0.005))


@sound("monsters/minor_c_attack", "attack", 3)
def hound_attack(r):  # a snarl cut off by the jaw
    f = r.uniform(0.94, 1.06)
    snarl = throat(r, 0.13, 125 * f, [(700, 900, 1.0), (1700, 1900, 0.5)], 1.0, 0.7, [(0, 0.4), (0.1, 1), (0.13, 0)])
    return room(r, mix(snarl * 0.8, at(jaw(r, f), 0.06), at(thump(0.16, 160, 68, 0.04), 0.06) * 0.7, at(chain(r, 0.12, 30, 2400), 0.07) * 0.4), "tight")


@sound("monsters/minor_c_hit", "soft", 2)
def hound_hit(r):
    f = r.uniform(0.92, 1.08)
    return room(r, mix(scrap_hit(r, 430 * f, 0.18), chain(r, 0.1, 26, 2600) * 0.4), "tight")


@sound("monsters/minor_c_aggro", "cast")
def hound_aggro(r):  # a growl, then two barks
    growl = throat(r, 0.3, 82, [(420, 600, 1.0), (1200, 1500, 0.4)], 1.0, 0.6, [(0, 0), (0.05, 0.6), (0.3, 1)])
    return room(r, mix(growl * 0.7, at(bark(r, 1.0), 0.26), at(bark(r, 1.12), 0.47), chain(r, 0.5, 14, 2300) * 0.3), "deck")


@sound("monsters/minor_c_death", "ult", 2)
def hound_death(r):  # a yelp that runs down, then tin and chain on the deck
    yelp = throat(r, 0.4, line(0.4, (0, 380), (0.06, 520), (0.4, 110)), [(900, 500, 1.0), (2100, 1000, 0.5)], 0.6, 0.4, [(0, 0), (0.01, 1), (0.2, 0.6), (0.4, 0)])
    drop = mix(thump(0.3, 130, 50, 0.08), scrap_hit(r, 260, 0.4, 0.4), chain(r, 0.4, [(0, 50), (0.4, 8)], 2100) * 0.7)
    return room(r, mix(yelp * 0.8, at(drop, 0.32), at(fall_apart(r, 0.5, 14, 700), 0.4) * 0.6), "deck")


@sound("monsters/minor_c_spawn", "soft")
def hound_spawn(r):  # it climbs out of the junk and shakes itself
    junk = fall_apart(r, 0.45, 22, 620)
    shake = scatter(r, 0.4, 44, lambda q: strike(q, "plate", q.uniform(500, 1300), 0.08, 0.6, 0.15), [(0, 0.3), (0.2, 1), (0.4, 0.1)]) * 0.6
    return room(r, mix(junk, at(shake, 0.45), at(chain(r, 0.4, 34, 2300), 0.45) * 0.5), "deck")


# --------------------------------------------------------------- Hollow Warden

HOLLOW = ((95, 80, 1.0), (240, 190, 0.9), (560, 430, 0.5))


def shell(r, f=1.0, d=0.8):
    """The empty case booming when it is struck."""
    return mix(strike(r, "stone", 92 * f, d, 0.7, 5.0), strike(r, "wood", 170 * f, d * 0.6, 0.7, 3.0) * 0.7, thump(0.35, 105 * f, 40 * f, 0.1))


@sound("monsters/major_attack", "attack", 3)
def warden_attack(r):  # the front feet and horns come down together
    f = r.uniform(0.95, 1.05)
    return room(r, mix(boom(r, 0.55, 120 * f, 42, 0.12) * 0.9, shell(r, 1.1 * f, 0.4) * 0.8, strike(r, "stone", 430 * f, 0.2, 0.95, 2.0) * 1.3, smack(r, 0.05, 500, 5000, 0.01) * 0.8,
                       at(rubble(r, 0.25, 700), 0.02) * 0.9), "deck")


@sound("monsters/major_hit", "soft", 2)
def warden_hit(r):
    f = r.uniform(0.9, 1.1)
    return room(r, mix(strike(r, "stone", 210 * f, 0.22, 0.85, 2.0), strike(r, "wood", 330 * f, 0.16, 0.8, 1.6) * 0.6), "tight")


@sound("monsters/major_aggro", "ult")
def warden_aggro(r):  # the wing cases crack open and it bellows out of the hollow
    opened = mix(groan(r, 0.4, glide(0.4, 60, 100), 0.8, None, (260, 520, 1300)) * 0.6, at(strike(r, "stone", 240, 0.3, 0.9, 2.0), 0.3) * 0.7)
    call = throat(r, 1.1, line(1.1, (0, 58), (0.3, 84), (1.1, 50)), HOLLOW, 0.9, 0.7, [(0, 0), (0.12, 1), (0.6, 0.9), (1.1, 0)], 2.4)
    wings = lp(white(r, 0.8), 2400) * (0.5 + 0.5 * np.sin(2 * math.pi * 33 * tt(0.8))) * bell(0.8, 0.5) * 0.5
    return room(r, mix(opened, at(call, 0.24) * 1.1, at(wings, 0.3)), "hangar")


@sound("monsters/major_death", "ult_land")
def warden_death(r):  # it sighs out, tips, and the whole shell lands and splits
    sigh = throat(r, 0.9, glide(0.9, 80, 36), HOLLOW, 1.0, 0.9, [(0, 0), (0.08, 1), (0.9, 0)], 2.4)
    land = mix(boom(r, 1.1, 100, 32, 0.26), shell(r, 0.8, 1.1), at(ice_crack(r, 0.3, 480, 1.6, 8), 0.02) * 0.6)
    return room(r, mix(sigh * 0.8, at(land, 0.62), at(rubble(r, 0.9, 420), 0.68) * 0.7, at(chain(r, 0.6, [(0, 34), (0.6, 5)], 1500, 1.4), 0.7) * 0.4), "hangar")


@sound("monsters/major_spawn", "cast")
def warden_spawn(r):  # tons of shell heave up through the floor
    d = 1.1
    heave = mix(lp(pink(r, d), 240, 3) * bell(d, 0.7) * 2.6, groan(r, d, glide(d, 38, 62), 0.9, None, (150, 380, 820)) * 0.6)
    return room(r, mix(heave, rubble(r, d, 340, [(0, 12), (0.8, 70), (d, 15)]) * 0.8, at(shell(r, 0.9, 0.8), 0.85) * 0.8), "hangar")


# ---------------------------------------------------------------------- Raider

def cough(r, d, a, b, load=1.0, amp=None):
    """A dirty two-stroke with a torn muffler."""
    f = glide(d, a, b) * slow(r, d, 16, 0.92, 1.08)
    beat = np.maximum(0, tone(f)) ** 3
    x = beat * (bp(pink(r, d), 90, 900) * 4 + 0.7) + bp(white(r, d), 700, 3000) * beat * 0.7
    return drive(hp(x, 45), 1.6 + load) * (line(d, *amp) if amp else bell(d, 0.5, 0.8))


def cleaver(r, f=1.0, ring=0.35):
    return mix(strike(r, "steel", 540 * f, 0.4, 0.95, 0.14 * ring / 0.35), strike(r, "plate", 300 * f, 0.3, 0.85, ring) * 0.9, smack(r, 0.04, 800, 8000, 0.008))


@sound("monsters/raider_attack", "attack", 3)
def raider_attack(r):  # a scrap blade chops down and drags
    f = r.uniform(0.92, 1.08)
    drag = bp(white(r, 0.13), 1500, 5200) * slow(r, 0.13, 60, 0.2, 1.0) * line(0.13, (0, 1), (0.13, 0)) * 0.5
    return room(r, mix(cleaver(r, f), thump(0.2, 150, 58, 0.05) * 0.8, at(drag, 0.04)), "tight")


@sound("monsters/raider_hit", "soft", 2)
def raider_hit(r):
    f = r.uniform(0.92, 1.08)
    return room(r, mix(scrap_hit(r, 300 * f, 0.2, 0.3), cloth(r, 0.12, 0.8) * 0.4), "tight")


@sound("monsters/raider_aggro", "cast")
def raider_aggro(r):  # the engine barks and two blades are knocked together
    rev = cough(r, 0.6, 34, 74, 1.2, [(0, 0.3), (0.08, 1), (0.45, 0.9), (0.6, 0)])
    return room(r, mix(rev * 0.9, at(cleaver(r, 1.2), 0.18) * 0.7, at(cleaver(r, 1.32), 0.34) * 0.7), "deck")


@sound("monsters/raider_death", "ult", 2)
def raider_death(r):  # the engine floods and dies, the frame comes apart
    stall = cough(r, 0.45, 60, 13, 1.0, [(0, 1), (0.3, 0.8), (0.45, 0)])
    drop = mix(thump(0.35, 125, 44, 0.1), scrap_hit(r, 210, 0.5, 0.5))
    return room(r, mix(stall * 0.9, at(drop, 0.33), at(fall_apart(r, 0.65, 20, 480), 0.36) * 0.8, at(cleaver(r, 0.8, 0.6), 0.5) * 0.35), "deck")


@sound("monsters/raider_spawn", "soft")
def raider_spawn(r):  # two pulls on the starter, then it catches
    pull = lambda: mix(cough(r, 0.17, 16, 30, 0.4), chain(r, 0.12, 40, 2600) * 0.4)
    return room(r, mix(pull() * 0.7, at(pull(), 0.24) * 0.8, at(cough(r, 0.6, 26, 44, 0.8, [(0, 0.4), (0.12, 1), (0.6, 0)]), 0.46)), "deck")


@sound("monsters/raider_frenzy", "cast")
def raider_frenzy(r):  # a mate is down: the engine redlines and the core burns
    rev = cough(r, 0.75, 45, 128, 1.8, [(0, 0.5), (0.5, 1), (0.75, 0)])
    return room(r, mix(rev, at(ignite(r, 0.4, 0.6), 0.08) * 0.8, at(gas(r, 0.4, 3200, 0.8, [(0, 0), (0.05, 1), (0.4, 0)]), 0.34) * 0.4), "deck")


# ----------------------------------------------------------------- Scrap Scout

def tick(r, f, d=0.06):
    return strike(r, "steel", f, d, 0.8, 0.05)


def chirp(r, a, b, d=0.07):
    """Its little speaker: a reedy squeak out of a tin throat."""
    x = tone(glide(d, a, b), shape="square") + 0.3 * white(r, d)
    return bp(x, min(a, b) * 0.8, min(9000, max(a, b) * 2.2)) * bell(d, 0.35, 0.8) * 0.6


@sound("monsters/scrap_scout_attack", "attack", 3)
def scout_attack(r):  # a small claw snips
    f = r.uniform(0.92, 1.08)
    return room(r, mix(servo(r, 0.05, 700, 1200, 0.3), at(mix(tick(r, 1500 * f), strike(r, "plate", 760 * f, 0.1, 0.9, 0.15), smack(r, 0.02, 1500, 9000, 0.004) * 0.8,
                       thump(0.08, 260, 130, 0.018, 1.0) * 0.7), 0.02), at(tick(r, 2100 * f), 0.055) * 0.5), "tight")


@sound("monsters/scrap_scout_hit", "soft", 2)
def scout_hit(r):
    f = r.uniform(0.92, 1.08)
    return room(r, mix(strike(r, "plate", 820 * f, 0.13, 0.7, 0.2), thump(0.07, 280, 150, 0.015, 1.0) * 0.5, at(chirp(r, 1500, 1050, 0.05), 0.02) * 0.4), "tight")


@sound("monsters/scrap_scout_aggro", "cast")
def scout_aggro(r):  # the eye shutter snaps open and it calls the others
    shut = mix(tick(r, 1800), at(tick(r, 1300), 0.03), servo(r, 0.09, 500, 1100, 0.4))
    call = mix(chirp(r, 1250, 2100, 0.08), at(chirp(r, 1400, 2350, 0.08), 0.12), at(chirp(r, 1100, 2700, 0.14), 0.25))
    return room(r, mix(shut, at(call, 0.1), at(cloth(r, 0.3, 0.1), 0.12) * 0.5), "deck")


@sound("monsters/scrap_scout_death", "ult", 2)
def scout_death(r):  # it shorts out, spins down and spills its satchel
    down = mix(servo(r, 0.4, 1500, 160, 0.7), chirp(r, 2300, 420, 0.3) * 0.7)
    spill = scatter(r, 0.55, [(0, 34), (0.55, 6)], lambda q: strike(q, "steel", q.uniform(900, 2600), 0.09, 0.7, 0.07), [(0, 1), (0.55, 0.3)], 0.5) * 0.7
    return room(r, mix(arc(r, 0.18, 0.5) * 0.8, down, at(mix(thump(0.15, 200, 90, 0.04), scrap_hit(r, 560, 0.2)), 0.28), at(spill, 0.3)), "deck")


@sound("monsters/scrap_scout_spawn", "soft")
def scout_spawn(r):  # small feet on the deck and a look around
    feet = mix(*[at(mix(tick(r, r.uniform(1100, 1700)), thump(0.05, 260, 140, 0.012, 1.0) * 0.5), 0.07 * i + r.uniform(0, 0.02)) * r.uniform(0.6, 1) for i in range(6)])
    return room(r, mix(feet, at(servo(r, 0.16, 420, 900, 0.5), 0.45), at(chirp(r, 1300, 1800, 0.08), 0.6) * 0.6), "deck")


@sound("monsters/scrap_scout_scatter", "cast", 2)
def scout_scatter(r):  # it squeals and bolts, claws slipping
    run = scatter(r, 0.42, [(0, 52), (0.42, 26)], lambda q: mix(tick(q, q.uniform(1200, 2200), 0.05), thump(0.04, 270, 150, 0.01, 1.0) * 0.6), [(0, 1), (0.42, 0.2)], 0.25) * 0.7
    return room(r, mix(chirp(r, 1700, 3100, 0.13), at(run, 0.05), at(whoosh(r, 0.35, 500, 2100, 0.35), 0.04) * 0.6), "deck")


# ---------------------------------------------------------- Overclock Sentinel

def door(r, f=1.0):
    """A furnace door of thick iron."""
    return mix(strike(r, "iron", 165 * f, 0.5, 0.8, 0.45), strike(r, "plate", 380 * f, 0.3, 0.8, 0.3) * 0.6, smack(r, 0.05, 500, 4500, 0.01))


@sound("monsters/sentinel_attack", "attack", 3)
def sentinel_attack(r):  # a furnace-hot fist into the deck
    f = r.uniform(0.95, 1.05)
    return room(r, mix(boom(r, 0.5, 125, 44, 0.11) * 0.9, door(r, 0.9 * f) * 0.9, at(fire(r, 0.35, 0.7, [(0, 1), (0.35, 0)], 0.6), 0.01) * 0.6), "deck")


@sound("monsters/sentinel_hit", "soft", 2)
def sentinel_hit(r):
    return room(r, mix(strike(r, "iron", 230 * r.uniform(0.9, 1.1), 0.24, 0.7, 0.25), thump(0.1, 170, 85, 0.025, 1.0) * 0.6), "tight")


@sound("monsters/sentinel_aggro", "ult")
def sentinel_aggro(r):  # the furnace doors swing open and the fire takes a breath
    d = 0.9
    roar = fire(r, d, 1.8, [(0, 0), (0.2, 0.7), (0.5, 1), (d, 0)], 0.6)
    turbine = motor(r, d, glide(d, 22, 58), 3.0, 0.8, [(0, 0), (0.4, 1), (d, 0)])
    return room(r, mix(groan(r, 0.3, glide(0.3, 70, 120), 0.6, None, (330, 760, 1600)) * 0.5, at(door(r, 1.0), 0.17), at(door(r, 1.12), 0.25) * 0.8, at(roar, 0.15) * 0.9, at(turbine, 0.1) * 0.6), "hangar")


@sound("monsters/sentinel_death", "ult_land")
def sentinel_death(r):  # the turbine runs down, the knees go, the furnace spills
    down = motor(r, 0.9, glide(0.9, 62, 9), 3.0, 0.7, [(0, 1), (0.6, 0.7), (0.9, 0)])
    land = mix(boom(r, 1.0, 100, 34, 0.24), door(r, 0.7), at(strike(r, "iron", 105, 0.9, 0.7, 0.7), 0.05) * 0.8)
    return room(r, mix(down * 0.7, at(land, 0.62), at(fall_apart(r, 0.7, 16, 340), 0.68) * 0.6,
                       at(gas(r, 0.9, 2300, 0.7, [(0, 1), (0.2, 0.7), (0.9, 0)]), 0.6) * 0.5, at(fire(r, 0.9, 1.0, [(0, 1), (0.9, 0)], 1.2), 0.62) * 0.4), "hangar")


@sound("monsters/sentinel_spawn", "cast")
def sentinel_spawn(r):  # cold start: turbine, pilot light, doors shut
    return room(r, mix(motor(r, 1.1, glide(1.1, 8, 40), 3.0, 0.6, [(0, 0.2), (0.9, 1), (1.1, 0)]) * 0.8, at(ignite(r, 0.5, 1.4), 0.42), at(door(r), 0.9) * 0.9), "hangar")


@sound("monsters/sentinel_pulse", "ult_land")
def sentinel_pulse(r):  # the damage lands 0.35 s in (CampData.pulse_delay)
    wind = mix(suck(r, 0.35, 160, 1700, 2.0) * 0.9, motor(r, 0.35, glide(0.35, 30, 95), 3.0, 0.9, [(0, 0.3), (0.33, 1), (0.35, 0)]) * 0.6)
    burst = mix(boom(r, 1.0, 120, 34, 0.24) * 1.1, door(r, 0.8) * 0.7, fire(r, 0.8, 1.6, [(0, 1), (0.15, 0.8), (0.8, 0)], 1.0) * 0.8)
    return room(r, mix(wind, at(burst, 0.35)), "hangar")


@sound("monsters/overclock_granted", "cast")
def overclock_granted(r):  # its fire jumps into you: caught, doors shut, running fast
    return room(r, mix(suck(r, 0.16, 300, 2200, 2.0) * 0.7, at(ignite(r, 0.45, 0.8), 0.13), at(strike(r, "iron", 330, 0.6, 0.6, 0.6), 0.15) * 0.6,
                       at(motor(r, 0.7, glide(0.7, 34, 88), 3.0, 0.6, [(0, 0), (0.12, 1), (0.7, 0)]), 0.14) * 0.6), "deck")


# ------------------------------------------------------------------- Prism Koi

def scales(r, d, rate=30, lo=1250, amp=None):
    """Glass scales brushing each other."""
    return scatter(r, d, rate, lambda q: strike(q, "glass", lo * float(q.choice([1, 1.19, 1.5, 1.78, 2.0])), 0.3, 0.4, 0.22, 0.01), amp, 0.4) * 0.5


@sound("monsters/prism_koi_hit", "soft", 2)
def koi_hit(r):
    return room(r, mix(strike(r, "glass", 1050 * r.uniform(0.92, 1.08), 0.25, 0.7, 0.2), thump(0.1, 230, 110, 0.025, 1.0) * 0.7, at(bubbles(r, 0.1, 40, 500, 1500), 0.02) * 0.6), "tight")


@sound("monsters/prism_koi_scatter", "cast", 2)
def koi_scatter(r):  # one beat of the tail and it is off, wake behind it
    beat = mix(thump(0.2, 180, 75, 0.05, 1.2) * 0.8, splash(r, 0.45, 0.9))
    return room(r, mix(beat, at(whoosh(r, 0.55, 380, 1500, 0.3), 0.03) * 0.7, at(scales(r, 0.45, 26, 1250, [(0, 1), (0.45, 0.2)]), 0.03) * 0.7), "deck")


@sound("monsters/prism_koi_death", "ult")
def koi_death(r):  # it rolls over in the water and the scales let go
    return room(r, mix(splash(r, 0.6, 1.2), servo(r, 0.5, 700, 120, 0.4), at(scales(r, 0.8, [(0, 46), (0.8, 5)], 1120, [(0, 1), (0.8, 0.2)]), 0.06),
                       at(bubbles(r, 0.9, [(0, 40), (0.9, 5)], 260, 1100, [(0, 1), (0.9, 0.2)]), 0.25), at(thump(0.3, 120, 48, 0.09), 0.35) * 0.7), "cave")


@sound("monsters/prism_koi_spawn", "soft")
def koi_spawn(r):  # it surfaces once and slides under
    return room(r, mix(bubbles(r, 0.5, [(0, 8), (0.5, 40)], 300, 1000), at(splash(r, 0.45, 1.0), 0.42) * 0.8, at(scales(r, 0.6, 18), 0.45) * 0.6), "cave")
