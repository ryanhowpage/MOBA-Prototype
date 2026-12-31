"""Lumen: a medical drone. Clean fans, a monitor's beep, a mist of nanites and a halo of surgical glass."""
from build import sound
from studio import *


def monitor(r, f=987.8, d=0.09, n=1, gap=0.13, step=1.0):
    """The bedside monitor: a round, polite beep. A drone may beep."""
    return mix(*[at((tone(np.full(n_of(d), f * step ** i)) + 0.18 * tone(np.full(n_of(d), f * step ** i * 3))) * line(d, (0, 0), (0.006, 1), (d * 0.6, 0.7), (d, 0)), gap * i) for i in range(n)]) * 0.5


def nanites(r, d, amp=None, rate=150, f=3400):
    """Thousands of tiny feet: a soft, glittering hiss."""
    x = scatter(r, d, rate, lambda q: tone(np.full(n_of(0.02), q.uniform(0.6, 1.7) * f)) * bell(0.02, 0.2, 1.0), [(0, 1), (d, 1)], 0.6)[:n_of(d)]
    return mix(x * 0.22, bp(white(r, d), 3500, 9000) * slow(r, d, 14, 0.2, 0.8) * 0.3) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def fans(r, d, f=170, amp=None):
    """Four ducted fans holding it up."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = sum(tone(f * k, shape="saw", ph=r.uniform(0, 6)) for k in (1.0, 1.013, 0.988, 1.5))
    return mix(lp(x, 900) * 0.25, sweep_filter(pink(r, d), f * 6, 0.8) * 0.8) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def halo(r, f, d=1.2, hard=0.25):
    """The ring: a wet finger on the rim of a glass, touched off by a soft tap."""
    t = tt(d)
    rim = (tone(np.full(n_of(d), f) * (1 + 0.003 * np.sin(2 * math.pi * 5 * t))) + 0.25 * tone(np.full(n_of(d), f * 2.32))) * bell(d, 0.3, 1.2) * slow(r, d, 8, 0.7, 1.0)
    return mix(strike(r, "glass", f, d, hard, 0.5, 0.004) * 0.6, rim * 0.5)


@sound("attacks/lumen", "attack", 3)
def attack(r):
    # The needle's little pulse: a tick, a puff and a dot of light.
    f = r.choice([1174.7, 1318.5, 1568.0])
    return room(r, mix(gas(r, 0.12, 3200, 0.8, [(0, 1), (0.12, 0)]) * 0.8, (tone(glide(0.12, f * 1.6, f * 0.8)) * decay(0.12, 0.035)) * 0.8, thump(0.1, 240, 120, 0.025) * 0.7, strike(r, "steel", 900, 0.1, 0.8, 0.08) * 0.35), "tight")


@sound("attacks/hit_lumen", "hit", 2)
def attack_hit(r):
    return room(r, mix(strike(r, "glass", 1175, 0.18, 0.6, 0.12) * 0.6, thump(0.12, 210, 90, 0.035), nanites(r, 0.15, [(0, 1), (0.15, 0)])), "tight")


@sound("champions/lumen_q")
def glint(r):
    # The ring flips up like a lens, the light focuses, and it fires through at 0.05 s.
    d = 0.5
    beam = mix(tone(glide(d, 2350, 587, 0.5)) * decay(d, 0.13, 0.002) * 0.7, tone(glide(d, 3520, 1175, 0.5)) * decay(d, 0.07, 0.002) * 0.3, bp(white(r, d), 2000, 9000) * decay(d, 0.06) * 0.8)
    return room(r, mix(strike(r, "steel", 780, 0.12, 0.8, 0.12) * 0.4, at(mix(beam, halo(r, 1174.7, 0.8, 0.7) * 0.7, thump(0.18, 230, 85, 0.045) * 0.9, whoosh(r, 0.35, 700, 3400, 0.2, 1.4, 0.3) * 0.6), 0.045)), "deck", 0.2)


@sound("champions/lumen_q_impact", "hit", 2)
def glint_hit(r):
    # A star of light bursts on them.
    return room(r, mix(smack(r, 0.05, 1500, 10000, 0.008), thump(0.16, 200, 80, 0.045), shards(r, 0.35, [(0, 90), (0.35, 10)], 2200, None, 0.7, "glass"), strike(r, "glass", 880, 0.4, 0.7, 0.3) * 0.5), "deck")


@sound("champions/lumen_bounce", "soft")
def glint_bounces(r):
    # The star rings off the wall and is away again.
    return room(r, mix(strike(r, "glass", 1318.5, 0.4, 0.8, 0.3) * 0.7, smack(r, 0.03, 2500, 11000, 0.005) * 0.6, tone(glide(0.3, 1760, 2637, 0.6)) * decay(0.3, 0.07, 0.003) * 0.4), "deck", 0.2)


@sound("champions/lumen_w")
def nanite_mend(r):
    # The beam takes hold and hums; a slow pulse says how the ally is doing.
    d = 2.0
    hum = mix(*[tone(np.full(n_of(d), f) * (1 + 0.002 * np.sin(2 * math.pi * 4 * tt(d)))) * g for f, g in ((293.7, 0.5), (440.0, 0.35), (880.0, 0.12))]) * line(d, (0, 0), (0.12, 1), (1.2, 0.7), (d, 0))
    return room(r, mix(fans(r, 0.4, glide(0.4, 190, 290)) * 0.5, tone(glide(0.25, 440, 1174.7, 0.5)) * decay(0.25, 0.09, 0.004) * 0.5, hum * 0.5, nanites(r, d, [(0, 0.2), (0.2, 0.9), (d, 0)]) * 1.0, at(monitor(r, 1108.7, 0.09, 2, 0.8, 1.189), 0.35) * 0.6), "deck", 0.2)


@sound("champions/lumen_snap")
def beam_cut(r):
    # The light is cut off short: a crackle, and the hum drops away.
    return room(r, mix(smack(r, 0.05, 1200, 9000, 0.008) * 0.8, tone(glide(0.28, 880, 180, 0.5)) * decay(0.28, 0.08) * 0.6, shards(r, 0.3, [(0, 70), (0.3, 6)], 2400, None, 0.6, "glass") * 0.6, nanites(r, 0.3, [(0, 1), (0.3, 0)]) * 0.6), "deck")


@sound("champions/lumen_e")
def halo_field(r):
    # The halo lifts off the drone, comes down over them and stops round the body at 0.4 s.
    down = tone(glide(0.42, 1318.5, 659.3)) * line(0.42, (0, 0), (0.1, 0.35), (0.4, 0.2), (0.42, 0))
    lock = mix(halo(r, 659.3, 1.1, 0.5), halo(r, 987.8, 1.0, 0.4) * 0.6, strike(r, "steel", 330, 0.3, 0.6, 0.3) * 0.35, thump(0.2, 170, 80, 0.05) * 0.5)
    return cut(room(r, mix(strike(r, "glass", 1318.5, 0.5, 0.4, 0.3) * 0.5, fans(r, 0.35, glide(0.35, 260, 170)) * 0.5, down, at(lock, 0.38), nanites(r, 0.6, [(0, 0), (0.35, 0.5), (0.6, 0)]) * 0.6), "cave", 0.18), 1.45, 0.5)


@sound("champions/lumen_r", "ult")
def mass_reboot(r):
    # Down for a blink, a relay throws at 0.5 s, and then a clock runs for as long as it covers them.
    off = mix(tone(glide(0.4, 587, 110)) * decay(0.4, 0.16) * 0.6, fans(r, 0.42, glide(0.42, 220, 60), [(0, 1), (0.42, 0)]) * 0.8)
    relay = mix(strike(r, "plate", 520, 0.15, 0.95, 0.25), thump(0.35, 160, 55, 0.1) * 1.3, smack(r, 0.04, 800, 7000, 0.006), halo(r, 587.3, 1.0, 0.6) * 0.6)
    ticks = mix(*[at(mix(strike(r, "glass", 1318.5 if i % 2 else 1046.5, 0.12, 0.7, 0.1), strike(r, "steel", 900, 0.06, 0.6, 0.06) * 0.5), 0.75 + 0.25 * i) * (0.35 + 0.05 * i) for i in range(9)])
    hold = swell(r, 2.4, (146.8, 220, 293.7), [(0, 0), (0.3, 0.8), (2.0, 1), (2.4, 0)], 1300)
    return cut(room(r, mix(off, at(mix(relay, hold * 0.8), 0.48), ticks), "cave", 0.2), 3.0, 0.3)


@sound("champions/lumen_collapse")
def collapse(r):
    # Someone goes down on standby: the power drains out and the monitor keeps a slow count.
    return room(r, mix(tone(glide(0.6, 523, 70, 0.6)) * decay(0.6, 0.2, 0.004) * 0.7, thump(0.3, 140, 50, 0.09), fans(r, 0.6, glide(0.6, 200, 40), [(0, 1), (0.6, 0)]) * 0.7, at(monitor(r, 740, 0.09, 2, 0.3), 0.3) * 0.7), "deck", 0.2)


@sound("champions/lumen_reboot", "ult")
def reboot(r):
    # Everything comes back up: fans, light, every monitor at once.
    d = 1.7
    lit = mix(fans(r, d, line(d, (0, 80), (0.4, 330), (0.9, 290), (d, 200)), [(0, 0), (0.2, 1), (0.9, 0.6), (d, 0)]) * 0.7, swell(r, d, (146.8, 293.7, 440, 554.4, 659.3), [(0, 0), (0.2, 1), (0.9, 0.7), (d, 0)], 2100) * 1.4,
              nanites(r, 1.4, [(0, 0), (0.3, 1), (1.4, 0)], 220) * 1.2, at(halo(r, 880, 1.2), 0.1) * 0.8)
    beeps = mix(*[at(monitor(r, f, 0.09), 0.1 + 0.08 * i) for i, f in enumerate((587.3, 880, 1108.7, 1318.5))])
    return cut(room(r, mix(thump(0.35, 150, 55, 0.1) * 1.2, smack(r, 0.04, 800, 7000, 0.006), lit, beeps * 0.9), "cave", 0.24), 2.2, 0.6)


@sound("champions/lumen_fall", "land")
def fall(r):
    # The lift fails: the fans spin down, it drops at 0.8 s, bounces, and the monitor goes flat.
    body = mix(strike(r, "plate", 330, 0.6, 0.85, 0.6), strike(r, "steel", 610, 0.4, 0.8, 0.25) * 0.5, thump(0.35, 150, 52, 0.09) * 1.3)
    flat = (tone(np.full(n_of(0.75), 987.8)) + 0.15 * tone(np.full(n_of(0.75), 2963))) * line(0.75, (0, 0), (0.02, 1), (0.5, 0.8), (0.75, 0)) * 0.2
    ring = scatter(r, 0.45, [(0, 12), (0.45, 38)], lambda q: strike(q, "glass", 700 * q.uniform(0.97, 1.03), 0.12, 0.6, 0.12), [(0, 1), (0.45, 0.1)], 0.3) * 0.5
    return room(r, mix(monitor(r, 987.8, 0.07, 3, 0.2, 0.97) * 0.6, fans(r, 0.9, glide(0.9, 230, 45), [(0, 1), (0.6, 0.6), (0.9, 0)]) * 0.9, at(body, 0.82) * 1.2, at(body, 1.12) * 0.35, at(ring, 0.95), at(flat, 0.85)), "deck", 0.2)


@sound("bodies/lumen_loop", "loop", 1, True)
def hover(r):
    d = 6.6
    return fans(r, d, np.full(n_of(d), 176.0) * slow(r, d, 0.6, 0.98, 1.03), [(0, 1), (d, 1)])
