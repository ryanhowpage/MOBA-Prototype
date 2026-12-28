"""Team Ordnance icons (Recon Satellite, Supply Pod, Rail Strike, Siege Walker).

Lit Hull style, drawn with the shapes in tools/item_icons/lit_hull.py, with the bright R frame.
usage: python3 calldowns.py <svg_out_dir>   then   node ../item_icons/render.js <svg_out_dir> art/calldowns
"""
import os
import sys

_here = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [_here, os.path.join(_here, "..", "item_icons")]
from gen_v2 import svg  # noqa: E402
from lit_hull import COPPER, DARK, INK, LIGHT, STEEL, WHITE, cross, disc, dot, edge, light, paint, plate, turn  # noqa: E402

ICONS = {
    # The scan cone falls from the dish.
    "recon_satellite": ("#55E0FF",
        '<path d="M58 62L22 110H106Z" fill="ACC" opacity="0.4"/>' + edge("M24 109H104", "ACC", 6)
        + turn("".join(plate(f"M{x} 34H{x + 32}V64H{x}Z", "ACC") + edge(f"M{x + 11} 36V62M{x + 21} 36V62M{x + 3} 49H{x + 29}", INK, 3) for x in (12, 84))
               + plate("M40 44H88V54H40Z", DARK, 3)
               + plate("M50 24H78V66L70 76H58L50 66Z", STEEL) + paint("M54 28H61V68L54 62Z", LIGHT)
               + disc(66, 50, 9, WHITE, 3) + dot(66, 50, 4, INK), -14, 0, -4, 0.94)),
    # An armored pod under its chute.
    "supply_pod": ("#6CFF9A",
        edge("M24 48L50 74M104 48L78 74M64 48V72", INK, 9) + edge("M24 48L50 74M104 48L78 74M64 48V72", LIGHT, 4)
        + plate("M16 50Q18 14 64 14Q110 14 112 50Q98 40 88 50Q76 40 64 50Q52 40 40 50Q30 40 16 50Z", "ACC")
        + paint("M22 42Q26 22 52 18Q40 28 38 43Q30 38 22 42Z", WHITE)
        + edge("M64 18V46", "#2c7f4b", 5)
        + plate("M48 66H80L90 76V102L80 112H48L38 102V76Z", STEEL) + paint("M50 70H58V108H50L42 100V78Z", LIGHT)
        + cross(66, 90, 15, "ACC")),
    # A slug driven straight down into the mark.
    "rail_strike": ("#FF5A5A",
        '<path d="M46 12H82L76 70H52Z" fill="ACC" opacity="0.5"/>' + edge("M44 14V40M84 14V40", "ACC", 5)
        + edge("M22 84A44 16 0 1 0 106 84", INK, 15) + edge("M22 84A44 16 0 1 0 106 84", "ACC", 8)
        + plate("M30 78L46 80L38 62L54 74L64 60L74 74L90 62L82 80L98 78L86 92L64 106L42 92Z", COPPER, 3)
        + plate("M50 18H78V64L64 98L50 64Z", STEEL) + paint("M54 22H62V88L54 64Z", LIGHT)
        + plate("M49 32H79V44H49Z", "ACC", 3)),
    # Two legs and one big gun.
    "siege_walker": ("#FFB040",
        plate("M36 66H54L48 84L56 102V112H26V104L32 98L26 82Z", STEEL) + plate("M70 66H88L98 84L92 98L100 104V112H72V102L78 86Z", DARK)
        + disc(39, 82, 6, COPPER, 3) + disc(86, 84, 6, COPPER, 3)
        + plate("M80 34H106V28H116V58H106V52H80Z", STEEL) + edge("M85 39H104", LIGHT, 4)
        + plate("M18 40L34 22H78L92 38V60L80 74H32L18 60Z", "ACC")
        + paint("M23 41L36 27H76L80 32H40L29 45V60L23 57Z", WHITE)
        + plate("M52 40H84V54H58Z", DARK, 3) + light("M66 47H76")),
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, (accent, glyph) in ICONS.items():
        open(os.path.join(out, name + ".svg"), "w").write(svg("R", accent, glyph))
    print("wrote", len(ICONS), "calldown svgs")
