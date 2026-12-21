"""Generate the 24 Reactor page Module trigger stings: audio/sfx/reactor/<id>.wav.

Run from anywhere:  python3 tools/sfx_gen/reactor.py <repo root> [id ...]

One short sting per Module (data/reactor_page.tres), played by Audio.play_reactor
when visuals/reactor_fx.gd draws its cue. Each class group shares a timbre so a
player learns the family by ear, and each Module gets its own gesture:
  Assassin  dry, high, fast (blade swish, tick)       Fighter  gritty metal (grind, clank)
  Mage      FM bells and zaps                         Marksman click-clack, small brass
  Tank      low thuds and hiss                        Engage   rising horns, whoosh
  Warden    hum and chime (shield tone)               Enchanter soft bright chords
Modules that fire often (belt feed, grinder, bodyguard...) are short and soft.
"""
import os
import sys
import numpy as np
from synth import *  # noqa: F401,F403

S = {}


def sfx(fn):
    S[fn.__name__] = fn
    return fn


def n_(d):
    return int(SR * d)


def tone(f, d, shape="sine", a=0.005, dec=0.12, amp=0.4):
    return osc(np.full(n_(d), float(f)), shape=shape) * perc(n_(d), a=a, decay=dec) * amp


def bell(f, d=0.5, idx=2.5, ratio=1.4, amp=0.35):
    n = n_(d)
    return fm(np.full(n, float(f)), ratio, idx * perc(n, decay=d * 0.3)) * perc(n, decay=d * 0.35) * amp


def swish(d, lo, hi, amp=0.5):
    n = n_(d)
    return bandpass(noise(d), lo, hi) * env(n, d * 0.35, d * 0.2, 0.0, d * 0.45) * amp


def click(amp=0.6, lo=2500, hi=9000):
    return bandpass(noise(0.03), lo, hi) * perc(n_(0.03), decay=0.006) * amp


def thud(f0=120, f1=45, d=0.3, amp=0.8):
    return osc(sweep(f0, f1, d)) * perc(n_(d), decay=d * 0.35) * amp


# ------------------------------------------------------------ Assassin

@sfx
def afterburner():
    # A jet whoosh cut off by a sharp blade ring.
    burn = lowpass(noise(0.3), 2500) * env(n_(0.3), 0.05, 0.1, 0.3, 0.1) * 0.5
    ring = bell(2400, 0.35, 1.5, 2.01, 0.25)
    return space(mix(burn, at(click(0.7), 0.2), at(ring, 0.2)), 0.18)


@sfx
def clean_exit():
    # A low "done" tick, then a soft rising heal shimmer.
    tick = tone(330, 0.12, "tri", dec=0.04, amp=0.5)
    rise = osc(sweep(600, 1400, 0.4), shape="tri") * env(n_(0.4), 0.08, 0.1, 0.4, 0.2) * 0.2
    return space(mix(tick, at(rise, 0.06), at(bell(1800, 0.4, 1.0, 2.0, 0.15), 0.25)), 0.25)


@sfx
def lone_signal():
    # A single lonely sonar ping.
    return space(mix(bell(1320, 0.45, 0.8, 1.0, 0.35), click(0.3)), 0.35, 1.3)


# ------------------------------------------------------------ Fighter

@sfx
def scavenger():
    # Scrap clanks dropping into a pile, a small power-up hum.
    c1 = bandpass(noise(0.08), 900, 4000) * perc(n_(0.08), decay=0.02) * 0.7
    c2 = bandpass(noise(0.08), 1200, 5000) * perc(n_(0.08), decay=0.02) * 0.5
    hum = osc(sweep(140, 220, 0.3), shape="saw") * env(n_(0.3), 0.05, 0.1, 0.5, 0.1) * 0.12
    return space(mix(c1, at(c2, 0.07), at(lp2(hum, 1200), 0.1)), 0.2)


@sfx
def grinder():
    # A short metal grind (soft: fires on every hit).
    d = 0.16
    g = bandpass(noise(d), 1500, 5000) * (0.6 + 0.4 * osc(np.full(n_(d), 55.0), shape="square")) * env(n_(d), 0.01, 0.05, 0.4, 0.06) * 0.4
    return space(g, 0.1)


@sfx
def field_welder():
    # A welding crackle over a warm heal swell.
    d = 0.5
    crackle = bandpass(noise(d), 3000, 9000) * (np.random.rand(n_(d)) > 0.93) * 0.8 * env(n_(d), 0.01, 0.2, 0.3, 0.2)
    swell = (osc(np.full(n_(d), 392.0), shape="tri") + 0.5 * osc(np.full(n_(d), 587.0))) * env(n_(d), 0.12, 0.1, 0.5, 0.2) * 0.18
    return space(mix(lowpass(crackle, 9000), swell), 0.25)


# ------------------------------------------------------------ Mage

@sfx
def overload():
    # Three rising zaps, then a crackling bell burst.
    def zap(f):
        return fm(sweep(f, f * 2.0, 0.07), 3.0, 4.0) * perc(n_(0.07), decay=0.03) * 0.35
    burst = mix(bell(990, 0.55, 4.0, 1.41, 0.4), bandpass(noise(0.2), 2000, 8000) * perc(n_(0.2), decay=0.06) * 0.4)
    return space(mix(zap(500), at(zap(700), 0.06), at(zap(950), 0.12), at(burst, 0.18)), 0.3)


@sfx
def long_fuse():
    # A fizzing fuse running out, a soft distant pop.
    d = 0.35
    fizz = highpass(noise(d), 4000) * env(n_(d), 0.02, 0.1, 0.5, 0.1) * 0.25
    pop = thud(300, 90, 0.2, 0.6)
    return space(mix(fizz, at(pop, 0.3)), 0.35, 1.4)


@sfx
def mana_furnace():
    # A furnace roar ignition with a bright mana bell on top.
    d = 0.6
    roar = lp2(noise(d), 900) * env(n_(d), 0.04, 0.2, 0.3, 0.25) * 0.7
    return space(mix(roar, at(thud(160, 60, 0.3, 0.6), 0.02), at(bell(1175, 0.5, 2.0, 1.5, 0.3), 0.05)), 0.3)


# ------------------------------------------------------------ Marksman

@sfx
def kite_jets():
    # A short jet puff (soft: fires on every attack).
    return space(mix(swish(0.18, 500, 3000, 0.45), click(0.2, 1500, 5000)), 0.1)


@sfx
def belt_feed():
    # A belt link clacking in (soft and short).
    return mix(click(0.5, 2000, 7000), at(click(0.35, 1200, 4000), 0.045), at(tone(1760, 0.05, "square", dec=0.015, amp=0.06), 0.045))


@sfx
def sweet_spot():
    # A clean high "ting", the round landing right on the mark.
    return space(mix(bell(2093, 0.35, 0.6, 1.0, 0.35), click(0.4, 3000, 9000)), 0.2)


# ------------------------------------------------------------ Tank

@sfx
def bulkhead_seal():
    # A heavy hatch slam, a pressure hiss, the wheel locking.
    slam = mix(thud(110, 40, 0.45, 0.9), bandpass(noise(0.1), 300, 2000) * perc(n_(0.1), decay=0.03) * 0.6)
    hiss = highpass(noise(0.35), 3000) * env(n_(0.35), 0.01, 0.1, 0.4, 0.2) * 0.2
    lock = mix(click(0.6, 1500, 6000), at(click(0.5, 1500, 6000), 0.06))
    return space(mix(slam, at(hiss, 0.08), at(lock, 0.3)), 0.3, 1.3)


@sfx
def salvage_armor():
    # Plates clamping on, two bolts driven.
    plate = mix(thud(200, 90, 0.2, 0.6), bandpass(noise(0.12), 800, 3500) * perc(n_(0.12), decay=0.04) * 0.5)
    bolt = osc(sweep(900, 1400, 0.06), shape="square") * perc(n_(0.06), decay=0.02) * 0.12
    return space(mix(plate, at(bolt, 0.14), at(bolt, 0.22)), 0.22)


@sfx
def decoy_beacon():
    # A beacon blip that warbles (soft).
    n = n_(0.25)
    warble = osc(400 + 60 * osc(np.full(n, 18.0)), shape="tri") * perc(n, decay=0.1) * 0.3
    return space(warble, 0.2)


# ------------------------------------------------------------ Engage

@sfx
def ablative_entry():
    # A shield slamming on mid-charge: whoosh into a metal shield tone.
    sh = mix(bell(587, 0.4, 1.5, 2.0, 0.3), bell(880, 0.35, 1.0, 1.5, 0.2))
    return space(mix(swish(0.18, 600, 4000, 0.4), at(thud(180, 80, 0.18, 0.5), 0.14), at(sh, 0.14)), 0.25)


@sfx
def closing_speed():
    # A rising engine rev (soft).
    d = 0.3
    rev = lp2(osc(sweep(90, 220, d), shape="saw"), 1500) * env(n_(d), 0.04, 0.1, 0.5, 0.1) * 0.22
    return space(mix(rev, swish(d, 1000, 5000, 0.15)), 0.12)


@sfx
def go_signal():
    # A flare launching, then a two-note horn call: "go".
    launch = mix(swish(0.25, 800, 6000, 0.4), osc(sweep(300, 1200, 0.25), shape="tri") * perc(n_(0.25), a=0.05, decay=0.12) * 0.15)

    def horn(f, d):
        n = n_(d)
        return lp2(osc(np.full(n, f), shape="saw") + osc(np.full(n, f * 1.005), shape="saw"), 1800) * env(n, 0.02, 0.1, 0.6, 0.12) * 0.16
    return space(mix(launch, at(horn(392, 0.16), 0.22), at(horn(587, 0.3), 0.36)), 0.32, 1.3)


# ------------------------------------------------------------ Warden

@sfx
def escort_link():
    # A tether hum connecting, a fifth apart (soft).
    d = 0.35
    hum = (osc(np.full(n_(d), 330.0)) + 0.7 * osc(np.full(n_(d), 495.0))) * env(n_(d), 0.06, 0.1, 0.4, 0.15) * 0.2
    return space(hum, 0.25)


@sfx
def bodyguard():
    # A dull shielded thump taken for an ally (soft and short).
    return space(mix(thud(160, 90, 0.14, 0.45), bell(660, 0.18, 0.6, 2.0, 0.12)), 0.12)


@sfx
def perimeter():
    # A tripwire alarm: two quick high chirps.
    return space(mix(tone(1568, 0.07, "square", dec=0.03, amp=0.1), at(tone(2093, 0.08, "square", dec=0.035, amp=0.1), 0.08)), 0.2)


# ------------------------------------------------------------ Enchanter

@sfx
def signal_boost():
    # A bright broadcast shimmer (soft).
    d = 0.35
    parts = [at(tone(f, 0.25, "tri", a=0.01, dec=0.1, amp=0.14), i * 0.04) for i, f in enumerate((784.0, 988.0, 1175.0))]
    return space(mix(*parts, swish(d, 5000, 10000, 0.06)), 0.3)


@sfx
def supply_line():
    # Coins passed hand to hand: two coin rings a third apart.
    def coin(f):
        return mix(bell(f, 0.3, 1.2, 2.76, 0.28), click(0.3, 4000, 10000))
    return space(mix(coin(1568), at(coin(1976), 0.09)), 0.22)


@sfx
def power_share():
    # A soft, low mana pulse (soft: an aura).
    d = 0.3
    pulse = (osc(np.full(n_(d), 262.0)) + 0.5 * osc(np.full(n_(d), 523.0), shape="tri")) * env(n_(d), 0.08, 0.1, 0.3, 0.12) * 0.18
    return space(pulse, 0.25)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx", "reactor")
    os.makedirs(out, exist_ok=True)
    np.random.seed(7)
    for name, fn in S.items():
        if only and name not in only:
            continue
        write(os.path.join(out, name + ".wav"), fn())
        print("wrote", name)


if __name__ == "__main__":
    main()
