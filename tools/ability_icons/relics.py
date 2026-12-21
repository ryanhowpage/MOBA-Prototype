"""Relay gate relic icons (one per relic in data/relics/).

Lit Hull style, same materials and motif kit as gen_v2.py: matte paint and
steel with an ink outline, and only the energy parts glow. Relics keep the
double "spell" rim plus a small gem at the top edge, so they read as their own
kind of slot next to items and abilities. Accent = the relic's own `color`,
pushed to neon.
usage: python3 relics.py <svg_out_dir>   then   node render.js <svg_out_dir> art/relics
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_v2 import HALO, T, anchor, bevel, glow, ink, lamp, lines, neon, rim, rivets, spec, svg, two_tone, zap  # noqa: E402

# The gem on the top rim that marks a relic.
GEM = (ink('<path d="M64,1 L75,12 L64,23 L53,12 Z"/>', "url(#M)", 2.5)
       + glow('<path d="M64,6 L70,12 L64,18 L58,12 Z" fill="url(#E)"/>'))

SHIELD = "M64,42 L90,51 L90,74 Q90,95 64,108 Q38,95 38,74 L38,51 Z"
BLADE = "M64,24 L75,44 L72,82 L56,82 L53,44 Z"


def ghost(x, y, o):
    """An afterimage of the Phase Drive blade: tinted light, no steel."""
    return (f'<g transform="translate({x} {y})" opacity="{o}"><path d="{BLADE}" fill="ACC" fill-opacity="0.35" '
            f'stroke="ACC" stroke-width="2.5" stroke-linejoin="round"/></g>')


ICONS = {
    # Marksman: a rail slug punching through one plate on its way to the next.
    "railcharge": ((1, 0.8, 0.35), T("".join([
        zap("M14,58 L38,58 M10,70 L36,70 M14,82 L38,82", 1.6, 4),
        bevel(two_tone("M88,36 L100,32 L100,108 L88,104 Z", "url(#P)", 3, 94)),
        bevel(ink('<path d="M30,58 L52,58 L52,82 L30,82 Z"/>', "url(#C)", 3)),
        bevel(two_tone("M52,56 L82,56 Q104,60 116,70 Q104,80 82,84 L52,84 Z", "url(#M)", 3, 70, True)),
        lines("M60,57 L60,83 M38,59 L38,81", 2),
        spec("M66,62 L84,62 Q94,64 101,67"),
        glow('<path d="M90,50 L84,40 M98,48 L104,38 M90,92 L84,102 M98,94 L104,104" stroke="ACC" stroke-width="3" fill="none"/>'),
    ]), 0, 0, 0, 0.88)),
    # Mage: a steel lens ring with light bending into a black core.
    "singularity_lens": ((0.85, 0.5, 1), "".join([
        bevel(ink('<circle cx="64" cy="70" r="41"/>', "url(#M)", 3)),
        ink('<circle cx="64" cy="70" r="31"/>', "url(#Pd)", 2.5),
        HALO(64, 70, 34),
        rivets([(64, 34), (64, 106), (28, 70), (100, 70)], 2.6),
        zap("M39,78 Q42,48 68,48 Q88,50 88,70 M89,62 Q86,92 60,92 Q40,90 40,70", 1.8, 5),
        glow('<ellipse cx="64" cy="70" rx="24" ry="7" fill="none" stroke="ACC" stroke-width="4" transform="rotate(-20 64 70)"/>'),
        '<circle cx="64" cy="70" r="12" fill="#05070D" stroke="#FFFFFF" stroke-width="2"/>',
        glow('<path d="M53,75 Q64,79 75,66" fill="none" stroke="#FFFFFF" stroke-width="2.4"/>'),
    ])),
    # Assassin: a blade that has already left its afterimages behind.
    "phase_drive": ((0.6, 0.6, 1), T("".join([
        ghost(-30, 4, 0.45), ghost(-16, 2, 0.75),
        bevel(two_tone(BLADE, "url(#M)", 3)),
        zap("M64,38 L64,76", 1.4, 3.5),
        bevel(ink('<rect x="46" y="81" width="36" height="8" rx="3"/>', "url(#P)", 3)),
        bevel(ink('<rect x="59" y="89" width="10" height="19" rx="3"/>', "url(#Md)", 3)),
        lines("M60,95 L68,95 M60,101 L68,101", 1.6, 0.8, "ACC"),
    ]), 8, 7, 14, 0.94)),
    # Engage: an anchor with everything around it dragged inward.
    "gravity_anchor": ((0.55, 0.45, 1), T("".join([
        HALO(64, 74, 44),
        T(bevel(anchor()), 0, 6, 0, 0.86),
        zap("M10,58 L25,58 M19,50 L27,58 L19,66 M118,58 L103,58 M109,50 L101,58 L109,66", 2, 5),
    ]), 0, 1, 0, 0.94)),
    # Warden: a painted shield standing inside its field dome.
    "bastion_field": ((0.4, 0.8, 1), "".join([
        '<path d="M16,102 A48,62 0 0 1 112,102 Z" fill="ACC" opacity="0.16"/>',
        zap("M16,102 A48,62 0 0 1 112,102", 1.8, 5),
        bevel(two_tone(SHIELD, "url(#P)", 3.5)),
        rim("M45,56 L64,49 L83,56"),
        ink('<path d="M59,58 L69,58 L69,69 L80,69 L80,79 L69,79 L69,94 L59,94 L59,79 L48,79 L48,69 L59,69 Z"/>', "url(#W)", 2.5),
        glow('<ellipse cx="64" cy="106" rx="46" ry="5" fill="none" stroke="ACC" stroke-width="2.5"/>'),
    ])),
    # Fighter: a caged reactor core throwing its charge upward.
    "momentum_core": ((1, 0.5, 0.35), "".join([
        zap("M42,52 L64,34 L86,52", 2.6, 7),
        zap("M49,38 L64,26 L79,38", 1.8, 5),
        bevel(ink('<path d="M34,70 L48,56 L80,56 L94,70 L94,94 L80,108 L48,108 L34,94 Z"/>', "url(#P)", 3.5)),
        ink('<circle cx="64" cy="82" r="20"/>', "url(#Md)", 3),
        glow('<circle cx="64" cy="82" r="13" fill="url(#E)"/>'),
        bevel(ink('<path d="M44,78 L84,78 L84,86 L44,86 Z M60,62 L68,62 L68,70 L60,70 Z M60,94 L68,94 L68,102 L60,102 Z"/>', "url(#M)", 2)),
        glow('<circle cx="64" cy="82" r="6" fill="#FFFFFF"/>'),
        rivets([(45, 67), (83, 67), (45, 97), (83, 97)], 2.4),
    ])),
    # Tank: overlapping armor plates with a hit glancing off the top one.
    "hull_plating": ((0.7, 0.75, 0.85), T("".join([
        bevel(two_tone("M20,50 L58,38 L64,78 L26,92 Z", "url(#Md)", 3.5, 66, True)),
        rivets([(28, 55), (32, 82)], 2.4),
        bevel(two_tone("M40,62 L88,48 L96,92 L48,108 Z", "url(#P)", 3.5, 80, True)),
        rim("M46,65 L85,54"),
        lines("M45,84 L92,70", 2.4),
        rivets([(48, 71), (83, 60), (54, 99), (88, 87)], 2.8),
        zap("M116,26 L92,46 L112,60", 2, 6),
        glow('<path d="M92,34 L96,42 L105,42 L98,48 L101,57 L92,52 L83,57 L86,48 L79,42 L88,42 Z" fill="#FFFFFF"/>'),
    ]), 0, 0, 0, 0.94)),
    # Enchanter: a prism splitting one beam into three.
    "resonance_prism": ((0.5, 1, 0.75), T("".join([
        zap("M8,78 L44,72", 2.2, 6),
        zap("M82,64 L120,46 M86,74 L122,72 M90,84 L120,98", 2.2, 6),
        bevel(ink('<path d="M64,30 L102,100 L26,100 Z"/>', "url(#M)", 3.5)),
        ink('<path d="M64,46 L89,92 L39,92 Z"/>', "url(#Gl)", 2.5),
        '<path d="M64,46 L64,92 L39,92 Z" fill="#FFFFFF" opacity="0.18"/>',
        glow('<path d="M46,78 L64,70 L84,66 M64,70 L86,76 M64,70 L84,86" fill="none" stroke="#FFFFFF" stroke-width="2"/>'),
        lamp(64, 70, 4),
        ink('<rect x="22" y="98" width="84" height="8" rx="3"/>', "url(#P)", 3),
    ]), 0, 2, 0, 0.84)),
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, (rgb, glyph) in ICONS.items():
        a = neon(*rgb)
        body = svg("S", a, glyph + GEM)
        open(os.path.join(out, name + ".svg"), "w").write(body)
    print("wrote", len(ICONS), "relic svgs")
