"""Writes the new-look sounds (kits/*.py, made with studio.py).

Run:  python3 tools/sfx_gen/build.py [--new] [kit or sound name ...]
      --new writes only the files that are missing (new takes and new sounds)

Each file in kits/ owns the sounds it lists and nothing else, so two people
can work on two Voyagers at once. A sound is a function of its own random
generator, registered with @sound(name, kind, takes, loop):

  name   the file under audio/sfx/, without .wav
  kind   how loud it is: a row of LEVEL, or a loudness of its own (studio.loudness)
  takes  how many versions; the extra ones are <name>_v2.wav, <name>_v3.wav
         and the game picks one at random, never the same twice in a row
         Sounds a match repeats a lot get more takes than their kit asks for
         (OFTEN below); those extra ones are also played a little differently
         (studio.vary), as a second swing of the same hammer would be.
  loop   seamless loop (its .wav.import gets loop_mode 2)
  silent_tail   seconds of authored silence at the end of a one-shot

A higher tier skin's sounds are a kit in kits/skins/, one file per skin, named
"skins/<skin id>_<slot>" (visuals/skin_kit.gd).
"""
import importlib
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.join(HERE, "..", "..")

## Loudness by kind of sound, so nothing sticks out of a fight. How loud each
## kind plays in the game is the MIX table in core/audio.gd.
LEVEL = {"cast": -12.0, "ult": -11.0, "land": -11.0, "ult_land": -9.5, "attack": -12.5, "hit": -13.0,
         "soft": -14.0, "step": -15.0, "loop": -20.0}

## How many takes the most repeated sounds have, counted in bot matches: the
## first row that matches a name counts, and a kit that asks for more keeps its own.
OFTEN = [
    (r"minions/(melee|caster)_attack", 8), (r"minions/(melee|caster)_hit", 8),
    (r"minions/(melee|caster)_death", 6), (r"hit|hit_champion", 6), (r"hits/\w+", 5),
    (r"hit_structure|cannon_shot|tower_shot", 5), (r"crit_\w+|stun_hit|tower_shot_\w+", 4),
    (r"attacks/(?!hit_)\w+", 5), (r"attacks/hit_\w+", 3),
    (r"champions/\w+_c?q", 3), (r"champions/\w+_c?[we]", 2), (r"champions/\w+_[qwe]_land", 2),
    (r"champions/\w+_(c?r|r_land|r_release|r_condense|[rwe]\d)", 2),
    (r"champions/\w+_[qwer]_impact", 3), (r"champions/beepis_passive_double_shot", 4),
    (r"champions/beepis_passive_double_shot_fire", 4), (r"champions/bloom_passive_heal_near_target", 3),
    (r"monsters/\w+_hit", 3),
]

SOUNDS = {}

# Kits import `build`; this file run as a script is `__main__` (or
# `__mp_main__` in a worker on Windows), so they all share one table.
sys.modules.setdefault("build", sys.modules[__name__])


def sound(name, kind="cast", takes=1, loop=False, silent_tail=0.0):
    def add(fn):
        SOUNDS[name] = dict(fn=fn, lufs=LEVEL.get(kind, kind), takes=takes, loop=loop, silent_tail=silent_tail,
                            kit=fn.__module__.split(".")[-1])
        return fn
    return add


def load_kits():
    for f in sorted(os.listdir(os.path.join(HERE, "kits"))):
        if f.endswith(".py") and not f.startswith("_"):
            importlib.import_module("kits." + f[:-3])
    # Higher tier skins: skins/<skin>_<slot>, and _2 or _3 after it for a form's own.
    skins = os.path.join(HERE, "kits", "skins")
    for f in sorted(os.listdir(skins)) if os.path.isdir(skins) else []:
        if f.endswith(".py") and not f.startswith("_"):
            importlib.import_module("kits.skins." + f[:-3])
    return SOUNDS


def takes_of(name):
    s = SOUNDS[name]
    if not s["loop"] and not s["silent_tail"]:
        for pattern, n in OFTEN:
            if re.fullmatch(pattern, name):
                return max(n, s["takes"])
    return s["takes"]


def owned():
    """Every file name (under audio/sfx/, no .wav) a kit makes, extra takes too."""
    out = set()
    for name in load_kits():
        out.update(files_of(name, takes_of(name)))
    return out


def files_of(name, takes):
    return [name] + ["%s_v%d" % (name, i) for i in range(2, takes + 1)]


def make(name, new_only=False):
    import studio
    if not SOUNDS:  # a fresh worker process
        load_kits()
    s = SOUNDS[name]
    for i, f in enumerate(files_of(name, takes_of(name))):
        path = os.path.join(ROOT, "audio", "sfx", f + ".wav")
        if new_only and os.path.exists(path):
            continue
        x = s["fn"](studio.rng_for(f))
        if i >= s["takes"]:
            x = studio.vary(studio.rng_for(f + " vary"), x, i)
        if s["loop"]:
            x = studio.master_loop(x, s["lufs"])
        else:
            x = studio.master(x, s["lufs"], silent_tail=s["silent_tail"])
        os.makedirs(os.path.dirname(path), exist_ok=True)
        studio.write(path, x)
        if s["loop"]:
            _mark_loop(path + ".import")
    return name


def _mark_loop(path):
    """Godot reads the loop from the .import file, made by its first import."""
    if os.path.exists(path):
        t = open(path, encoding="utf-8").read()
        open(path, "w", encoding="utf-8", newline="\n").write(t.replace("edit/loop_mode=0", "edit/loop_mode=2"))


def main():
    from concurrent.futures import ProcessPoolExecutor
    load_kits()
    new_only = "--new" in sys.argv
    want = [a for a in sys.argv[1:] if a != "--new"]
    names = [n for n, s in SOUNDS.items() if not want or s["kit"] in want or n in want or n.split("/")[-1] in want]
    if not names:
        sys.exit("nothing called %s" % want)
    with ProcessPoolExecutor() as pool:
        for n in pool.map(make, names, [new_only] * len(names)):
            print("wrote", n)


if __name__ == "__main__":
    main()
