# Motif kit for the v2 (Lit Hull) item icons. Exec'd by gen_v2.py, so ink/spec/rim/glow/shadow,
# INK and the material ids are in scope:
#   url(#M) steel, url(#Md) dark steel, url(#P) class paint, url(#Pd) dark paint, url(#C) copper,
#   url(#W) ceramic, url(#Gl) tinted glass, url(#L) energy liquid, url(#E) energy core.
# Every motif is drawn upright around (64, 64) on the 128 canvas; T() moves, turns and scales it.
# ACC is replaced by the class color. Only parts wrapped in glow() should be emissive.

_uid = [0]


def uid(p="u"):
    _uid[0] += 1
    return f"{p}{_uid[0]}"


def T(el, x=0, y=0, r=0, s=1.0):
    return f'<g transform="translate({64 + x},{64 + y}) rotate({r}) scale({s}) translate(-64,-64)">{el}</g>'


def two_tone(d, mat="url(#M)", w=3, split=64, horiz=False):
    """A part with its right (or lower) half in shade, split along a ridge."""
    c = uid("c")
    shade = f'<rect x="{split}" y="-20" width="200" height="200"/>' if not horiz else f'<rect x="-20" y="{split}" width="200" height="200"/>'
    return (f'<clipPath id="{c}"><path d="{d}"/></clipPath>' + ink(f'<path d="{d}"/>', mat, w)
            + f'<g clip-path="url(#{c})" fill="#151A28" opacity="0.55">{shade}</g>'
            + f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"/>')


def zap(d, w=1.8, halo=4.5):
    """Emissive line (arc, beam, edge light): white core over a class-color halo."""
    return glow(f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{halo}" opacity="0.5" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>')


def lamp(x, y, r=4):
    return glow(f'<circle cx="{x}" cy="{y}" r="{r + 2.5}" fill="ACC" opacity="0.45"/><circle cx="{x}" cy="{y}" r="{r}" fill="url(#E)"/>')


def rivets(pts, r=2):
    return ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#M)" stroke="{INK}" stroke-width="1"/>' for x, y in pts)


def lines(d, w=1.6, o=0.7, col=None):
    return f'<path d="{d}" fill="none" stroke="{col or INK}" stroke-width="{w}" opacity="{o}" stroke-linecap="round"/>'


# ---------------- emissive symbols (small, on a part)
SYM = {
    "bolt": "M3,-12 L-6,2 L1,2 L-3,12 L7,-3 L0,-3 Z",
    "plus": "M-3,-10 L3,-10 L3,-3 L10,-3 L10,3 L3,3 L3,10 L-3,10 L-3,3 L-10,3 L-10,-3 L-3,-3 Z",
    "drop": "M0,-12 Q9,0 9,5 Q9,12 0,12 Q-9,12 -9,5 Q-9,0 0,-12 Z",
    "flame": "M0,-13 Q10,-2 7,6 Q5,12 0,12 Q-6,12 -7,5 Q-8,-2 -2,-5 Q-1,0 2,1 Q4,-5 0,-13 Z",
    "snow": None, "eye": None, "chev": "M-10,-8 L0,0 L-10,8 M0,-8 L10,0 L0,8",
    "star": "M0,-12 L3,-4 L12,-4 L5,2 L8,11 L0,5 L-8,11 L-5,2 L-12,-4 L-3,-4 Z",
    "skull": None, "moon": "M3,-12 A12,12 0 1 0 3,12 A15,15 0 0 1 3,-12 Z",
    "ring": None, "cross": "M-9,-9 L9,9 M9,-9 L-9,9",
}


def sym(kind, x, y, s=1.0):
    t = f'translate({x},{y}) scale({s})'
    if kind == "snow":
        d = "M0,-11 L0,11 M-9.5,-5.5 L9.5,5.5 M-9.5,5.5 L9.5,-5.5 M-3,-8 L0,-5 L3,-8 M-3,8 L0,5 L3,8"
        return glow(f'<g transform="{t}"><path d="{d}" fill="none" stroke="ACC" stroke-width="5" opacity="0.5" stroke-linecap="round"/><path d="{d}" fill="none" stroke="#FFF" stroke-width="2" stroke-linecap="round"/></g>')
    if kind == "eye":
        return glow(f'<g transform="{t}"><path d="M-12,0 Q0,-10 12,0 Q0,10 -12,0 Z" fill="ACC" opacity="0.55"/><circle r="4.5" fill="#FFF"/></g>')
    if kind in ("chev", "cross"):
        d = SYM[kind]
        return glow(f'<g transform="{t}"><path d="{d}" fill="none" stroke="ACC" stroke-width="6" opacity="0.5" stroke-linecap="round" stroke-linejoin="round"/><path d="{d}" fill="none" stroke="#FFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></g>')
    if kind == "ring":
        return glow(f'<g transform="{t}"><circle r="9" fill="none" stroke="ACC" stroke-width="6" opacity="0.5"/><circle r="9" fill="none" stroke="#FFF" stroke-width="2.2"/></g>')
    return glow(f'<g transform="{t}"><path d="{SYM[kind]}" fill="ACC" opacity="0.55" transform="scale(1.25)"/><path d="{SYM[kind]}" fill="#FFFFFF"/></g>')


def badge(kind, x, y, s=1.0, mat="url(#Md)"):
    """A dark disc with an emissive symbol: the item's effect tag."""
    return ink(f'<circle cx="{x}" cy="{y}" r="{14 * s}"/>', mat, 2.5) + spec(f"M{x - 9 * s},{y - 7 * s} A{12 * s},{12 * s} 0 0 1 {x + 4 * s},{y - 11 * s}", 1.4, 0.5) + sym(kind, x, y, 0.75 * s)


# ---------------- blades (upright: tip near y 12, pommel near 114)
BLADE = {
    "sword": "M57,84 L57,26 L64,12 L71,26 L71,84 Z",
    "broad": "M53,84 L53,28 L64,12 L75,28 L75,84 Z",
    "tanto": "M54,84 L54,32 L64,12 L76,26 L76,84 Z",
    "dagger": "M55,84 Q54,52 64,16 Q74,52 73,84 Z",
    "cleaver": "M48,84 L48,18 L78,12 L84,30 L80,84 Z",
    "curved": "M56,84 Q52,50 68,24 Q76,14 86,10 Q76,30 73,52 L72,84 Z",
    "needle": "M60,84 L61,24 L64,10 L67,24 L68,84 Z",
    "kris": "M56,84 Q51,73 57,63 Q63,53 57,43 Q53,33 64,12 Q73,33 69,43 Q63,53 69,63 Q75,73 72,84 Z",
    "serrated": "M56,84 L56,28 L64,12 L72,26 L72,34 L76,38 L72,42 L76,46 L72,50 L76,54 L72,58 L76,62 L72,66 L76,70 L72,74 L72,84 Z",
    "hooked": "M56,84 L56,30 Q56,14 74,10 Q86,10 90,20 Q78,16 72,24 L72,84 Z",
}


def blade(shape="sword", mat="url(#M)", guard="bar", grip="url(#P)", pommel=True, edge=None, wide=1.3):
    return f'<g transform="translate(64,0) scale({wide},1) translate(-64,0)">' + _blade(shape, mat, guard, grip, pommel, edge) + "</g>"


def _blade(shape, mat, guard, grip, pommel, edge):
    d = BLADE[shape]
    out = two_tone(d, mat, 3.2)
    out += spec("M58.5,80 L58.5,30 L63,18" if shape not in ("curved", "hooked", "cleaver") else
                ("M58,80 Q56,52 69,27" if shape == "curved" else "M54.5,80 L54.5,24" if shape == "cleaver" else "M58,80 L58,30 Q60,18 72,13"), 1.6, 0.85)
    if edge:
        out += zap(edge)
    g = {"bar": '<rect x="44" y="84" width="40" height="9" rx="3"/>',
         "wing": '<path d="M40,80 L52,86 L76,86 L88,80 L86,92 L42,92 Z"/>',
         "disc": '<ellipse cx="64" cy="88" rx="16" ry="6"/>',
         "spike": '<path d="M38,90 L50,84 L78,84 L90,90 L78,94 L50,94 Z"/>',
         "none": ""}[guard]
    if g:
        out += ink(g, "url(#Md)", 3) + spec("M48,86.5 L80,86.5", 1.2, 0.55)
    out += ink('<rect x="58" y="93" width="12" height="16" rx="2"/>', grip, 3)
    out += lines("M59,98 L69,98 M59,103 L69,103", 1.6, 0.7)
    if pommel:
        out += ink('<circle cx="64" cy="112.5" r="4.5"/>', "url(#M)", 2.5)
    return out


# ---------------- guns (pointing right)
def gun(kind="pistol", barrel=None, coils=0, drum=False, scope=False, stock=True, glowline=None):
    out = ""
    if kind == "pistol":
        body = "M30,46 L88,46 L94,52 L94,62 L58,62 L52,88 L36,88 L42,62 L30,62 Z"
        out += ink('<rect x="90" y="48" width="16" height="9" rx="2"/>', "url(#Md)", 3)
        out += two_tone(body, "url(#M)", 3.2, 55, True)
        out += ink('<path d="M41,64 L57,64 L52,88 L36,88 Z"/>', "url(#P)", 3) + lines("M43,72 L53,72 M41,79 L51,79", 1.5)
        out += spec("M32,48.5 L87,48.5", 1.6, 0.8)
        out += lines("M60,62 Q62,72 54,72", 2.2, 0.9)
    else:  # long guns: carbine / rail / lance
        L = {"carbine": (24, 98), "rail": (14, 112), "lance": (14, 100)}[kind]
        body = f"M{L[0] + 14},48 L84,48 L90,54 L90,66 L{L[0] + 14},66 Z"
        if stock:
            out += ink(f'<path d="M{L[0] + 16},50 L{L[0]},54 L{L[0] - 2},72 L{L[0] + 10},72 L{L[0] + 18},64 Z"/>', "url(#P)", 3)
        if kind in ("rail", "lance"):
            out += ink(f'<rect x="84" y="46" width="{L[1] - 84}" height="6" rx="2"/><rect x="84" y="60" width="{L[1] - 84}" height="6" rx="2"/>', "url(#M)", 2.6)
            if kind == "lance":
                out += ink(f'<path d="M{L[1] - 2},44 L{L[1] + 14},56 L{L[1] - 2},68 Z"/>', "url(#M)", 3)
            out += zap(f"M86,56 L{L[1] - 4},56", 1.8, 5) if glowline is None else ""
        else:
            out += ink(f'<rect x="86" y="51" width="{L[1] - 86}" height="9" rx="2"/>', "url(#Md)", 3)
        out += two_tone(body, "url(#M)", 3.2, 57, True)
        out += ink('<path d="M50,66 L62,66 L58,86 L46,86 Z"/>', "url(#P)", 3)
        out += spec(f"M{L[0] + 16},50.5 L83,50.5", 1.6, 0.8)
        out += lines("M64,66 Q66,74 58,74", 2.2, 0.9)
    for i in range(coils):
        x = 92 + i * 6
        out += ink(f'<rect x="{x}" y="45" width="4" height="22" rx="2"/>', "url(#C)", 1.4)
    if drum:
        out += ink('<circle cx="70" cy="78" r="11"/>', "url(#Md)", 3) + lines("M70,68 L70,88 M60,78 L80,78", 1.4, 0.6) + spec("M62,72 A10,10 0 0 1 70,67", 1.2, 0.6)
    if scope:
        out += ink('<rect x="46" y="32" width="34" height="10" rx="4"/>', "url(#Md)", 3) + ink('<rect x="42" y="42" width="6" height="6"/><rect x="74" y="42" width="6" height="6"/>', "url(#M)", 2)
        out += glow('<circle cx="80" cy="37" r="3.2" fill="url(#E)"/>')
    if glowline:
        out += zap(glowline)
    return out


# ---------------- thrusters (boots), facing right
def boot(kind="std", nozzles=2):
    shell = "M40,18 L68,18 L70,58 L96,68 Q106,72 104,86 L36,86 Z"
    out = ""
    if kind == "light":
        shell = "M44,22 L66,22 L68,58 L94,68 Q102,72 100,84 L40,84 Z"
    out += two_tone(shell, "url(#P)" if kind != "plated" else "url(#M)", 3.4, 70)
    out += ink('<rect x="32" y="84" width="76" height="11" rx="4"/>', "url(#Md)", 3)
    out += spec("M43,22 L43,80", 1.6, 0.6) + spec("M36,86.8 L104,86.8", 1.2, 0.5)
    if kind == "plated":
        out += ink('<path d="M38,30 L70,30 L70,42 L38,42 Z"/><path d="M36,50 L70,50 L72,62 L36,62 Z"/><path d="M72,62 L96,70 Q102,73 102,78 L72,78 Z"/>', "url(#P)", 2.4)
        out += rivets([(44, 36), (64, 36), (42, 56), (64, 56)], 1.7)
    elif kind == "insulated":
        out += ''.join(ink(f'<rect x="36" y="{y}" width="36" height="7" rx="3.5"/>', "url(#W)", 2) for y in (28, 40))
    elif kind == "std":
        out += ink('<path d="M40,46 L70,46 L70,54 L40,54 Z"/>', "url(#M)", 2.4)
    elif kind == "side":
        out += ink('<path d="M26,40 L40,36 L40,60 L26,56 Z"/>', "url(#M)", 2.6) + zap("M24,42 L16,44 M24,54 L16,52", 1.6, 4)
    elif kind == "wing":
        out += ink('<path d="M66,30 Q92,18 110,26 Q92,30 80,44 L68,46 Z"/>', "url(#M)", 2.6) + spec("M70,32 Q90,22 104,26", 1.2, 0.7)
    xs = {0: [], 1: [70], 2: [48, 92], 3: [48, 70, 92]}[nozzles]
    for x in xs:
        out += ink(f'<path d="M{x - 7},95 L{x + 7},95 L{x + 9},103 L{x - 9},103 Z"/>', "url(#Md)", 2.4)
        out += glow(f'<path d="M{x - 7},104 L{x + 7},104 L{x},118 Z" fill="url(#E)" opacity="0.95"/>')
    return out


# ---------------- armor, shields, cloth
SHAPE = {
    "heater": "M64,16 L100,28 L98,70 Q92,98 64,112 Q36,98 30,70 L28,28 Z",
    "kite": "M64,12 L96,30 L90,76 L64,116 L38,76 L32,30 Z",
    "round": "M64,18 A46,46 0 1 1 63.9,18 Z",
    "tower": "M30,18 L98,18 L98,92 Q64,116 30,92 Z",
    "chest": "M44,22 L84,22 L94,40 L92,88 Q78,106 64,110 Q50,106 36,88 L34,40 Z",
    "mantle": "M40,22 Q64,14 88,22 L100,46 Q104,78 112,106 Q88,98 64,108 Q40,98 16,106 Q24,78 28,46 Z",
    "frame": "M30,26 L98,26 L104,40 L98,104 L30,104 L24,40 Z",
}


def plate(shape="heater", mat="url(#P)", w=3.5, split=64):
    return two_tone(SHAPE[shape], mat, w, split) + spec({"heater": "M32,32 L62,21", "kite": "M36,33 L62,17", "round": "M30,52 A36,36 0 0 1 56,24",
                                                        "tower": "M34,22 L94,22", "chest": "M46,26 L82,26", "mantle": "M42,26 Q64,19 86,26",
                                                        "frame": "M32,30 L96,30"}[shape], 1.8, 0.75)


def plate_rows(x0, x1, ys, h=11, mat="url(#P)"):
    out = ""
    for y in ys:
        out += ink(f'<path d="M{x0},{y} L{x1},{y} L{x1},{y + h} Q{(x0 + x1) / 2},{y + h + 5} {x0},{y + h} Z"/>', mat, 2.4)
        out += spec(f"M{x0 + 3},{y + 2.5} L{x1 - 3},{y + 2.5}", 1.3, 0.5)
    return out


def gauntlet(mat="url(#P)", knuckle="url(#M)"):
    out = two_tone("M38,36 L90,36 L94,76 L86,100 L42,100 L34,76 Z", mat, 3.4)
    out += ''.join(ink(f'<rect x="{x}" y="22" width="12" height="18" rx="4"/>', knuckle, 2.6) for x in (38, 52, 66, 80))
    out += ''.join(spec(f"M{x + 3},26 L{x + 3},34", 1.3, 0.7) for x in (38, 52, 66, 80))
    out += ink('<rect x="40" y="100" width="48" height="12" rx="3"/>', "url(#Md)", 3)
    out += ink('<path d="M90,52 Q104,56 102,72 L92,74 Z"/>', mat, 3)
    return out


# ---------------- tech parts
def cell(x=64, y=64, w=42, h=74, body="url(#P)", window=True, sy=None):
    l, t = x - w / 2, y - h / 2
    out = two_tone(f"M{l},{t + 6} Q{l},{t} {l + 6},{t} L{l + w - 6},{t} Q{l + w},{t} {l + w},{t + 6} L{l + w},{t + h - 6} Q{l + w},{t + h} {l + w - 6},{t + h} L{l + 6},{t + h} Q{l},{t + h} {l},{t + h - 6} Z", body, 3.2, x + w * 0.2)
    out += ink(f'<rect x="{x - w * 0.3}" y="{t - 8}" width="{w * 0.6}" height="10" rx="2"/>', "url(#M)", 2.6)
    out += ink(f'<rect x="{l - 2}" y="{t + h - 10}" width="{w + 4}" height="10" rx="3"/>', "url(#Md)", 2.6)
    out += spec(f"M{l + 4},{t + 6} L{l + 4},{t + h - 14}", 1.6, 0.6)
    if window:
        wl, wt, ww, wh = x - w * 0.28, t + 10, w * 0.56, h - 26
        out += ink(f'<rect x="{wl}" y="{wt}" width="{ww}" height="{wh}" rx="3"/>', "#0A0E18", 2)
        out += glow(f'<rect x="{wl + 2}" y="{wt + wh * 0.35}" width="{ww - 4}" height="{wh * 0.65 - 2}" rx="2" fill="url(#L)"/>')
        if sy:
            out += sym(sy, x, wt + wh * 0.62, 0.7)
    return out


def coil(x=64, y=64, w=34, h=60, n=6, core=True):
    out = ""
    if core:
        out += ink(f'<rect x="{x - 6}" y="{y - h / 2 - 8}" width="12" height="{h + 16}" rx="3"/>', "url(#Md)", 2.6)
    step = h / n
    for i in range(n):
        yy = y - h / 2 + i * step
        out += ink(f'<rect x="{x - w / 2}" y="{yy}" width="{w}" height="{step * 0.72}" rx="{step * 0.36}"/>', "url(#C)", 1.8)
        out += spec(f"M{x - w / 2 + 4},{yy + 1.6} L{x + w / 2 - 6},{yy + 1.6}", 1, 0.6)
    return out


def crystal(mat="url(#Gl)", core=True, shape="hex"):
    d = {"hex": "M64,12 L88,34 L82,94 L64,116 L46,94 L40,34 Z",
         "shard": "M58,12 L80,30 L84,82 L64,116 L44,76 L46,34 Z",
         "prism": "M64,16 L104,100 L24,100 Z",
         "diamond": "M64,14 L98,60 L64,114 L30,60 Z"}[shape]
    out = ink(f'<path d="{d}"/>', mat, 3.2)
    if core:
        out += glow(f'<ellipse cx="64" cy="{70 if shape == "prism" else 64}" rx="10" ry="16" fill="url(#E)" opacity="0.9"/>')
    facet = {"hex": "M64,12 L64,116 M40,34 L64,46 L88,34 M46,94 L64,84 L82,94", "shard": "M58,12 L62,50 L64,116 M46,34 L62,50 L80,30",
             "prism": "M64,16 L64,100 M64,16 L44,100", "diamond": "M64,14 L64,114 M30,60 L98,60"}[shape]
    out += lines(facet, 1.4, 0.45, "#FFFFFF")
    c = uid("k")
    out += f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})"><rect x="64" y="0" width="80" height="128" fill="#0A0E18" opacity="0.35"/></g>'
    out += f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>'
    out += spec({"hex": "M43,36 L47,92", "shard": "M48,36 L46,74", "prism": "M30,96 L62,24", "diamond": "M34,60 L62,18"}[shape], 1.8, 0.8)
    return out


def orb(r=30, cage=True, ring=False):
    out = ink(f'<circle cx="64" cy="64" r="{r}"/>', "#0E1322", 3.2)
    out += glow(f'<circle cx="64" cy="64" r="{r * 0.62}" fill="url(#E)"/>')
    if cage:
        out += ink(f'<path d="M{64 - r},64 A{r},{r * 0.36} 0 0 0 {64 + r},64 A{r},{r * 0.36} 0 0 0 {64 - r},64 Z" fill="none"/>', "none", 0)
        out += f'<ellipse cx="64" cy="64" rx="{r}" ry="{r * 0.34}" fill="none" stroke="url(#M)" stroke-width="5"/><ellipse cx="64" cy="64" rx="{r}" ry="{r * 0.34}" fill="none" stroke="{INK}" stroke-width="1.2" opacity="0.6"/>'
        out += f'<ellipse cx="64" cy="64" rx="{r * 0.34}" ry="{r}" fill="none" stroke="url(#M)" stroke-width="5"/><ellipse cx="64" cy="64" rx="{r * 0.34}" ry="{r}" fill="none" stroke="{INK}" stroke-width="1.2" opacity="0.6"/>'
    out += f'<circle cx="64" cy="64" r="{r}" fill="url(#G)"/><circle cx="64" cy="64" r="{r}" fill="none" stroke="{INK}" stroke-width="3.2"/>'
    out += spec(f"M{64 - r * 0.75},{64 - r * 0.25} A{r * 0.8},{r * 0.8} 0 0 1 {64 - r * 0.2},{64 - r * 0.78}", 2, 0.75)
    if ring:
        out += ink(f'<ellipse cx="64" cy="64" rx="{r + 16}" ry="{(r + 16) * 0.28}" fill="none"/>', "none", 0)
        out += f'<path d="M{64 - r - 16},64 A{r + 16},{(r + 16) * 0.28} 0 0 0 {64 + r + 16},64" fill="none" stroke="url(#P)" stroke-width="7"/><path d="M{64 - r - 16},64 A{r + 16},{(r + 16) * 0.28} 0 0 0 {64 + r + 16},64" fill="none" stroke="{INK}" stroke-width="1.4" opacity="0.7"/>'
    return out


def lens(x=64, y=58, r=30, handle=False, tint="url(#Gl)", reticle=False):
    out = ""
    if handle:
        out += ink(f'<path d="M{x + r * 0.62},{y + r * 0.62} L{x + r * 0.62 + 30},{y + r * 0.62 + 30} L{x + r * 0.62 + 22},{y + r * 0.62 + 38} L{x + r * 0.62 - 8},{y + r * 0.62 + 8} Z"/>', "url(#P)", 3)
    out += ink(f'<circle cx="{x}" cy="{y}" r="{r + 6}"/>', "url(#M)", 3.2)
    out += ink(f'<circle cx="{x}" cy="{y}" r="{r - 1}"/>', tint, 2.4)
    out += f'<circle cx="{x}" cy="{y}" r="{r - 1}" fill="url(#G)"/>'
    if reticle:
        out += zap(f"M{x - r * 0.7},{y} L{x - r * 0.25},{y} M{x + r * 0.25},{y} L{x + r * 0.7},{y} M{x},{y - r * 0.7} L{x},{y - r * 0.25} M{x},{y + r * 0.25} L{x},{y + r * 0.7}", 1.6, 4)
    out += spec(f"M{x - r * 0.65},{y - r * 0.1} A{r * 0.7},{r * 0.7} 0 0 1 {x - r * 0.1},{y - r * 0.65}", 2.4, 0.85)
    out += spec(f"M{x - r - 3},{y + 6} A{r + 3},{r + 3} 0 0 1 {x - 6},{y - r - 3}", 1.4, 0.5)
    return out


def scope(y=56, x0=20, x1=108, r=13):
    out = ink(f'<rect x="{x0}" y="{y - r * 0.6}" width="{x1 - x0}" height="{r * 1.2}" rx="4"/>', "url(#Md)", 3)
    out += ink(f'<path d="M{x1 - 18},{y - r} L{x1},{y - r} L{x1},{y + r} L{x1 - 18},{y + r} Z"/>', "url(#M)", 3)
    out += ink(f'<path d="M{x0},{y - r * 0.9} L{x0 + 14},{y - r * 0.9} L{x0 + 14},{y + r * 0.9} L{x0},{y + r * 0.9} Z"/>', "url(#M)", 3)
    out += ink(f'<rect x="{x0 + 30}" y="{y - r * 0.85}" width="22" height="{r * 1.7}" rx="3"/>', "url(#P)", 2.6)
    out += spec(f"M{x0 + 2},{y - r * 0.4} L{x1 - 2},{y - r * 0.4}", 1.4, 0.6)
    out += glow(f'<ellipse cx="{x1 + 1}" cy="{y}" rx="3" ry="{r * 0.7}" fill="url(#E)"/>')
    out += ink(f'<path d="M{x0 + 34},{y + r * 0.85} L{x0 + 30},{y + r + 14} L{x0 + 48},{y + r + 14} L{x0 + 44},{y + r * 0.85} Z"/>', "url(#Md)", 2.6)
    return out


def dish():
    out = ink('<path d="M58,82 L70,82 L80,112 L48,112 Z"/>', "url(#Md)", 3)
    out += two_tone("M22,36 Q40,84 92,72 Q104,70 108,64 Q74,56 50,22 Z", "url(#P)", 3.2, 70)
    out += ink('<path d="M64,56 L92,30"/>', "none", 3) + ink('<circle cx="94" cy="28" r="5"/>', "url(#M)", 2.4)
    out += spec("M26,40 Q42,78 88,70", 1.6, 0.6)
    return out


def buoy(light=True, mast=True):
    out = ""
    if mast:
        out += ink('<rect x="61" y="14" width="6" height="26" rx="2"/>', "url(#Md)", 2.4)
    out += two_tone("M64,34 L90,66 L64,98 L38,66 Z", "url(#P)", 3.2)
    out += ink('<rect x="40" y="62" width="48" height="8" rx="3"/>', "url(#M)", 2.4)
    out += ink('<rect x="59" y="98" width="10" height="16" rx="2"/>', "url(#Md)", 2.4)
    out += spec("M42,62 L62,38", 1.6, 0.7)
    if light:
        out += lamp(64, 14, 4.5)
    return out


def pylon(h=96, mat="url(#P)"):
    t = 64 - h / 2
    out = ink(f'<path d="M44,{t + h} L84,{t + h} L78,{t + h - 10} L50,{t + h - 10} Z"/>', "url(#Md)", 3)
    out += two_tone(f"M64,{t} L76,{t + 18} L72,{t + h - 10} L56,{t + h - 10} L52,{t + 18} Z", mat, 3.2)
    out += spec(f"M55,{t + 20} L58,{t + h - 14}", 1.6, 0.6)
    return out


def book(mat="url(#P)"):
    out = ink('<path d="M32,24 L92,20 L96,104 L36,108 Z"/>', "url(#W)", 3)
    out += two_tone("M28,20 L88,16 L92,100 L32,104 Z", mat, 3.4, 72)
    out += ink('<rect x="26" y="18" width="10" height="88" rx="3" transform="rotate(-2 31 62)"/>', "url(#Md)", 2.6)
    out += rivets([(46, 26), (84, 23), (48, 96), (86, 93)], 2)
    out += spec("M40,24 L84,21", 1.6, 0.6)
    return out


def datapad(mat="url(#P)"):
    out = two_tone("M34,16 L94,16 Q98,16 98,20 L98,108 Q98,112 94,112 L34,112 Q30,112 30,108 L30,20 Q30,16 34,16 Z", mat, 3.4, 80)
    out += ink('<rect x="38" y="26" width="52" height="64" rx="3"/>', "#0A0E18", 2.4)
    out += f'<rect x="40" y="28" width="48" height="60" rx="2" fill="url(#G)"/>'
    out += ink('<circle cx="64" cy="100" r="4"/>', "url(#M)", 2)
    out += spec("M34,20 L92,20", 1.4, 0.6)
    return out


def drone():
    out = ink('<rect x="18" y="38" width="30" height="8" rx="4"/><rect x="80" y="38" width="30" height="8" rx="4"/>', "url(#M)", 2.4)
    out += ink('<path d="M46,50 L36,44 M82,50 L92,44"/>', "none", 4)
    out += two_tone("M64,40 Q90,40 92,66 Q90,92 64,94 Q38,92 36,66 Q38,40 64,40 Z", "url(#P)", 3.2)
    out += ink('<rect x="44" y="60" width="40" height="14" rx="7"/>', "#0A0E18", 2.4)
    out += lamp(64, 67, 4.5)
    out += spec("M42,58 Q46,46 60,44", 1.8, 0.7)
    out += ink('<path d="M50,92 L44,108 M78,92 L84,108"/>', "none", 4)
    return out


def anchor():
    out = ink('<rect x="58" y="26" width="12" height="70" rx="3"/>', "url(#M)", 3)
    out += ink('<circle cx="64" cy="20" r="9" fill="none"/>', "none", 0) + f'<circle cx="64" cy="20" r="9" fill="none" stroke="url(#M)" stroke-width="5"/><circle cx="64" cy="20" r="11.5" fill="none" stroke="{INK}" stroke-width="1.4"/><circle cx="64" cy="20" r="6.5" fill="none" stroke="{INK}" stroke-width="1.4"/>'
    out += ink('<rect x="42" y="38" width="44" height="9" rx="3"/>', "url(#Md)", 2.6)
    out += two_tone("M20,70 L34,64 Q40,92 64,96 Q88,92 94,64 L108,70 Q100,112 64,114 Q28,112 20,70 Z", "url(#M)", 3.2)
    out += spec("M61,30 L61,90", 1.4, 0.7)
    return out


def mask():
    out = two_tone("M64,14 Q98,16 100,52 Q100,92 64,114 Q28,92 28,52 Q30,16 64,14 Z", "url(#W)", 3.4)
    out += ink('<path d="M38,52 L58,56 L56,64 L40,62 Z"/><path d="M90,52 L70,56 L72,64 L88,62 Z"/>', "#0A0E18", 2.4)
    out += lines("M52,88 L76,88", 2.2, 0.8)
    out += spec("M36,40 Q40,22 60,18", 2, 0.8)
    return out


def clock():
    out = two_tone("M64,16 A46,46 0 1 1 63.9,16 Z", "url(#M)", 3.4)
    out += ink('<circle cx="64" cy="62" r="34"/>', "#0E1322", 2.4)
    out += ''.join(f'<rect x="62.5" y="31" width="3" height="7" fill="url(#M)" transform="rotate({a} 64 62)"/>' for a in range(0, 360, 30))
    out += zap("M64,62 L64,40 M64,62 L80,70", 2.2, 5)
    out += ink('<circle cx="64" cy="62" r="4"/>', "url(#M)", 2)
    out += spec("M28,54 A36,36 0 0 1 52,24", 1.8, 0.7)
    return out


def bell():
    out = ink('<rect x="58" y="12" width="12" height="12" rx="3"/>', "url(#M)", 2.6)
    out += two_tone("M64,22 Q90,22 92,56 L96,88 Q104,94 104,100 L24,100 Q24,94 32,88 L36,56 Q38,22 64,22 Z", "url(#P)", 3.4)
    out += ink('<circle cx="64" cy="106" r="7"/>', "url(#M)", 2.6)
    out += spec("M42,56 Q44,32 60,28", 2, 0.7)
    return out


def vessel():
    out = two_tone("M48,22 L80,22 L78,34 Q102,46 100,72 Q98,102 64,108 Q30,102 28,72 Q26,46 50,34 Z", "url(#P)", 3.4)
    out += ink('<rect x="44" y="16" width="40" height="9" rx="3"/>', "url(#M)", 2.6)
    out += ink('<rect x="30" y="62" width="68" height="8" rx="3"/>', "url(#M)", 2.4)
    out += spec("M36,56 Q40,42 52,38", 1.8, 0.7)
    return out


def harness():
    out = ink('<path d="M34,20 L50,20 L88,108 L72,108 Z"/><path d="M94,20 L78,20 L40,108 L56,108 Z"/>', "url(#Pd)", 3)
    out += two_tone("M46,46 L82,46 L86,82 L42,82 Z", "url(#M)", 3.2)
    out += ink('<rect x="54" y="54" width="20" height="20" rx="3"/>', "#0A0E18", 2.2)
    out += ink('<rect x="36" y="16" width="14" height="10" rx="2"/><rect x="78" y="16" width="14" height="10" rx="2"/>', "url(#M)", 2.2)
    out += spec("M48,49 L80,49", 1.4, 0.6)
    return out


def syringe():
    out = ink('<rect x="56" y="104" width="16" height="6" rx="2"/>', "url(#M)", 2.4)
    out += ink('<path d="M62,104 L66,104 L65,118 L63,118 Z"/>', "url(#M)", 1.6)
    out += ink('<rect x="46" y="30" width="36" height="74" rx="7"/>', "#0E1322", 3.2)
    out += glow('<rect x="50" y="50" width="28" height="50" rx="4" fill="url(#L)"/>')
    out += f'<rect x="46" y="30" width="36" height="74" rx="7" fill="url(#G)"/>'
    out += ink('<rect x="42" y="24" width="44" height="10" rx="3"/>', "url(#M)", 2.6) + ink('<rect x="58" y="10" width="12" height="16" rx="2"/>', "url(#Md)", 2.4)
    out += spec("M50,36 L50,96", 2, 0.7)
    return out


def fins(n=2):
    out = ""
    for i in range(n):
        dx = i * 24 - (n - 1) * 12
        out += two_tone(f"M{40 + dx},96 Q{46 + dx},50 {78 + dx},22 Q{70 + dx},58 {80 + dx},96 Z", "url(#M)" if i % 2 == 0 else "url(#P)", 3.2, 60 + dx)
        out += spec(f"M{43 + dx},92 Q{48 + dx},56 {74 + dx},28", 1.4, 0.7)
    out += ink('<rect x="26" y="96" width="76" height="12" rx="4"/>', "url(#Md)", 3)
    return out


def halo(rx=42, ry=14, y=64, mat="url(#P)"):
    return (f'<ellipse cx="64" cy="{y}" rx="{rx}" ry="{ry}" fill="none" stroke="{INK}" stroke-width="13"/>'
            f'<ellipse cx="64" cy="{y}" rx="{rx}" ry="{ry}" fill="none" stroke="{mat}" stroke-width="8"/>'
            + spec(f"M{64 - rx + 4},{y - 4} Q64,{y - ry - 2} {64 + rx - 10},{y - ry * 0.7}", 1.6, 0.7))


def satchel(mat="url(#P)"):
    out = ink('<path d="M44,40 Q44,16 64,16 Q84,16 84,40" fill="none"/>', "none", 0) + f'<path d="M44,40 Q44,18 64,18 Q84,18 84,40" fill="none" stroke="{INK}" stroke-width="10"/><path d="M44,40 Q44,18 64,18 Q84,18 84,40" fill="none" stroke="url(#Md)" stroke-width="5"/>'
    out += two_tone("M24,40 L104,40 L98,108 L30,108 Z", mat, 3.4)
    out += ink('<path d="M24,40 L104,40 L102,62 Q64,70 26,62 Z"/>', "url(#Pd)", 3)
    out += ink('<rect x="56" y="56" width="16" height="12" rx="2"/>', "url(#M)", 2.2)
    out += spec("M28,43 L100,43", 1.4, 0.6)
    return out


def flare():
    out = ink('<rect x="46" y="34" width="36" height="72" rx="6"/>', "url(#P)", 3.2)
    out += plate_rows(46, 82, (52, 74), 8, "url(#M)")
    out += ink('<rect x="50" y="24" width="28" height="12" rx="3"/>', "url(#Md)", 2.6)
    out += spec("M50,40 L50,100", 1.6, 0.6)
    out += glow('<path d="M64,24 Q50,12 56,2 Q64,10 64,4 Q70,12 74,4 Q78,14 64,24 Z" fill="url(#E)"/>')
    return out


def cloak():
    out = two_tone(SHAPE["mantle"], "url(#P)", 3.4)
    out += ink('<path d="M44,20 Q64,10 84,20 L80,36 Q64,30 48,36 Z"/>', "url(#Md)", 3)
    out += lines("M48,44 Q44,78 36,100 M64,40 L64,104 M80,44 Q84,78 92,100", 1.6, 0.5)
    out += spec("M30,50 Q26,80 20,100", 1.6, 0.6)
    return out


def frame_rig():
    out = two_tone(SHAPE["frame"], "url(#M)", 3.4)
    out += ink('<rect x="40" y="40" width="48" height="50" rx="4"/>', "#0A0E18", 2.4)
    return out


def spindle():
    out = ink('<rect x="34" y="14" width="60" height="10" rx="3"/><rect x="34" y="104" width="60" height="10" rx="3"/>', "url(#M)", 2.8)
    out += ink('<rect x="60" y="22" width="8" height="84"/>', "url(#Md)", 2.4)
    out += two_tone("M40,24 L88,24 L66,64 L88,104 L40,104 L62,64 Z", "url(#Gl)", 3)
    out += glow('<path d="M50,96 L78,96 L64,72 Z" fill="url(#L)"/>')
    out += spec("M44,28 L60,58", 1.4, 0.6)
    return out
