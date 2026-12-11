"""Team calldown icons (Recon Satellite, Supply Pod, Rail Strike, Siege Walker).

Same neon nebula look and helpers as gen.py, with the bright R frame.
usage: python3 calldowns.py <svg_out_dir>   then   node render.js <svg_out_dir> art/calldowns
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen import svg, S, L, F, DOT, HALO, RING, G  # noqa: E402

ICONS = {
    # Satellite with solar wings over a ground scan sweep.
    "recon_satellite": ("#55E0FF", "".join([
        L('<path d="M24,104 A52,52 0 0 1 104,104" />', 2, "ACC"),
        L('<path d="M38,104 A36,36 0 0 1 90,104" />', 2, "ACC"),
        L('<path d="M64,104 L64,70" stroke-dasharray="3 5"/>', 2),
        G(S('<rect x="54" y="36" width="20" height="20" rx="3"/>', 3.5)
          + S('<rect x="24" y="39" width="24" height="14" rx="2"/><rect x="80" y="39" width="24" height="14" rx="2"/>', 3)
          + L('<path d="M30,39 L30,53 M36,39 L36,53 M42,39 L42,53 M86,39 L86,53 M92,39 L92,53 M98,39 L98,53"/>', 1.5)
          + L('<path d="M48,46 L54,46 M74,46 L80,46"/>', 2.5)
          + DOT(64, 46, 3.5), "rotate(-18 64 46)"),
    ])),
    # Drop pod under a chute, with a landing flare ring.
    "supply_pod": ("#6CFF9A", "".join([
        L('<path d="M30,44 Q64,8 98,44 Z" />', 2.5, "ACC"),
        L('<path d="M34,44 L56,70 M94,44 L72,70 M64,40 L64,68"/>', 1.6),
        RING(64, 106, 16, 2, "ACC", "4 4"),
        S('<path d="M50,68 L78,68 L82,100 L46,100 Z"/>', 3.5),
        L('<path d="M48,82 L80,82 M64,70 L64,98"/>', 2),
        DOT(64, 82, 3.2),
    ])),
    # Rail beam striking down into a target reticle.
    "rail_strike": ("#FF5A5A", "".join([
        HALO(64, 86, 30),
        RING(64, 86, 26, 2.5, "ACC"),
        RING(64, 86, 14, 2, "ACC", "4 4"),
        L('<path d="M64,56 L64,64 M64,108 L64,116 M34,86 L42,86 M86,86 L94,86"/>', 2.5, "ACC"),
        F('<path d="M58,12 L70,12 L67,84 L61,84 Z"/>'),
        L('<path d="M52,12 L76,12"/>', 3),
        DOT(64, 86, 5),
    ])),
    # Heavy two-legged walker with a siege cannon.
    "siege_walker": ("#FFB040", "".join([
        S('<path d="M40,40 L86,40 L94,62 L34,62 Z"/>', 3.5),
        S('<rect x="86" y="46" width="26" height="8" rx="2"/>', 3),
        L('<path d="M48,62 L42,84 L50,106 M78,62 L86,84 L78,106"/>', 4, "ACC"),
        L('<path d="M40,106 L58,106 M70,106 L88,106"/>', 3.5),
        L('<path d="M50,50 L64,50"/>', 2.5),
        DOT(72, 50, 3.5),
        DOT(42, 84, 3, "ACC"), DOT(86, 84, 3, "ACC"),
    ])),
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, (accent, glyph) in ICONS.items():
        open(os.path.join(out, name + ".svg"), "w").write(svg("R", accent, glyph))
    print("wrote", len(ICONS), "calldown svgs")
