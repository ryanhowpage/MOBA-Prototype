"""Voices each Voyager ability to match its look (the Lit Hull VFX pass).

Every ability has a recipe in visuals/fx_catalog.gd:
[color, accent, motif, ground, form, shape]. champions.py builds the
ability's own sound (its kind, the Voyager's timbre and motif); this module
adds a layer read straight off that recipe, so what you hear lines up with
what you see:

  form   the cast flash (burst, nova, ring...) -> the cast transient
  shape  the projectile head (knife, orb, lance...) -> the flight sound
  ground the pattern inside the zone (hex, cracks, rings...) -> the landing tail
  color  the effect's hue -> the pitch of the tonal parts (each hue its own
         note), and its lightness -> how bright they are; the accent color
         adds a second, lighter partial

Two abilities with the same kind and Voyager now differ by everything the
VFX pass made different about them. tools/sfx_gen/distinct.py measures it.
"""
import colorsys
import os
import re
import numpy as np
from synth import SR, at, bandpass, crush, drive, env, fm, highpass, lp2, mix, noise, osc, perc, sweep, phase

RECIPE_RE = re.compile(r'"([^"]+)":\s*\["(\w+)",\s*"(\w+)",\s*"(\w*)",\s*"(\w*)",\s*"(\w*)",\s*"(\w*)"\]')

# Hue -> note. A pentatonic ladder over two octaves so neighbouring hues land
# on different notes that still sit well together in a fight.
_PENTA = [0, 2, 4, 7, 9]
_LADDER = [220.0 * 2 ** ((12 * o + s) / 12) for o in range(3) for s in _PENTA]


def load_recipes(root):
    src = open(os.path.join(root, "visuals", "fx_catalog.gd"), encoding="utf-8").read()
    out = {}
    for key, c, a, motif, ground, form, shape in RECIPE_RE.findall(src):
        out[key] = dict(color=c, accent=a, motif=motif, ground=ground, form=form, shape=shape)
    return out


def _hsv(hexcol):
    r, g, b = (int(hexcol[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return colorsys.rgb_to_hsv(r, g, b)


def _note(hexcol, salt=0):
    h, s, v = _hsv(hexcol)
    step = int(round(h * (len(_LADDER) - 1)))
    if s < 0.18:  # whites and greys: a high airy note instead of a hue note
        step = len(_LADDER) - 2 - int(v * 2)
    return _LADDER[(step + salt) % len(_LADDER)]


def _tone(f, d, bright):
    """A bell-ish partial: brighter colors ring with more FM sparkle."""
    n = int(SR * d)
    return fm(np.full(n, f), 2.0 + bright, 0.6 + 2.4 * bright, d) * perc(n, decay=d * 0.4)


def _whoosh(d, lo, hi, g=1.0):
    n = int(SR * d)
    shape = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return lp2(noise(d), lo + (hi - lo) * shape) * shape * g


# ------------------------------------------------------------------ forms
# The cast flash. Each returns ~0.15-0.5 s.

def f_burst(f, b):  # a hard crack fanning out, its band set by the effect's hue
    n = int(SR * 0.22)
    crack = bandpass(noise(0.22), f * 3, f * 3 * (2.5 + 2 * b)) * perc(n, decay=0.03 + 0.03 * b)
    return mix(crack * 0.9, _tone(f * 2, 0.22, b) * 0.45)


def f_nova(f, b):  # an expanding ring: a swell that opens out and falls
    d = 0.45
    n = int(SR * d)
    swell = lp2(noise(d), sweep(400, 7000 * (0.6 + b * 0.4), d)) * env(n, 0.03, 0.15, 0.4, 0.25)
    return mix(swell * 0.7, fm(sweep(f, f * 0.5, d), 1.5, 1.5) * env(n, 0.01, 0.2, 0.3, 0.2) * 0.35)


def f_ring(f, b):  # a single struck ring
    d = 0.5
    n = int(SR * d)
    return mix(fm(np.full(n, f * 2), 1.41, 2.0 * b + 0.5) * perc(n, decay=0.18) * 0.5,
               fm(np.full(n, f * 3.01), 1.0, 0.5) * perc(n, decay=0.1) * 0.2)


def f_crown(f, b):  # a stacked shimmer chord rising like points of a crown
    d = 0.5
    parts = [at(_tone(f * r, d - 0.04 * k, b) * (0.32 - 0.04 * k), 0.035 * k) for k, r in enumerate((2, 2.5, 3, 4))]
    return mix(*parts)


def f_pillar(f, b):  # a column roaring upward
    d = 0.55
    n = int(SR * d)
    roar = lp2(noise(d), sweep(250, 5000, d)) * env(n, 0.08, 0.2, 0.6, 0.15)
    rise = osc(sweep(f * 0.5, f * 2, d), shape="saw") * env(n, 0.05, 0.3, 0.4, 0.15)
    return mix(roar * 0.6, lp2(rise, 2500 + 3000 * b) * 0.22)


def f_spiral(f, b):  # a swirl that pans round twice (phaser-like sweep)
    d = 0.45
    n = int(SR * d)
    lfo = 0.5 + 0.5 * np.sin(phase(np.full(n, 2.0 / d * 2)))
    swirl = lp2(noise(d), 600 + 4500 * lfo) * np.sin(np.linspace(0, np.pi, n)) ** 0.8
    tone = osc(f * (1 + 0.04 * np.sin(phase(np.full(n, 9.0)))), shape="tri") * env(n, 0.03, 0.2, 0.3, 0.15)
    return mix(swirl * 0.6, tone * 0.25)


def f_implode(f, b):  # reversed: sucked in, then a dull snap
    d = 0.32
    n = int(SR * d)
    suck = lp2(noise(d), sweep(300, 6000, d)) * np.linspace(0, 1, n) ** 3
    bend = osc(sweep(f * 2, f * 0.5, d), shape="sine") * np.linspace(0, 1, n) ** 2
    snap = drive(osc(sweep(180, 60, 0.12), shape="sine"), 2.5) * perc(int(SR * 0.12), decay=0.04)
    return mix(suck * 0.7, bend * 0.3, at(snap * 0.6, d))


def f_wings(f, b):  # two quick sweeps, left then right, like wings beating
    w1 = _whoosh(0.16, 500, 5000 + 2000 * b)
    w2 = _whoosh(0.18, 400, 4000 + 2000 * b)
    return mix(w1 * 0.7, at(w2 * 0.6, 0.11), at(_tone(f * 2, 0.25, b) * 0.2, 0.05))


def f_sigil(f, b):  # a rune etched: a stroke scratch then a chord settling
    d = 0.4
    scratch = bandpass(noise(0.14), 2000, 8000) * env(int(SR * 0.14), 0.01, 0.1, 0.0, 0.03)
    chord = sum(fm(np.full(int(SR * d), f * r), 1.0, 0.8, d) for r in (1, 1.5, 2)) * env(int(SR * d), 0.05, 0.2, 0.3, 0.15)
    return mix(scratch * 0.6, at(chord * 0.15, 0.08))


FORMS = dict(burst=f_burst, nova=f_nova, ring=f_ring, crown=f_crown, pillar=f_pillar,
             spiral=f_spiral, implode=f_implode, wings=f_wings, sigil=f_sigil)


# ------------------------------------------------------------------ shapes
# The projectile head in flight.

def s_knife(f, b):  # a thin high slice
    return bandpass(noise(0.18), 4500, 12000) * env(int(SR * 0.18), 0.005, 0.1, 0.0, 0.05) * 0.8


def s_spear(f, b):  # a piercing pitched zip
    d = 0.24
    return osc(sweep(f * 4, f * 1.5, d), shape="saw") * perc(int(SR * d), decay=0.08) * 0.25 + _whoosh(d, 800, 6000) * 0.4


def s_lance(f, b):  # a long held beam tone that drops off
    d = 0.4
    n = int(SR * d)
    return lp2(osc(f * 2, d, "saw") + osc(f * 2.01, d, "saw"), 3000 + 2000 * b) * env(n, 0.01, 0.2, 0.5, 0.12) * 0.22


def s_bolt(f, b):  # an electric crack
    d = 0.16
    x = crush(highpass(noise(d), 1500), 5, 2) * perc(int(SR * d), decay=0.035)
    return x * 0.7 + osc(sweep(f * 6, f * 2, d), shape="square", pw=0.3) * perc(int(SR * d), decay=0.03) * 0.15


def s_orb(f, b):  # a round wobbling sine
    d = 0.35
    n = int(SR * d)
    wob = 1 + 0.08 * np.sin(phase(np.full(n, 14.0)))
    return osc(f * wob, shape="sine") * env(n, 0.02, 0.15, 0.4, 0.12) * 0.4


def s_wave(f, b):  # a wide wash
    return _whoosh(0.4, 200, 2500) * 0.8


def s_claw(f, b):  # three quick scrapes
    one = lambda: bandpass(noise(0.07), 1800, 7000) * perc(int(SR * 0.07), decay=0.02)
    return mix(one() * 0.6, at(one() * 0.5, 0.05), at(one() * 0.45, 0.1))


def s_swarm(f, b):  # many tiny buzzes
    d = 0.35
    n = int(SR * d)
    buzz = sum(osc(f * r * (1 + 0.03 * np.sin(phase(np.full(n, 30 + 7 * k)))), shape="square", pw=0.2)
               for k, r in enumerate((2, 2.13, 2.27)))
    return lp2(buzz, 3500) * np.sin(np.linspace(0, np.pi, n)) * 0.12


def s_disc(f, b):  # a whirring spinning disc
    d = 0.35
    n = int(SR * d)
    am = 0.5 + 0.5 * np.sin(phase(np.full(n, 40.0)))
    return bandpass(noise(d), 1200, 6000) * am * np.sin(np.linspace(0, np.pi, n)) * 0.6


def s_star(f, b):  # glittering sparkle pings
    rng = np.random.default_rng(int(f))
    return mix(*[at(_tone(f * rng.choice((3, 4, 5, 6)), 0.08, b) * 0.25, k * 0.03) for k in range(6)])


def s_front(f, b):  # a wall rolling forward
    d = 0.45
    n = int(SR * d)
    return lp2(noise(d), 900) * env(n, 0.1, 0.2, 0.6, 0.15) * 0.8


def s_singularity(f, b):  # a deep warped pull
    d = 0.45
    n = int(SR * d)
    return fm(sweep(f * 0.5, f * 0.25, d), 0.71, 3.0) * env(n, 0.03, 0.2, 0.5, 0.15) * 0.35


SHAPES = dict(knife=s_knife, spear=s_spear, lance=s_lance, bolt=s_bolt, orb=s_orb, wave=s_wave, claw=s_claw,
              swarm=s_swarm, disc=s_disc, star=s_star, front=s_front, singularity=s_singularity)


# ------------------------------------------------------------------ grounds
# The zone's pattern settling on the floor.

def _ticks(times, f, d=0.03, g=0.3):
    return mix(*[at(osc(f, d, "sine") * perc(int(SR * d), decay=d * 0.3) * g, t) for t in times])


def g_rings(f, b):  # ripples: three pings spreading out, each lower
    return mix(*[at(_tone(f * (2 - 0.25 * k), 0.3, b) * (0.3 - 0.07 * k), 0.09 * k) for k in range(3)])


def g_hex(f, b):  # six crisp plate clicks
    return _ticks([0.035 * k for k in range(6)], f * 4, 0.025, 0.28)


def g_cracks(f, b):  # stone splitting
    d = 0.3
    x = crush(lp2(noise(d), 3500), 5, 4) * perc(int(SR * d), decay=0.06)
    return x * 0.7


def g_chevrons(f, b):  # an arrow-head stutter pushing forward
    return mix(*[at(_whoosh(0.07, 800, 4000) * 0.5, 0.05 * k) for k in range(3)])


def g_spokes(f, b):  # radial clicks rising
    return mix(*[at(osc(f * (2 + 0.25 * k), 0.03, "square", 0.3) * perc(int(SR * 0.03), decay=0.01) * 0.15, 0.03 * k) for k in range(8)])


def g_sigil(f, b):  # a held glyph hum
    d = 0.45
    n = int(SR * d)
    return (osc(f, d, "sine") + 0.5 * osc(f * 1.5, d, "sine")) * env(n, 0.05, 0.2, 0.5, 0.15) * 0.22


def g_reticle(f, b):  # a target-lock double beep
    return _ticks([0.0, 0.09], f * 4, 0.05, 0.3)


def g_spiral(f, b):  # a coil winding inward
    d = 0.35
    return osc(sweep(f * 3, f, d), shape="tri") * env(int(SR * d), 0.02, 0.2, 0.3, 0.1) * 0.22


def g_vortex(f, b):  # air twisting round
    d = 0.45
    n = int(SR * d)
    lfo = 0.5 + 0.5 * np.sin(phase(np.full(n, 7.0)))
    return lp2(noise(d), 300 + 2500 * lfo) * np.sin(np.linspace(0, np.pi, n)) * 0.6


def g_dots(f, b):  # little popping beads
    return _ticks([0.0, 0.05, 0.09, 0.12, 0.14], f * 3, 0.02, 0.25)


def g_waves(f, b):  # a soft lapping swell
    d = 0.45
    n = int(SR * d)
    return lp2(noise(d), 1200) * (0.5 + 0.5 * np.sin(phase(np.full(n, 4.0)))) * env(n, 0.08, 0.2, 0.5, 0.15) * 0.6


def g_grid(f, b):  # a digital scan of square blips
    return mix(*[at(osc(f * 2 * (1 + (k % 2) * 0.5), 0.025, "square", 0.5) * 0.1, 0.04 * k) for k in range(5)])


def g_petals(f, b):  # petals unfolding: soft rising pair
    return mix(at(_tone(f * 2, 0.3, b) * 0.25, 0.0), at(_tone(f * 2.5, 0.3, b) * 0.22, 0.08), at(_tone(f * 3, 0.3, b) * 0.2, 0.16))


GROUNDS = dict(rings=g_rings, hex=g_hex, cracks=g_cracks, chevrons=g_chevrons, spokes=g_spokes, sigil=g_sigil,
               reticle=g_reticle, spiral=g_spiral, vortex=g_vortex, dots=g_dots, waves=g_waves, grid=g_grid,
               petals=g_petals)


## Per-ability nudges (found with tools/sfx_gen/distinct.py): an ability
## whose sound came out too close to another one's moves its notes up the
## ladder by 3 steps per nudge and gets one extra touch (see layer()). Two abilities
## that share a hue (Beepis and Hush are both cyan) are kept apart this way.
SALT = {'accretor:R': 1, 'accretor:W': 2, 'astronaut:W': 1, 'ballast:R': 1, 'ballast:W': 1, 'beepis:Q': 4, 'beepis:W': 1, 'bivouac:Q': 2, 'breach:Q': 2, 'cadence:W': 3, 'chorus:E': 3, 'cinder:R': 1, 'comet:W': 2, 'cordon:Q': 3, 'corona:W': 1, 'epoch:E': 1, 'glass:Q': 2, 'goobler:R': 1, 'goobler:W': 1, 'hush:Q': 3, 'ion:Q': 3, 'keel:E': 1, 'keel:Q': 1, 'lodestar:E': 2, 'lumen:E': 1, 'lumen:Q': 3, 'parsec:Q': 2, 'payload:E': 1, 'photon:Q': 2, 'regolith:Q': 1, 'rivet:R': 1, 'rivet:W': 1, 'sable:W': 2, 'spall:E': 1, 'spall:Q': 2, 'spall:R': 1, 'vigil:E': 2}


def layer(recipe, core_len, ult=False, salt=0):
    """The VFX-matched layer for one ability, to be mixed over its own sound.

    Returns (layer, level): the layer starts at 0 s and is sized to sit under
    the ability's own sound (core_len samples)."""
    f = _note(recipe["color"], salt=3 * salt)
    fa = _note(recipe["accent"], salt=2 + 3 * salt)
    salt = salt % 5
    _, sat, val = _hsv(recipe["accent"])
    b = float(np.clip(0.3 + 0.7 * val - 0.3 * sat, 0.0, 1.0))
    parts = []
    form = FORMS.get(recipe["form"])
    if form:
        parts.append(form(f, b))
    shape = SHAPES.get(recipe["shape"])
    if shape:
        parts.append(at(shape(f, b), 0.03))
    ground = GROUNDS.get(recipe["ground"])
    if ground:
        land = min(max(core_len / SR * 0.45, 0.18), 0.9)
        parts.append(at(ground(f, b), land))
    # The accent partial: a short high note in the effect's second color.
    parts.append(at(_tone(fa * 2, 0.3, b) * 0.18, 0.04))
    # A nudge (SALT) picks one of four extra touches, each built from the
    # same recipe, so a sound that came out too close to another one moves
    # away in its own direction.
    if salt == 1 and form:  # the cast flash echoes once, softer and higher
        parts.append(at(form(f * 1.5, b) * 0.55, 0.12))
    elif salt == 2:  # the accent rings out long
        parts.append(at(_tone(fa, 0.7, b) * 0.3, 0.1))
    elif salt == 3:  # a low body thump in the effect's note under the flash
        n = int(SR * 0.25)
        parts.append(drive(osc(sweep(f * 0.5, f * 0.25, 0.25), shape="sine"), 2.0) * perc(n, decay=0.07) * 0.6)
    elif salt == 4:  # a short sparkle trail after the flash
        parts.append(at(s_star(fa, b) * 0.8, 0.15))
    if ult:
        parts.append(at(_tone(f, 0.8, b) * 0.25, 0.1))
    return mix(*parts)


def voice(x, recipe, ult=False, key="", level=0.7):
    """Mixes the VFX layer into an ability's own sound `x`, matching levels so
    the layer reads clearly without burying the Voyager's own voice. `key` is
    the recipe key ("beepis:Q"), for SALT."""
    if recipe is None:
        return x
    salt = SALT.get(key, 0)
    y = layer(recipe, len(x), ult, salt)
    px = np.max(np.abs(x)) or 1.0
    py = np.max(np.abs(y)) or 1.0
    # Every sound is peak-normalized when written, so keep the mix's
    # loudness (RMS over peak, first half second) within +2.5 dB of the dry
    # cast: the layer adds character, not volume.
    head = int(SR * 0.5)
    ratio = lambda z: np.sqrt(np.mean(z[:head] ** 2)) / (np.max(np.abs(z)) or 1.0)
    dry = ratio(x)
    for _ in range(6):
        out = mix(x, y * (px / py) * level)
        if ratio(out) <= dry * 1.33:
            break
        level *= 0.75
    return out
