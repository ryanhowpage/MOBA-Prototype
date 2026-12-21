"""Team Ordnance icons (Recon Satellite, Supply Pod, Rail Strike, Siege Walker).

Lit Hull style, same materials and motif kit as gen_v2.py, with the bright R frame.
usage: python3 calldowns.py <svg_out_dir>   then   node render.js <svg_out_dir> art/calldowns
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_v2 import HALO, T, bevel, glow, ink, lamp, lines, rim, rivets, spec, svg, two_tone, zap  # noqa: E402


def panel(x):
    """One solar wing: painted cells in a steel frame."""
    return (bevel(ink(f'<rect x="{x}" y="44" width="30" height="24" rx="2"/>', "url(#M)", 3))
            + f'<rect x="{x + 3}" y="47" width="24" height="18" fill="url(#P)"/>'
            + lines(f"M{x + 11},47 L{x + 11},65 M{x + 19},47 L{x + 19},65 M{x + 3},56 L{x + 27},56", 1.6, 0.9))


ICONS = {
    # Satellite with solar wings, its scan cone sweeping the ground.
    "recon_satellite": ("#55E0FF", "".join([
        '<path d="M60,62 L24,108 L104,108 Z" fill="ACC" opacity="0.22"/>',
        glow('<ellipse cx="64" cy="106" rx="40" ry="7" fill="none" stroke="ACC" stroke-width="3"/>'
             '<ellipse cx="64" cy="106" rx="20" ry="3.5" fill="none" stroke="#FFFFFF" stroke-width="1.8"/>'),
        T("".join([
            ink('<path d="M44,53 L84,53 L84,59 L44,59 Z"/>', "url(#Md)", 2.5),
            panel(14), panel(84),
            bevel(two_tone("M50,38 L78,38 L82,44 L82,68 L76,74 L52,74 L46,68 L46,44 Z", "url(#W)", 3.5)),
            ink('<circle cx="64" cy="57" r="10"/>', "url(#Md)", 2.5),
            lamp(64, 57, 5),
            ink('<path d="M61,38 L61,28 L67,28 L67,38 Z"/>', "url(#M)", 2),
            lamp(64, 25, 2.5),
        ]), 0, -10, -16, 0.92),
    ])),
    # Armored drop pod under its chute, over a landing ring.
    "supply_pod": ("#6CFF9A", "".join([
        glow('<ellipse cx="64" cy="108" rx="30" ry="6" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="9 6"/>'),
        lines("M26,46 L52,68 M102,46 L76,68 M50,46 L58,66 M78,46 L70,66", 2.2, 1, "#A3AEC2"),
        bevel(ink('<path d="M22,48 Q24,16 64,14 Q104,16 106,48 Q96,40 85,48 Q75,40 64,48 Q53,40 43,48 Q32,40 22,48 Z"/>', "url(#P)", 3.5)),
        lines("M43,47 Q46,24 64,15 Q82,24 85,47", 2),
        spec("M32,34 Q38,23 50,20"),
        bevel(two_tone("M50,64 L78,64 L85,72 L85,94 L76,104 L52,104 L43,94 L43,72 Z", "url(#M)", 3.5, 66)),
        ink('<path d="M60,72 L68,72 L68,80 L76,80 L76,88 L68,88 L68,96 L60,96 L60,88 L52,88 L52,80 L60,80 Z"/>', "url(#E)", 2),
    ])),
    # Rail slug driving straight down into its target, ground cracking.
    "rail_strike": ("#FF5A5A", T("".join([
        HALO(64, 92, 38),
        glow('<ellipse cx="64" cy="94" rx="44" ry="15" fill="none" stroke="ACC" stroke-width="3.5"/>'
             '<path d="M64,72 L64,82 M64,106 L64,116 M12,94 L26,94 M102,94 L116,94" stroke="ACC" stroke-width="4" fill="none"/>'),
        '<path d="M52,10 L76,10 L72,70 L56,70 Z" fill="ACC" opacity="0.4"/>',
        zap("M64,10 L64,44 M50,14 L52,40 M78,14 L76,40", 2, 6),
        ink('<path d="M40,96 L52,86 L48,78 L60,84 L64,74 L70,84 L82,78 L77,87 L90,96 L74,100 L64,104 L54,100 Z"/>', "url(#Md)", 2.5),
        bevel(two_tone("M54,40 L74,40 L76,72 L64,96 L52,72 Z", "url(#M)", 3.5)),
        ink('<path d="M53,46 L75,46 L75.6,56 L52.6,56 Z"/>', "url(#C)", 2.5),
        glow('<path d="M64,82 L69,91 L64,102 L59,91 Z" fill="#FFFFFF"/>'),
    ]), 0, 1, 0, 0.86)),
    # Heavy two-legged walker with a siege cannon.
    "siege_walker": ("#FFB040", T("".join([
        glow('<ellipse cx="60" cy="110" rx="40" ry="4" fill="ACC" opacity="0.45"/>'),
        bevel(ink('<path d="M72,64 L84,68 L92,86 L84,90 L88,102 L98,104 L98,110 L72,110 L74,102 L76,86 Z"/>', "url(#Md)", 3)),
        bevel(ink('<path d="M36,64 L50,66 L46,84 L52,102 L60,104 L60,110 L30,110 L32,104 L38,102 L32,84 Z"/>', "url(#M)", 3)),
        ink('<circle cx="39" cy="84" r="5.5"/><circle cx="84" cy="88" r="5"/>', "url(#C)", 2.5),
        bevel(ink('<path d="M82,38 L114,38 L114,35 L121,35 L121,53 L114,53 L114,50 L82,50 Z"/>', "url(#M)", 3)),
        lines("M94,39 L94,49 M104,39 L104,49", 2),
        bevel(two_tone("M28,38 L40,26 L78,26 L90,38 L90,58 L80,70 L36,70 L24,56 Z", "url(#P)", 3.5, 50, True)),
        ink('<path d="M42,26 L46,16 L62,16 L66,26 Z"/>', "url(#Md)", 2.5),
        rim("M33,38 L42,30 L76,30"),
        ink('<path d="M56,38 L80,38 L80,48 L60,48 Z"/>', "url(#Md)", 2.5),
        lamp(70, 43, 3.5),
        rivets([(34, 48), (34, 58), (44, 63), (76, 63)], 2.2),
    ]), -3, 0, 0, 0.84)),
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, (accent, glyph) in ICONS.items():
        open(os.path.join(out, name + ".svg"), "w").write(svg("R", accent, glyph))
    print("wrote", len(ICONS), "calldown svgs")
