"""The 24 Reactor page Modules (Audio.play_reactor): small devices bolted to
the suit. Every one clicks before it does its thing, and each class group has
its own material, so the group is known by ear:
  Assassin  thin blades and jets     Fighter    scrap iron and welding
  Mage      furnaces and arcs        Marksman   gun parts
  Tank      hatches and plates       Engage     engines and flares
  Warden    taut cables and coils    Enchanter  glass and warm air
Modules that fire often are the short, soft ones."""
from build import sound
from studio import *

LOUD, SOFT = -14.0, -16.0


def latch(r, f=420):
    """The Module engaging."""
    return mix(strike(r, "plate", f, 0.1, 0.8, 0.18) * 0.5, at(strike(r, "steel", f * 3.7, 0.05, 0.8, 0.05), 0.02) * 0.35)


# ------------------------------------------------------------------ Assassin

@sound("reactor/afterburner", LOUD)
def afterburner(r):  # the jets flare once more and the blade goes in
    return room(r, mix(ignite(r, 0.25, 0.4) * 0.8, gas(r, 0.2, glide(0.2, 1500, 3800), 0.8, [(0, 0.3), (0.18, 1), (0.2, 0)]) * 0.35,
                       at(mix(smack(r, 0.04, 1200, 9000, 0.007), strike(r, "steel", 1150, 0.35, 0.95, 0.13) * 0.7, thump(0.12, 190, 80, 0.035) * 0.6), 0.17)), "tight")


@sound("reactor/clean_exit", LOUD)
def clean_exit(r):  # a blade wiped and sheathed, one clean breath
    return room(r, mix(whoosh(r, 0.22, 900, 3600, 0.6, 1.4, 0.2) * 0.6, at(strike(r, "steel", 1500, 0.12, 0.8, 0.06), 0.17) * 0.6, at(strike(r, "plate", 520, 0.12, 0.7, 0.2), 0.19) * 0.6,
                       at(gas(r, 0.4, glide(0.4, 1100, 2100), 0.8, [(0, 0), (0.12, 1), (0.4, 0)]), 0.22) * 0.5, at(swell(r, 0.5, (294, 440), [(0, 0), (0.15, 1), (0.5, 0)], 1300), 0.22) * 0.5), "deck")


@sound("reactor/lone_signal", SOFT)
def lone_signal(r):  # a rangefinder ticks onto a target with nobody near it
    return room(r, mix(strike(r, "steel", 1700, 0.06, 0.8, 0.04) * 0.5, at(strike(r, "steel", 2100, 0.06, 0.8, 0.04), 0.05) * 0.5, at(strike(r, "glass", 930, 0.35, 0.35, 0.2), 0.09) * 0.6), "hangar")


# ------------------------------------------------------------------ Fighter

@sound("reactor/scavenger", LOUD)
def scavenger(r):  # scrap torn loose, dropped in the hopper and bolted on
    drop = lambda f: mix(strike(r, "plate", f, 0.18, 0.9, 0.3), strike(r, "iron", f * 1.7, 0.15, 0.8, 0.1) * 0.6)
    return room(r, mix(groan(r, 0.18, 120, 0.6, [(0, 0.5), (0.15, 1), (0.18, 0)]) * 0.5, at(drop(430), 0.14), at(drop(340) * 0.8, 0.22), at(chain(r, 0.18, 45, 1500, 1.0, [(0, 1), (0.18, 0.2)]), 0.2) * 0.5,
                       at(motor(r, 0.3, glide(0.3, 30, 75), 4, 0.6, [(0, 0.3), (0.22, 1), (0.3, 0)]), 0.3) * 0.5), "deck")


@sound("reactor/grinder", SOFT, 2)
def grinder(r):  # a cutting wheel touches plate and is gone
    d = 0.15
    return room(r, mix(motor(r, d, 95 * r.uniform(0.94, 1.06), 5, 0.9, [(0, 0.5), (0.04, 1), (d, 0)]) * 0.5, bp(white(r, d), 1800, 6500) * line(d, (0, 0.2), (0.03, 1), (d, 0)) * 0.8,
                       scatter(r, 0.1, 80, lambda q: strike(q, "steel", q.uniform(2200, 4200), 0.05, 0.9, 0.05)) * 0.25), "tight")


@sound("reactor/field_welder", LOUD)
def field_welder(r):  # an arc struck on a cracked plate, and it holds
    return room(r, mix(latch(r, 380), at(arc(r, 0.42, 0.7, [(0, 1), (0.1, 0.6), (0.34, 0.8), (0.42, 0)]), 0.04) * 0.9, at(fire(r, 0.4, 0.3, [(0, 0), (0.1, 1), (0.4, 0)]), 0.06) * 0.35,
                       at(strike(r, "plate", 290, 0.25, 0.4, 0.5), 0.44) * 0.5), "deck")


# ------------------------------------------------------------------ Mage

@sound("reactor/overload", -13.0)
def overload(r):  # three relays trip one after another, then the bank blows
    trip = lambda f: mix(strike(r, "steel", f * 3, 0.06, 0.9, 0.05) * 0.5, arc(r, 0.05, 0.8, [(0, 1), (0.05, 0)]) * 0.6)
    return room(r, mix(trip(300), at(trip(360), 0.06), at(trip(430), 0.12), at(mix(thump(0.25, 200, 60, 0.07), arc(r, 0.4, 1.3, [(0, 1), (0.1, 0.6), (0.4, 0)]), strike(r, "glass", 470, 0.4, 0.9, 0.2) * 0.5, smack(r, 0.05, 700, 9000, 0.01)), 0.18)), "deck")


@sound("reactor/long_fuse", SOFT)
def long_fuse(r):  # a fuse burns down and pops, far off
    return room(r, mix(hp(white(r, 0.2), 3500) * slow(r, 0.2, 40, 0.2, 1) * line(0.2, (0, 0.3), (0.18, 1), (0.2, 0)) * 0.35, at(mix(thump(0.16, 260, 95, 0.04), smack(r, 0.05, 500, 4000, 0.012) * 0.6), 0.18)), "hangar")


@sound("reactor/mana_furnace", -13.0)
def mana_furnace(r):  # the furnace door swings and the whole heat leaves at once
    return room(r, mix(strike(r, "iron", 230, 0.25, 0.7, 0.12) * 0.6, at(ignite(r, 0.45, 1.3), 0.06) * 1.1, at(fire(r, 0.6, 1.4, [(0, 0), (0.06, 1), (0.6, 0)]), 0.08) * 0.8, at(plasma(r, 0.4, glide(0.4, 150, 75), 0.4, [(0, 1), (0.4, 0)]), 0.08) * 0.4), "deck")


# ------------------------------------------------------------------ Marksman

@sound("reactor/kite_jets", SOFT, 2)
def kite_jets(r):  # a puff from the heel jets
    return room(r, mix(gas(r, 0.18, glide(0.18, 3000 * r.uniform(0.94, 1.06), 1500), 0.8, [(0, 1), (0.05, 0.7), (0.18, 0)]) * 0.7, thump(0.1, 170, 95, 0.03) * 0.35), "tight")


@sound("reactor/belt_feed", SOFT, 2)
def belt_feed(r):  # one more link through the feeder
    f = r.uniform(0.95, 1.05)
    return room(r, mix(strike(r, "plate", 620 * f, 0.09, 0.9, 0.15) * 0.7, at(strike(r, "steel", 1900 * f, 0.07, 0.9, 0.05), 0.035) * 0.7, at(strike(r, "plate", 480 * f, 0.08, 0.8, 0.15), 0.06) * 0.6), "tight")


@sound("reactor/sweet_spot", SOFT)
def sweet_spot(r):  # the round rings the plate dead center, a long way out
    return room(r, mix(smack(r, 0.03, 1500, 8000, 0.005) * 0.5, strike(r, "bell", 1245, 0.4, 0.9, 0.09) * 0.8, strike(r, "plate", 700, 0.12, 0.8, 0.2) * 0.4), "hangar")


# ------------------------------------------------------------------ Tank

@sound("reactor/bulkhead_seal", -12.5)
def bulkhead_seal(r):  # emergency hatches slam, the seals fill, the wheel spins home
    slam = mix(thump(0.4, 110, 42, 0.12, 2.0), strike(r, "iron", 125, 0.5, 0.8, 0.22), strike(r, "plate", 200, 0.3, 0.9, 0.4) * 0.7)
    wheel = [at(strike(r, "steel", 780 + 40 * k, 0.05, 0.8, 0.05) * 0.4, 0.3 + 0.045 * k) for k in range(5)]
    return room(r, mix(slam, at(slam * 0.6, 0.1), at(gas(r, 0.4, 1900, 0.7, [(0, 1), (0.4, 0)]), 0.12) * 0.35, *wheel, at(strike(r, "iron", 260, 0.25, 0.8, 0.12), 0.53) * 0.6), "hangar")


@sound("reactor/salvage_armor", LOUD)
def salvage_armor(r):  # a plate is pressed on and riveted twice
    rivet = lambda: mix(strike(r, "steel", 980 * r.uniform(0.95, 1.05), 0.08, 0.95, 0.07), smack(r, 0.03, 700, 5000, 0.006) * 0.6, thump(0.07, 210, 120, 0.02) * 0.6)
    return room(r, mix(strike(r, "plate", 185, 0.35, 0.7, 0.45), thump(0.18, 140, 65, 0.05) * 0.8, at(rivet(), 0.15), at(rivet(), 0.24)), "deck")


@sound("reactor/decoy_beacon", SOFT)
def decoy_beacon(r):  # a lamp on a post spins up and tugs at the eye
    return room(r, mix(latch(r, 460), at(motor(r, 0.28, glide(0.28, 40, 62), 3, 0.2, [(0, 0), (0.08, 1), (0.28, 0)]), 0.03) * 0.6, at(strike(r, "glass", 620, 0.25, 0.4, 0.2), 0.05) * 0.4), "deck")


# ------------------------------------------------------------------ Engage

@sound("reactor/ablative_entry", LOUD)
def ablative_entry(r):  # heat tiles flip shut on the way in
    tiles = [at(strike(r, "stone", 520 + 90 * k, 0.09, 0.8, 1.2) * 0.8, 0.025 * k) for k in range(5)]
    return room(r, mix(whoosh(r, 0.25, 350, 1600, 0.7, 1.0, 0.6) * 0.6, at(mix(*tiles), 0.1), at(strike(r, "plate", 250, 0.3, 0.8, 0.4), 0.23) * 0.9, at(thump(0.18, 160, 70, 0.05), 0.23) * 0.8), "deck")


@sound("reactor/closing_speed", SOFT)
def closing_speed(r):  # the drive drops a gear and digs in
    return room(r, mix(strike(r, "plate", 360, 0.08, 0.8, 0.2) * 0.4, motor(r, 0.34, glide(0.34, 28, 74, 0.8), 3, 0.8, [(0, 0.3), (0.2, 1), (0.34, 0)]) * 0.8), "deck")


@sound("reactor/go_signal", -13.0)
def go_signal(r):  # a flare goes up over the squad and a klaxon barks once
    horn = bp(tone(np.full(n_of(0.34), 233.0), shape="saw") + tone(np.full(n_of(0.34), 349.0), shape="saw") * 0.7, 250, 2400) * line(0.34, (0, 0), (0.03, 1), (0.28, 0.9), (0.34, 0))
    return room(r, mix(smack(r, 0.05, 400, 4000, 0.012), thump(0.15, 190, 85, 0.04) * 0.8, whoosh(r, 0.45, 600, 2600, 0.3, 1.2, 0.4) * 0.7, at(horn, 0.16) * 0.5, at(fire(r, 0.5, 0.4, [(0, 0), (0.1, 1), (0.5, 0)]), 0.25) * 0.35), "hangar")


# ------------------------------------------------------------------ Warden

@sound("reactor/escort_link", SOFT)
def escort_link(r):  # a line clips on between two harnesses and goes taut
    return room(r, mix(strike(r, "steel", 1450, 0.08, 0.8, 0.07) * 0.6, at(chain(r, 0.12, 50, 2400, 0.6, [(0, 1), (0.12, 0.2)]), 0.02) * 0.5, at(strike(r, "steel", 330, 0.35, 0.3, 0.12), 0.12) * 0.7), "deck")


@sound("reactor/bodyguard", SOFT, 2)
def bodyguard(r):  # a shoulder plate takes a hit meant for someone else
    return room(r, mix(thump(0.12, 170, 85, 0.035), strike(r, "plate", 240 * r.uniform(0.94, 1.06), 0.18, 0.5, 0.3) * 0.8, cloth(r, 0.1, 0.8) * 0.3), "tight")


@sound("reactor/perimeter", LOUD)
def perimeter(r):  # a trip line snaps, and the lamps bang on
    lamp = lambda f: mix(strike(r, "plate", f, 0.12, 0.8, 0.25), plasma(r, 0.14, 120, 0.4, [(0, 1), (0.14, 0)]) * 0.35)
    return room(r, mix(strike(r, "steel", 2100, 0.12, 0.95, 0.05) * 0.8, smack(r, 0.03, 1500, 7000, 0.005) * 0.5, at(lamp(400), 0.07), at(lamp(470), 0.15)), "hangar")


# ------------------------------------------------------------------ Enchanter

@sound("reactor/signal_boost", SOFT)
def signal_boost(r):  # a dish tilts and hums over the squad
    return room(r, mix(motor(r, 0.18, glide(0.18, 30, 45), 5, 0.1, [(0, 0), (0.05, 1), (0.18, 0)]) * 0.35, at(swell(r, 0.4, (440, 660), [(0, 0), (0.1, 1), (0.4, 0)], 1800), 0.08) * 0.7, at(strike(r, "glass", 1320, 0.25, 0.3, 0.15), 0.1) * 0.35), "deck")


@sound("reactor/supply_line", LOUD)
def supply_line(r):  # credit chips slapped into a palm, twice
    chips = lambda f: scatter(r, 0.07, 70, lambda q: strike(q, "steel", f * q.uniform(0.9, 1.3), 0.12, 0.7, 0.09))
    return room(r, mix(chips(1700), at(chips(2100), 0.12), cloth(r, 0.1, 0.5) * 0.4, at(cloth(r, 0.1, 0.5), 0.12) * 0.4), "tight")


@sound("reactor/power_share", SOFT)
def power_share(r):  # a coil breathes out through everyone's packs
    return room(r, mix(plasma(r, 0.4, glide(0.4, 98, 131), 0.08, [(0, 0), (0.14, 1), (0.4, 0)]) * 0.6, at(swell(r, 0.36, (262, 392), [(0, 0), (0.12, 1), (0.36, 0)], 1100), 0.03) * 0.6), "deck")
