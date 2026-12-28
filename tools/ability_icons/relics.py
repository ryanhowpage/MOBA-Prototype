"""Relay gate relic icons (one per relic in data/relics/).

Lit Hull style, drawn with the shapes in tools/item_icons/lit_hull.py. Relics keep the
double "spell" rim plus a small gem at the top edge, so they read as their own
kind of slot next to items and abilities. Accent = the relic's own `color`,
pushed to neon.
usage: python3 relics.py <svg_out_dir>   then   node ../item_icons/render.js <svg_out_dir> art/relics
"""
import os
import sys

_here = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [_here, os.path.join(_here, "..", "item_icons")]
from gen_v2 import glow, ink, neon, svg  # noqa: E402
from lit_hull import COPPER, DARK, INK, LIGHT, STEEL, WHITE, cross, disc, dot, edge, light, paint, plate, turn  # noqa: E402

# The gem on the top rim that marks a relic.
GEM = (ink('<path d="M64,1 L75,12 L64,23 L53,12 Z"/>', "url(#M)", 2.5)
       + glow('<path d="M64,6 L70,12 L64,18 L58,12 Z" fill="url(#E)"/>'))

ICONS = {
    # Marksman: one slug through two plates.
    "railcharge": ((1, 0.8, 0.35),
        edge("M14 58H30M12 72H26M14 86H30", "ACC", 6)
        + plate("M50 28L66 34V56L60 72L66 88V110L50 116Z", STEEL) + plate("M80 28L96 34V56L90 72L96 88V110L80 116Z", STEEL)
        + paint("M54 35L60 37V54L54 66ZM84 35L90 37V54L84 66Z", LIGHT)
        + plate("M28 56H82Q104 58 116 72Q104 86 82 88H28Z", "ACC")
        + paint("M32 60H82Q96 62 104 68H32Z", WHITE)
        + plate("M28 56H42V88H28Z", COPPER, 3)),
    # Mage: light bends into a black core.
    "singularity_lens": ((0.85, 0.5, 1),
        disc(64, 72, 41, STEEL) + disc(64, 72, 31, DARK, 3)
        + edge("M31 60A35 35 0 0 1 54 39", LIGHT, 5)
        + edge("M38 78Q36 50 64 48Q86 48 88 66M90 66Q92 94 64 96Q42 96 40 78", "ACC", 8)
        + edge("M44 70Q46 54 64 54M84 74Q82 90 64 90", WHITE, 4)
        + disc(64, 72, 13, INK, 3) + edge("M52 77Q64 88 76 77", WHITE, 4)),
    # Assassin: the blade and the afterimages it left.
    "phase_drive": ((0.6, 0.6, 1), turn(
        '<g opacity="0.4">' + plate("M20 84V50L31 30L42 50V84Z", "ACC", 3) + '</g><g opacity="0.75">'
        + plate("M38 86V46L50 24L62 46V86Z", "ACC", 3) + "</g>"
        + plate("M60 88V40L74 14L88 40V88Z", "#b9c7d2") + paint("M64 85V42L74 24V85Z", LIGHT)
        + plate("M50 86H98V97H50Z", "ACC") + plate("M65 97H83V118H65Z", DARK), 20, 2, 8, 0.86)),
    # Engage: an anchor that drags everything in.
    "gravity_anchor": ((0.55, 0.45, 1),
        edge("M12 50H30M22 40L32 50L22 60M116 50H98M106 40L96 50L106 60", INK, 13)
        + edge("M12 50H30M22 40L32 50L22 60M116 50H98M106 40L96 50L106 60", "ACC", 7)
        + disc(64, 38, 12, STEEL) + dot(64, 38, 5, INK)
        + plate("M56 48H72V94Q84 90 90 80L82 76L106 66L108 92L100 86Q88 108 64 116Q40 108 28 86L20 92L22 66L46 76L38 80Q44 90 56 94Z", STEEL)
        + paint("M59 51H65V104Q48 100 37 84L41 82Q48 94 59 98Z", LIGHT)
        + plate("M46 54H82V65H46Z", "ACC", 3)),
    # Warden: one dome over the team's shield.
    "bastion_field": ((0.4, 0.8, 1),
        '<path d="M14 104Q14 32 64 32Q114 32 114 104Z" fill="ACC" opacity="0.28"/>'
        + edge("M14 102Q14 32 64 32Q114 32 114 102", INK, 13) + edge("M14 102Q14 32 64 32Q114 32 114 102", "ACC", 7)
        + edge("M22 82Q28 48 52 41", WHITE, 4)
        + plate("M64 44L92 54V76Q90 98 64 112Q38 98 36 76V54Z", STEEL)
        + paint("M40 57L64 49V106Q42 94 40 76Z", LIGHT)
        + cross(64, 77, 17, "ACC")),
    # Fighter: a core that climbs as it takes hits.
    "momentum_core": ((1, 0.5, 0.35),
        edge("M40 46L64 28L88 46M40 62L64 44L88 62", INK, 14) + edge("M40 46L64 28L88 46M40 62L64 44L88 62", "ACC", 8)
        + plate("M44 58H84L102 74V98L84 114H44L26 98V74Z", STEEL)
        + edge("M46 63H81", LIGHT, 4)
        + disc(64, 87, 19, DARK, 3) + disc(64, 87, 12, "ACC", 3) + dot(61, 84, 5, WHITE)),
    # Tank: a hull plate that turns the hit aside.
    "hull_plating": ((0.7, 0.75, 0.85),
        turn(plate("M34 26H104V86H34Z", DARK) + plate("M20 42H92V104H20Z", STEEL)
             + paint("M25 47H87V56H25Z", LIGHT)
             + "".join(dot(x, y, 4.5, INK) for x, y in ((31, 65), (81, 65), (31, 94), (81, 94))), -10, 0, 6, 0.94)
        + plate("M88 26L93 46L112 38L101 55L118 66L98 67L96 88L85 72L68 82L77 64L62 52L82 50Z", WHITE, 3)
        + dot(89, 59, 7, "#ffd27a")),
    # Enchanter: one beam in, three out.
    "resonance_prism": ((0.5, 1, 0.75),
        edge("M12 92L46 80", WHITE, 7)
        + edge("M82 66L114 48M86 78L116 74M90 90L114 100", INK, 13) + edge("M82 66L114 48M86 78L116 74M90 90L114 100", "ACC", 7)
        + plate("M64 28L104 110H24Z", "ACC")
        + paint("M64 39L66 104H33Z", WHITE) + paint("M67 42L97 104H71Z", "#23795a")
        + edge("M42 86L64 74L88 78", INK, 4)),
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, (rgb, glyph) in ICONS.items():
        a = neon(*rgb)
        body = svg("S", a, glyph + GEM)
        open(os.path.join(out, name + ".svg"), "w").write(body)
    print("wrote", len(ICONS), "relic svgs")
