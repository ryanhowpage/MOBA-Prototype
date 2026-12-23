"""Stoker: a coal shovel and the iron furnace on his back. Scoop iron, loose coal, open fire, steam."""
from build import sound
from studio import *


def scoop(r, f=430, ring=1.0, d=0.6):
    """The flat of the shovel struck: a dished iron clang with a short bright edge."""
    return mix(strike(r, "plate", f, d, 0.75, 0.55 * ring), strike(r, "steel", f * 2.62, d, 0.85, 0.35 * ring) * 0.6, thump(0.16, 190, 75, 0.045) * 0.5)


def coal(r, d, rate, f0=950, amp=None):
    """Lumps of coal knocking together and rolling on iron: dry, light and hollow."""
    def lump(q):
        k = strike(q, "stone", f0 * q.uniform(0.6, 1.9), 0.07, 0.7, 0.45)
        return mix(k, bp(white(q, 0.02), 700, 3800) * decay(0.02, 0.005, 0.0003) * 1.2)
    return scatter(r, d, rate, lump, amp, 0.6)


def whistle(r, d, notes, amp):
    """A steam whistle: a chord of overblown pipes that scoops up to pitch, thick with breath."""
    x = np.zeros(n_of(d))
    lift = line(d, (0, 0.80), (0.09, 1.0), (d - 0.18, 1.0), (d, 0.86))
    for i, f in enumerate(notes):
        wob = slow(r, d, 7, 0.994, 1.006)
        x += tone(f * lift * wob) * (0.9 ** i) + 0.28 * tone(2 * f * lift * wob) + 0.12 * tone(3 * f * lift * wob)
        x += sweep_filter(white(r, d), f * lift, 9.0) * 0.5
    return (x / len(notes) + gas(r, d, 3300, 0.7) * 0.4) * line(d, *amp)


def door(r, f=210):
    """The furnace door: a latch, then a heavy cast plate swinging into its stop."""
    creak = groan(r, 0.2, glide(0.2, 95, 150), 0.6, [(0, 0.2), (0.12, 1), (0.2, 0)], (420, 870, 1500)) * 0.5
    return mix(strike(r, "steel", 1450, 0.12, 0.9, 0.2) * 0.6, at(creak, 0.02), at(mix(strike(r, "plate", f, 0.8, 0.7, 0.9), thump(0.3, 140, 52, 0.09)), 0.1))


@sound("attacks/stoker", "attack", 3)
def attack(r):
    # A long, flat swing of the scoop, stopped by whatever it meets.
    f = 430 * r.uniform(0.94, 1.06)
    return room(r, mix(whoosh(r, 0.26, 260, 1300, 0.35) * 0.7, at(scoop(r, f, 0.7, 0.45), 0.05), at(coal(r, 0.2, [(0, 40), (0.2, 5)]), 0.09) * 0.35), "tight")


@sound("champions/stoker_attack", "attack")
def attack_plain(r):
    # Heard where an attack's own look isn't known: the same swing, once.
    return attack(r)


@sound("champions/stoker_q")
def shovel_load(r):
    # Bites into the pile, heaves the load up, and the blade catches (0.2 s).
    d = 0.95
    bite = mix(coal(r, 0.24, [(0, 120), (0.24, 30)]) * 0.9, bp(pink(r, 0.24), 500, 2600) * bell(0.24, 0.4) * 0.9)
    ring = strike(r, "steel", 610, d, 0.6, 1.5) * 0.7 + strike(r, "steel", 914, d, 0.5, 1.2) * 0.35
    burn = fire(r, d, 0.6, [(0, 0), (0.05, 1), (0.3, 0.55), (d, 0)], 1.2) * 0.8
    return room(r, mix(bite, at(ring, 0.16), at(ignite(r, 0.45, 0.8), 0.2) * 1.1, at(burn, 0.22)), "deck")


@sound("champions/stoker_swing", "land", 2)
def loaded_swing(r):
    # The burning arc: a wide roar of flame dragged along behind the iron.
    f = 330 * r.uniform(0.96, 1.04)
    arc_ = mix(whoosh(r, 0.42, 160, 1000, 0.35, 0.9, 0.8), fire(r, 0.7, 1.0, [(0, 0.2), (0.1, 1), (0.3, 0.6), (0.7, 0)], 1.3) * 0.9)
    return room(r, mix(arc_, at(scoop(r, f, 1.5, 1.0), 0.05) * 1.1, at(ignite(r, 0.4, 0.9), 0.05), at(coal(r, 0.5, [(0, 70), (0.5, 8)], 1200), 0.1) * 0.5), "deck")


@sound("champions/stoker_q_impact", "hit", 2)
def shovel_load_hit(r):
    return room(r, mix(scoop(r, 300 * r.uniform(0.95, 1.05), 0.5, 0.35), smack(r, 0.08, 400, 5000, 0.014), at(ignite(r, 0.25, 0.5), 0.01) * 0.8), "tight")


@sound("champions/stoker_w")
def scatter_coals(r):
    # The scoop flings at 0.1 s; the coals land and skitter over the plating.
    fling = mix(whoosh(r, 0.3, 300, 1500, 0.4) * 0.8, strike(r, "plate", 520, 0.3, 0.6, 0.35) * 0.6)
    skid = coal(r, 1.0, [(0, 10), (0.12, 95), (0.45, 45), (1.0, 4)], 1150, [(0, 0.5), (0.15, 1), (1.0, 0.3)])
    deck = scatter(r, 0.9, [(0, 5), (0.12, 34), (0.9, 2)], lambda q: strike(q, "plate", q.uniform(700, 1700), 0.1, 0.8, 0.25), [(0, 0.8), (0.9, 0.3)], 0.5) * 0.45
    glow = fire(r, 1.2, 0.45, [(0, 0), (0.2, 0.8), (0.6, 0.45), (1.2, 0)], 1.6) * 0.6
    return room(r, mix(at(fling, 0.05), at(skid, 0.14), at(deck, 0.16), at(glow, 0.16)), "deck")


@sound("champions/stoker_w_impact", "soft", 2)
def coals_burn(r):
    # A foot in the coals.
    return room(r, mix(coal(r, 0.2, [(0, 60), (0.2, 10)], 1300) * 0.8, fire(r, 0.35, 0.35, [(0, 1), (0.35, 0)], 1.4) * 0.8, gas(r, 0.25, 4300, 0.8, [(0, 1), (0.25, 0)]) * 0.35), "tight")


@sound("champions/stoker_e")
def full_steam(r):
    # One haul on the chain and the whistle blows, while the chimneys start to chug.
    d = 1.0
    pull = chain(r, 0.12, 60, 1700, 1.0) * 0.5
    blow = whistle(r, d, [587, 740, 880], [(0, 0), (0.05, 1), (0.55, 0.9), (0.72, 0.35), (d, 0)])
    chug = mix(*[at(mix(gas(r, 0.13, 900, 0.8, [(0, 1), (0.13, 0)]), thump(0.13, 120, 55, 0.04) * 0.6), t) for t in (0.5, 0.68, 0.84, 0.98, 1.1)])
    return room(r, mix(pull, at(blow, 0.07), chug * 0.75), "deck")


@sound("champions/stoker_r", "ult")
def burn_the_pile(r):
    # Door open, the whole scuttle goes in, and at 0.45 s everything catches.
    tip = coal(r, 0.42, [(0, 50), (0.15, 160), (0.42, 40)], 760) * 0.8
    draw = suck(r, 0.4, 90, 900, 2.0) * 0.7
    blast = mix(ignite(r, 1.0, 2.0) * 1.3, boom(r, 1.3, 105, 34, 0.32), scoop(r, 250, 1.2, 0.9) * 0.6)
    roar = fire(r, 2.1, 2.2, [(0, 0), (0.08, 1), (0.8, 0.8), (2.1, 0)], 1.1) * 1.3
    low = tone(slow(r, 2.0, 4, 54, 66)) * line(2.0, (0, 0), (0.1, 0.6), (1.0, 0.4), (2.0, 0))
    return room(r, mix(door(r), at(tip, 0.12), at(draw, 0.06), at(blast, 0.45), at(roar, 0.45), at(low, 0.45)), "hangar", 0.18)


@sound("champions/stoker_coal", "soft", 3)
def coal_gain(r):
    # Coal for the pile: two or three lumps drop into the scuttle and a small flame takes them.
    f = 760 * r.uniform(0.92, 1.1)
    drops = mix(*[at(mix(strike(r, "stone", f * k, 0.09, 0.7, 0.5), strike(r, "plate", f * 0.8 * k, 0.16, 0.5, 0.3) * 0.5), t) for k, t in ((1.0, 0.0), (1.3, 0.06), (0.85, 0.13))])
    return room(r, mix(drops, at(whoosh(r, 0.26, 380, 1900, 0.6) * 0.45, 0.05), at(ignite(r, 0.24, 0.35), 0.16) * 0.7), "tight")


@sound("champions/stoker_passive", "soft")
def coal_passive(r):
    return room(r, mix(coal(r, 0.35, [(0, 60), (0.35, 6)], 850), at(ignite(r, 0.3, 0.45), 0.12) * 0.8, at(fire(r, 0.4, 0.4, [(0, 1), (0.4, 0)]), 0.14) * 0.6), "tight")


@sound("bodies/stoker_loop", "loop", 1, True)
def furnace(r):
    # The furnace on his back: a banked fire behind a door, and the draft in two chimneys.
    d = 6.4
    draft = sweep_filter(pink(r, d), 230 * slow(r, d, 1.2, 0.85, 1.2), 2.2) * slow(r, d, 1.0, 0.5, 1.0) * 0.8
    return mix(lp(fire(r, d, 1.4, None, 0.5), 1500), draft)


@sound("champions/stoker_fall", "land")
def fall(r):
    # The shovel leaves his hands and rings on the deck, he lands on his front at 1.0 s, the furnace dies.
    knees = mix(thump(0.25, 120, 55, 0.07), cloth(r, 0.25, 0.9)) * 0.6
    clatter = mix(*[at(scoop(r, 520 * r.uniform(0.96, 1.04), 0.9, 0.5), t) * a for t, a in ((0.0, 1.0), (0.17, 0.55), (0.28, 0.32), (0.35, 0.18))])
    body = mix(thump(0.5, 125, 40, 0.15) * 1.2, strike(r, "plate", 165, 0.9, 0.6, 0.8), smack(r, 0.1, 200, 2500, 0.02))
    spill = coal(r, 0.9, [(0, 80), (0.3, 40), (0.9, 3)], 800, [(0, 1), (0.9, 0.3)]) * 0.7
    out = mix(gas(r, 1.2, 1300, 0.7, [(0, 0.9), (0.4, 0.5), (1.2, 0)]) * 0.35, fire(r, 1.1, 0.8, [(0, 0.8), (1.1, 0)]) * 0.5)
    return room(r, mix(at(knees, 0.45), at(clatter, 0.8) * 0.7, at(body, 1.0), at(spill, 1.05), at(out, 1.1)), "deck")


@sound("champions/stoker_death", "land")
def furnace_out(r):
    # Without the fall: the furnace coughs, the draft drops and the fire goes out.
    d = 1.3
    cough = mix(ignite(r, 0.35, 0.8), thump(0.35, 130, 45, 0.11), scoop(r, 240, 0.7, 0.8) * 0.6)
    sink = tone(glide(d, 150, 52, 0.7)) * line(d, (0, 0.5), (d, 0))
    out = mix(fire(r, d, 1.1, [(0, 1), (0.5, 0.4), (d, 0)]), gas(r, d, glide(d, 2400, 700), 0.8, [(0, 0.2), (0.3, 1), (d, 0)]) * 0.5)
    return room(r, mix(cough, sink, at(out, 0.08)), "deck")
