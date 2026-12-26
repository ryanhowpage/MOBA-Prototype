"""Hush: a broken broadcast. Static, feedback that squeals and is cut, and a
flat line where the sound used to be."""
from build import sound
from studio import *


def static(r, d, tune=1900, amp=None, rough=1.0):
    """A radio between stations: hiss that crackles and drops out."""
    gate = (slow(r, d, 38, 0.0, 1.0) > 0.32) * 0.8 + 0.2
    x = bp(white(r, d), 700, 7000) * gate + sweep_filter(white(r, d), tune * slow(r, d, 14, 0.5, 1.7), 4.0) * 1.1
    pops = scatter(r, d, 45 * rough, lambda q: bp(white(q, 0.012), 900, 8000) * decay(0.012, 0.002, 0.0002) * 2.4, None, 0.6)[:n_of(d)]
    n = max(1, n_of(1 / 11000 * 2))
    x = np.repeat(x[::n], n)[:len(x)]  # a cheap receiver
    return (x * 0.7 + pops * 0.7) * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def feedback(r, d, f=1480, amp=None, bend=0.0):
    """Her signature: a microphone held too close."""
    t = tt(d)
    g = f * (1 + bend * t / d) * (1 + 0.004 * np.sin(2 * math.pi * 31 * t))
    x = tone(g) + 0.5 * tone(g * 1.5, ph=0.5) * slow(r, d, 20, 0.2, 1.0) + 0.3 * tone(g * 2.01)
    return drive(x * 0.6, 2.0) * 0.5 * (line(d, *amp) if amp else line(d, (0, 0), (d * 0.7, 1), (d, 0.9)))


def flat(r, d=0.5, f=740):
    """The line going flat."""
    return tone(np.full(n_of(d), float(f))) * line(d, (0, 1), (d * 0.6, 0.8), (d, 0)) * 0.3


def voice(r, d, f=140, amp=None):
    """Something talking under the noise, with no words in it."""
    buzz = tone(f * slow(r, d, 7, 0.8, 1.3), shape="saw")
    x = sum(sweep_filter(buzz, c * slow(r, d, 9, 0.7, 1.4), 5.0) for c in (520, 1150, 2300))
    return x * slow(r, d, 11, 0.0, 1.0) * 0.6 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def snip(r):
    """The sound being cut."""
    return mix(bp(white(r, 0.02), 1500, 10000) * decay(0.02, 0.003, 0.0002) * 2.2, thud(0.08, 220, 120, 0.018) * 0.8)


@sound("attacks/hush", "attack", 3)
def attack(r):
    f = r.uniform(0.95, 1.06)
    two = lambda: mix(whoosh(r, 0.08, 900, 3800, 0.6, 1.8, 0.2) * 0.8, at(mix(strike(r, "steel", 1250 * f, 0.12, 0.95, 0.08), thud(0.1, 200, 95, 0.025), smack(r, 0.03, 900, 7000, 0.006)), 0.02))
    return room(r, mix(two(), at(two(), 0.055) * 0.7, at(static(r, 0.16, 2400, [(0, 1), (0.16, 0)]), 0.02) * 0.6), "tight")


@sound("champions/hush_q")
def feedback_spike(r):
    # The earcup clamped, the blade jabs, and the squeal leaves along it.
    d = 0.5
    return room(r, mix(snip(r), feedback(r, d, 1480, [(0, 0), (0.02, 1), (0.16, 0.7), (d, 0)], 0.6) * 1.2, static(r, d, 2600, [(0, 1), (0.15, 0.7), (d, 0)]), thud(0.22, 185, 70, 0.05), whoosh(r, 0.3, 600, 3200, 0.2, 1.6, 0.2) * 0.6), "deck")


@sound("champions/hush_q_impact", "hit", 2)
def feedback_hit(r):
    return room(r, mix(thud(0.25, 180, 60, 0.06), smack(r, 0.05, 600, 7000, 0.01), static(r, 0.3, 3000, [(0, 1), (0.3, 0)], 2.0), feedback(r, 0.14, 1975, [(0, 1), (0.13, 0.8), (0.14, 0)], -0.3) * 0.7, at(snip(r), 0.15) * 0.5), "tight")


@sound("champions/hush_w")
def dead_air(r):
    # Both earcups snap open and every level climbs for a quarter of a second.
    d = 0.26
    return room(r, mix(strike(r, "plate", 900, 0.08, 0.9, 0.12) * 0.6, at(strike(r, "plate", 1050, 0.08, 0.9, 0.12), 0.03) * 0.5, static(r, d, line(d, (0, 900), (d, 4200)), [(0, 0.3), (0.24, 1), (d, 0)], 2.0) * 1.1, feedback(r, d, 740, [(0, 0), (0.25, 1), (d, 0)], 1.0) * 0.9, voice(r, d, 165, [(0, 0.4), (d, 1)]) * 0.7), "tight", 0.08)


@sound("champions/hush_w_land", "land")
def dead_air_land(r):
    # One peak on every channel, and the sound is cut. What is left is a flat line.
    d = 0.13
    peak = mix(static(r, d, 3000, [(0, 1), (0.12, 1), (d, 0)], 3.0) * 1.3, feedback(r, d, 1480, [(0, 1), (0.12, 1), (d, 0)]) * 0.8, burst(r, 0.24, 160, 55, 0.07) * 1.1)
    return mix(peak, at(snip(r), 0.13), at(lp(thud(0.5, 95, 45, 0.14), 400), 0.13) * 0.6, at(flat(r, 0.75), 0.17) * 1.0)


@sound("champions/hush_e")
def signal_jump(r):
    # The picture tears sideways and she is on the next channel.
    tune = mix(sweep_filter(white(r, 0.22), line(0.22, (0, 600), (0.09, 5200), (0.13, 900), (0.22, 3400)), 5.0) * 1.5, tone(line(0.22, (0, 420), (0.09, 2600), (0.13, 500), (0.22, 1700))) * 0.35)
    return room(r, mix(snip(r), tune * line(0.22, (0, 1), (0.18, 0.9), (0.22, 0)), static(r, 0.45, 2300, [(0, 1), (0.2, 0.6), (0.45, 0)]) * 0.8, at(mix(thud(0.18, 170, 75, 0.045), voice(r, 0.35, 180) * 0.8), 0.16)), "deck")


@sound("champions/hush_e_hit", "hit")
def signal_jump_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 8000, 0.009) * 1.1, strike(r, "steel", 1400, 0.2, 0.95, 0.12) * 0.6, thud(0.2, 185, 70, 0.045), arc(r, 0.2, 0.8) * 0.8, static(r, 0.18, 3400, [(0, 1), (0.18, 0)], 2.0) * 0.6), "tight")


@sound("champions/hush_r", "ult")
def dropout(r):
    # A flying dive: the signal shrieks up and is gone when she lands.
    d = 0.75
    return room(r, mix(snip(r), burst(r, 0.5, 150, 50, 0.11) * 0.9, feedback(r, 0.3, 880, [(0, 0.4), (0.26, 1), (0.3, 0)], 1.2) * 1.0, static(r, d, line(d, (0, 1200), (0.25, 4000), (d, 900)), [(0, 0.8), (0.2, 1), (d, 0)], 2.0) * 1.2, whoosh(r, 0.45, 350, 2600, 0.35, 1.1, 0.5) * 0.9, voice(r, d, 110) * 1.0), "deck")


@sound("champions/hush_r_land", "ult_land")
def dropout_land(r):
    # Walls of static shut to a dot, the way an old screen goes off.
    shut = mix(static(r, 0.45, line(0.45, (0, 4200), (0.45, 500)), [(0, 1), (0.35, 0.7), (0.45, 0)], 3.0) * 1.2, tone(glide(0.45, 3100, 90, 0.6)) * line(0.45, (0, 0.5), (0.4, 0.4), (0.45, 0)) * 0.7)
    return room(r, mix(burst(r, 0.9, 140, 36, 0.22) * 1.2, smack(r, 0.08, 400, 8000, 0.016), shut, at(snip(r), 0.45), at(flat(r, 0.9, 370), 0.5) * 1.0), "deck")


@sound("champions/hush_passive", "soft")
def dead_signal(r):
    # Nobody answers: one spike and a flat line.
    return room(r, mix(tone(np.full(n_of(0.05), 1480.0)) * decay(0.05, 0.02) * 0.5, static(r, 0.12, 2800, [(0, 1), (0.12, 0)]) * 0.5, at(flat(r, 0.42, 740), 0.07) * 1.2), "tight", 0.1)


@sound("bodies/hush_loop", "loop", 1, True)
def chatter(r):
    # The headset, always on: low static and somebody whispering in it.
    d = 6.6
    return mix(static(r, d, 1700, [(0, 1), (d, 1)], 0.25) * slow(r, d, 1.2, 0.25, 0.8) * 0.5, voice(r, d, 120, [(0, 1), (d, 1)]) * slow(r, d, 0.7, 0.1, 1.0) * 0.5, tone(np.full(n_of(d), 120.0), shape="saw") * 0.03)


@sound("champions/hush_fall", "land")
def fall(r):
    # The earcups pop off, she drops at 0.55 s, the blades land, and the static stutters out.
    d = 1.4
    stut = static(r, d, 2100, [(0, 0.7), (1.2, 0.8), (d, 0.6)], 1.5) * (np.sin(2 * math.pi * np.cumsum(line(d, (0, 4), (d, 24))) / SR) > -0.1)
    blade = lambda f: mix(strike(r, "steel", f, 0.3, 0.95, 0.14), strike(r, "plate", f * 0.4, 0.12, 0.8, 0.2) * 0.5)
    return room(r, mix(stut * 0.55, at(strike(r, "plate", 950, 0.12, 0.8, 0.2), 0.3) * 0.5, at(strike(r, "plate", 820, 0.12, 0.8, 0.2), 0.42) * 0.4, at(mix(thud(0.3, 130, 56, 0.08), cloth(r, 0.3, 0.8)), 0.55), at(blade(1300), 0.78) * 0.6, at(blade(1130), 0.9) * 0.5, at(snip(r), d), at(flat(r, 0.7, 370), d + 0.05) * 0.8), "deck", 0.2)
