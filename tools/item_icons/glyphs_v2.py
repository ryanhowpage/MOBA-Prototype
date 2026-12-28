# v2 (Lit Hull) item glyphs built from motifs_v2.py. Key = item id; (tier, class, body).
# Tier sets the baked frame, class sets the color.


def G(k, tier, cat, body):
    GLYPHS[k] = (tier, cat, shadow(body))


# ---- starters
G("scout_fins", "starter", "warden", fins(2) + lamp(92, 100, 2.5))

# ---- advanced
G("sight_rail", "advanced", "marksman", scope(52))
G("trigger_assembly", "advanced", "marksman",
  ink('<path d="M54,60 Q50,92 72,92 Q86,92 86,74" fill="none"/>', "none", 0)
  + f'<path d="M50,60 Q48,96 72,96 Q92,96 90,70" fill="none" stroke="{INK}" stroke-width="10"/><path d="M50,60 Q48,96 72,96 Q92,96 90,70" fill="none" stroke="url(#M)" stroke-width="5"/>'
  + two_tone("M22,30 L106,30 L106,62 L22,62 Z", "url(#M)", 3.4, 46, True) + ink('<path d="M64,62 L72,62 Q74,80 62,86 Q68,74 64,62 Z"/>', "url(#P)", 2.6)
  + coil(36, 46, 10, 24, 3, core=False) + ink('<rect x="80" y="36" width="20" height="20" rx="3"/>', "url(#P)", 2.6) + lamp(90, 46, 3.5) + spec("M25,33 L103,33", 1.6, 0.7))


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


# ---- assassin (violet)
A = "assassin"
G("bailout_harness", "completed", A, harness() + lamp(64, 64, 5) + glow('<path d="M50,110 L78,110 L64,126 Z" fill="url(#E)"/>') + ink('<rect x="50" y="98" width="28" height="12" rx="3"/>', "url(#Md)", 2.4))

# ---- enchanter (pink)
N = "enchanter"
G("lifeline_rig", "completed", N, harness() + sym("plus", 64, 64, 0.8))
G("overflow_vessel", "completed", N, vessel() + glow('<path d="M50,24 Q46,10 58,8 Q60,18 64,14 Q70,6 78,12 Q82,20 78,24 Z" fill="url(#E)"/><path d="M80,26 Q90,34 88,46" fill="none" stroke="ACC" stroke-width="4"/>') + sym("drop", 64, 86, 0.8))
G("quarantine_field", "completed", N, zap("M24,90 Q24,30 64,22 Q104,30 104,90 M44,90 Q44,46 64,40 Q84,46 84,90 M30,60 L98,60", 1.4, 3.5)
  + two_tone("M20,90 L108,90 L100,108 L28,108 Z", "url(#M)", 3.2, 98, True) + lamp(64, 92, 4))

# ---- fighter (teal)
F_ = "fighter"
G("pursuit_servos", "completed", F_, gear(52, 64, 30, 9) + lamp(52, 64, 5) + sym("chev", 98, 64, 1.0))
G("ravager_gauntlet", "completed", F_, gauntlet(knuckle="url(#Md)") + ''.join(ink(f'<path d="M{x},22 L{x + 6},2 L{x + 10},22 Z"/>', "url(#M)", 2) for x in (39, 53, 67, 81)) + sym("drop", 64, 66, 0.8))
G("riot_gauntlet", "completed", F_, gauntlet("url(#M)", "url(#P)") + ink('<path d="M44,50 L84,50 L80,82 L64,90 L48,82 Z"/>', "url(#P)", 2.8) + lamp(64, 66, 3.5))
G("snare_dynamo", "completed", F_, coil(64, 64, 70, 44, 5, core=False) + ink('<rect x="20" y="36" width="10" height="56" rx="3"/><rect x="98" y="36" width="10" height="56" rx="3"/>', "url(#M)", 2.6)
  + zap("M108,98 Q118,110 104,118 Q90,122 84,110", 1.6, 4) + lamp(64, 26, 3.5))

# ---- mage (magenta)
M_ = "mage"
G("fracture_emitter", "completed", M_, crystal("url(#Gl)", core=False, shape="hex") + zap("M64,22 L58,44 L70,58 L60,74 L68,96", 2.6, 7))

# ---- marksman (lime)
K = "marksman"
G("shardglass_repeater", "completed", K, T(gun("carbine") + T(crystal("url(#Gl)", core=True, shape="shard"), -8, 26, 170, 0.45), 0, 0, -20))

# ---- tank (green)
K_ = "tank"
G("frostbound_hull", "completed", K_, plate("heater", "url(#Gl)") + sym("snow", 64, 62, 1.6))
G("razorwire_plating", "completed", K_, plate("heater", "url(#P)") + lines("M28,40 L36,34 L44,42 L52,34 L60,42 L68,34 L76,42 L84,34 L92,42 L100,36 M30,74 L38,68 L46,76 L54,68 L62,76 L70,68 L78,76 L86,68 L94,76", 3, 1, "url(#M)")
  + lines("M28,40 L36,34 L44,42 L52,34 L60,42 L68,34 L76,42 L84,34 L92,42 L100,36", 1, 0.8, INK))
G("rustbloom_plating", "completed", K_, plate("heater", "url(#P)") + ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#B5582A" stroke="{INK}" stroke-width="1.2" opacity="0.95"/>' for x, y, r in ((48, 44, 7), (58, 52, 4), (80, 70, 8), (52, 82, 5), (70, 92, 4)))
  + f'<circle cx="64" cy="64" r="58" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="4 7" opacity="0.7"/>')
G("unyielding_core", "completed", K_, orb(28, cage=False) + ink('<path d="M24,40 L40,30 L40,98 L24,88 Z"/><path d="M104,40 L88,30 L88,98 L104,88 Z"/>', "url(#M)", 3)
  + rivets([(32, 46), (32, 82), (96, 46), (96, 82)], 2.2))

# ---- warden (white)
W_ = "warden"
G("last_stand_aegis", "completed", W_, plate("kite", "url(#W)") + badge("plus", 64, 58, 1.0) + zap("M38,88 L50,88 L56,78 L62,98 L68,84 L90,84", 1.6, 4))
