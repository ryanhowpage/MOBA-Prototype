"""Issue Number One (Sapper's Flagship): the first form is pencil on paper, the
second is pages turned and snapped, and the third is big, round cartoon booms."""
from kits.skins._engines import *

each = forms_of("skins/sapper_issue_number_one")


def crackle(r, d, rate, make, amp=None):
    """`scatter` cut to exactly `d`, so it can be shaped by a line of that length."""
    return cut(mix(np.zeros(n_of(d)), scatter(r, d, rate, make, amp, 0.5)), d)


def pencil(r, d, strokes=3, amp=None, lead=1.0):
    """A soft pencil going back and forth: grain, and the paper under it."""
    part = d / strokes
    out = []
    for i in range(strokes):
        s = part * r.uniform(0.8, 1.05)
        grain = sweep_filter(white(r, s), glide(s, r.uniform(2300, 3000), r.uniform(3600, 5200)) if i % 2 == 0 else glide(s, r.uniform(3600, 5200), r.uniform(2300, 3000)), 0.9)
        out.append(at((grain * 1.6 + bp(pink(r, s), 500, 1500) * 0.8) * slow(r, s, 70, 0.35, 1.0) * bell(s, 0.4, 0.8), part * i))
    return cut(mix(np.zeros(n_of(d)), *out), d) * line(d, *(amp or [(0, 1), (d, 1)])) * lead


def tap(r, f=620):
    """The point of the pencil put down on a pad."""
    return mix(strike(r, "wood", f, 0.07, 0.8, 0.7), lp(white(r, 0.05), 1300) * decay(0.05, 0.01) * 1.2)


def page(r, d=0.24, big=1.0):
    """A sheet turned over: it swishes, buckles and snaps flat."""
    swish = sweep_filter(white(r, d), glide(d, 900 / big, 3600 / big ** 0.4), 0.7) * bell(d, 0.6, 1.3) * 1.5
    buckle = crackle(r, d, 46, lambda q: bp(white(q, 0.012), 900, 5200) * decay(0.012, 0.003, 0.0004) * 2.4) * bell(d, 0.6, 0.8)
    snap = mix(lp(white(r, 0.07), 2600) * decay(0.07, 0.014) * 1.8, thump(0.12, 230 / big, 110 / big, 0.03) * 0.6)
    return mix(swish, buckle * 0.7, at(snap, d * 0.82))


def rip(r, d=0.22):
    """Paper torn across."""
    return crackle(r, d, 190, lambda q: bp(white(q, 0.008), 1200, 7500) * decay(0.008, 0.002, 0.0002) * 2.4) * line(d, (0, 0.6), (d * 0.8, 1), (d, 0))


def bwoom(r, size=1.0, d=0.7):
    """A cartoon boom: a round note that drops and wobbles, no crack in it."""
    f = glide(d, 330 / size ** 0.5, 52 / size ** 0.35, 0.35) * (1 + 0.05 * np.sin(2 * np.pi * 11 * tt(d)) * line(d, (0, 0), (d * 0.3, 1), (d, 1)))
    note = drive(tone(f), 1.6) * decay(d, 0.16 * size ** 0.6, 0.004)
    return mix(note * 1.1, boom(r, d, 100 / size ** 0.35, 38 / size ** 0.3, 0.18 * size) * 0.8, lp(white(r, 0.16), 1500) * decay(0.16, 0.04 * size, 0.003) * 0.9)


def pop(r, f=520):
    d = 0.09
    return tone(glide(d, f, f * 2.1, 0.6)) * decay(d, 0.03, 0.003)


def zip_up(r, d=0.25, lo=240, hi=1050):
    """A slide whistle going up as something is thrown."""
    x = tone(glide(d, lo, hi)) + tone(glide(d, lo * 2, hi * 2)) * 0.2
    return (x * 0.55 + bp(white(r, d), 900, 3200) * 0.25) * bell(d, 0.6, 1.0)


def blast(r, form, size=1.0):
    """What a charge sounds like in each form."""
    if form == 1:
        return mix(pencil(r, 0.3 * size ** 0.4, 5), lp(thump(0.3, 150, 60, 0.07 * size), 900) * 1.0, tap(r, 380) * 0.7)
    if form == 2:
        return mix(page(r, 0.16, 1.4 * size), at(rip(r, 0.2 * size ** 0.5), 0.03) * 0.8, thump(0.4, 145 / size ** 0.4, 46, 0.1 * size) * 1.2, at(page(r, 0.2, 1.1), 0.16) * 0.5)
    return mix(bwoom(r, size, 0.45 + 0.3 * size), smack(r, 0.05, 400, 4200, 0.012) * 0.5, *[at(pop(r, 420 + 130 * i), 0.13 + 0.06 * i) * 0.32 for i in range(3)])


@each("attack", "attack", 2, (1, 3))
def attack(r, form):
    if form == 1:
        return room(r, mix(pencil(r, 0.16, 2), at(tap(r, 430 * r.uniform(0.93, 1.07)), 0.06), at(thump(0.16, 160, 75, 0.04), 0.05) * 0.8), "tight")
    return room(r, mix(whoosh(r, 0.14, 260, 1100, 0.7) * 0.6, at(bwoom(r, 0.5, 0.26), 0.04), at(tap(r, 700), 0.04) * 0.5), "tight")


@each("q", "cast", 1, (1, 2, 3))
def shaped_charge(r, form):
    # Drawn on the floor and struck at 0.18 s.
    lead = {1: pencil(r, 0.2, 3), 2: page(r, 0.18), 3: zip_up(r, 0.18, 300, 760)}[form]
    hit = {1: tap(r, 330), 2: mix(tap(r, 260), thump(0.2, 150, 62, 0.05)), 3: bwoom(r, 0.55, 0.3)}[form]
    return room(r, mix(lead, at(hit, 0.17), at(pencil(r, 0.2, 4), 0.26) * 0.5), "tight")


@each("passive_cone_blow", "land", 1, (1, 2, 3))
def cone_blow(r, form):
    return room(r, blast(r, form, 1.15), "deck")


@each("w", "cast", 1, (1, 3))
def blast_jump(r, form):
    if form == 1:
        return room(r, mix(blast(r, 1, 0.7), at(page(r, 0.28), 0.05) * 0.8), "tight")
    return room(r, mix(blast(r, 3, 0.6) * 0.8, at(zip_up(r, 0.3, 260, 1250), 0.03) * 0.9), "deck")


@each("passive_blast_jump_land", "land", 1, (1, 3))
def blast_jump_land(r, form):
    return room(r, mix(thump(0.25, 150, 55, 0.07), blast(r, form, 0.9)), "deck")


@each("e", "cast", 1, (1, 2))
def panel_wall(r, form):
    # Four panels go up one after the other.
    one = lambda i: mix(pencil(r, 0.09, 1) * 0.8, tap(r, 420 + 60 * i)) if form == 1 else page(r, 0.1, 1.2 - 0.1 * i)
    return room(r, mix(*[at(one(i), 0.055 * i) * (0.8 + 0.07 * i) for i in range(4)], at(thump(0.2, 135, 62, 0.05), 0.2) * 0.8), "tight")


@each("passive_mat_blow", "land", 1, (1, 3))
def mat_blow(r, form):
    return room(r, mix(at(blast(r, form, 0.95), 0.02), rip(r, 0.2) * 0.9, at(page(r, 0.2), 0.16) * 0.5), "deck")


@each("r", "ult", 1, (1, 3))
def controlled_demolition(r, form):
    # The bomb is stuck on at 0.14 s, the ring drawn round, and the last stroke lands at 0.47 s.
    ring = {1: pencil(r, 0.34, 5), 3: mix(*[at(pop(r, 300 + 70 * i), 0.055 * i) for i in range(6)])}[form]
    last = {1: mix(tap(r, 240), thump(0.3, 140, 52, 0.07)), 3: bwoom(r, 1.0, 0.4)}[form]
    return room(r, mix(whoosh(r, 0.16, 260, 900, 0.6) * 0.4, at(tap(r, 300), 0.13), at(ring, 0.15) * 0.8, at(last, 0.47)), "deck", 0.14)


@each("passive_demo_plant", "soft", 1, (1,))
def demo_plant(r, form):
    return room(r, mix(pencil(r, 0.3, 4), tap(r, 360) * 0.7), "tight")


@each("passive_demo_tick", "soft", 1, (1,))
def demo_tick(r, form):
    return room(r, mix(pencil(r, 0.14, 3), at(pop(r, 560), 0.02) * 0.35, tap(r, 520) * 0.6), "tight")


@each("passive_demo_drop", "soft", 1, (1,))
def demo_drop(r, form):
    return room(r, mix(*[at(mix(tap(r, 300 + 60 * i), thump(0.1, 200, 110, 0.025) * 0.6), t) * g for i, (t, g) in enumerate([(0, 1), (0.13, 0.6), (0.21, 0.35)])], at(rip(r, 0.12), 0.03) * 0.4), "tight")


@each("passive_demo_blow", "ult_land", 1, (1, 2, 3))
def demo_blow(r, form):
    if form == 1:
        return room(r, mix(blast(r, 1, 1.8) * 1.1, boom(r, 0.7, 90, 34, 0.18) * 0.9, at(pencil(r, 0.4, 6), 0.1) * 0.6), "deck")
    if form == 2:
        pages = mix(*[at(page(r, 0.2, r.uniform(0.8, 1.4)), 0.14 + 0.1 * i) * (0.8 - 0.13 * i) for i in range(5)])
        return room(r, mix(blast(r, 2, 1.8), boom(r, 0.9, 84, 30, 0.25), pages * 0.8), "deck")
    after = mix(*[at(bwoom(r, 0.6, 0.35), 0.26 + 0.12 * i) * (0.6 - 0.14 * i) for i in range(3)])
    return room(r, mix(bwoom(r, 2.4, 1.0) * 1.3, blast(r, 3, 1.2) * 0.4, after), "hangar", 0.16)


@each("passive_hammer_ready", "soft", 1, (1,))
def hammer_ready(r, form):
    return room(r, mix(pencil(r, 0.22, 4), at(pop(r, 380), 0.12) * 0.5), "tight")


@each("passive_hammer", "hit", 1, (1, 3))
def hammer(r, form):
    return room(r, mix(thump(0.25, 140, 55, 0.07), blast(r, form, 0.75)), "deck")


@each("passive_charge_stuck", "soft", 1, (1,))
def charge_stuck(r, form):
    # The fuse is scribbled out, faster and faster, and is left spitting.
    t, gap, marks = 0.14, 0.24, []
    while t < 1.0:
        marks.append(at(mix(pencil(r, 0.06, 1), tap(r, 640) * 0.5), t) * 0.6)
        t += gap
        gap = max(gap * 0.84, 0.075)
    return room(r, mix(tap(r, 400), thump(0.1, 200, 95, 0.03) * 0.7, *marks), "tight")


@each("passive_charge_blow", "hit", 1, (1, 3))
def charge_blow(r, form):
    return room(r, blast(r, form, 0.65), "deck")


@each("fall", "land", 1, (1,))
def fall(r, form):
    # The color drains (a falling whistle), he drops flat like a cut-out at 1 s, and an eraser rubs him out from 1.12 s.
    drain = tone(glide(0.6, 620, 170)) * line(0.6, (0, 0), (0.05, 0.5), (0.6, 0)) * 0.5
    flat = mix(lp(white(r, 0.12), 1900) * decay(0.12, 0.022) * 1.8, thump(0.28, 150, 60, 0.07) * 1.1, page(r, 0.12, 1.3) * 0.6)
    rub = bp(pink(r, 0.42), 260, 1300) * bell(0.42, 0.45, 0.7) * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 5 * tt(0.42)))) * 2.0
    return room(r, mix(drain, at(flat, 0.99), at(rub, 1.12) * 0.8), "tight")


@sound("skin_cues/sapper_issue_number_one_kill", "soft")
def kill(r):
    # Panels slide in and slap down, then the page turns.
    return room(r, mix(*[at(page(r, 0.12, 1.2), 0.05 * i) * 0.8 for i in range(3)], at(thump(0.3, 160, 52, 0.09), 0.16), at(page(r, 0.3, 0.9), 0.5) * 0.8), "tight", 0.12)
