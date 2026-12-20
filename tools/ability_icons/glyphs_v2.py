# Hand-drawn v2 (Lit Hull) ability glyphs: Truss here, every other Voyager in glyphs_v2_1..6.py (by name).
# motif kit (tools/item_icons/motifs_v2.py), so every helper of both is in scope.
# Put entries in V2["<champion file>_<slot>"]; they win over the glyphs.py drawing.
#
# Style (same as the v2 item icons):
#   - the subject is a solid object or body: ink() with url(#P) class paint, url(#M) steel,
#     url(#Md) dark steel, url(#C) copper, url(#W) ceramic, url(#Gl) glass; ink outline 2.5-3.5,
#   - light comes from the top left: spec() highlight on lit edges, rim() in ACC on shadow edges,
#   - only the energy glows (zap(), lamp(), sym(), glow()): about a tenth of the glyph,
#   - chunky shapes that still read at 48 px; no hairlines under 2 px except spec/rim,
#   - keep the bottom-right corner (x and y over 90) clear for the damage badge,
#   - stay inside 12..116 so the frame line shows.

# ---------------------------------------------------------------- Truss (construct mage)
_TURRET = (ink('<path d="M44,98 L56,70 L72,70 L84,98 L76,98 L66,78 L62,78 L52,98 Z"/>', "url(#Md)", 3)
           + ink('<rect x="46" y="56" width="36" height="18" rx="4"/>', "url(#P)", 3)
           + ink('<path d="M54,56 L54,46 Q54,40 60,40 L68,40 Q74,40 74,46 L74,56 Z"/>', "url(#M)", 3)
           + ink('<rect x="72" y="44" width="30" height="8" rx="2"/>', "url(#M)", 2.6)
           + spec("M49,59 L79,59", 1.4, 0.6) + spec("M57,45 Q58,43 62,43", 1.4, 0.8)
           + rivets([(52, 65), (76, 65)]))

V2["truss_passive"] = (
    # Dug In: Truss's hard hat behind a sandbag-and-plate bunker, two construct lamps feeding it.
    ink('<path d="M20,100 Q20,84 34,84 L94,84 Q108,84 108,100 Z"/>', "url(#Md)", 3)
    + ''.join(ink(f'<rect x="{x}" y="{y}" width="22" height="12" rx="5"/>', "url(#W)", 2.4) for x, y in ((22, 88), (44, 88), (66, 88), (88, 88), (33, 77), (55, 77), (77, 77)))
    + ink('<path d="M36,70 Q36,40 64,38 Q92,40 92,70 Z"/>', "url(#P)", 3.5)
    + ink('<rect x="30" y="66" width="68" height="9" rx="4"/>', "url(#P)", 3)
    + ink('<rect x="58" y="30" width="12" height="12" rx="3"/>', "url(#M)", 2.4)
    + spec("M42,62 Q44,46 60,42", 2.2, 0.7) + rim("M88,48 Q92,56 92,66", 2, 0.6)
    + zap("M18,40 L30,52 L26,56 L40,64") + zap("M110,40 L98,52 L102,56 L88,64")
    + lamp(18, 38, 4) + lamp(110, 38, 4))

V2["truss_q"] = (
    # Arc Turret: a tripod gun turret firing an arc bolt.
    _TURRET
    + zap("M102,48 L110,40 L106,36 L116,26", 2.0, 5)
    + lamp(64, 50, 3.4)
    + glow('<circle cx="64" cy="65" r="2.6" fill="#FFFFFF"/>'))

V2["truss_w"] = (
    # Blast Wall: three heavy plates slam up out of the ground, dust bursting at the base.
    ink('<path d="M14,98 L114,98 L110,106 L18,106 Z"/>', "url(#Md)", 3)
    + ''.join(two_tone(f"M{x},{98} L{x},{y} L{x + 8},{y - 8} L{x + 26},{y - 8} L{x + 26},98 Z", "url(#P)", 3, x + 14)
              + spec(f"M{x + 3},{94} L{x + 3},{y + 1} L{x + 9},{y - 5}", 1.6, 0.6)
              + '<path d="M{0},{1} L{2},{3}" stroke="#14161E" stroke-width="4" opacity="0.7"/>'.format(x + 2, y + 18, x + 24, y + 10)
              for x, y in ((20, 46), (51, 32), (82, 52)))
    + ''.join(rivets([(x + 8, 88), (x + 20, 88)]) for x in (20, 51, 82))
    + zap("M14,92 Q20,84 28,88 M46,92 Q50,82 58,86 M108,92 Q104,84 96,88", 1.6, 4))

V2["truss_e"] = (
    # Tripwire: a buried pressure mine with a taut glowing wire across to its anchor stake.
    ink('<ellipse cx="44" cy="84" rx="30" ry="10"/>', "url(#Md)", 3)
    + ink('<path d="M20,80 Q22,62 44,60 Q66,62 68,80 Q44,90 20,80 Z"/>', "url(#P)", 3.2)
    + ink('<rect x="38" y="52" width="12" height="10" rx="2"/>', "url(#M)", 2.4)
    + lines("M28,74 Q44,80 60,74", 1.8, 0.6)
    + spec("M26,72 Q28,64 42,62", 2, 0.7)
    + lamp(44, 50, 4)
    + ink('<path d="M96,38 L104,38 L102,84 L98,84 Z"/>', "url(#M)", 2.6)
    + ink('<rect x="92" y="30" width="16" height="10" rx="3"/>', "url(#C)", 2.4)
    + zap("M48,48 L96,36", 1.6, 4.5)
    + sym("chev", 22, 32, 0.6))

V2["truss_r"] = (
    # Keystone: a tall power pylon slammed into the ground, rings of power spreading to the constructs.
    glow('<ellipse cx="64" cy="98" rx="50" ry="12" fill="none" stroke="ACC" stroke-width="4" opacity="0.45"/>'
         '<ellipse cx="64" cy="98" rx="50" ry="12" fill="none" stroke="#FFFFFF" stroke-width="1.6" stroke-dasharray="7 5"/>')
    + ink('<path d="M40,100 L52,90 L76,90 L88,100 Z"/>', "url(#Md)", 3)
    + two_tone("M50,90 L54,36 L64,16 L74,36 L78,90 Z", "url(#P)", 3.4, 64)
    + ink('<path d="M52,58 L76,58 L77,66 L51,66 Z"/>', "url(#M)", 2.4)
    + spec("M53,86 L57,38 L63,24", 1.8, 0.7)
    + glow('<path d="M64,30 L60,44 L66,44 L62,54" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linejoin="round"/>')
    + lamp(64, 76, 4.5)
    + ink('<rect x="14" y="78" width="14" height="14" rx="3"/><rect x="100" y="66" width="14" height="14" rx="3"/>', "url(#P)", 2.4)
    + zap("M28,84 L50,80 M100,72 L78,76", 1.4, 4))
