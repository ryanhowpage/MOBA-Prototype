"""Q.U.I.N.N.: electric drive motors, a dozer blade, a winch and a drill, and
the two-note ping it sent back from the Gate: clear."""
from build import sound
from studio import *


def motor(r, d, f, load=0.5, amp=None):
    """Wheel motors through a gearbox: whine, tooth buzz and bearing rumble."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 6, 0.985, 1.015)
    whine = tone(f * 6.02) * 0.30 + tone(f * 9.97, ph=1.0) * 0.14
    teeth = lp(tone(f, shape="saw") + 0.8 * tone(f * 1.51, shape="square"), 1500) * (0.5 + 0.5 * load)
    grind = bp(pink(r, d), 220, 1300) * (0.5 + 0.5 * tone(f * 0.25)) * 1.2 * load
    return (whine + teeth * 0.7 + grind) * (line(d, *amp) if amp else 1.0)


def servo(r, d=0.12, a=420, b=760):
    return lp(tone(glide(d, a, b), shape="saw"), 2600) * bell(d, 0.5, 1.0) * 0.4


def ping(r, f=1174.7):
    """Clear: two soft notes from an old speaker."""
    one = lambda g: bp(tone(np.full(n_of(0.16), g)) + 0.3 * tone(np.full(n_of(0.16), g * 2)), 500, 5000) * decay(0.16, 0.05, 0.004)
    return mix(one(f), at(one(f * 1.335), 0.085))


def blade(r, f=118, d=0.8):
    """A slab of dozer blade taking a knock."""
    return mix(strike(r, "iron", f, d, 0.8, 0.45), strike(r, "plate", f * 2.3, d * 0.7, 0.8, 0.5) * 0.8, thud(0.35, 140, 46, 0.1), smack(r, 0.05, 400, 5000, 0.01) * 0.7)


def gravel(r, d, amp=None, rate=130):
    """Grit thrown up by the wheels."""
    return scatter(r, d, rate, lambda q: strike(q, "stone", q.uniform(700, 2600), 0.04, 0.9, 0.8), amp, 0.5)[:n_of(d)] * 0.5 + bp(white(r, d), 700, 3600) * (line(d, *amp) if amp else 1.0) * 0.35


@sound("attacks/rover", "attack", 3)
def attack(r):
    shove = motor(r, 0.2, glide(0.2, 60, 105), 0.7, [(0, 0.5), (0.06, 1), (0.2, 0)]) * 0.5
    return room(r, mix(shove, at(blade(r, 150 * r.uniform(0.95, 1.05), 0.4) * 1.1, 0.03), at(gravel(r, 0.16, [(0, 1), (0.16, 0)]), 0.05) * 0.35), "deck")


@sound("champions/rover_q")
def dozer_push(r):
    # The blade drops at 0.06 s and all six wheels bite.
    d = 0.95
    drop = mix(servo(r, 0.07, 700, 300), at(blade(r, 104, 0.8), 0.055))
    run = motor(r, d, line(d, (0, 48), (0.3, 128), (0.6, 110), (d, 38)), 1.0, [(0, 0.3), (0.08, 1), (0.5, 0.8), (d, 0)])
    scrape = sweep_filter(white(r, 0.5), slow(r, 0.5, 11, 1500, 3300), 2.4) * line(0.5, (0, 0), (0.05, 1), (0.4, 0.6), (0.5, 0)) * 0.7
    return room(r, mix(drop, run * 0.95, at(scrape, 0.07), at(gravel(r, 0.55, [(0, 1), (0.55, 0)]), 0.06) * 0.6), "deck")


@sound("champions/rover_q_impact", "hit", 2)
def dozer_hit(r):
    return room(r, mix(blade(r, 210 * r.uniform(0.95, 1.05), 0.3) * 0.8, at(motor(r, 0.4, glide(0.4, 260, 110), 0.9, [(0, 1), (0.4, 0)]), 0.01) * 0.9, at(gravel(r, 0.4, [(0, 1), (0.4, 0)]), 0.02) * 0.9), "deck")


@sound("champions/rover_w")
def dust_cloud(r):
    # Wheels spin in place, the tail swings, and grit hisses down for a while.
    d = 1.9
    spin = motor(r, 0.9, line(0.9, (0, 60), (0.12, 185), (0.45, 170), (0.9, 45)), 0.5, [(0, 0.4), (0.08, 1), (0.45, 0.7), (0.9, 0)]) * slow(r, 0.9, 7, 0.5, 1.0)
    throw = gravel(r, 1.0, [(0, 0.2), (0.1, 1), (0.45, 0.8), (1.0, 0)], 260)
    f = line(d, (0, 500), (0.25, 1500), (d, 420))
    cloud = (sweep_filter(pink(r, d), f, 0.7) + 0.35 * sweep_filter(white(r, d), f * 2.4, 0.9)) * line(d, (0, 0), (0.18, 1), (0.7, 0.55), (d, 0)) * 2.2
    return room(r, mix(spin * 0.7, throw * 0.9, cloud, at(servo(r, 0.16, 300, 620), 0.02) * 0.6), "deck")


@sound("champions/rover_e")
def winch_line(r):
    # The arm swings over at 0.08 s and flings the hook; the drum reels in from 0.16 s.
    swing = mix(servo(r, 0.1, 260, 900), strike(r, "plate", 420, 0.2, 0.7, 0.3) * 0.5)
    fling = mix(whoosh(r, 0.32, 500, 2100, 0.3, 1.7, 0.3) * 0.9, strike(r, "steel", 523, 0.6, 0.8, 0.25) * 0.5)
    d = 0.75
    pay = scatter(r, d, [(0, 95), (0.2, 80), (0.3, 34), (d, 46)], lambda q: strike(q, "steel", 1250 * q.uniform(0.97, 1.03), 0.035, 0.85, 0.06), [(0, 1), (d, 0.35)], 0.2) * 0.5
    drum = motor(r, d, line(d, (0, 150), (0.18, 150), (0.3, 62), (d, 88)), 0.6, [(0, 0.5), (0.2, 0.8), (0.6, 0.9), (d, 0)]) * 0.55
    return room(r, mix(swing, at(fling, 0.075), at(pay, 0.09), at(drum, 0.09), at(blade(r, 260, 0.25), 0.8) * 0.3), "deck")


@sound("champions/rover_r", "ult")
def drill_anchor(r):
    # Bogies splay at 0.13 s and the drill spins up until it bites (0.5 s).
    d = 0.6
    plant = mix(gas(r, 0.22, 2000, 0.8, [(0, 1), (0.22, 0)]) * 0.5, blade(r, 92, 0.5), at(strike(r, "plate", 230, 0.3, 0.7, 0.4), 0.06) * 0.6)
    f = line(d, (0, 40), (0.45, 215), (d, 190))
    drill = motor(r, d, f, 0.9, [(0, 0.1), (0.45, 1), (d, 0.4)])
    teeth = bp(white(r, d), 900, 6000) * np.maximum(0, tone(f * 0.5)) ** 2 * line(d, (0, 0), (0.45, 1), (d, 0.3)) * 1.1
    call = at(ping(r, 880), 0.02) * 0.5
    return room(r, mix(plant * 0.5, drill * 1.2, teeth, call), "deck")


@sound("champions/rover_r_land", "ult_land")
def drill_anchor_land(r):
    # The bit goes through the deck: a boom, then the drill grinding itself in.
    hit = mix(burst(r, 1.1, 112, 33, 0.26) * 1.2, blade(r, 78, 1.4), smack(r, 0.08, 300, 6000, 0.016))
    d = 1.15
    f = line(d, (0, 190), (0.5, 105), (d, 30))
    grind = mix(motor(r, d, f, 1.0) * 0.8, bp(white(r, d), 600, 4200) * np.maximum(0, tone(f * 0.5)) ** 2 * 1.2) * line(d, (0, 1), (0.6, 0.7), (d, 0))
    lock = mix(strike(r, "iron", 196, 0.8, 0.8, 0.6), thud(0.2, 120, 60, 0.05))
    return room(r, mix(hit, at(grind, 0.03) * 0.75, at(rubble(r, 1.0, 380), 0.04) * 0.9, at(lock, 1.05) * 0.6, at(ping(r, 1174.7), 1.18) * 0.3), "hangar", 0.18)


@sound("bodies/rover_loop", "loop", 1, True)
def idle_motor(r):
    # Motors on standby, a cooling fan, and now and then the camera head turning.
    d = 6.6
    x = motor(r, d, 41, 0.25) * 0.45 + bp(pink(r, d), 300, 1100) * slow(r, d, 0.8, 0.5, 0.8) + tone(np.full(n_of(d), 246.0)) * 0.08
    for t in (1.7, 4.1):
        g = servo(r, 0.35, r.uniform(330, 400), r.uniform(430, 520)) * 0.35
        i = n_of(t)
        x[i:i + len(g)] += g
    return x


@sound("champions/rover_fall", "land")
def fall(r):
    # Power runs out from 0.1 s, the frame sinks on its tires, the hook drops at 1 s and swings.
    d = 1.25
    down = motor(r, d, glide(d, 96, 17, 0.8), 0.6, [(0, 0.8), (0.8, 0.6), (d, 0)])
    sag = mix(gas(r, 0.6, 1700, 0.7, [(0, 0.8), (0.6, 0)]) * 0.5, groan(r, 0.6, glide(0.6, 70, 30), 0.6, None, (190, 460, 980)) * 0.6)
    drop = mix(blade(r, 100, 0.9), at(chain(r, 0.4, [(0, 40), (0.4, 5)], 1700, 1.2), 0.03) * 0.5)
    return room(r, mix(down * 0.45, at(sag, 0.3) * 0.7, at(drop, 1.0), at(strike(r, "steel", 640, 0.3, 0.6, 0.2), 1.24) * 0.3, at(ping(r, 784), 0.12) * 0.25), "deck")
