"""Relay gate relics (Audio.play_relic, one sound per cue of visuals/relic_fx.gd):
old stone and glass from the gate, with the gate's cold weight in it."""
from build import sound
from studio import *


@sound("relics/won", -12.0)
def won(r):  # its pieces fly in and lock into one stone, and light goes up through it
    bits = [at(strike(r, "stone", 380 + 70 * k, 0.12, 0.7, 1.4) * 0.6, t) for k, t in enumerate((0.1, 0.2, 0.28, 0.34, 0.39))]
    return room(r, mix(suck(r, 0.44, 160, 1300, 1.6) * 0.5, *bits, at(mix(thump(0.4, 120, 45, 0.12), strike(r, "stone", 260, 0.2, 0.9, 1.6), strike(r, "bell", 262, 1.3, 0.5, 0.3) * 0.6, strike(r, "glass", 784, 0.9, 0.4, 0.3) * 0.35), 0.44),
                       at(swell(r, 1.0, (262, 392, 523), [(0, 0), (0.2, 1), (1.0, 0)], 1500), 0.46) * 0.6), "hangar")


@sound("relics/upgraded", -12.5)
def upgraded(r):  # the stone cracks open and closes harder
    return room(r, mix(ice_crack(r, 0.2, 900, 0.8, 8) * 0.5, at(mix(thump(0.3, 135, 52, 0.09), strike(r, "stone", 330, 0.2, 0.9, 1.6), strike(r, "bell", 330, 1.0, 0.5, 0.28) * 0.6), 0.2), at(strike(r, "bell", 494, 1.0, 0.4, 0.25), 0.32) * 0.45,
                       at(shimmer(r, 0.6, (659, 988), [(0, 1), (0.6, 0)]), 0.25) * 0.6), "hangar")


@sound("relics/pierce", -12.5, 2)
def pierce(r):  # Railcharge: the slug goes through the first and into the second
    f = r.uniform(0.95, 1.05)
    return room(r, mix(smack(r, 0.05, 900, 9000, 0.008), strike(r, "plate", 420 * f, 0.2, 0.95, 0.3), whoosh(r, 0.16, 900, 3200, 0.3, 1.3, 0.2) * 0.6, at(mix(strike(r, "iron", 260 * f, 0.3, 0.95, 0.15), thump(0.2, 180, 62, 0.055), arc(r, 0.15, 0.8, [(0, 1), (0.15, 0)]) * 0.5), 0.08)), "deck")


@sound("relics/slow", -14.0, 2)
def lens(r):  # Singularity Lens: a pebble that weighs a ton at their feet
    return room(r, mix(suck(r, 0.14, 200, 1000, 1.2) * 0.6, at(mix(thump(0.3, 95, 40, 0.1), strike(r, "glass", 390 * r.uniform(0.96, 1.04), 0.35, 0.5, 0.2) * 0.5), 0.13), at(gravity(r, 0.5, 52, [(0, 1), (0.5, 0)]), 0.13) * 0.5), "deck")


@sound("relics/opener", -12.5)
def opener(r):  # Phase Drive, out of the dark: two crossing cuts
    cut_ = lambda f: mix(whoosh(r, 0.14, 1100, 4200, 0.6, 1.5, 0.2) * 0.7, at(mix(strike(r, "steel", f, 0.35, 0.95, 0.1), smack(r, 0.03, 1500, 9000, 0.006)), 0.07))
    return room(r, mix(cut_(880), at(cut_(1175), 0.09), at(thump(0.2, 170, 65, 0.05), 0.16)), "deck")


@sound("relics/reset", -14.0)
def reset(r):  # Phase Drive's rings spin back up and lock
    return room(r, mix(motor(r, 0.38, glide(0.38, 24, 92, 1.3), 4, 0.3, [(0, 0.2), (0.34, 1), (0.38, 0)]) * 0.7, *[at(strike(r, "steel", 1050 + 130 * k, 0.06, 0.8, 0.06) * 0.5, 0.28 + 0.045 * k) for k in range(3)], at(strike(r, "glass", 880, 0.4, 0.4, 0.2), 0.38) * 0.5), "deck")


@sound("relics/pull", -11.5)
def pull(r):  # Gravity Anchor: everything in reach is dragged to a black heart
    return room(r, mix(groan(r, 0.32, glide(0.32, 48, 95), 0.7, [(0, 0.3), (0.3, 1), (0.32, 0)]) * 0.6, suck(r, 0.32, 110, 1200, 1.5), at(mix(thump(0.45, 100, 34, 0.15, 2.0), strike(r, "iron", 140, 0.5, 0.8, 0.18) * 0.7, gravity(r, 0.8, 44, [(0, 1), (0.8, 0)]) * 0.6), 0.32)), "hangar")


@sound("relics/field", -12.5)
def bastion(r):  # Bastion Field: a wall of hard light runs up all round the rim
    posts = [at(strike(r, "plate", 230 + 26 * k, 0.2, 0.8, 0.3) * 0.6, 0.05 * k) for k in range(5)]
    return room(r, mix(*posts, at(plasma(r, 0.9, glide(0.9, 88, 117), 0.25, [(0, 0), (0.2, 1), (0.9, 0)]), 0.1) * 0.7, at(strike(r, "glass", 440, 0.8, 0.5, 0.35), 0.24) * 0.5, at(thump(0.3, 120, 50, 0.09), 0.24) * 0.8), "hangar")


@sound("relics/surge", -12.5)
def surge(r):  # Momentum Core: the flywheel catches, with a kick of flame
    return room(r, mix(motor(r, 0.7, glide(0.7, 26, 105, 0.6), 3, 0.7, [(0, 0.4), (0.2, 1), (0.7, 0)]) * 0.8, at(ignite(r, 0.35, 0.8), 0.14), at(strike(r, "iron", 250, 0.3, 0.8, 0.14), 0.14) * 0.7), "deck")


@sound("relics/plating", -13.0)
def plating(r):  # Hull Plating: solid armor slams on from all sides
    slab = lambda f: mix(strike(r, "plate", f, 0.25, 0.9, 0.4), thump(0.14, 165, 75, 0.04) * 0.7)
    return room(r, mix(slab(210), at(slab(255) * 0.8, 0.06), at(slab(180), 0.11), at(gas(r, 0.25, 2100, 0.7, [(0, 1), (0.25, 0)]), 0.15) * 0.25), "deck")


@sound("relics/prism", -14.0)
def prism(r):  # Resonance Prism: tall facets ring the ally and hum
    return room(r, mix(*[at(strike(r, "glass", f, 0.8, 0.4, 0.32) * 0.5, 0.055 * k) for k, f in enumerate((440, 554, 659))], at(swell(r, 0.8, (220, 330), [(0, 0), (0.2, 1), (0.8, 0)], 1100), 0.05) * 0.5, whoosh(r, 0.3, 350, 1500, 0.5, 1.1, 0.4) * 0.4), "deck")
