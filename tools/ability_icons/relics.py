"""Relay gate relic icons (one per relic in data/relics/).

Same neon nebula look and helpers as gen.py. Relics use the double "spell"
rim plus a small gem at the top edge, so they read as their own kind of slot
next to items and abilities. Accent = the relic's own `color`, pushed to neon.
usage: python3 relics.py <svg_out_dir>   then   node render.js <svg_out_dir> art/relics
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen import svg, neon, S, L, F, DOT, HALO, RING, G  # noqa: E402

# The gem on the top rim that marks a relic.
GEM = ('<path d="M64,2 L74,12 L64,22 L54,12 Z" fill="VOID" stroke="ACC" stroke-width="2.5" filter="url(#g1)"/>'
       '<path d="M64,7 L69,12 L64,17 L59,12 Z" fill="WHT" filter="url(#g1)"/>')

ICONS = {
    # Marksman: a rail slug punching through the target into the one behind.
    "railcharge": ((1, 0.8, 0.35), "".join([
        RING(50, 70, 16, 3, "ACC"),
        RING(92, 70, 10, 2.5, "ACC", "4 3"),
        F('<path d="M14,66 L104,66 L114,70 L104,74 L14,74 Z"/>'),
        L('<path d="M20,58 L36,58 M20,82 L36,82"/>', 2),
        DOT(50, 70, 4, "ACC"),
    ])),
    # Mage: a lens ring around a collapsing spiral.
    "singularity_lens": ((0.85, 0.5, 1), "".join([
        HALO(64, 70, 30),
        RING(64, 70, 36, 3.5, "ACC"),
        RING(64, 70, 26, 1.5, "ACC", "3 5"),
        L('<path d="M64,70 m0,-18 a18,18 0 1 1 -16,10 a12,12 0 1 1 12,-4 a6,6 0 1 1 -4,8"/>', 2.5),
        DOT(64, 70, 4),
    ])),
    # Assassin: a blade with a dashed afterimage fading out behind it.
    "phase_drive": ((0.6, 0.6, 1), "".join([
        G(L('<path d="M64,30 L72,74 L64,86 L56,74 Z"/>', 2, "ACC"), "translate(-22 6)") ,
        G(L('<path d="M64,30 L72,74 L64,86 L56,74 Z" stroke-dasharray="3 4"/>', 1.5, "ACC"), "translate(-11 3)"),
        S('<path d="M64,28 L74,74 L64,88 L54,74 Z"/>', 3.5),
        L('<path d="M52,92 L76,92 M64,92 L64,106"/>', 3),
        L('<path d="M64,40 L64,76"/>', 1.6),
    ])),
    # Assassin: a coiled spring inside a refresh arrow (cooldowns snapping back).
    "reset_coil": ((1, 0.35, 0.55), "".join([
        L('<path d="M98,48 A40,40 0 1 0 104,78"/>', 3, "ACC"),
        F('<path d="M92,36 L108,46 L94,58 Z"/>', "ACC"),
        S('<path d="M44,50 L84,50 L44,62 L84,62 L44,74 L84,74 L44,86 L84,86" fill="none"/>', 3.5),
        L('<path d="M40,50 L48,50 M80,86 L88,86"/>', 3),
        DOT(64, 68, 3.5),
    ])),
    # Engage: an anchor with arrows pulling inward.
    "gravity_anchor": ((0.55, 0.45, 1), "".join([
        RING(64, 38, 7, 3),
        L('<path d="M64,45 L64,100 M50,56 L78,56"/>', 4),
        S('<path d="M36,82 Q40,104 64,104 Q88,104 92,82 L82,88 Q78,96 64,96 Q50,96 46,88 Z"/>', 3),
        L('<path d="M14,64 L28,64 M24,58 L30,64 L24,70 M114,64 L100,64 M104,58 L98,64 L104,70"/>', 2.5, "ACC"),
    ])),
    # Warden: a shield under a dome of field arcs.
    "bastion_field": ((0.4, 0.8, 1), "".join([
        L('<path d="M22,96 A44,44 0 0 1 106,96"/>', 2.5, "ACC"),
        L('<path d="M32,96 A34,34 0 0 1 96,96" stroke-dasharray="4 4"/>', 1.8, "ACC"),
        S('<path d="M64,44 L86,52 L86,74 Q86,92 64,104 Q42,92 42,74 L42,52 Z"/>', 3.5),
        L('<path d="M64,56 L64,94 M50,70 L78,70"/>', 2.2),
    ])),
    # Fighter: a glowing core with chevrons stacking upward.
    "momentum_core": ((1, 0.5, 0.35), "".join([
        HALO(64, 84, 22),
        S('<circle cx="64" cy="84" r="16"/>', 3.5),
        DOT(64, 84, 5),
        L('<path d="M44,56 L64,42 L84,56"/>', 3.5, "ACC"),
        L('<path d="M48,44 L64,32 L80,44"/>', 3),
        L('<path d="M52,32 L64,24 L76,32"/>', 2.2, "ACC"),
    ])),
    # Tank: overlapping hull plates, a hit glancing off as a shield arc.
    "hull_plating": ((0.7, 0.75, 0.85), "".join([
        S('<path d="M30,48 L70,40 L74,78 L34,86 Z"/>', 3),
        S('<path d="M52,58 L94,50 L98,90 L56,98 Z"/>', 3.5),
        L('<path d="M60,70 L90,64 M62,82 L92,76"/>', 1.8),
        L('<path d="M100,30 A40,40 0 0 1 112,62"/>', 2.5, "ACC"),
        DOT(100, 30, 3, "ACC"),
    ])),
    # Enchanter: a prism splitting a beam into speed streaks.
    "resonance_prism": ((0.5, 1, 0.75), "".join([
        L('<path d="M10,72 L42,72"/>', 3),
        S('<path d="M64,38 L90,92 L38,92 Z"/>', 3.5),
        L('<path d="M64,52 L78,84 L50,84 Z"/>', 1.4),
        L('<path d="M86,62 L118,48 M90,72 L120,72 M86,82 L118,96"/>', 3, "ACC"),
    ])),
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, (rgb, glyph) in ICONS.items():
        a = neon(*rgb)
        body = svg("S", a, glyph + GEM.replace("ACC", a).replace("VOID", "#0B0F1A").replace("WHT", "#F2F6FF"))
        open(os.path.join(out, name + ".svg"), "w").write(body)
    print("wrote", len(ICONS), "relic svgs")
