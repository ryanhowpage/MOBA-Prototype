"""Before The Bell (Tachyon): the starting gun fires after she has gone, and
the tape snaps before that. Every spell ends with the crack it should have
started with. First a school track, then a stadium, then a clean streak of
light."""
from build import sound
from kits.skins._loud import *
from studio import *

own = staged("tachyon_before_the_bell")
# The clock over her when she dies (dies() in her effects moves its hands with it).
TICKS = (0.1, 0.26, 0.46, 0.74, 1.08, 1.49)


def spikes(r, times, a=1.0):
    """Running spikes on a track."""
    return mix(*[at(mix(bp(white(r, 0.05), 1100, 6000) * decay(0.05, 0.007, 0.001) * 1.5, thump(0.09, 220, 110, 0.02) * 0.45) * r.uniform(0.8, 1.0), t) for t in times]) * a


def streak(r, f, d=0.4, up=True):
    """What passes instead of her: air, then a tone in it, then a chord."""
    x = whoosh(r, d, 400, 3000 + 700 * f, 0.4, 1.5, 0.4)
    if f > 1:
        a, b = (520, 1560) if up else (1560, 520)
        for k in (1.0, 1.26, 1.5)[:1 if f == 2 else 3]:
            x = x + tone(glide(d, a * k, b * k)) * bell(d, 0.4, 1.5) * (0.35 if f == 2 else 0.24)
    return x


def stands(r, f, d, amp=None):
    """The people who came to watch, once there are any."""
    return np.zeros(n_of(d)) if f == 1 else crowd(r, d, amp, 0.6) * (0.4 if f == 2 else 0.5)


def backward(x):
    return x[::-1].copy()


@own("attack", "attack", 3)
def attack(r, f):
    # The tape goes first, the shot after.
    v = r.uniform(0.94, 1.08)
    return room(r, mix(tape(r, 0.12, v) * 0.6, at(gun(r, 0.8 + 0.1 * f), 0.03), at(streak(r, f, 0.2), 0.03) * 0.5), "deck", 0.12 + 0.03 * f)


@own("passive_prefire", "soft")
def already(r, f):
    # They were already hit: the crack runs backward into them.
    c = backward(gun(r, 0.7)[:n_of(0.14)]) * line(0.14, (0, 0.2), (0.14, 1))
    x = mix(c * 0.7, at(tape(r, 0.25), 0.14), at(tick(r, 2600), 0.14) * 0.8)
    return room(r, x if f == 1 else mix(x, at(streak(r, f, 0.3), 0.08) * 0.5), "deck")


@own("q")
def on_your_marks(r, f):
    # Two ticks of the watch, and three rounds are already running laps.
    laps = mix(*[at(streak(r, f, 0.24, i % 2 == 0), 0.1 + 0.12 * i) * 0.7 for i in range(3)])
    return room(r, mix(tick(r, 2300), at(tick(r, 1900), 0.09), strike(r, "steel", 1100, 0.15, 0.9, 0.1) * 0.6, at(spikes(r, tight_roll(0.0, 0.32, 0.06, 0.03)), 0.12) * 0.7, laps, at(tape(r, 0.22), 0.45) * 0.8), "deck", 0.18)


@own("w")
def starting_gun(r, f):
    # Fired straight up. The clock runs for the rest of the second.
    clock = mix(*[at(tick(r, 2300 if i % 2 == 0 else 1830), t) for i, t in enumerate(tight_roll(0.2, 0.96, 0.17, 0.07))])
    return room(r, mix(gun(r, 1.0 + 0.15 * f), clock * 0.75, at(stands(r, f, 0.8, [(0, 0), (0.7, 1), (0.8, 0)]), 0.18)), "hangar", 0.14)


@own("w_land", "land")
def finish_line(r, f):
    # The echo of the shot arrives, and the tape goes across them.
    x = mix(gun(r, 1.7) * 1.1, tape(r, 0.45, 0.8), thump(0.4, 150, 46, 0.1) * 1.1, burst(r, 0.4, 140, 50, 0.08) * 0.6, at(streak(r, f, 0.35), 0.02) * 0.6)
    return room(r, mix(x, at(stands(r, f, 0.9), 0.05)), "deck" if f < 3 else "hangar")


@own("e")
def photo_finish(r, f):
    # Gone; then her footsteps; then the gun.
    d = 0.3
    return room(r, mix(streak(r, f, d) * 1.1, spikes(r, tight_roll(0.02, 0.27, 0.05, 0.028)), at(tape(r, 0.25), 0.2) * 0.8, at(gun(r, 0.9), 0.33) * 0.8), "deck", 0.2)


@own("r", "ult")
def run_it_again(r, f):
    # The race runs backward faster and faster, stops on a dead tick, and then it is run again.
    d = 0.7
    back = backward(mix(spikes(r, tight_roll(0.0, d - 0.05, 0.035, 0.12)), streak(r, f, d) * 0.9, gun(r, 1.2)[:n_of(d)] * 0.7)[:n_of(d)])
    clock = mix(*[at(tick(r, 1700 + 90 * i), t) for i, t in enumerate(tight_roll(0.0, d - 0.03, 0.13, 0.035))])
    x = mix(back, clock * 0.7, at(mix(gun(r, 1.5), tape(r, 0.4) * 0.9), d + 0.06), at(streak(r, f, 0.6), d + 0.08), at(spikes(r, tight_roll(0.0, 0.7, 0.05, 0.09)), d + 0.12) * 0.6)
    if f > 1:
        x = mix(x, at(stands(r, f, 1.6, [(0, 0), (0.12, 1), (0.7, 0.8), (1.6, 0)]), d + 0.06) * 1.3)
    if f > 2:
        x = mix(x, *[at(ease_out(tone(np.full(n_of(1.1), n)) * decay(1.1, 0.4, 0.004) + strike(r, "glass", n, 1.1, 0.7, 0.4, 0.002) * 0.6, 0.4) * 0.35, d + 0.08 + 0.05 * i) for i, n in enumerate((523.3, 659.3, 784.0, 1046.5))])
    return cut(room(r, x, "hangar", 0.18), 2.6, 0.6)


@own("death", DYING)
def clock_stops(r, f):
    # Through the tape at once. The clock ticks slower and slower while she slides, and stops when her fist comes down at 1.49 s.
    clock = mix(*[at(tick(r, 2150 - 110 * i) * (1.0 + 0.12 * i), t) for i, t in enumerate(TICKS)])
    x = mix(tape(r, 0.45, 0.9), clock, at(strike(r, "bell", 1318.5, 0.7, 0.6, 0.2, 0.003), TICKS[-1]) * 0.35, at(streak(r, f, 0.45, False), 0.02) * 0.5)
    return cut(room(r, mix(x, at(stands(r, f, 1.9, [(0, 0), (0.15, 1), (0.7, 0.6), (1.3, 0.2), (1.9, 0)]), 0.05)), "deck" if f == 1 else "hangar", 0.18), 2.3, 0.4)


@own("fall", "land", 1, (1,))
def on_her_knees(r, f):
    # A slide on her knees till 0.82 s, flat on her back by 1.2 s, then one fist on the track.
    slide = mix(bp(pink(r, 0.7), 450, 3800) * line(0.7, (0, 0.2), (0.12, 1), (0.7, 0)) * 1.0, thump(0.2, 160, 62, 0.05), spikes(r, (0.05, 0.13)) * 0.7)
    back = mix(thump(0.35, 130, 48, 0.09) * 1.4, strike(r, "plate", 210, 0.3, 0.7, 0.3) * 0.6, cloth(r, 0.25, 0.8) * 0.7)
    fist = mix(thump(0.2, 170, 64, 0.05), strike(r, "stone", 300, 0.12, 0.7, 1.4) * 0.7)
    return room(r, mix(at(slide, 0.14) * 0.8, at(back, 1.16) * 1.3, at(fist, 1.48) * 0.8), "deck", 0.18)


@sound("skin_cues/tachyon_before_the_bell_kill", "soft")
def new_record(r):
    # The tape, then the click of the watch.
    return room(r, mix(tape(r, 0.3), at(tick(r, 2300) * 1.2, 0.12), at(ring_bell(r, 1318.5, 0.6, 0.6), 0.13) * 0.4), "deck", 0.2)
