"""Generate Ryan's Relay item icons as SVG (neon nebula style)."""
import sys, os, json

# One color per class theme. None of them is a team color (cyan, amber, blue, red).
ACC = {"marksman": "#C4F25A", "fighter": "#5FF0D2", "assassin": "#9C7BFF", "mage": "#E36BFF",
       "enchanter": "#FF8CC6", "tank": "#4FE07A", "engage": "#FFE45C", "warden": "#DCE3F2", "shared": "#F2E2C4"}
VOID, HULL, LINE, WHITE = "#0B0F1A", "#141D30", "#2A3550", "#F2F6FF"

def fill_of(a):
    """Body color: the theme color mixed 38% into the void, so shapes read as solid."""
    r, g, b = (int(a[i:i + 2], 16) for i in (1, 3, 5))
    v = (0x0B, 0x0F, 0x1A)
    mix = [round(v[j] + (c - v[j]) * 0.38) for j, c in enumerate((r, g, b))]
    return "#%02X%02X%02X" % tuple(mix)

def frame(tier, a):
    out = [f'<rect x="4" y="4" width="120" height="120" rx="18" fill="{VOID}" stroke="{LINE}" stroke-width="2"/>',
           f'<circle cx="64" cy="64" r="62" fill="url(#tint)"/>',
           f'<ellipse cx="30" cy="26" rx="44" ry="26" fill="url(#neb)" opacity="0.7"/>',
           '<g fill="#E8ECF4" opacity="0.7"><circle cx="22" cy="96" r="0.9"/><circle cx="104" cy="20" r="1.1"/><circle cx="92" cy="40" r="0.7"/><circle cx="18" cy="24" r="0.8"/><circle cx="60" cy="112" r="0.7"/></g>']
    if tier == "consumable":
        # Consumables: a thin outline with a bright notch in each corner, like a stamped canister label.
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="1.5" stroke-dasharray="2 5" opacity="0.6"/>')
        for x, y in ((14, 14), (114, 14), (114, 114), (14, 114)):
            out.append(f'<circle cx="{x}" cy="{y}" r="2.2" fill="{a}" opacity="0.85"/>')
    elif tier == "starter":
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="1.5" stroke-dasharray="6 6" opacity="0.55"/>')
    elif tier == "advanced":
        # Advanced (middle tier): a solid glowing outline, no corner brackets (those mark completed items).
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="2" opacity="0.7" filter="url(#g1)"/>')
    elif tier == "component":
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="1.5" opacity="0.5"/>')
    else:
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="2.5" opacity="0.85" filter="url(#g1)"/>')
        for x, y, r in ((8, 8, 0), (120, 8, 90), (120, 120, 180), (8, 120, 270)):
            out.append(f'<path d="M0,14 L0,0 L14,0" transform="translate({x},{y}) rotate({r})" fill="none" stroke="{WHITE}" stroke-width="2.5" opacity="0.9"/>')
    return "\n".join(out)

def svg(tier, cat, glyph, fit=1.0):
    a = ACC[cat]
    body = glyph.replace("FILL", fill_of(a)).replace("ACC", a).replace("WHT", WHITE).replace("VOID", VOID).replace("HULL", HULL)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="2.4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="g2" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="5"/></filter>
<radialGradient id="neb"><stop offset="0" stop-color="#7A5CC2" stop-opacity="0.45"/><stop offset="1" stop-color="#7A5CC2" stop-opacity="0"/></radialGradient>
<radialGradient id="tint"><stop offset="0" stop-color="{a}" stop-opacity="0.30"/><stop offset="0.7" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
<radialGradient id="core"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="{a}" stop-opacity="0.9"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
</defs>
{frame(tier, a)}
<g stroke-linejoin="round" stroke-linecap="round" transform="translate(64,64) scale({1.08 * fit:.4f}) translate(-64,-64)">
{body}
</g>
</svg>'''

# Shape helpers: S = dark body with glowing accent edge
def S(el):
    return f'<g fill="FILL" stroke="ACC" stroke-width="4" filter="url(#g1)">{el}</g>'
def L(el, w=2.5, col="WHT"):  # bright line detail
    return f'<g fill="none" stroke="{col}" stroke-width="{w}" filter="url(#g1)">{el}</g>'
def DOT(cx, cy, r, col="WHT"):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{col}" filter="url(#g1)"/>'
def HALO(cx, cy, r):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#core)" opacity="0.55"/>'

exec(open(os.path.join(os.path.dirname(__file__), "glyphs.py")).read())

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    only = sys.argv[2:] or list(GLYPHS)
    for k in only:
        tier, cat, g = GLYPHS[k]
        open(os.path.join(out, k + ".svg"), "w").write(svg(tier, cat, g, globals().get("FIT", {}).get(k, 1.0)))
