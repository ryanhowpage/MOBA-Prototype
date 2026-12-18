# v2 (Lit Hull) item glyphs built from motifs_v2.py. Key = item id; (tier, class, body).
# Tier and class must match glyphs.py (tier sets the baked frame, class sets the color).


def G(k, tier, cat, body):
    GLYPHS[k] = (tier, cat, shadow(body))


def chip(s="chev", pins=True):
    out = ""
    if pins:
        out += ''.join(ink(f'<rect x="{x}" y="22" width="6" height="12" rx="1"/><rect x="{x}" y="94" width="6" height="12" rx="1"/>', "url(#C)", 1.4) for x in (40, 52, 64, 76))
        out += ''.join(ink(f'<rect x="22" y="{y}" width="12" height="6" rx="1"/><rect x="94" y="{y}" width="12" height="6" rx="1"/>', "url(#C)", 1.4) for y in (42, 54, 66, 78))
    out += two_tone("M34,34 L94,34 L94,94 L34,94 Z", "url(#P)", 3.4)
    out += ink('<rect x="46" y="46" width="36" height="36" rx="3"/>', "#0A0E18", 2.4)
    out += spec("M37,37 L91,37", 1.6, 0.6) + spec("M37,37 L37,91", 1.4, 0.4)
    return out + (sym(s, 64, 64, 0.9) if s else "")


def wrench(x=0, y=0, r=0, s=1.0):
    return T(ink('<path d="M60,40 L68,40 L68,98 Q68,104 64,104 Q60,104 60,98 Z"/>', "url(#M)", 2.6)
             + ink('<path d="M50,22 Q50,42 64,44 Q78,42 78,22 L70,22 L70,32 L58,32 L58,22 Z"/>', "url(#M)", 2.8)
             + spec("M62,46 L62,98", 1.2, 0.7), x, y, r, s)


def bullet(x=64, mat="url(#M)", h=70):
    t = 64 - h / 2
    return (ink(f'<path d="M{x - 9},{t + h} L{x - 9},{t + 22} Q{x - 9},{t} {x},{t - 4} Q{x + 9},{t} {x + 9},{t + 22} L{x + 9},{t + h} Z"/>', mat, 3)
            + ink(f'<rect x="{x - 10}" y="{t + h * 0.55}" width="20" height="{h * 0.45}" rx="2"/>', "url(#C)", 3)
            + ink(f'<rect x="{x - 10}" y="{t + h * 0.55}" width="20" height="6"/>', "url(#P)", 2)
            + spec(f"M{x - 5},{t + 8} L{x - 5},{t + h * 0.5}", 1.4, 0.8))


# ---- consumables
G("nanogel_injector", "consumable", "tank", syringe() + sym("plus", 64, 76, 0.85))
G("null_buoy", "consumable", "warden", buoy(light=False) + sym("ring", 64, 14, 0.8) + lines("M56,6 L72,22", 3, 1, "#FFFFFF") + badge("cross", 64, 66, 0.7))
G("forge_core", "consumable", "shared",
  two_tone("M24,74 L104,74 L96,86 L80,88 L84,104 L44,104 L48,88 L32,86 Z", "url(#M)", 3.4, 74, True)
  + spec("M28,76.5 L100,76.5", 1.6, 0.8) + T(orb(18, cage=False), 0, -18)
  + zap("M40,64 L30,56 M88,64 L98,56 M64,30 L64,20", 1.6, 4))
G("sweep_flare", "consumable", "warden", flare())

# ---- starters
G("apprentice_tome", "starter", "mage", datapad() + sym("bolt", 64, 58, 1.1) + lines("M44,80 L84,80", 1.4, 0.5, "#FFFFFF"))
G("iron_buckler", "starter", "tank", T(plate("round", "url(#P)") + ink('<circle cx="64" cy="64" r="16"/>', "url(#M)", 3) + lamp(64, 64, 6)
                                       + lines("M64,20 L64,46 M64,82 L64,108 M20,64 L46,64 M82,64 L108,64", 2, 0.5), 0, 0, 0, 0.92))
G("pathfinders_pouch", "starter", "warden", satchel() + wrench(18, 10, 40, 0.55) + lamp(64, 62, 3))
G("scout_ward", "starter", "warden", buoy() + zap("M50,10 A16,16 0 0 0 50,22 M78,10 A16,16 0 0 1 78,22", 1.4, 3.5))
G("sweeper_lens", "starter", "warden", lens(56, 54, 28, handle=True) + zap("M42,54 L70,54 M56,40 L56,68", 1.6, 4) + sym("cross", 56, 54, 0.9))
G("recon_sidearm", "starter", "marksman", T(gun("pistol"), 0, 2, 0, 1.08) + lamp(90, 52, 2.5))
G("leech_coil", "starter", "mage", coil(54, 64, 34, 64, 5) + badge("drop", 88, 84, 0.85))
G("insulated_liner", "starter", "tank", plate("chest", "url(#P)") + lines("M38,48 L90,48 M38,64 L90,64 M38,80 L88,80 M54,26 L54,104 M74,26 L74,104", 1.4, 0.45)
  + badge("bolt", 64, 64, 0.85))
G("scout_fins", "starter", "warden", fins(2) + lamp(92, 100, 2.5))
G("medic_satchel", "starter", "enchanter", satchel() + ink('<rect x="48" y="76" width="32" height="24" rx="3"/>', "#F2F0EA", 2.4) + sym("plus", 64, 88, 0.75))

# ---- components
G("iron_edge", "component", "fighter", T(blade("dagger", guard="bar") + lines("M44,30 L40,50 M48,24 L44,40 M84,36 L88,56", 2.4, 0.45, "ACC"), 0, 0, 40))
G("quick_gloves", "component", "marksman", gauntlet() + ink('<circle cx="64" cy="66" r="11"/>', "url(#Md)", 2.6) + lamp(64, 66, 4.5))
G("leech_fang", "component", "fighter", T(blade("needle", guard="disc"), 0, 0, 40) + sym("drop", 92, 30, 0.75))
G("amplifying_shard", "component", "mage", cell(sy="bolt"))
G("focus_crystal", "component", "enchanter", chip("chev"))
G("ruby_shard", "component", "tank", cell(sy="plus"))
G("sapphire_shard", "component", "mage", T(cell(64, 64, 40, 84, window=False), 0, 0, 90)
  + ''.join(glow(f'<rect x="{x}" y="54" width="9" height="20" rx="2" fill="url(#E)"/>') for x in (34, 48, 62, 76)))
G("swift_boots", "component", "shared", boot("light", 0) + zap("M34,104 Q70,112 106,104", 1.6, 4) + zap("M40,112 Q70,120 100,112", 1.2, 3))
G("faraday_weave", "component", "warden", two_tone("M24,30 Q64,20 104,30 L100,100 Q64,110 28,100 Z", "url(#P)", 3.4)
  + lines("M38,28 L36,104 M52,25 L51,106 M66,24 L66,107 M80,25 L81,106 M94,28 L96,104 M26,46 Q64,36 102,46 M27,64 Q64,54 101,64 M28,82 Q64,72 100,82", 1.3, 0.55)
  + zap("M30,96 L42,86 L50,94 L62,82", 1.6, 4) + spec("M28,33 Q64,24 100,33", 1.4, 0.6))
G("tungsten_slug", "component", "assassin", T(bullet(64, "url(#M)", 84), 0, 0, 40, 1.1) + T(zap("M64,4 L64,-6", 2, 5), 0, 0, 40))
G("phase_lens", "component", "mage", lens(70, 60, 26, tint="url(#Gl)") + f'<circle cx="50" cy="66" r="30" fill="none" stroke="ACC" stroke-width="3" opacity="0.45" stroke-dasharray="6 5"/>'
  + zap("M18,60 L110,60", 1.6, 4))
G("targeting_lens", "component", "marksman", lens(64, 64, 32, reticle=True) + lamp(64, 64, 3))
G("overload_coil", "component", "mage", coil(56, 64, 36, 70, 7) + zap("M90,18 L80,44 L92,44 L82,74", 2, 5))
G("coolant_loop", "component", "enchanter",
  f'<circle cx="64" cy="64" r="36" fill="none" stroke="{INK}" stroke-width="16"/><circle cx="64" cy="64" r="36" fill="none" stroke="url(#M)" stroke-width="11"/>'
  + glow(f'<path d="M28,64 A36,36 0 0 0 100,64" fill="none" stroke="url(#L)" stroke-width="5"/>')
  + ink('<rect x="52" y="18" width="24" height="16" rx="3"/>', "url(#P)", 2.8) + ink('<rect x="58" y="94" width="12" height="16" rx="3"/>', "url(#Md)", 2.4)
  + spec("M34,50 A32,32 0 0 1 54,30", 1.6, 0.8))
G("trim_fins", "component", "shared", T(fins(1), 4, 0, 0, 1.05))
G("drain_filament", "component", "mage",
  ink('<path d="M64,14 Q94,14 94,46 Q94,64 80,76 L80,90 L48,90 L48,76 Q34,64 34,46 Q34,14 64,14 Z"/>', "#0E1322", 3.2)
  + zap("M54,80 L54,56 L60,46 L64,56 L68,46 L74,56 L74,80", 1.8, 5)
  + f'<path d="M64,14 Q94,14 94,46 Q94,64 80,76 L80,90 L48,90 L48,76 Q34,64 34,46 Q34,14 64,14 Z" fill="url(#G)"/>'
  + coil(64, 98, 34, 18, 3, core=False) + ink('<path d="M54,108 L74,108 L68,116 L60,116 Z"/>', "url(#Md)", 2.4)
  + spec("M42,40 Q44,22 60,20", 2, 0.8) + sym("drop", 92, 92, 0.6))
G("charged_rounds", "component", "marksman", bullet(42) + bullet(64) + bullet(86) + zap("M30,52 L40,44 L46,52 L56,44 L62,52 L72,44 L78,52 L88,44 L98,52", 1.4, 3.5))
G("igniter_cell", "component", "mage", T(ink('<rect x="58" y="10" width="12" height="16" rx="2"/>', "url(#M)", 2.6)
  + ink('<path d="M50,26 L78,26 L82,40 L46,40 Z"/>', "url(#Md)", 3) + two_tone("M44,40 L84,40 L84,74 L44,74 Z", "url(#W)", 3.2)
  + ''.join(ink(f'<rect x="44" y="{y}" width="40" height="5" rx="2"/>', "url(#M)", 1.4) for y in (46, 56, 66))
  + ink('<path d="M52,74 L76,74 L72,96 L56,96 Z"/>', "url(#C)", 3) + ink('<path d="M62,96 L66,96 L66,106 L76,106 L76,110 L62,110 Z"/>', "url(#M)", 2)
  + glow('<path d="M68,110 Q84,104 82,118 Q76,112 70,122 Q68,114 68,110 Z" fill="url(#E)"/>'), 0, 0, 0, 1.0))
G("mending_prism", "component", "enchanter", crystal("url(#Gl)", core=True, shape="prism") + sym("plus", 64, 72, 1.0))

# ---- advanced
G("hull_mesh", "advanced", "tank", plate("heater", "url(#P)") + plate_rows(36, 92, (34, 52, 70), 12, "url(#M)") + lamp(64, 94, 5))
G("ion_mesh", "advanced", "warden", plate("heater", "url(#W)") + lines("M34,40 L94,40 M33,58 L95,58 M34,76 L92,76 M48,22 L48,100 M64,18 L64,110 M80,22 L80,100", 1.3, 0.4)
  + zap("M36,66 Q46,54 56,66 T76,66 T96,64", 1.8, 5) + lamp(64, 92, 4))
G("breach_knife", "advanced", "fighter", T(blade("tanto", guard="spike") + ink('<rect x="72" y="92" width="10" height="16" rx="2"/>', "url(#Md)", 2.4), 0, 0, 40) + lamp(70, 86, 3.2))
G("tempo_knife", "advanced", "fighter", T(blade("dagger", guard="wing"), -6, 0, 40) + badge("chev", 92, 92, 0.8))
G("autoloader", "advanced", "marksman", T(gun("carbine", drum=True), 0, -2, 0, 1.0) + lamp(84, 58, 2.6))
G("focus_matrix", "advanced", "mage", f'<rect x="22" y="22" width="84" height="84" rx="10" fill="none" stroke="{INK}" stroke-width="12" transform="rotate(45 64 64)"/><rect x="22" y="22" width="84" height="84" rx="10" fill="none" stroke="url(#M)" stroke-width="7" transform="rotate(45 64 64)"/>'
  + T(crystal("url(#Gl)", shape="diamond"), 0, 0, 0, 0.62) + rivets([(64, 8), (120, 64), (64, 120), (8, 64)], 3))
G("flux_battery", "advanced", "mage", cell(46, 66, 32, 70, sy="bolt") + cell(86, 72, 28, 54))
G("charged_edge", "advanced", "marksman", T(blade("sword", guard="bar", edge="M70,82 L70,30 L65,18"), 0, 0, 40) + lamp(37, 92, 3))
G("reactor_loop", "advanced", "mage", T(orb(26), 0, 0, 0, 1.0) + T(halo(46, 16, 64, "url(#M)"), 0, 0, -20))
G("sight_rail", "advanced", "marksman", scope(52))
G("trigger_assembly", "advanced", "marksman",
  ink('<path d="M54,60 Q50,92 72,92 Q86,92 86,74" fill="none"/>', "none", 0)
  + f'<path d="M50,60 Q48,96 72,96 Q92,96 90,70" fill="none" stroke="{INK}" stroke-width="10"/><path d="M50,60 Q48,96 72,96 Q92,96 90,70" fill="none" stroke="url(#M)" stroke-width="5"/>'
  + two_tone("M22,30 L106,30 L106,62 L22,62 Z", "url(#M)", 3.4, 46, True) + ink('<path d="M64,62 L72,62 Q74,80 62,86 Q68,74 64,62 Z"/>', "url(#P)", 2.6)
  + coil(36, 46, 10, 24, 3, core=False) + ink('<rect x="80" y="36" width="20" height="20" rx="3"/>', "url(#P)", 2.6) + lamp(90, 46, 3.5) + spec("M25,33 L103,33", 1.6, 0.7))
G("care_matrix", "advanced", "enchanter", T(ink('<path d="M64,14 L104,38 L104,90 L64,114 L24,90 L24,38 Z"/>', "url(#P)", 3.4)
  + ink('<path d="M64,34 L86,47 L86,81 L64,94 L42,81 L42,47 Z"/>', "#0A0E18", 2.6) + lines("M64,14 L64,34 M104,38 L86,47 M104,90 L86,81 M64,114 L64,94 M24,90 L42,81 M24,38 L42,47", 2.4, 0.9, "url(#M)")
  + spec("M28,40 L62,18", 1.8, 0.7) + rivets([(64, 22), (96, 42), (96, 86), (64, 106), (32, 86), (32, 42)], 2.2), 0, 0) + sym("plus", 64, 64, 1.1))
G("galvanic_shard", "advanced", "fighter", T(crystal("url(#Gl)", shape="shard"), 0, 0, 0, 0.92) + ink('<rect x="42" y="96" width="44" height="12" rx="3"/>', "url(#C)", 2.8)
  + ink('<rect x="48" y="14" width="26" height="10" rx="3"/>', "url(#C)", 2.6))


# ---------------- extra parts for completed items
def gear(x=64, y=64, r=24, teeth=8, mat="url(#M)"):
    pts = []
    import math
    for i in range(teeth * 2):
        a = math.pi * i / teeth
        rr = r if i % 2 == 0 else r * 0.78
        for da in (-0.18, 0.18):
            pts.append(f"{x + rr * math.cos(a + da * (1 if i % 2 == 0 else 1.6)):.1f},{y + rr * math.sin(a + da * (1 if i % 2 == 0 else 1.6)):.1f}")
    d = "M" + " L".join(pts) + " Z"
    return (two_tone(d, mat, 2.8, x) + ink(f'<circle cx="{x}" cy="{y}" r="{r * 0.38}"/>', "#0A0E18", 2.4)
            + spec(f"M{x - r * 0.7},{y - r * 0.2} A{r * 0.72},{r * 0.72} 0 0 1 {x - r * 0.1},{y - r * 0.72}", 1.4, 0.6))


def bracer(mat="url(#P)"):
    return (two_tone("M34,30 Q64,20 94,30 L98,100 Q64,110 30,100 Z", mat, 3.4)
            + ink('<path d="M32,44 Q64,36 96,44 L96,54 Q64,46 32,54 Z"/><path d="M31,82 Q64,74 97,82 L97,92 Q64,84 31,92 Z"/>', "url(#M)", 2.4)
            + spec("M38,34 Q64,26 90,34", 1.6, 0.7))


def chain(x=64, y=64, r=0, s=1.0):
    link = lambda cx, cy, rot, mat: f'<g transform="rotate({rot} {cx} {cy})"><rect x="{cx - 20}" y="{cy - 11}" width="40" height="22" rx="11" fill="none" stroke="{INK}" stroke-width="11"/><rect x="{cx - 20}" y="{cy - 11}" width="40" height="22" rx="11" fill="none" stroke="{mat}" stroke-width="6"/></g>'
    return T(link(42, 64, 0, "url(#M)") + link(86, 64, 0, "url(#P)") + link(64, 64, 90, "url(#M)"), x, y, r, s)


def flame_bowl():
    return (glow('<path d="M64,8 Q86,30 82,50 Q92,44 92,34 Q104,58 88,72 L40,72 Q22,58 36,32 Q38,46 46,50 Q40,28 64,8 Z" fill="url(#E)"/>')
            + two_tone("M24,64 L104,64 Q100,92 76,98 L52,98 Q28,92 24,64 Z", "url(#M)", 3.4)
            + ink('<path d="M50,98 L78,98 L84,114 L44,114 Z"/>', "url(#Md)", 3) + spec("M28,67 L100,67", 1.6, 0.7))


def scythe(mat="url(#M)"):
    return (ink('<rect x="58" y="22" width="9" height="92" rx="3" transform="rotate(12 62 68)"/>', "url(#Pd)", 3)
            + two_tone("M60,22 Q32,14 14,40 Q36,28 56,38 Z", mat, 3, 40, True) + ink('<rect x="54" y="18" width="16" height="10" rx="2"/>', "url(#Md)", 2.4))


def tuning_fork():
    return (ink('<path d="M44,14 L54,14 L54,62 Q54,72 64,72 Q74,72 74,62 L74,14 L84,14 L84,62 Q84,82 68,84 L68,96 L60,96 L60,84 Q44,82 44,62 Z"/>', "url(#M)", 3)
            + ink('<rect x="56" y="94" width="16" height="20" rx="3"/>', "url(#P)", 3) + spec("M47,18 L47,62", 1.6, 0.8)
            + zap("M30,30 Q24,44 30,58 M98,30 Q104,44 98,58", 1.6, 4))


def tower_box(mat="url(#P)"):
    return two_tone("M30,40 L98,40 L98,104 L30,104 Z", mat, 3.4) + spec("M33,43 L95,43", 1.6, 0.7)


def ghost(d):
    return f'<path d="{d}" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="5 4" opacity="0.7"/>'


# ---- assassin (violet)
A = "assassin"
G("bailout_harness", "completed", A, harness() + lamp(64, 64, 5) + glow('<path d="M50,110 L78,110 L64,126 Z" fill="url(#E)"/>') + ink('<rect x="50" y="98" width="28" height="12" rx="3"/>', "url(#Md)", 2.4))
G("bloodglass_edge", "completed", A, T(blade("curved", mat="url(#Gl)"), -4, 0, 30) + sym("drop", 92, 88, 0.85))
G("coup_blade", "completed", A, T(blade("cleaver", guard="wing"), 0, 0, 36) + badge("star", 96, 96, 0.75))
G("cutthroat_edge", "completed", A, T(blade("hooked", guard="spike"), -2, 0, 32) + badge("chev", 96, 96, 0.75))
G("ghost_vane", "completed", A, two_tone("M16,70 Q50,24 112,20 Q86,40 80,70 Q60,62 16,70 Z", "url(#P)", 3.4, 70)
  + lines("M40,62 Q60,40 94,28 M60,64 Q72,46 100,26", 1.4, 0.5) + ink('<rect x="58" y="66" width="8" height="46" rx="3"/>', "url(#Md)", 2.6)
  + ghost("M20,92 Q50,62 104,58") + spec("M22,66 Q52,30 104,22", 1.6, 0.7))
G("hollow_signal", "completed", A, dish() + sym("moon", 94, 28, 0.85))
G("armor_breaker", "completed", A, T(ink('<path d="M20,40 L56,30 L60,56 L40,74 L18,62 Z"/>', "url(#Md)", 3) + lines("M38,36 L44,52 L34,62", 1.6, 0.8, "ACC"), 0, 0)
  + T(blade("needle", guard="spike"), 6, 4, 40))
G("nightfall_shard", "completed", A, T(crystal("url(#Gl)", shape="shard"), -4, 0, 0, 0.95) + badge("moon", 92, 92, 0.75))
G("phase_blinker", "completed", A, bracer() + ink('<rect x="46" y="54" width="36" height="22" rx="4"/>', "#0A0E18", 2.4) + lamp(64, 65, 5)
  + ghost("M8,64 Q22,40 36,64 Q22,88 8,64 Z") + zap("M100,64 L118,64 M110,56 L118,64 L110,72", 1.8, 4))
G("quantum_shiv", "completed", A, T(ghost(BLADE["dagger"]), 10, -6, 40) + T(blade("dagger", guard="disc"), -4, 4, 40))
G("reaper_coil", "completed", A, scythe() + coil(66, 82, 22, 24, 4, core=False) + sym("moon", 92, 26, 0.7))
G("sabot_greaves", "completed", A, boot("side", 2) + ink('<path d="M100,24 L112,28 L108,40 Z"/><path d="M92,10 L104,12 L100,22 Z"/>', "url(#M)", 2))
G("rending_edge", "completed", A, T(blade("serrated", guard="bar"), -2, 0, 38) + badge("cross", 96, 96, 0.75))

# ---- enchanter (pink)
N = "enchanter"
G("amplifier_array", "completed", N, dish() + zap("M94,28 L110,14", 2, 5) + sym("plus", 108, 30, 0.55))
G("chrono_charm", "completed", N, spindle())
G("clarity_relay", "completed", N, ''.join(ink(f'<path d="M60,18 L68,18 L66,34 L62,34 Z" transform="rotate({a} 64 64)"/>', "url(#M)", 2.4) for a in (0, 90, 180, 270))
  + f'<circle cx="64" cy="64" r="34" fill="none" stroke="{INK}" stroke-width="14"/><circle cx="64" cy="64" r="34" fill="none" stroke="url(#P)" stroke-width="9"/>'
  + ink('<circle cx="64" cy="64" r="24"/>', "#0E1322", 2.4) + sym("eye", 64, 64, 1.4) + spec("M34,52 A30,30 0 0 1 52,34", 1.6, 0.8))
G("coolant_halo", "completed", N, halo(44, 15, 34, "url(#M)") + T(orb(22, cage=False), 0, 14) + sym("drop", 64, 78, 0.6))
G("couriers_halo", "completed", N, halo(40, 13, 44, "url(#P)")
  + two_tone("M24,44 Q8,30 10,12 Q22,26 40,30 Z", "url(#W)", 2.6, 20) + two_tone("M104,44 Q120,30 118,12 Q106,26 88,30 Z", "url(#W)", 2.6, 110)
  + sym("chev", 64, 84, 1.1))
G("harmonic_conduit", "completed", N, tuning_fork())
G("lifeline_rig", "completed", N, harness() + sym("plus", 64, 64, 0.8))
G("mender_pylon", "completed", N, pylon(96) + lamp(64, 22, 5) + sym("plus", 64, 62, 0.8))
G("overflow_vessel", "completed", N, vessel() + glow('<path d="M50,24 Q46,10 58,8 Q60,18 64,14 Q70,6 78,12 Q82,20 78,24 Z" fill="url(#E)"/><path d="M80,26 Q90,34 88,46" fill="none" stroke="ACC" stroke-width="4"/>') + sym("drop", 64, 86, 0.8))
G("quarantine_field", "completed", N, zap("M24,90 Q24,30 64,22 Q104,30 104,90 M44,90 Q44,46 64,40 Q84,46 84,90 M30,60 L98,60", 1.4, 3.5)
  + two_tone("M20,90 L108,90 L100,108 L28,108 Z", "url(#M)", 3.2, 98, True) + lamp(64, 92, 4))
G("resonant_chime", "completed", N, bell() + zap("M18,40 Q10,58 18,76 M110,40 Q118,58 110,76", 1.6, 4))
G("sanctum_lens", "completed", N, lens(64, 54, 30) + ink('<path d="M56,90 L72,90 L80,112 L48,112 Z"/>', "url(#Md)", 3) + sym("plus", 64, 54, 1.0))
G("starlight_censer", "completed", N, lines("M44,8 L52,44 M84,8 L76,44", 2.4, 0.9, "url(#M)") + vessel() + sym("star", 64, 76, 0.9))
G("stasis_projector", "completed", N, glow('<circle cx="64" cy="54" r="38" fill="ACC" opacity="0.18"/>') + zap("M26,54 A38,38 0 1 1 102,54", 1.4, 4)
  + T(gear(64, 54, 16, 8, "url(#P)"), 0, 0) + two_tone("M30,92 L98,92 L90,112 L38,112 Z", "url(#M)", 3.2, 100, True) + lamp(64, 98, 3.5))
G("focus_greaves", "completed", N, boot("light", 2) + badge("chev", 52, 56, 0.7))

# ---- engage (yellow)
E_ = "engage"
G("plated_greaves", "completed", E_, boot("plated", 2))
G("charge_beacon", "completed", E_, pylon(100) + lamp(64, 18, 6) + zap("M84,18 Q96,26 92,40 M44,18 Q32,26 36,40", 1.6, 4) + sym("chev", 64, 64, 0.8))
G("leech_core", "completed", E_, orb(30) + ink('<path d="M44,92 L50,112 L56,92 Z"/><path d="M72,92 L78,112 L84,92 Z"/>', "url(#W)", 2.4) + sym("drop", 64, 64, 0.7))
G("static_primer", "completed", E_, cell(64, 64, 48, 80, window=False) + coil(64, 64, 54, 34, 4, core=False) + badge("bolt", 64, 38, 0.8))

# ---- fighter (teal)
F_ = "fighter"
# Cycle Edge: broad vibro blade with a recharge loop of cable circling it; the loop's arrowhead glows.
G("cycle_edge", "completed", F_, T(
    f'<ellipse cx="64" cy="52" rx="30" ry="11" fill="none" stroke="{INK}" stroke-width="11"/>'
    f'<path d="M34,52 A30,11 0 0 1 94,52" fill="none" stroke="url(#C)" stroke-width="6"/>'
    + blade("broad", guard="wing", wide=1.45)
    + f'<path d="M94,52 A30,11 0 0 1 34,52" fill="none" stroke="{INK}" stroke-width="11"/><path d="M94,52 A30,11 0 0 1 40,58" fill="none" stroke="url(#C)" stroke-width="6"/>'
    + zap("M58,62 Q46,62 38,57", 2, 5) + glow('<path d="M42,50 L32,57 L44,63 Z" fill="#FFFFFF"/>')
    + lines("M56,40 L72,40 M56,30 L72,30", 1.4, 0.55, "ACC"), 0, 0, 36))
G("fixation_brand", "completed", F_, ink('<rect x="58" y="44" width="12" height="70" rx="3" transform="rotate(30 64 64)"/>', "url(#Md)", 3)
  + T(ink('<circle cx="64" cy="64" r="24"/>', "url(#M)", 3.2) + ink('<circle cx="64" cy="64" r="16"/>', "#1A1210", 2.4) + sym("eye", 64, 64, 0.9), 18, -18))
G("grapnel_launcher", "completed", F_, bracer() + ink('<rect x="52" y="12" width="24" height="30" rx="4"/>', "url(#M)", 3)
  + ink('<path d="M64,12 L64,2 M54,4 Q64,-4 74,4"/>', "none", 4) + lines("M64,40 L64,58", 2, 0.8, "url(#C)"))
G("crimson_reaver", "completed", F_, T(blade("cleaver", guard="spike"), -2, 0, 36) + badge("drop", 96, 96, 0.75))
G("polarity_edge", "completed", F_, T(blade("broad", mat="url(#W)", guard="wing"), -2, 0, 38) + badge("cross", 96, 96, 0.75))
G("primer_gauntlet", "completed", F_, gauntlet() + badge("bolt", 62, 66, 0.9))
G("pursuit_servos", "completed", F_, gear(52, 64, 30, 9) + lamp(52, 64, 5) + sym("chev", 98, 64, 1.0))
G("ravager_gauntlet", "completed", F_, gauntlet(knuckle="url(#Md)") + ''.join(ink(f'<path d="M{x},22 L{x + 6},2 L{x + 10},22 Z"/>', "url(#M)", 2) for x in (39, 53, 67, 81)) + sym("drop", 64, 66, 0.8))
G("riot_gauntlet", "completed", F_, gauntlet("url(#M)", "url(#P)") + ink('<path d="M44,50 L84,50 L80,82 L64,90 L48,82 Z"/>', "url(#P)", 2.8) + lamp(64, 66, 3.5))
G("snare_dynamo", "completed", F_, coil(64, 64, 70, 44, 5, core=False) + ink('<rect x="20" y="36" width="10" height="56" rx="3"/><rect x="98" y="36" width="10" height="56" rx="3"/>', "url(#M)", 2.6)
  + zap("M108,98 Q118,110 104,118 Q90,122 84,110", 1.6, 4) + lamp(64, 26, 3.5))
G("surge_bracer", "completed", F_, bracer() + coil(64, 66, 66, 18, 3, core=False) + sym("bolt", 64, 30, 0.7))
G("sword_of_snow", "completed", F_, T(blade("sword", mat="url(#Gl)", guard="wing"), -4, 0, 38) + sym("snow", 96, 92, 0.9))
# Thermal Cutter: heavy bar cutter (motor housing + long cutting bar with teeth); a coolant pipe
# loops from the housing along the bar; the hot cutting edge glows.
G("thermal_cutter", "completed", F_, T(
    ink('<path d="M50,40 L118,40 Q126,40 126,50 Q126,60 118,60 L50,60 Z"/>', "url(#M)", 3.2)
    + ''.join(ink(f'<path d="M{x},60 L{x + 4},66 L{x + 8},60 Z"/>', "url(#Md)", 1.4) for x in range(52, 118, 9))
    + zap("M52,62 L118,62 Q124,62 124,54", 2, 5)
    + spec("M52,43 L118,43", 1.4, 0.8) + lines("M58,50 L114,50", 2, 0.5)
    + two_tone("M8,30 L52,30 L56,40 L56,64 L48,74 L8,74 Z", "url(#P)", 3.4, 52, True)
    + ink('<rect x="14" y="38" width="26" height="22" rx="3"/>', "#0A0E18", 2.2)
    + ''.join(f'<rect x="{x}" y="41" width="3" height="16" fill="url(#M)"/>' for x in (18, 25, 32))
    + ink('<path d="M14,74 L40,74 L36,96 Q26,102 16,96 Z"/>', "url(#Md)", 3)
    + f'<path d="M44,32 Q60,18 88,30 Q104,36 112,40" fill="none" stroke="{INK}" stroke-width="9"/><path d="M44,32 Q60,18 88,30 Q104,36 112,40" fill="none" stroke="url(#C)" stroke-width="4.5"/>'
    + spec("M11,33 L50,33", 1.6, 0.7) + lamp(46, 50, 3), 0, 4, -28))

# ---- mage (magenta)
M_ = "mage"
G("arc_cartridge", "completed", M_, T(bullet(64, "url(#P)", 90), 0, 0, 40, 1.05) + zap("M22,40 L34,46 L28,52 L42,60", 1.8, 4.5))
G("codito_cloak", "completed", M_, cloak() + zap("M30,40 L40,30 M94,34 L104,44 M20,92 L30,86", 1.6, 4) + lamp(64, 30, 3))
G("drain_prism", "completed", M_, T(crystal("url(#Gl)", shape="prism"), 0, 6, 180, 0.9) + zap("M8,28 L40,40 M120,28 L88,40", 2, 5) + sym("drop", 64, 52, 0.75))
G("fracture_emitter", "completed", M_, crystal("url(#Gl)", core=False, shape="hex") + zap("M64,22 L58,44 L70,58 L60,74 L68,96", 2.6, 7))
G("wellspring_orb", "completed", M_, orb(36))
G("hardlight_cocoon", "completed", M_, ink('<path d="M64,10 Q102,26 100,66 Q98,108 64,118 Q30,108 28,66 Q26,26 64,10 Z"/>', "url(#Gl)", 3.4)
  + lines("M64,10 L64,118 M30,48 Q64,40 98,48 M28,80 Q64,72 100,80", 1.4, 0.6, "#FFFFFF") + glow('<ellipse cx="64" cy="66" rx="14" ry="22" fill="url(#E)" opacity="0.7"/>')
  + spec("M36,40 Q44,20 62,14", 2, 0.8))
G("ion_lance", "completed", M_, T(gun("lance", stock=False), -4, 0, 0, 1.0))
G("nebula_veil", "completed", M_, ink('<rect x="20" y="16" width="88" height="10" rx="4"/>', "url(#M)", 2.8)
  + two_tone("M26,26 L102,26 Q98,70 108,112 Q86,100 64,112 Q42,100 20,112 Q30,70 26,26 Z", "url(#Gl)", 3.2)
  + ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFF" opacity="0.85"/>' for x, y, r in ((44, 50, 2), (78, 44, 1.6), (60, 74, 2.4), (86, 82, 1.8), (40, 92, 1.5)))
  + lamp(60, 74, 3))
G("nova_lattice", "completed", M_, crystal("url(#Gl)", core=False, shape="diamond") + lines("M30,60 L64,14 L98,60 L64,114 Z M47,37 L81,83 M81,37 L47,83", 1.2, 0.5, "#FFF") + sym("star", 64, 60, 1.2))
G("overcharge_greaves", "completed", M_, boot("std", 3) + badge("bolt", 52, 50, 0.7))
G("pulsar_focus", "completed", M_, zap("M64,4 L64,30 M64,98 L64,124", 2.4, 7) + orb(28) + T(halo(42, 12, 64, "url(#M)"), 0, 0, 30))
G("pyre_matrix", "completed", M_, flame_bowl())
G("scorch_mantle", "completed", M_, two_tone("M12,62 Q14,30 46,26 L56,60 L30,80 Z", "url(#P)", 3.2, 40) + two_tone("M116,62 Q114,30 82,26 L72,60 L98,80 Z", "url(#P)", 3.2, 100)
  + ink('<path d="M46,26 L82,26 L76,70 L52,70 Z"/>', "url(#Md)", 3) + spec("M18,56 Q20,34 44,30", 1.8, 0.7)
  + glow('<path d="M64,112 Q86,96 80,76 Q74,84 72,80 Q72,66 64,56 Q60,70 54,74 Q50,70 48,76 Q42,96 64,112 Z" fill="url(#E)"/>'))
G("signal_jammer", "completed", M_, tower_box() + ink('<rect x="40" y="10" width="6" height="32" rx="2"/><rect x="80" y="18" width="6" height="24" rx="2"/>', "url(#M)", 2.4)
  + ink('<rect x="40" y="54" width="48" height="26" rx="3"/>', "#0A0E18", 2.4) + zap("M42,67 L48,60 L54,74 L60,58 L66,76 L72,60 L78,72 L86,66", 1.6, 3.5) + lamp(43, 10, 3) + lamp(83, 18, 2.5))
G("blazing_codex", "completed", M_, glow('<circle cx="64" cy="64" r="40" fill="url(#Eh)"/>') + ink('<circle cx="64" cy="64" r="24"/>', "#05070D", 2)
  + f'<ellipse cx="64" cy="64" rx="48" ry="12" fill="none" stroke="ACC" stroke-width="5" opacity="0.6" transform="rotate(-20 64 64)" filter="url(#gl)"/>'
  + f'<ellipse cx="64" cy="64" rx="48" ry="12" fill="none" stroke="#FFF" stroke-width="1.8" transform="rotate(-20 64 64)"/>'
  + ink('<circle cx="64" cy="64" r="15"/>', "#000", 0) + spec("M46,56 A20,20 0 0 1 58,44", 1.6, 0.6))
G("thermite_codex", "completed", M_, book() + badge("flame", 62, 60, 1.0))
G("umbral_lens", "completed", M_, lens(64, 60, 32, tint="#141022") + sym("moon", 64, 60, 1.3))
G("void_siphon", "completed", M_, two_tone("M20,24 L108,24 L76,74 L76,112 L52,112 L52,74 Z", "url(#M)", 3.4)
  + ink('<ellipse cx="64" cy="26" rx="40" ry="10"/>', "#05070D", 2.4) + glow('<ellipse cx="64" cy="26" rx="22" ry="5" fill="ACC" opacity="0.7"/>')
  + coil(64, 88, 30, 18, 3, core=False) + spec("M24,28 L54,72", 1.4, 0.6))
G("wake_coil", "completed", M_, T(coil(64, 64, 34, 70, 6), 0, 0, 90) + sym("chev", 64, 98, 1.0) + lamp(64, 30, 3))
G("zenith_orb", "completed", M_, two_tone("M64,70 L104,112 L24,112 Z", "url(#M)", 3.4) + T(orb(24), 0, -26) + zap("M64,4 L64,10", 2, 5))
G("zerus_blade", "completed", M_, T(blade("broad", mat="url(#L)", guard="spike", edge="M64,20 L60,40 L68,52 L60,66 L66,80"), -2, 0, 38))

# ---- marksman (lime)
K = "marksman"
G("arc_driver", "completed", K, T(gun("rail", coils=3) + zap("M88,50 L94,62 L100,50 L106,62", 1.4, 3.5), 0, 0, -32))
G("burst_capacitor", "completed", K, cell(64, 64, 52, 80, sy="bolt") + lines("M28,30 L18,26 M28,50 L16,50 M100,30 L110,26 M100,50 L112,50", 2.4, 0.8, "ACC"))
G("crimson_scope", "completed", K, T(scope(56), 0, -6, 0, 1.0) + badge("drop", 64, 100, 0.8))
G("deadeye_scope", "completed", K, T(scope(56, 10, 116, 15), 0, -4, -35) + badge("eye", 96, 96, 0.8))
G("dielectric_scope", "completed", K, scope(48) + ''.join(ink(f'<rect x="{x}" y="32" width="6" height="32" rx="3"/>', "url(#W)", 1.8) for x in (64, 72, 80)) + lines("M36,82 L36,100 M28,100 L44,100 M31,105 L41,105", 2.4, 0.9, "url(#M)"))
G("grinder_rounds", "completed", K, bullet(46) + bullet(70) + gear(96, 92, 18, 8))
G("hairtrigger_carbine", "completed", K, T(gun("carbine", scope=True), 0, 0, -32))
G("hullbreaker_lance", "completed", K, T(gun("lance"), 0, 0, -40))
G("lifeline_tracer", "completed", K, T(bullet(64, "url(#M)", 80), 0, 0, 40) + zap("M14,114 L44,84", 3, 7) + badge("plus", 96, 96, 0.7))
G("overclock_rail", "completed", K, T(gun("rail") + lines("M40,38 L36,28 M54,38 L50,28 M68,38 L64,28", 2.6, 0.9, "ACC"), 0, -6, -32) + badge("chev", 96, 98, 0.7))
G("storm_bow", "completed", K, T(gun("carbine", coils=3, stock=True) + glow('<rect x="56" y="52" width="24" height="6" rx="2" fill="url(#E)"/>'), 0, 0, -20))
G("ricochet_coilgun", "completed", K, T(gun("pistol", coils=3), -6, 6, 0, 0.95) + zap("M108,40 L118,20 L100,8", 1.6, 4))
G("shardglass_repeater", "completed", K, T(gun("carbine") + T(crystal("url(#Gl)", core=True, shape="shard"), -8, 26, 170, 0.45), 0, 0, -20))
G("spin_up_barrel", "completed", K, ''.join(ink(f'<rect x="40" y="{y}" width="72" height="9" rx="3"/>', "url(#M)" if i % 2 else "url(#Md)", 2.4) for i, y in enumerate((42, 52, 62, 72)))
  + two_tone("M16,36 L44,36 L44,90 L16,90 Z", "url(#P)", 3.2, 30) + ink('<rect x="76" y="38" width="10" height="46" rx="3"/>', "url(#C)", 2.4)
  + lines("M90,32 L102,28 M92,92 L104,98", 2.4, 0.8, "ACC") + spec("M42,44 L110,44", 1.2, 0.7))
G("fleet_greaves", "completed", K, boot("side", 2) + sym("chev", 18, 64, 0.8))
G("strider_optics", "completed", K, lens(38, 60, 20) + lens(90, 60, 20) + ink('<rect x="54" y="56" width="20" height="8" rx="3"/>', "url(#Md)", 2.4) + lamp(38, 60, 3) + lamp(90, 60, 3))

# ---- shared
# Ultralight Thrusters: a stripped skeletal boot (cut-outs, bare struts) with one big heel nozzle
# and a long thrust plume; speed lines trail it.
G("ultralight_thrusters", "completed", "shared",
  lines("M8,34 L30,34 M4,46 L24,46 M10,58 L26,58", 2.6, 0.6, "ACC")
  + two_tone("M46,20 L70,20 L72,56 L100,66 Q108,70 106,84 L42,84 Z", "url(#P)", 3.4, 72)
  + ''.join(ink(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}"/>', "#0A0E18", 2) for x, y, rx, ry in ((58, 34, 6, 8), (58, 56, 6, 8), (84, 74, 9, 4.5)))
  + ink('<rect x="40" y="84" width="70" height="7" rx="3"/>', "url(#M)", 2.6)
  + spec("M48,24 L48,80", 1.6, 0.7) + spec("M44,86 L106,86", 1.2, 0.6)
  + ink('<path d="M24,62 L44,56 L44,82 L24,78 Z"/>', "url(#M)", 3)
  + ink('<rect x="18" y="58" width="8" height="24" rx="3"/>', "url(#Md)", 2.4)
  + glow('<path d="M18,62 L18,78 L-6,70 Z" fill="url(#E)"/>') + zap("M16,70 L2,70", 1.6, 4))

# ---- tank (green)
K_ = "tank"
G("colossus_frame", "completed", K_, frame_rig() + ink('<rect x="10" y="40" width="16" height="44" rx="5"/><rect x="102" y="40" width="16" height="44" rx="5"/>', "url(#P)", 3) + lamp(64, 64, 8))
G("faraday_shroud", "completed", K_, cloak() + lines("M36,52 L92,52 M32,72 L96,72 M28,92 L100,92", 1.2, 0.5) + zap("M40,62 L50,56 L56,64 L66,56 L72,64 L82,56", 1.6, 4))
G("frostbound_hull", "completed", K_, plate("heater", "url(#Gl)") + sym("snow", 64, 62, 1.6))
G("gravlock_bulwark", "completed", K_, plate("tower", "url(#P)") + plate_rows(36, 92, (30, 48), 12, "url(#M)") + badge("ring", 64, 82, 0.95))
G("inertia_plating", "completed", K_, plate("kite", "url(#P)") + plate_rows(42, 86, (34, 52), 12, "url(#M)") + sym("chev", 64, 84, 1.0))
G("leech_furnace", "completed", K_, tower_box("url(#M)") + ink('<rect x="42" y="56" width="44" height="34" rx="4"/>', "#120A08", 2.4)
  + glow('<path d="M50,90 Q46,74 56,66 Q58,76 64,72 Q62,60 72,56 Q82,70 78,90 Z" fill="url(#E)"/>')
  + ink('<rect x="40" y="18" width="14" height="24" rx="2"/>', "url(#Md)", 2.4) + sym("drop", 92, 32, 0.6))
G("mask_of_marples", "completed", K_, mask())
G("quench_anchor", "completed", K_, anchor() + lamp(64, 20, 3.2))
G("razorwire_plating", "completed", K_, plate("heater", "url(#P)") + lines("M28,40 L36,34 L44,42 L52,34 L60,42 L68,34 L76,42 L84,34 L92,42 L100,36 M30,74 L38,68 L46,76 L54,68 L62,76 L70,68 L78,76 L86,68 L94,76", 3, 1, "url(#M)")
  + lines("M28,40 L36,34 L44,42 L52,34 L60,42 L68,34 L76,42 L84,34 L92,42 L100,36", 1, 0.8, INK))
G("reactive_ablative", "completed", K_, plate("chest", "url(#P)") + ''.join(ink(f'<rect x="{x}" y="{y}" width="16" height="14" rx="2"/>', "url(#M)", 2) for x, y in ((40, 36), (56, 36), (72, 36), (40, 54), (72, 54), (48, 72), (64, 72)))
  + badge("star", 64, 58, 0.6))
G("recovery_matrix", "completed", K_, orb(34) + sym("plus", 64, 64, 0.9))
G("reservoir_plating", "completed", K_, plate("chest", "url(#P)") + ''.join(cell(x, 66, 14, 40) for x in (48, 64, 80)))
G("rustbloom_plating", "completed", K_, plate("heater", "url(#P)") + ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#B5582A" stroke="{INK}" stroke-width="1.2" opacity="0.95"/>' for x, y, r in ((48, 44, 7), (58, 52, 4), (80, 70, 8), (52, 82, 5), (70, 92, 4)))
  + f'<circle cx="64" cy="64" r="58" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="4 7" opacity="0.7"/>')
G("staticbloom_mantle", "completed", K_, plate("mantle") + ink('<path d="M44,20 Q64,10 84,20 L80,36 Q64,30 48,36 Z"/>', "url(#Md)", 3) + badge("bolt", 64, 70, 0.95)
  + f'<circle cx="64" cy="64" r="58" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="4 7" opacity="0.7"/>')
G("unyielding_core", "completed", K_, orb(28, cage=False) + ink('<path d="M24,40 L40,30 L40,98 L24,88 Z"/><path d="M104,40 L88,30 L88,98 L104,88 Z"/>', "url(#M)", 3)
  + rivets([(32, 46), (32, 82), (96, 46), (96, 82)], 2.2))

# ---- warden (white)
W_ = "warden"
G("anchor_bond", "completed", W_, chain(0, -6) + badge("plus", 64, 96, 0.8))
G("roaming_greaves", "completed", W_, boot("std", 1) + zap("M24,104 Q16,90 22,72", 1.6, 4) + lines("M14,40 L28,40 M10,52 L28,52", 2.4, 0.7, "ACC"))
G("last_stand_aegis", "completed", W_, plate("kite", "url(#W)") + badge("plus", 64, 58, 1.0) + zap("M38,88 L50,88 L56,78 L62,98 L68,84 L90,84", 1.6, 4))
G("insulated_greaves", "completed", W_, boot("insulated", 2))
G("interceptor_harness", "completed", W_, two_tone("M38,30 L90,30 L94,88 L34,88 Z", "url(#M)", 3.4)
  + ''.join(ink(f'<rect x="{x}" y="36" width="20" height="54" rx="8"/>', "url(#P)", 3) + ink(f'<path d="M{x + 2},90 L{x + 18},90 L{x + 16},98 L{x + 4},98 Z"/>', "url(#Md)", 2.4)
            + glow(f'<path d="M{x + 4},99 L{x + 16},99 L{x + 10},116 Z" fill="url(#E)"/>') for x in (20, 88))
  + ink('<rect x="48" y="42" width="32" height="34" rx="4"/>', "#0A0E18", 2.4) + sym("chev", 64, 59, 0.9) + spec("M41,33 L87,33", 1.6, 0.7))
G("lattice_bastion", "completed", W_, plate("tower", "url(#W)") + zap("M44,30 L56,24 L68,30 L68,44 L56,50 L44,44 Z M68,30 L80,24 L92,30 L92,44 L80,50 L68,44 M56,50 L56,64 L68,70 L80,64 L80,50", 1.4, 3.5) + lamp(64, 88, 4))
G("scouts_lantern", "completed", W_, ink('<rect x="44" y="20" width="40" height="10" rx="3"/><rect x="40" y="96" width="48" height="12" rx="3"/>', "url(#M)", 2.8)
  + ink('<rect x="46" y="30" width="36" height="66" rx="4"/>', "#0E1322", 3) + glow('<rect x="52" y="38" width="24" height="50" rx="3" fill="url(#E)" opacity="0.85"/>')
  + lines("M46,50 L82,50 M46,74 L82,74 M64,30 L64,96", 3, 1, "url(#M)") + ink('<path d="M58,20 L58,8 L70,8 L70,20"/>', "none", 3)
  + zap("M30,40 Q22,62 30,84 M98,40 Q106,62 98,84", 1.4, 3.5))
G("slipstream_mantle", "completed", W_, cloak() + zap("M104,96 Q116,80 110,60 M96,108 Q112,100 118,88", 1.6, 4))
G("survey_drone", "completed", W_, drone() + zap("M44,108 L64,118 L84,108", 1.4, 3.5))
