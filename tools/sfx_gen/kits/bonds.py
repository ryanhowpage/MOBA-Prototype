"""Lore bonds (visuals/bond_fx.gd), one per bond template. Everyone hears them,
so each is a plain picture of two people working together."""
from build import sound
from studio import *


def radio(r, d):
    """A suit radio's narrow, gritty band round a voice-shaped blip."""
    v = tone(slow(r, d, 14, 190, 330), shape="saw") * slow(r, d, 18, 0.2, 1.0)
    return bp(drive(v * 1.5 + white(r, d) * 0.12, 2.5), 500, 2600)


@sound("bonds/setup", -13.5)
def setup(r):  # one plants the stake, the other hits it
    return room(r, mix(strike(r, "plate", 330, 0.15, 0.8, 0.25) * 0.7, at(mix(strike(r, "iron", 440, 0.35, 0.95, 0.14), thump(0.16, 180, 75, 0.045), smack(r, 0.03, 900, 7000, 0.006) * 0.7), 0.13)), "deck")


@sound("bonds/callout", -14.5)
def callout(r):  # a shout over the squad radio, and the key let go
    return room(r, mix(hp(white(r, 0.03), 1500) * 0.5, at(radio(r, 0.13), 0.03), at(radio(r, 0.17) * 1.1, 0.2), at(bp(white(r, 0.06), 900, 4000) * decay(0.06, 0.02), 0.4) * 0.8), "tight")


@sound("bonds/rescue", -13.0)
def rescue(r):  # a harness clip, a line snapping tight, a body hauled in
    return room(r, mix(strike(r, "steel", 1500, 0.09, 0.9, 0.06) * 0.7, at(chain(r, 0.2, 45, 2100, 0.8, [(0, 0.5), (0.2, 1)]), 0.05) * 0.6, at(whoosh(r, 0.4, 280, 1400, 0.5, 1.0, 0.7), 0.14), at(mix(thump(0.18, 140, 65, 0.05), cloth(r, 0.15, 1.0)), 0.42) * 0.8), "deck")


@sound("bonds/relay", -14.0)
def relay(r):  # two generators fall into step
    d = 0.9
    a, b = (motor(r, d, glide(d, x, 48, 0.5), 3, 0.5, [(0, 0), (0.25, 1), (0.6, 0.8), (d, 0)]) for x in (30, 66))
    return room(r, mix(a * 0.6, b * 0.5, at(strike(r, "plate", 250, 0.25, 0.7, 0.35), 0.4) * 0.6), "hangar")


@sound("bonds/crew", -13.5)
def crew(r):  # two gloves slap together
    clap = lambda f: mix(smack(r, 0.06, 350, 3200, 0.016), strike(r, "plate", f, 0.12, 0.6, 0.2) * 0.4, thump(0.09, 190, 100, 0.028) * 0.6)
    return room(r, mix(clap(420), at(clap(560), 0.12)), "deck")


@sound("bonds/echo", -12.5)
def echo(r):  # one great blow, and the same blow answered across the map
    blow = lambda: mix(boom(r, 0.6, 115, 40, 0.17), strike(r, "iron", 150, 0.7, 0.8, 0.2) * 0.6)
    return room(r, mix(blow(), at(lp(blow(), 900) * 0.6, 0.34), at(lp(blow(), 500) * 0.35, 0.66)), "hangar")


@sound("bonds/rival", -13.0)
def rival(r):  # two blades meet and grind
    return room(r, mix(strike(r, "steel", 620, 0.5, 0.95, 0.14), strike(r, "steel", 655, 0.5, 0.95, 0.14) * 0.9, smack(r, 0.04, 1200, 8000, 0.007), at(bp(white(r, 0.22), 1800, 5200) * slow(r, 0.22, 40, 0.2, 1) * line(0.22, (0, 0), (0.05, 1), (0.22, 0)), 0.04) * 0.5, thump(0.15, 170, 80, 0.04) * 0.6), "deck")


@sound("bonds/squad", -13.0)
def squad(r):  # boots and rifle butts hit the deck together, one low horn note under it
    stamp = lambda g: mix(*[at(mix(thump(0.14, 130, 65, 0.045), strike(r, "plate", r.uniform(190, 290), 0.14, 0.6, 0.3) * 0.5), r.uniform(0, 0.022)) for _ in range(4)]) * g
    horn = swell(r, 0.8, (147, 220, 294), [(0, 0), (0.12, 1), (0.8, 0)], 1300)
    return room(r, mix(stamp(0.8), at(stamp(1.0), 0.2), at(horn, 0.18) * 0.7), "hangar")
