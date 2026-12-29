"""Twin Blades, Equinox's Flagship: a wet brush across paper for the ink
sword, and steel leaving its sheath for the white one."""
from kits.skins._glass_and_mirrors import *
from studio import *

ID = "skins/equinox_twin_blades"
WHITE = 1396.9
INK = 174.6


def brush(r, d=0.3, press=1.0, lo=500, hi=2600):
    """A loaded brush pulled over dry paper: hairs catching the grain, then lifting off."""
    grain = slow(r, d, 140, 0.15, 1.0) * line(d, (0, 0), (d * 0.12, 1), (d * 0.55, 0.75), (d, 0))
    hairs = sweep_filter(white(r, d), glide(d, lo * 1.4, hi, 0.8), 0.9) * grain * 1.5
    drag = bp(pink(r, d), 180, 700) * line(d, (0, 0), (d * 0.1, 1), (d, 0)) * press * 1.6
    return mix(hairs, drag)


def drops(r, d=0.4, rate=14):
    """Ink off the end of the stroke, spotting the paper."""
    return scatter(r, d, rate, lambda q: mix(thud(0.05, q.uniform(260, 420), 140, 0.012), bp(white(q, 0.012), 700, 3200) * decay(0.012, 0.003) * 0.8), [(0, 1), (d, 0.2)], 0.4) * 0.6


def draw(r, d=0.22, f=WHITE, ring=0.3):
    """Steel leaving the sheath: a scrape that climbs, then the blade free in the air."""
    k = n_of(d)
    scrape = sweep_filter(white(r, d), glide(d, 1500, 5600, 0.8), 3.5) * line(d, (0, 0), (d * 0.3, 0.7), (d * 0.95, 1), (d, 0)) * slow(r, d, 90, 0.4, 1.0)
    return mix(scrape * 1.2, at(steel(r, f, 0.6, ring), d * 0.85))


def steel(r, f=WHITE, d=0.5, ring=0.2):
    """The white blade's edge."""
    return mix(strike(r, "steel", f, d, 0.85, ring, 0.004), strike(r, "steel", f * 1.5, d * 0.7, 0.85, ring * 0.5, 0.004) * 0.4) * 0.6


def gong(r, d=1.4, f=INK):
    """The ink's own note: deep, round, soft at the front."""
    return mix(strike(r, "bell", f, d, 0.25, 0.3, 0.004), strike(r, "bell", f * 1.5, d * 0.7, 0.2, 0.2, 0.004) * 0.3)


@forms(ID + "_attack", "attack", 0.33, 3, (1, 2, 3))
def attack(r, form):
    f = WHITE * r.uniform(0.96, 1.05)
    white_ = mix(whoosh(r, 0.1, 900, 4200, 0.5, 1.8, 0.2) * 0.7, at(steel(r, f, 0.28, 0.08 + 0.02 * form), 0.03))
    ink = mix(brush(r, 0.16 + 0.03 * form, 0.6 + 0.2 * form), at(thud(0.14, 190, 80, 0.035), 0.03) * 0.8)
    return room(r, mix(white_ * 0.8, ink, at(drops(r, 0.16, 20), 0.12) * 0.25 * (form - 1)), "tight")


@forms(ID + "_q", "cast", 0.8)
def balance_cut(r, form):
    # The white cut, and 0.1 s later the ink one straight back across it.
    return room(r, mix(whoosh(r, 0.16, 900, 5000, 0.4, 1.8, 0.2), steel(r, WHITE, 0.4, 0.18), at(mix(brush(r, 0.34, 1.0 + 0.2 * form), thud(0.25, 160, 60, 0.06) * 0.8, gong(r, 0.6) * 0.2 * form), 0.10), at(drops(r, 0.35), 0.32) * 0.6), "deck")


@forms(ID + "_q_impact", "hit", 0.33, 2)
def balance_cut_hit(r, form):
    return room(r, mix(smack(r, 0.05, 700, 7000, 0.009), thud(0.2, 170, 65, 0.05), steel(r, WHITE * 1.12, 0.25, 0.06) * 0.6, at(mix(brush(r, 0.18, 1.2), drops(r, 0.2, 26) * 0.6), 0.08)), "tight")


@forms(ID + "_q_heal", "soft", 0.6, 1, (1,))
def balance_cut_heal(r, _form):
    # Water let into the ink: it opens, and pales.
    return room(r, mix(rim(r, 349.2, 0.6, 3.0) * 0.8, rim(r, 523.3, 0.55, 3.5) * 0.5, brush(r, 0.4, 0.3, 300, 1200) * 0.3), "deck")


@forms(ID + "_w", "cast", 0.9)
def parry(r, form):
    # Both swords crossed at 0.04 s, edge to edge, held trembling.
    d = 0.75
    hold = tone(np.full(n_of(d), WHITE / 2)) * (0.5 + 0.5 * tone(np.full(n_of(d), 9.0))) * line(d, (0, 0), (0.08, 1), (d, 0)) * 0.12
    circle = brush(r, 0.55, 0.7) * 0.7
    return room(r, mix(draw(r, 0.05, WHITE, 0.2) * 0.6, at(mix(steel(r, WHITE, 0.7, 0.3), steel(r, WHITE * 0.749, 0.7, 0.3) * 0.7, thud(0.2, 170, 80, 0.05) * 0.8), 0.04), at(circle, 0.08), at(hold, 0.06), gong(r, 0.8) * 0.15 * form), "deck")


@forms(ID + "_parry", "land", 1.05)
def parried(r, form):
    # The blow is caught, and both swords answer.
    sparks = scatter(r, 0.3, [(0, 90), (0.3, 10)], lambda q: bp(white(q, 0.012), 3000, 10000) * decay(0.012, 0.0025), None, 0.5) * 0.4
    return room(r, mix(smack(r, 0.05, 1200, 11000, 0.007) * 1.1, steel(r, WHITE * 1.26, 0.9, 0.5), gong(r, 0.9) * (0.4 + 0.15 * form), thud(0.3, 190, 60, 0.07), sparks, at(brush(r, 0.4, 1.4), 0.05)), "hangar", 0.18)


@forms(ID + "_e", "cast", 0.75)
def step(r, form):
    # One long stroke of the brush with them at the end of it.
    return room(r, mix(thud(0.14, 170, 85, 0.035) * 0.8, brush(r, 0.45, 1.3, 350, 3000) * 1.2, whoosh(r, 0.32, 260, 1700, 0.35) * 0.8, at(steel(r, WHITE * 0.89, 0.35, 0.10) * 0.5, 0.05), at(drops(r, 0.3, 10 + 6 * form), 0.38) * 0.7), "deck")


@forms(ID + "_r", "ult", 1.95)
def even_scales(r, form):
    # The sheath, slowly; the white at 0.26 s; the ink poured in at 0.46 s until both weigh the same.
    pour = mix(brush(r, 0.8, 1.6, 240, 1500), at(drops(r, 0.6, 22), 0.3))
    level = mix(rim(r, 349.2, 1.4, 2.0), rim(r, 698.5, 1.3, 2.5) * 0.5, rim(r, 174.6, 1.4, 1.5) * 0.4 * form)
    return room(r, mix(thud(0.5, 130, 44, 0.13), draw(r, 0.28, WHITE, 0.7), at(mix(pour, gong(r, 1.4, INK if form == 1 else INK / 1.5), thud(0.4, 110, 48, 0.1) * 0.7), 0.46), at(level, 0.3) * 0.7), "hangar", 0.2)


@forms(ID + "_fall", "land", 2.05, 1, (1,))
def fall(r, form):
    # A sword catches them at 0.53 s; they kneel at 1.1 s, cross the blades at 1.34 s, and go down as the ink runs out.
    catch = mix(steel(r, WHITE * 0.89, 0.4, 0.2), thud(0.2, 160, 75, 0.05) * 0.7, strike(r, "stone", 420, 0.08, 0.9, 1.0) * 0.5)
    kneel = mix(thud(0.35, 125, 50, 0.09), cloth(r, 0.35, 1.1))
    crossed = mix(steel(r, WHITE, 0.5, 0.25), at(steel(r, WHITE * 0.749, 0.5, 0.25), 0.03) * 0.8)
    run = mix(brush(r, 0.45, 1.2, 260, 900) * 0.8, drops(r, 0.4, 16))
    return room(r, mix(cloth(r, 0.3, 0.7) * 0.6, at(catch, 0.5), at(drops(r, 0.35, 12), 0.6) * 0.6, at(kneel, 1.05), at(crossed, 1.32) * 0.8, at(mix(thud(0.3, 120, 48, 0.08) * 0.9, gong(r, 0.45) * 0.6, run), 1.43)), "cave", 0.16)


@forms("skin_cues/equinox_twin_blades_kill", "soft", 1.3, 1, (1,))
def kill(r, _form):
    # One stroke down the page, and the sword goes home.
    home = mix(sweep_filter(white(r, 0.2), glide(0.2, 5000, 1400), 3.5) * bell(0.2, 0.6) * 1.1, at(mix(strike(r, "wood", 420, 0.12, 0.8, 0.8), thud(0.1, 220, 120, 0.025)), 0.19))
    return room(r, mix(brush(r, 0.4, 1.5, 300, 3000) * 1.2, gong(r, 1.0) * 0.7, at(home, 0.5)), "hangar", 0.2)
