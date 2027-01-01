"""Wiretap: a tape machine that walks. Reels, relays and piano keys, and everything it says twice comes back through an old speaker."""
from build import sound
from studio import *

## Its own voice: a signal tone and the two notes round it.
TONE = 587.3


def key(r, amp=1.0):
    """One of the recorder's fat piano keys going down: a clack, a spring and the latch."""
    return mix(smack(r, 0.02, 900, 6000, 0.003), strike(r, "plate", 780 * r.uniform(0.96, 1.04), 0.07, 0.8, 0.12) * 0.7, thump(0.07, 190, 95, 0.018) * 0.8,
               at(strike(r, "plate", 1900 * r.uniform(0.96, 1.04), 0.05, 0.9, 0.08), 0.035) * 0.45) * amp


def hiss(r, d, amp=0.2):
    """Blank tape running past the head."""
    return bp(white(r, d), 2600, 8200) * bell(d, 0.3, 0.7) * amp


def speaker(x, grit=2.2):
    """The sound again through a small old speaker: no bottom, no top, a little torn."""
    return bp(drive(x * 1.4, grit), 480, 2700) * 0.95


def reel(r, d, a, b, amp=0.5):
    """Tape dragged past the head, from speed a to speed b (1 is normal): the squeal is the sound on it going by."""
    t = tt(d)
    rate = glide(d, a, b)
    warble = 1 + 0.05 * np.sin(2 * math.pi * np.cumsum(rate * 6.5) / SR)
    x = tone(410 * rate * warble) + 0.55 * tone(615 * rate * warble) + 0.3 * tone(1033 * rate * warble)
    gate = 0.45 + 0.55 * np.clip(np.sin(2 * math.pi * np.cumsum(rate * 9.0) / SR) * 2.5, -1, 1) ** 2
    return bp(x * gate, 350, 6500) * bell(d, 0.45, 0.8) * amp


def pulse(r, d=0.5, f=TONE, bright=1.0):
    """A pulse sent down the wire: a hard square tone that falls as it leaves."""
    t = tt(d)
    fall = f * (1 + 1.1 * np.exp(-t / 0.035))
    x = tone(fall) + 0.42 * bright * tone(fall * 3) + 0.22 * bright * tone(fall * 5) + 0.5 * tone(fall * 0.5)
    return mix(x * decay(d, d * 0.24, 0.002) * 0.55, smack(r, 0.02, 1200, 7000, 0.003) * 0.5)


def busy(r, f=480.0, d=0.13):
    """One busy tone, the two notes of a line that is taken."""
    t = tt(d)
    x = tone(np.full(len(t), f)) + tone(np.full(len(t), f * 1.29)) + 0.25 * tone(np.full(len(t), f * 3))
    return x * line(d, (0, 0), (0.006, 1), (d - 0.012, 1), (d, 0)) * 0.42


@sound("attacks/wiretap", "attack", 3)
def attack(r):
    # The jaws of the line clamp snap and a short tone runs out.
    f = TONE * r.choice([1.0, 1.122, 0.891])
    snap = mix(strike(r, "steel", 1350 * r.uniform(0.95, 1.05), 0.12, 0.9, 0.2) * 0.5, smack(r, 0.018, 1500, 8000, 0.003))
    return room(r, mix(snap, pulse(r, 0.26, f, 0.6) * 0.9, whoosh(r, 0.16, 700, 2600, 0.3) * 0.4), "tight")


@sound("attacks/hit_wiretap", "hit", 2)
def attack_hit(r):
    return room(r, mix(thump(0.13, 210, 85, 0.035), pulse(r, 0.16, TONE * 0.75, 0.9) * 0.6, smack(r, 0.05, 900, 6000, 0.01) * 0.7, arc(r, 0.12, 0.3) * 0.25), "tight")


@sound("champions/wiretap_attack", "attack")
def plain_attack(r):
    # Only heard where the three takes above aren't there; every Voyager has one.
    return attack(r)


@sound("champions/wiretap_q")
def say_again(r):
    # Out goes the pulse, clean and loud, with the key that recorded it clicking behind.
    return cut(room(r, mix(key(r, 0.6), at(pulse(r, 0.6), 0.02) * 1.1, whoosh(r, 0.35, 500, 3200, 0.25) * 0.6, thump(0.16, 230, 90, 0.045) * 0.9, at(key(r, 0.35), 0.24)), "deck", 0.18), 0.95, 0.35)


@sound("champions/wiretap_q_repeat")
def say_again_repeat(r):
    # The very same pulse off the tape: thin, torn, and answered by its own echo.
    said = speaker(mix(pulse(r, 0.6), whoosh(r, 0.35, 500, 3200, 0.25) * 0.6), 2.6)
    return cut(room(r, mix(hiss(r, 0.5, 0.22), key(r, 0.3), at(said, 0.02), at(said, 0.17) * 0.5, at(said, 0.32) * 0.24, thump(0.12, 200, 90, 0.035) * 0.5), "cave", 0.16), 1.15, 0.45)


@sound("champions/wiretap_q_impact", "hit", 2)
def say_again_hit(r):
    return cut(room(r, mix(thump(0.18, 190, 65, 0.05), pulse(r, 0.3, TONE * 0.5, 1.3) * 0.8, smack(r, 0.06, 800, 7000, 0.012), at(arc(r, 0.2, 0.4), 0.02) * 0.3), "tight"), 0.5, 0.2)


@sound("champions/wiretap_w")
def busy_signal(r):
    # A key slapped down, then three busy tones, each louder, and the line goes at half a second.
    return room(r, mix(key(r), at(busy(r, 480, 0.1), 0.06) * 0.6, at(busy(r, 480, 0.1), 0.21) * 0.8, at(busy(r, 480, 0.1), 0.36), hiss(r, 0.5, 0.12)), "tight")


@sound("champions/wiretap_w_land", "land")
def busy_signal_land(r):
    # The noise block drops: a wall of torn tone, chopped square, and the line stays open after it.
    d = 0.42
    t = tt(d)
    chop = (np.sin(2 * math.pi * 24 * t) > -0.2) * 1.0
    noise = drive(mix(busy(r, 240, d) * 1.6, bp(white(r, d), 400, 5000) * 0.6), 3.0) * lp(chop, 400) * line(d, (0, 0), (0.005, 1), (d - 0.03, 0.7), (d, 0))
    return cut(room(r, mix(thump(0.3, 170, 50, 0.08) * 1.3, noise * 0.8, smack(r, 0.05, 700, 7000, 0.01), at(key(r, 0.5), d)), "deck", 0.14), 0.85, 0.25)


@sound("champions/wiretap_w_impact", "hit", 2)
def busy_signal_hit(r):
    # Hit by the tone: it bends down and is switched off.
    d = 0.2
    down = tone(glide(d, 620 * r.uniform(0.97, 1.03), 180)) + 0.4 * tone(glide(d, 1860, 540))
    return room(r, mix(thump(0.13, 180, 75, 0.035), down * line(d, (0, 1), (d - 0.01, 0.8), (d, 0)) * 0.45, at(key(r, 0.6), d)), "tight")


@sound("champions/wiretap_w_caught", "hit", 2)
def busy_signal_caught(r):
    # Someone spoke on a busy line: the record key slams, their word is swallowed backward and one high tone says it is on tape.
    word = reel(r, 0.2, 3.2, 1.0, 0.8)[::-1]
    beep = busy(r, 700 * r.uniform(0.97, 1.03), 0.11)
    return cut(room(r, mix(key(r, 1.2), at(speaker(word, 2.8), 0.02), thump(0.16, 210, 80, 0.045), at(beep, 0.2) * 0.9, at(key(r, 0.5), 0.31)), "tight"), 0.55, 0.15)


@sound("champions/wiretap_e")
def fast_forward(r):
    # The key goes down and the tape takes off, squealing up through three speeds.
    return cut(room(r, mix(key(r, 0.9), at(reel(r, 0.95, 0.8, 5.2, 0.62), 0.05), whoosh(r, 0.6, 350, 3800, 0.55, 1.4, 0.45) * 0.8, at(thump(0.15, 170, 80, 0.045), 0.04)), "tight"), 1.15, 0.4)


@sound("champions/wiretap_r", "ult")
def playback(r):
    # Clamp shut, the head reel spins backward to a dead stop, and PLAY. The recorded ultimate's own sound follows at once,
    # through an old speaker (visuals/fx_kits/wiretap.gd), so this one stays short and out of its way.
    back = reel(r, 0.34, 4.8, 1.1, 0.75)[::-1]
    shut = mix(strike(r, "steel", 980, 0.3, 0.9, 0.4) * 0.6, key(r))
    return cut(room(r, mix(shut, at(back, 0.03), at(key(r, 1.3), 0.36), at(thump(0.3, 150, 55, 0.08), 0.36), at(hiss(r, 0.55, 0.34), 0.3)), "deck", 0.14), 1.0, 0.35)


@sound("champions/wiretap_r_static", "ult")
def playback_static(r):
    # Nothing on the tape: a wide roar of static with the line howling in it. It plays on top of the clamp and the reel.
    d = 1.1
    roar = drive(bp(white(r, d), 300, 6000) * (0.55 + 0.45 * slow(r, d, 26)), 2.4) * line(d, (0, 0), (0.012, 1), (0.45, 0.7), (d, 0)) * 0.7
    howl = tone(glide(d, 1400, 260)) * line(d, (0, 0), (0.02, 0.5), (d, 0)) * 0.35
    return cut(room(r, mix(roar, howl, boom(r, 0.8, 130, 42, 0.22), arc(r, 0.7, 0.7) * 0.4), "deck", 0.2), 1.6, 0.6)


@sound("champions/wiretap_switched", "soft")
def other_track(r):
    # Two Tracks: one key up, the other down, a scrap of tape between.
    return cut(room(r, mix(key(r, 0.8), at(reel(r, 0.12, 2.4, 3.4, 0.5), 0.05), at(key(r, 1.1), 0.16)), "tight"), 0.4, 0.12)


@sound("champions/wiretap_blocked", "soft")
def not_on_tape(r):
    # That one won't record: the key springs back up and the line gives one flat low tone.
    return cut(room(r, mix(key(r, 0.8), at(busy(r, 235, 0.2), 0.09) * 0.8, at(key(r, 0.35), 0.31)), "tight"), 0.5, 0.15)


@sound("champions/wiretap_passive", "soft")
def recording(r):
    # Got it: a click, a breath of hiss, and two small notes for the red light.
    beep = tone(np.full(n_of(0.09), TONE * 2)) * line(0.09, (0, 0), (0.005, 1), (0.08, 0.8), (0.09, 0)) * 0.3
    return cut(room(r, mix(key(r, 0.9), at(hiss(r, 0.5, 0.3), 0.05), at(beep, 0.12), at(beep, 0.26) * 0.8, at(key(r, 0.4), 0.46)), "tight"), 0.7, 0.2)


@sound("champions/wiretap_bite", "soft")
def sound_bite(r):
    # A scrap caught on the tape: one light key and a chirp cut short.
    chirp = tone(glide(0.07, TONE * 1.5, TONE * 2.2)) * line(0.07, (0, 0), (0.004, 1), (0.062, 0.8), (0.07, 0)) * 0.35
    return cut(room(r, mix(key(r, 0.5), at(speaker(chirp), 0.05)), "tight"), 0.26, 0.08)


@sound("champions/wiretap_bite_hit", "hit", 2)
def bite_played(r):
    # The scrap comes back at them, twice as fast and torn by the speaker.
    scrap = mix(reel(r, 0.16, 2.6, 1.3, 0.8), at(busy(r, 700 * r.uniform(0.96, 1.04), 0.07), 0.03) * 0.8)
    return cut(room(r, mix(speaker(scrap, 3.0), thump(0.12, 230, 95, 0.03), smack(r, 0.04, 1200, 7000, 0.006) * 0.6), "tight"), 0.34, 0.1)


@sound("champions/wiretap_fall", "land")
def fall(r):
    # The reel runs down, it goes to its knees at 0.6 s and its head drops at 1.3 s, and the loose tape flaps round once or twice more.
    knees = mix(thump(0.28, 140, 55, 0.075) * 1.3, strike(r, "plate", 300, 0.3, 0.7, 0.35) * 0.6, smack(r, 0.05, 400, 3500, 0.012) * 0.6)
    head = mix(thump(0.3, 120, 48, 0.09) * 1.5, strike(r, "steel", 410, 0.6, 0.7, 0.6) * 0.7, key(r, 0.6))
    flap = smack(r, 0.03, 1300, 7000, 0.006) * 0.3
    return room(r, mix(reel(r, 1.25, 2.4, 0.22, 0.42), at(knees, 0.6), at(head, 1.3), at(flap, 1.5), at(flap, 1.68) * 0.7, at(flap, 1.92) * 0.45), "deck", 0.18)


@sound("champions/wiretap_death", "land")
def death(r):
    # The line goes dead: one last tone sags as the reel stops, the tape runs off the end and the key lets go.
    d = 1.0
    sag = speaker(tone(glide(d, TONE, 120)) * line(d, (0, 0), (0.01, 0.8), (0.7, 0.5), (d, 0)), 2.0)
    return cut(room(r, mix(key(r), sag * 0.7, reel(r, 0.9, 1.8, 0.15, 0.5), at(hiss(r, 0.6, 0.25), 0.7), at(key(r, 0.6), 1.15)), "deck", 0.18), 1.6, 0.4)
