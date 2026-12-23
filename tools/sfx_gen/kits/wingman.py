"""Wingman: a small racer with two loud little engines, two light guns and a
radio. His own sound is the engine note: it climbs when he goes somewhere and
drops into a steady hum when he is on somebody's wing. A double click on the
radio means he heard you."""
from build import sound
from studio import *
from kits._pilots import *


def pop(r, k=1.0, f=1.0):
    """One round from a wing gun: short, light and dry."""
    f *= r.uniform(0.95, 1.05)
    return mix(smack(r, 0.05, 700, 6500, 0.007) * 1.5, thud(0.11, 260 * f, 105, 0.025, 2.0) * 0.9,
               strike(r, "steel", 1450 * f, 0.07, 0.9, 0.1) * 0.35, bp(white(r, 0.1), 900, 3800) * decay(0.1, 0.022) * 0.8) * k


def engine(r, d, note, amp, load=0.6):
    """Both engines at `note` Hz (a number or a curve): a buzzing pair, a
    hair apart, with exhaust behind them."""
    f = np.full(n_of(d), float(note)) if np.isscalar(note) else note
    pair = mix(tone(f, shape="saw"), tone(f * 1.013, shape="saw") * 0.9, tone(f * 2.02, shape="square") * 0.25)
    throb = 1.0 - 0.35 * np.abs(np.sin(np.cumsum(f / 4.0) / SR * np.pi))
    body = lp(pair, 1500) * throb * 0.5
    burn = sweep_filter(pink(r, d), np.clip(f * 6.0, 200, 3000), 0.7) * 1.6 * load
    return mix(body, burn, motor(r, d, f / 3.0, 5, load) * 0.5) * line(d, *amp)


def click(r):
    """The transmit button on the stick."""
    return mix(strike(r, "plate", 1700, 0.05, 0.9, 0.08), bp(white(r, 0.05), 900, 2600) * decay(0.05, 0.014) * 0.7)


def squelch(r, d=0.09):
    """A radio opening: a breath of static."""
    return bp(white(r, d), 700, 2700) * bell(d, 0.3, 0.8) * 0.8


@sound("attacks/wingman", "attack", 3)
def attack(r):
    # One wing gun, two rounds, and a brass case off the wing.
    return room(r, mix(pop(r), at(pop(r, 0.7, 1.12), 0.055), at(casing(r), 0.15) * 0.14), "tight")


@sound("attacks/hit_wingman", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.05, 500, 6000, 0.009), strike(r, "plate", 620, 0.14, 0.9, 0.2) * 0.6, thud(0.14, 200, 85, 0.03) * 0.7), "tight")


@sound("champions/wingman_passive", "soft", 2)
def cover_fire(r):
    # The nose snaps round (servo) and one gun answers: a short double pop.
    snap = servo(r, 0.07, 500, 1500, 0.35)
    return room(r, mix(snap, at(pop(r, 1.0, 1.25), 0.045), at(pop(r, 0.95, 1.4), 0.115), at(strike(r, "steel", 2500, 0.3, 0.7, 0.4), 0.05) * 0.25), "tight")


@sound("champions/wingman_q")
def marker_burst(r):
    # Both guns in one long burst, 0.05 to 0.35 s, under a rising zip.
    rounds = mix(*[at(pop(r, 0.85 - 0.03 * i, 1.0 + 0.05 * i), 0.04 + 0.04 * i) for i in range(8)])
    zip_ = tone(glide(0.42, 380, 2700, 1.3), shape="tri") * line(0.42, (0, 0), (0.03, 0.5), (0.34, 0.8), (0.42, 0)) * 0.42
    air = sweep_filter(white(r, 0.42), glide(0.42, 900, 6200, 1.2), 2.2) * bell(0.42, 0.7, 1.0) * 1.2
    return room(r, mix(rounds, at(mix(zip_, air), 0.03), brass(r, 4, 0.3, 0.3) * 0.12), "deck")


@sound("champions/wingman_q_impact", "hit", 2)
def marked(r):
    # The rounds stitch in and the marker rings: this one, hit this one.
    ring = mix(strike(r, "bell", 1320, 0.5, 0.8, 0.25), at(strike(r, "bell", 1760, 0.45, 0.8, 0.22), 0.07))
    return room(r, mix(smack(r, 0.06, 500, 7000, 0.01) * 1.2, thud(0.2, 190, 70, 0.05), at(smack(r, 0.05, 800, 7000, 0.008), 0.035) * 0.7, at(ring, 0.03) * 0.55), "tight")


def foil(r, d, rate, amp=None):
    """Thin metal strips crinkling in the air."""
    crinkle = scatter(r, d, rate, lambda q: hp(smack(q, 0.02, 2600, 12000, q.uniform(0.002, 0.005)), 1800), amp, 0.7)
    leaf = scatter(r, d, [(t, v * 0.25) for t, v in rate], lambda q: strike(q, "steel", q.uniform(4200, 8800), 0.06, 0.9, 0.1), amp, 0.5)
    return mix(crinkle, leaf * 0.35)


@sound("champions/wingman_w")
def foil_cloud(r):
    # A barrel roll; the canisters pop at 0.08 s and the foil rustles out.
    roll = engine(r, 0.6, line(0.6, (0, 150), (0.22, 215), (0.6, 140)), [(0, 0.2), (0.12, 1), (0.42, 0.6), (0.6, 0)]) * 0.5
    pops = mix(*[at(mix(smack(r, 0.05, 300, 3000, 0.012), thud(0.13, 210 * r.uniform(0.9, 1.15), 95, 0.03), ignite(r, 0.12, 0.2) * 0.4), 0.07 + 0.05 * i) for i in range(4)])
    cloud = foil(r, 1.25, [(0, 160), (0.2, 420), (0.7, 180), (1.25, 25)], [(0, 0.5), (0.2, 1), (1.25, 0.15)])
    paper = bp(white(r, 1.2), 2400, 7500) * slow(r, 1.2, 38, 0.0, 1.0) * line(1.2, (0, 0), (0.1, 0.7), (0.5, 0.4), (1.2, 0)) * 0.6
    return room(r, mix(roll, whoosh(r, 0.45, 300, 1700, 0.45) * 0.6, pops, at(cloud, 0.09) * 1.1, at(paper, 0.09)), "deck")


@sound("champions/wingman_e")
def form_up(r):
    # The engines open, he banks in, and the note drops into a hum at the ally's shoulder.
    d = 1.15
    note = line(d, (0, 120), (0.1, 225), (0.3, 250), (0.55, 116), (d, 110))
    run = engine(r, d, note, [(0, 0.3), (0.06, 1), (0.34, 0.9), (0.6, 0.45), (0.9, 0.3), (d, 0)], 0.8)
    lock = mix(click(r), at(click(r), 0.09), at(strike(r, "bell", 880, 0.4, 0.6, 0.2), 0.02) * 0.35)
    return room(r, mix(run, whoosh(r, 0.5, 350, 2300, 0.42) * 0.9, at(squelch(r), 0.46) * 0.5, at(lock, 0.52) * 1.1), "deck")


@sound("champions/wingman_e_land", "land")
def on_the_wing(r):
    # In place: a soft push of air, the shield closing, two radio clicks.
    shield = mix(strike(r, "glass", 740, 0.7, 0.3, 0.35, 0.004), strike(r, "glass", 1110, 0.6, 0.3, 0.3, 0.004) * 0.6)
    return room(r, mix(gas(r, 0.25, 1500, 0.7) * 0.5, thud(0.22, 150, 70, 0.06) * 0.7, shield * 0.7, at(click(r), 0.05), at(click(r), 0.14),
                       engine(r, 0.6, 112, [(0, 0.5), (0.6, 0)], 0.4) * 0.5), "deck")


@sound("champions/wingman_e_break", "soft")
def break_off(r):
    # Peels away: one click and the note climbing again.
    d = 0.55
    return room(r, mix(click(r) * 0.8, engine(r, d, line(d, (0, 112), (0.3, 230), (d, 190)), [(0, 0.3), (0.2, 1), (d, 0)], 0.7), whoosh(r, 0.4, 400, 2000, 0.4) * 0.7), "tight")


@sound("champions/wingman_r", "ult")
def scramble(r):
    # A hand siren winds up, he loops over the top (0.75 s), and five more engines come down out of the sky.
    d = 1.3
    wind = tone(line(d, (0, 260), (0.45, 640), (0.8, 700), (d, 420)), shape="saw") + 0.7 * tone(line(d, (0, 262), (0.45, 806), (0.8, 880), (d, 530)), shape="saw")
    siren = bp(wind, 350, 2600) * line(d, (0, 0.1), (0.12, 0.8), (0.75, 0.7), (d, 0)) * 0.42
    own = engine(r, 0.95, line(0.95, (0, 130), (0.35, 270), (0.7, 185), (0.95, 260)), [(0, 0.4), (0.1, 1), (0.8, 0.8), (0.95, 0)], 1.0) * 0.6
    five = []
    for i in range(5):
        dd = 0.95
        pitch = r.uniform(0.9, 1.18)
        fly = engine(r, dd, line(dd, (0, 310 * pitch), (0.4, 300 * pitch), (0.6, 205 * pitch), (dd, 180 * pitch)), [(0, 0), (0.38, 1), (0.6, 0.6), (dd, 0)], 0.9)
        five.append(at(mix(fly * 0.55, whoosh(r, 0.8, 300, 2600, 0.48, 1.0) * 0.55), 0.5 + 0.14 * i))
    return room(r, mix(click(r), at(click(r), 0.08), at(siren, 0.03), own, *five, at(blast(r, 0.8, 110, 40, 0.2), 0.7) * 0.5), "hangar", 0.16)


@sound("champions/wingman_attack", "attack")
def attack_plain(r):
    # For anything that asks for the plain attack: one gun, two rounds.
    return attack(r)


@sound("champions/wingman_death", "soft")
def flameout(r):
    # Both engines cough and quit, and the radio closes on static. The landing is wingman_fall.
    d = 0.7
    die = engine(r, d, line(d, (0, 200), (0.2, 150), (0.32, 175), (d, 60)), [(0, 1), (0.2, 0.6), (0.26, 0.1), (0.34, 0.8), (d, 0)], 0.8)
    return room(r, mix(die, smack(r, 0.06, 200, 1800, 0.016) * 0.6, at(squelch(r, 0.22), 0.4) * 0.7, at(click(r), 0.62)), "tight")


@sound("champions/wingman_paid", "soft")
def paid_out(r):
    # An ally takes the mark: the sight snaps shut, a round goes in, the marker's two notes turn over.
    ring = mix(strike(r, "bell", 1760, 0.35, 0.8, 0.18), at(strike(r, "bell", 1320, 0.4, 0.8, 0.2), 0.06))
    return room(r, mix(click(r), at(smack(r, 0.06, 400, 6000, 0.012), 0.03) * 1.2, at(thud(0.18, 170, 65, 0.05), 0.03), at(ring, 0.05) * 0.5), "tight")


@sound("champions/wingman_miss", "soft")
def shot_astray(r):
    # A round goes wide through the strips and whines off.
    d = 0.32
    away = tone(glide(d, 2100, 700, 0.8), shape="tri") * line(d, (0, 0), (0.03, 0.5), (d, 0)) * 0.3
    return room(r, mix(foil(r, 0.3, [(0, 420), (0.3, 60)]) * 1.1, away, whoosh(r, 0.25, 800, 3600, 0.3) * 0.5), "tight")


@sound("champions/wingman_block", "hit")
def takes_the_hit(r):
    # The little fighter puts its belly in the way: a tin bang, bits, and the engine catching itself.
    hull = mix(strike(r, "plate", 430, 0.35, 0.95, 0.45), strike(r, "steel", 980, 0.25, 0.8, 0.3) * 0.5)
    return room(r, mix(smack(r, 0.08, 250, 5000, 0.018) * 1.3, hull, thud(0.2, 150, 60, 0.05), at(casing(r, 1.2), 0.14) * 0.3,
                       at(engine(r, 0.4, line(0.4, (0, 210), (0.15, 330), (0.4, 290)), [(0, 0), (0.1, 1), (0.4, 0)], 0.8), 0.06) * 0.5), "deck")


@sound("champions/wingman_fall", "land")
def fall(r):
    # Both engines cough and run down, the belly meets the deck at 1.0 s and grinds to a stop.
    d = 1.05
    die = engine(r, d, line(d, (0, 190), (0.3, 150), (0.5, 170), (d, 48)), [(0, 1), (0.25, 0.7), (0.34, 0.1), (0.42, 0.8), (0.62, 0.2), (0.7, 0.55), (d, 0)], 0.8)
    coughs = mix(*[at(mix(smack(r, 0.06, 200, 1800, 0.016), ignite(r, 0.2, 0.4)), t) * k for t, k in ((0.1, 0.45), (0.36, 0.55), (0.66, 0.4))])
    slam = mix(blast(r, 0.6, 120, 46, 0.13), strike(r, "plate", 210, 0.6, 0.9, 0.7), strike(r, "steel", 540, 0.4, 0.8, 0.4) * 0.5, smack(r, 0.1, 200, 4000, 0.02))
    scrape = bp(white(r, 0.6), 600, 3400) * slow(r, 0.6, 45, 0.15, 1.0) * line(0.6, (0, 1), (0.6, 0)) * 0.7
    bits = mix(*[at(casing(r, 1.5), 1.15 + 0.13 * i) * (0.4 - 0.07 * i) for i in range(4)])
    return room(r, mix(die, coughs, whoosh(r, 0.6, 900, 260, 0.5) * 0.4, at(slam, 1.0) * 1.7, at(scrape, 1.04), bits, at(gas(r, 0.6, 2200, 0.7), 1.2) * 0.35), "deck")


@sound("bodies/wingman_loop", "loop", 1, True)
def idle_engines(r):
    # Close up: two small engines ticking over, never quite together.
    d = 6.4
    f = 74 * (1 + 0.025 * slow(r, d, 0.7, -1, 1))
    return mix(engine(r, d, f, [(0, 1), (d, 1)], 0.5), lp(pink(r, d), 420) * slow(r, d, 1.1, 0.4, 0.8) * 0.5)
