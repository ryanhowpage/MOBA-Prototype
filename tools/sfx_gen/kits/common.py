"""Hits every Voyager shares. They play under nearly every attack and ability,
so they are short, dry and dull enough to sit below a Voyager's own sounds."""
from build import sound
from studio import *


@sound("hit", "soft", 3)
def hit(r):  # something struck: a knuckle of weight and a scuff of hull
    f = r.uniform(0.92, 1.08)
    return room(r, mix(thump(0.1, 210 * f, 105 * f, 0.022, 1.2), smack(r, 0.04, 350, 3200, 0.008) * 0.7,
                       strike(r, "plate", 430 * f, 0.09, 0.5, 0.18) * 0.4), "tight", 0.08)


@sound("hit_champion", "hit", 3)
def hit_champion(r):  # an armored suit taking the blow, with the body behind it
    f = r.uniform(0.92, 1.08)
    return room(r, mix(thump(0.18, 185 * f, 70 * f, 0.045), smack(r, 0.05, 500, 5200, 0.01) * 0.8,
                       strike(r, "plate", 290 * f, 0.18, 0.7, 0.3) * 0.6, cloth(r, 0.1, 0.9) * 0.4), "tight", 0.12)
