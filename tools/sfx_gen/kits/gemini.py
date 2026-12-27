"""Gemini: two pilots on one radio. Near is gold steel, Far is a cold glassy launcher, and the suit's latches lock them together."""
from build import sound
from studio import *
from kits._pilots import blast, ease_out, slice_, thud

NEAR = 988.0  # Near's note on the radio, and the ring of the lance
FAR = 1319.0  # Far's answer, a fourth above
SEAT_DOWN = 0.77  # when the death animation sits them down,
PACK_DOWN = 1.28  # and when they roll back onto the pack (page-tools/timing)


def call(r, f, d=0.075):
    """One pilot's note over the suit radio: a soft whistle in a little static."""
    t = tt(d)
    x = tone(np.full(n_of(d), f)) * 0.6 + tone(np.full(n_of(d), f * 2.0)) * 0.16
    x = x + bp(white(r, d), 1500, 4200) * 0.10
    return x * np.minimum(1, t / 0.004) * np.minimum(1, (d - t) / 0.02)


def duet(r, first=NEAR, second=FAR, gap=0.085):
    """The two pilots, one after the other."""
    return mix(call(r, first), at(call(r, second, 0.1), gap))


def lance(r, f=NEAR, d=0.5, ring=0.5):
    """The gold blade's ring."""
    return mix(strike(r, "steel", f, d, 0.8, ring), strike(r, "steel", f * 1.498, d * 0.7, 0.8, ring * 0.6) * 0.4)


def pop(r, size=1.0):
    """The launcher: a hollow cough of cold gas with a glassy bolt leaving it."""
    tube = bp(white(r, 0.16), 260 / size, 900 / size) * decay(0.16, 0.035 * size, 0.0008) * 2.6
    bolt = tone(glide(0.16, FAR * 2.0, FAR * 0.75, 0.6)) * decay(0.16, 0.045, 0.001) * 0.55
    return mix(smack(r, 0.05, 700, 6500, 0.007) * 0.8, tube, thud(0.2, 170 / size, 70 / size, 0.05 * size) * 0.8, bolt)


def latch(r, f=330, d=0.3):
    """One docking clamp: the pawl clicks, then the jaw shuts on its seat."""
    seat = mix(strike(r, "iron", f, d, 0.75, 0.3), strike(r, "plate", f * 1.9, d * 0.6, 0.8, 0.25) * 0.5, thud(0.16, 170, 72, 0.04) * 0.7)
    return mix(strike(r, "steel", f * 6.1, 0.06, 0.95, 0.2) * 0.4, at(seat, 0.022))


def jet(r, d=0.3, f=1500, amp=None):
    """A short burst from the pack's cold-gas thrusters."""
    amp = amp or [(0, 0), (0.012, 1), (d * 0.5, 0.6), (d, 0)]
    return mix(gas(r, d, f, 0.6, amp, 0.25), bp(pink(r, d), 160, 700) * line(d, *amp) * 1.3)


def seat_swap(r, d=0.34):
    """Two bodies of light passing: one rises as the other falls."""
    up = tone(glide(d, NEAR * 0.5, NEAR)) * bell(d, 0.55, 1.3)
    down = tone(glide(d, FAR, FAR * 0.5)) * bell(d, 0.45, 1.3)
    air = mix(whoosh(r, d, 400, 2100, 0.5, 1.2, 0.3), at(whoosh(r, d * 0.8, 700, 2700, 0.5, 1.4, 0.2) * 0.6, d * 0.25))
    return mix(up * 0.3, down * 0.26, air * 0.8)


@sound("attacks/gemini", "attack", 3)
def attack(r):
    # Both forms use it: the arm drives out, and lance and launcher share one sharp report.
    f = r.uniform(0.96, 1.04)
    return room(r, mix(slice_(r, 0.1, 1300, 5200, NEAR * 2 * f) * 0.7, at(pop(r, 0.85) * 0.8, 0.015), at(lance(r, NEAR * f, 0.3, 0.25), 0.03) * 0.35), "tight")


@sound("attacks/hit_gemini", "hit", 2)
def hit(r):
    f = r.uniform(0.95, 1.05)
    return room(r, mix(smack(r, 0.06, 450, 6500, 0.01), thud(0.2, 180, 75, 0.05) * 0.8, strike(r, "glass", FAR * f, 0.25, 0.8, 0.25) * 0.35), "tight")


@sound("champions/gemini_q")
def splitter(r):
    # The lance's two halves part with a ring, and what is thrown forward goes with them.
    part = mix(lance(r, NEAR, 0.6, 0.6), at(lance(r, FAR, 0.5, 0.5), 0.035) * 0.7)
    go = mix(slice_(r, 0.2, 900, 5600, NEAR * 3), whoosh(r, 0.34, 240, 1500, 0.35, 0.9) * 0.9, pop(r, 1.15) * 0.9)
    return room(r, mix(go, at(part, 0.02) * 0.5), "deck")


@sound("champions/gemini_q_impact", "hit", 2)
def splitter_impact(r):
    # Split down the middle: a hard cut, then the two halves ringing apart.
    cut = mix(smack(r, 0.08, 400, 7500, 0.013) * 1.1, thud(0.3, 150, 52, 0.08), strike(r, "plate", 310, 0.3, 0.8, 0.35) * 0.6)
    return room(r, mix(cut, at(lance(r, NEAR * r.uniform(0.98, 1.02), 0.4, 0.4), 0.01) * 0.45, at(shards(r, 0.25, 55, 2300, None, 0.6, "glass"), 0.02) * 0.6), "deck")


@sound("champions/gemini_w")
def rendezvous(r):
    # One puff of the pack, and the pilots' two notes close into a chord as they meet.
    meet = mix(swell(r, 0.62, [NEAR / 2, FAR / 2], [(0, 0), (0.09, 1), (0.3, 0.55), (0.62, 0)], 2100), at(shimmer(r, 0.45, [NEAR, FAR], density=22), 0.05) * 0.7)
    seal = mix(strike(r, "glass", NEAR, 0.5, 0.5, 0.4) * 0.5, latch(r, 420, 0.2) * 0.7)
    return room(r, mix(jet(r, 0.38, 1350), thud(0.22, 150, 64, 0.06) * 0.7, at(meet, 0.03) * 0.9, at(seal, 0.09)), "deck")


@sound("champions/gemini_e")
def crossover(r):
    # A latch opens, the two pass each other, a latch shuts; then the new pilot calls in.
    return room(r, mix(latch(r, 520, 0.16) * 0.6, seat_swap(r), at(latch(r, 390, 0.26), 0.27), at(duet(r) * 0.55, 0.36)), "tight")


@sound("champions/gemini_r", "ult")
def undock(r):
    # Alarm notes, four clamps letting go one by one, the seals venting. The parting itself is its own sound.
    clamps = mix(*[at(latch(r, 250 + 34 * i, 0.32), 0.02 + 0.045 * i) for i in range(4)])
    vent = gas(r, 1.0, glide(1.0, 3600, 1500), 0.6, [(0, 0), (0.05, 1), (0.35, 0.6), (1.0, 0)]) * 0.75
    hull = groan(r, 0.6, glide(0.6, 74, 52), 0.5, [(0, 0), (0.1, 1), (0.6, 0)]) * 0.45
    apart = mix(swell(r, 1.1, [NEAR / 4, FAR / 4], [(0, 0), (0.3, 1), (1.1, 0)], 1300) * 0.6, at(duet(r, FAR, NEAR, 0.12), 0.62) * 0.4)
    return room(r, mix(thud(0.4, 120, 44, 0.11), latch(r, 180, 0.4), clamps, at(vent, 0.12), at(hull, 0.08), at(apart, 0.2)), "hangar", 0.16)


@sound("champions/gemini_passive_undock", "land")
def part(r):
    # Under the cast's clamps the pressure builds, then the suit comes in two: the charge behind the seal, both halves thrown clear, the tether paying out taut.
    shove = mix(smack(r, 0.1, 320, 6000, 0.016), blast(r, 0.8, 120, 40, 0.16), jet(r, 0.6, 1700) * 0.9)
    reel = np.linspace(34, 11, n_of(0.42))
    line_out = chain(r, 0.42, [(0, 75), (0.42, 22)], 2300, 0.7, [(0, 0.5), (0.3, 1), (0.42, 0.6)]) * 0.5
    whirr = ease_out(motor(r, 0.42, reel, 4.0, 0.3), 0.3) * 0.3
    taut = mix(strike(r, "steel", 196, 0.7, 0.5, 0.35), strike(r, "steel", 294, 0.5, 0.5, 0.3) * 0.5) * 0.55
    return room(r, mix(suck(r, 0.13, 300, 2200) * 0.6, at(shove, 0.13), at(line_out, 0.18), at(whirr, 0.18), at(taut, 0.58)), "deck")


@sound("champions/gemini_passive_rejoin", "land")
def redock(r):
    # The halves meet hard: one great clank, the ring of clamps running shut, pressure back, both pilots in.
    clank = mix(smack(r, 0.09, 380, 6500, 0.014), strike(r, "iron", 138, 0.9, 0.85, 0.35), strike(r, "plate", 262, 0.6, 0.8, 0.35) * 0.6, blast(r, 0.7, 125, 42, 0.14))
    run = mix(*[at(latch(r, 400 + 45 * i, 0.16), 0.13 + 0.045 * i) * (0.65 - 0.06 * i) for i in range(5)])
    chord = mix(lance(r, NEAR, 0.7, 0.5), at(lance(r, FAR, 0.6, 0.5), 0.03) * 0.8) * 0.35
    return room(r, mix(clank, run, at(jet(r, 0.35, 2600) * 0.5, 0.16), at(chord, 0.02), at(duet(r) * 0.4, 0.42)), "deck")


@sound("champions/gemini_passive_copilot", "soft", 2)
def copilot(r):
    # The other pilot steps out and strikes: a short breath of light, their note, the cut.
    f = r.uniform(0.97, 1.03)
    return room(r, mix(call(r, FAR, 0.06) * 0.5, slice_(r, 0.13, 1500, 6200, NEAR * 2 * f), at(mix(smack(r, 0.05, 600, 6500, 0.008), thud(0.16, 190, 85, 0.04) * 0.7, lance(r, NEAR * f, 0.35, 0.35) * 0.45), 0.055)), "tight")


@sound("champions/gemini_passive", "soft")
def passive(r):
    return copilot(r)


@sound("champions/gemini_passive_handoff", "hit", 2)
def handoff(r):
    # Both weapons at once: a wide cut, the launcher under it, and the two notes struck together.
    both = mix(lance(r, NEAR, 0.6, 0.5), lance(r, FAR, 0.6, 0.5) * 0.8) * 0.45
    return room(r, mix(slice_(r, 0.2, 1000, 6400, NEAR * 3), pop(r, 1.3), at(both, 0.03), at(thud(0.35, 140, 48, 0.09), 0.03), at(whoosh(r, 0.3, 900, 320, 0.2, 0.9) * 0.7, 0.05)), "deck")


@sound("champions/gemini_passive_twin_shot", "soft", 2)
def twin_shot(r):
    # The far half's own launcher, smaller and farther off.
    return room(r, mix(pop(r, 0.75 * r.uniform(0.95, 1.05)), at(call(r, FAR * 2, 0.04) * 0.15, 0.03)), "tight")


@sound("champions/gemini_death", "soft")
def death(r):
    # Two voices on the radio: Near's note sinks into static, and Far calls once more with no answer.
    sink = tone(glide(0.6, NEAR, NEAR * 0.55, 0.8)) * line(0.6, (0, 0.6), (0.4, 0.35), (0.6, 0)) * 0.6
    static = bp(white(r, 0.95), 1100, 3900) * slow(r, 0.95, 26, 0.1, 1.0) * line(0.95, (0, 0.7), (0.5, 0.4), (0.95, 0)) * 0.55
    off = mix(strike(r, "steel", 900, 0.12, 0.8, 0.2) * 0.4, thud(0.2, 120, 55, 0.05) * 0.5)
    return room(r, mix(sink, static, at(call(r, FAR, 0.11) * 0.45, 0.62), at(off, 0.86)), "tight")


@sound("champions/gemini_fall", "land")
def fall(r):
    # The suit sags, sits down heavily, then rolls back onto the pack.
    sit = mix(thud(0.24, 125, 55, 0.06) * 0.7, cloth(r, 0.3, 1.2) * 0.8, strike(r, "plate", 340, 0.2, 0.4, 0.25) * 0.3)
    pack = mix(thud(0.5, 108, 40, 0.13) * 1.2, strike(r, "plate", 205, 0.5, 0.6, 0.4) * 0.8, smack(r, 0.07, 300, 4200, 0.012) * 0.7, cloth(r, 0.35, 1.3))
    loose = mix(strike(r, "steel", NEAR * 0.75, 0.4, 0.7, 0.3) * 0.5, at(strike(r, "steel", NEAR * 0.77, 0.3, 0.6, 0.25), 0.15) * 0.3, at(strike(r, "plate", 480, 0.2, 0.6, 0.3), 0.08) * 0.35)
    return room(r, mix(at(cloth(r, 0.35, 0.9) * 0.4, 0.3), at(sit, SEAT_DOWN), at(pack, PACK_DOWN), at(loose, PACK_DOWN + 0.07), at(gas(r, 0.6, 2300, 0.7, [(0, 0), (0.05, 1), (0.6, 0)]) * 0.3, PACK_DOWN + 0.05)), "deck")
