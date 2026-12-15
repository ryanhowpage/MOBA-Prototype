BOOT = '<path d="M44,28 L66,28 L66,66 L94,76 Q100,80 98,88 L40,88 Z"/><rect x="36" y="88" width="66" height="10" rx="3"/>'
def boot(extra):
    return S(BOOT) + L('<path d="M48,44 L62,44 M48,54 L62,54"/>', 2) + extra
def cell(extra):
    return S('<rect x="42" y="30" width="44" height="72" rx="8"/><rect x="54" y="22" width="20" height="10" rx="3"/>') + HALO(64, 66, 26) + extra

GLYPHS = {
# ---- consumables
"nanogel_injector": ("consumable", "tank",
  S('<rect x="46" y="34" width="36" height="62" rx="7"/><rect x="56" y="22" width="16" height="12" rx="3"/><path d="M60,96 L68,96 L66,112 L62,112 Z"/>')
  + L('<rect x="52" y="44" width="24" height="42" rx="3"/>', 1.6, "ACC")
  + HALO(64, 65, 20) + L('<path d="M64,54 L64,76 M53,65 L75,65"/>', 5)
  + L('<path d="M40,28 L48,36 M88,28 L80,36"/>', 2, "ACC")),
"plasma_ampoule": ("consumable", "mage",
  S('<path d="M54,22 L74,22 L74,30 L70,30 L70,46 Q92,56 92,78 Q92,106 64,106 Q36,106 36,78 Q36,56 58,46 L58,30 L54,30 Z"/>')
  + L('<path d="M42,80 Q53,72 64,80 T86,80"/>', 1.8, "ACC")
  + HALO(64, 82, 22) + L('<path d="M68,60 L58,82 L67,82 L61,98 L74,76 L65,76 Z"/>', 2.6)),
"null_buoy": ("consumable", "warden",
  S('<path d="M64,40 L80,68 L64,96 L48,68 Z"/><rect x="61" y="96" width="6" height="16"/>')
  + DOT(64, 68, 6) + HALO(64, 68, 18)
  + L('<path d="M44,38 A28,28 0 0 1 84,38 M34,28 A42,42 0 0 1 94,28"/>', 2, "ACC")
  + L('<path d="M30,22 L98,104"/>', 4)),
# ---- starters
"duelists_blade": ("starter", "marksman",
  S('<path d="M40,86 L88,30 L102,24 L96,40 L50,96 Z"/><path d="M30,78 L36,72 L58,94 L52,100 Z"/><path d="M38,92 L44,98 L30,112 L24,106 Z"/>')
  + L('<path d="M92,36 L80,48 L86,51 L72,64 L78,67 L60,84"/>', 2) + HALO(92, 38, 10)),
"apprentice_tome": ("starter", "mage",
  S('<rect x="34" y="24" width="60" height="82" rx="8"/>')
  + L('<rect x="42" y="34" width="44" height="50" rx="3"/>', 1.6, "ACC")
  + L('<path d="M48,46 L70,46 M48,56 L78,56 M48,66 L64,66"/>', 2)
  + DOT(64, 96, 3.5) + HALO(64, 58, 20)),
"iron_buckler": ("starter", "tank",
  S('<circle cx="64" cy="60" r="34"/><rect x="52" y="92" width="24" height="18" rx="4"/>')
  + L('<path d="M42,46 A26,26 0 0 1 86,46"/><path d="M48,74 A20,20 0 0 0 80,74"/>', 2)
  + DOT(64, 60, 6) + HALO(64, 60, 20)),
"pathfinders_pouch": ("starter", "warden",
  S('<rect x="26" y="48" width="76" height="54" rx="8"/><path d="M50,48 L50,36 Q50,32 54,32 L74,32 Q78,32 78,36 L78,48" fill="none"/>')
  + L('<path d="M26,66 L102,66"/>', 1.6, "ACC")
  + L('<path d="M54,84 L74,84 M64,74 L64,94"/>', 2.6) + HALO(64, 84, 14)),
"scout_ward": ("starter", "warden",
  S('<path d="M64,44 L80,70 L64,96 L48,70 Z"/><rect x="61" y="96" width="6" height="16"/>')
  + DOT(64, 70, 6) + HALO(64, 70, 18)
  + L('<path d="M44,40 A28,28 0 0 1 84,40 M34,30 A42,42 0 0 1 94,30"/>', 2, "ACC")),
# ---- components
"iron_edge": ("component", "fighter",
  '<g transform="translate(128,0) scale(-1,1)">'
  + S('<path d="M44,84 L84,28 L96,34 L58,94 Z"/><path d="M36,80 L60,98 L54,104 L30,86 Z"/><path d="M44,96 L52,102 L38,116 L30,110 Z"/>')
  + L('<path d="M100,48 L92,58 M106,58 L98,66 M80,20 L72,28"/>', 3, "ACC") + '</g>'),
"quick_gloves": ("component", "marksman",
  S('<path d="M40,58 L40,36 Q40,30 46,30 Q52,30 52,36 L52,50 L52,28 Q52,22 58,22 Q64,22 64,28 L64,50 L64,30 Q64,24 70,24 Q76,24 76,30 L76,52 L76,40 Q76,34 82,34 Q88,34 88,40 L88,76 Q88,100 64,104 Q40,100 40,80 Z"/>')
  + L('<circle cx="64" cy="76" r="10"/><path d="M64,62 L64,66 M64,86 L64,90 M50,76 L54,76 M74,76 L78,76"/>', 2)
  + HALO(64, 76, 14)),
"leech_fang": ("component", "fighter",
  S('<path d="M50,30 L78,30 L78,38 L50,38 Z"/><rect x="54" y="38" width="20" height="46" rx="3"/><path d="M60,84 L68,84 L64,110 Z"/>')
  + L('<path d="M58,48 L70,48 M58,58 L70,58 M58,68 L70,68"/>', 1.6, "ACC")
  + DOT(64, 110, 3) + HALO(64, 62, 16)),
"amplifying_shard": ("component", "mage",
  cell(L('<path d="M68,42 L56,66 L66,66 L60,90 L74,60 L64,60 Z"/>', 2.5))),
"focus_crystal": ("component", "enchanter",
  S('<rect x="38" y="38" width="52" height="52" rx="6"/>')
  + L('<path d="M46,30 L46,38 M58,30 L58,38 M70,30 L70,38 M82,30 L82,38 M46,90 L46,98 M58,90 L58,98 M70,90 L70,98 M82,90 L82,98 M30,46 L38,46 M30,58 L38,58 M30,70 L38,70 M30,82 L38,82 M90,46 L98,46 M90,58 L98,58 M90,70 L98,70 M90,82 L98,82"/>', 2, "ACC")
  + L('<path d="M54,70 L64,56 L74,70 M54,80 L64,66 L74,80"/>', 2.6) + HALO(64, 64, 18)),
"ruby_shard": ("component", "tank",
  S('<circle cx="64" cy="68" r="36"/><rect x="54" y="22" width="20" height="12" rx="3"/>') + HALO(64, 68, 26)
  + L('<path d="M64,50 L64,86 M46,68 L82,68"/>', 6)),
"sapphire_shard": ("component", "mage",
  S('<rect x="20" y="42" width="76" height="44" rx="8"/><rect x="96" y="54" width="12" height="20" rx="3"/>') + HALO(58, 64, 26)
  + L('<path d="M34,54 L34,74 M48,54 L48,74 M62,54 L62,74 M76,54 L76,74"/>', 5)),
"cloth_vest": ("component", "tank",
  S('<path d="M44,24 L54,24 Q64,36 74,24 L84,24 L100,38 L92,54 L86,50 L86,104 L42,104 L42,50 L36,54 L28,38 Z"/>')
  + L('<path d="M48,64 L80,64 M48,78 L80,78 M48,92 L80,92"/>', 1.8, "ACC")),
"swift_boots": ("component", "shared",
  boot(L('<path d="M40,108 L98,108 M46,116 L92,116"/>', 3, "ACC"))),
# ---- completed
"scouts_lantern": ("completed", "warden",
  S('<path d="M56,58 L72,58 L80,112 L48,112 Z"/><rect x="58" y="44" width="12" height="14"/>')
  + L('<path d="M54,84 L74,84 M51,100 L77,100"/>', 1.6, "ACC")
  + DOT(64, 38, 7) + HALO(64, 38, 22)
  + L('<path d="M44,24 A26,26 0 0 0 44,52 M84,24 A26,26 0 0 1 84,52 M34,16 A38,38 0 0 0 34,60 M94,16 A38,38 0 0 1 94,60"/>', 2, "ACC")),
"armor_breaker": ("completed", "assassin",
  S('<path d="M30,46 L70,30 L82,92 L42,108 Z"/>')
  + L('<path d="M56,68 L44,58 M56,68 L46,84 M56,68 L70,62 M56,68 L66,82"/>', 1.8, "ACC")
  + S('<path d="M70,60 L102,20 L108,26 L76,66 Z"/><path d="M50,78 L60,54 L80,70 Z"/>')
  + DOT(56, 70, 4) + HALO(56, 70, 16)),
"blazing_codex": ("completed", "mage",
  HALO(64, 64, 40)
  + L('<ellipse cx="64" cy="64" rx="46" ry="14" transform="rotate(-20 64 64)"/>', 3, "ACC")
  + '<circle cx="64" cy="64" r="20" fill="VOID" stroke="WHT" stroke-width="3" filter="url(#g1)"/>'
  + L('<path d="M30,76 A46,14 -20 0 0 98,52" transform="rotate(0)"/>', 3, "ACC")),
"bulwark_plate": ("completed", "engage",
  S('<path d="M30,30 L54,24 Q64,32 74,24 L98,30 L94,74 Q90,98 64,108 Q38,98 34,74 Z"/>')
  + L('<path d="M64,34 L64,100 M40,56 L88,56"/>', 1.8, "ACC")
  + '<g fill="WHT" filter="url(#g1)"><circle cx="44" cy="40" r="2.5"/><circle cx="84" cy="40" r="2.5"/><circle cx="44" cy="70" r="2.5"/><circle cx="84" cy="70" r="2.5"/></g>'),
"chrono_charm": ("completed", "enchanter",
  S('<circle cx="64" cy="64" r="40"/>')
  + L('<path d="M64,64 L64,38 M64,64 L82,74"/>', 3)
  + L('<path d="M64,28 L64,34 M100,64 L94,64 M64,100 L64,94 M28,64 L34,64"/>', 2.4, "ACC")
  + L('<path d="M64,64 m0,-32 a32,32 0 1 1 -30,20"/>', 1.4, "ACC")
  + L('<path d="M28,46 L34,52 L40,44"/>', 2, "ACC")
  + DOT(64, 64, 4) + HALO(64, 64, 14)),
"crimson_reaver": ("completed", "fighter",
  S('<path d="M40,104 L56,60 Q62,30 96,22 Q76,36 72,62 L52,108 Z"/>')
  + '<g fill="ACC" filter="url(#g1)"><circle cx="86" cy="46" r="2.5"/><circle cx="94" cy="58" r="2"/><circle cx="82" cy="66" r="2.5"/><circle cx="92" cy="76" r="2"/><circle cx="78" cy="84" r="2"/></g>'
  + L('<path d="M62,58 Q66,40 88,28"/>', 2) + HALO(90, 30, 10)),
"last_stand_aegis": ("completed", "warden",
  S('<path d="M64,20 L100,36 L100,70 Q98,96 64,110 Q30,96 28,70 L28,36 Z"/>')
  + L('<path d="M34,66 L50,66 L56,52 L64,82 L72,58 L78,66 L94,66"/>', 2.6)
  + L('<path d="M64,30 L90,42 L90,70 Q88,90 64,100" />', 1.4, "ACC")),
"rending_edge": ("completed", "assassin",
  S('<path d="M30,100 L82,32 L94,26 L90,40 L40,108 Z"/>')
  + L('<path d="M78,70 L78,98 M64,84 L92,84"/>', 4, "ACC")
  + L('<path d="M62,102 L96,66"/>', 3) + HALO(78, 84, 14)),
"storm_bow": ("completed", "marksman",
  S('<path d="M18,58 L80,58 L90,52 L104,52 L104,64 L90,64 L84,70 L56,70 L48,92 L36,92 L40,70 L18,70 Z"/>')
  + L('<path d="M96,36 L90,44 L96,44 L90,52 M104,72 L98,80 L104,80 L98,88"/>', 2)
  + L('<path d="M26,64 L76,64"/>', 1.6, "ACC") + DOT(104, 58, 4) + HALO(104, 58, 14)),
"wellspring_orb": ("completed", "mage",
  S('<path d="M64,20 L102,42 L102,86 L64,108 L26,86 L26,42 Z"/>')
  + L('<path d="M64,20 L64,108 M26,42 L102,86 M102,42 L26,86"/>', 1.4, "ACC")
  + HALO(64, 64, 26) + '<circle cx="64" cy="64" r="14" fill="VOID" stroke="WHT" stroke-width="3" filter="url(#g1)"/>' + DOT(64, 64, 5)),
"fleet_greaves": ("completed", "marksman",
  boot(S('<path d="M44,34 L10,22 L20,50 L8,60 L44,66 Z"/>')
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
"plated_greaves": ("completed", "engage",
  boot(S('<path d="M36,36 L76,36 L80,60 L98,66 L98,84 L36,84 Z"/>')
  + '<g fill="WHT" filter="url(#g1)"><circle cx="46" cy="46" r="3"/><circle cx="66" cy="46" r="3"/><circle cx="46" cy="72" r="3"/><circle cx="88" cy="74" r="3"/></g>'
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
"focus_greaves": ("completed", "enchanter",
  boot(S('<path d="M78,14 L112,14 L112,48 L102,38 L84,56 L74,46 L92,28 Z"/>')
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
"roaming_greaves": ("completed", "warden",
  boot(L('<path d="M34,100 L4,100 M34,92 L12,92 M34,84 L18,84 M38,76 L24,76"/>', 4, "ACC")
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
# ---- added for item variety
"cycle_edge": ("completed", "fighter",
  S('<path d="M34,100 L80,40 L94,32 L90,46 L44,106 Z"/><path d="M26,92 L32,86 L50,104 L44,110 Z"/>')
  + L('<path d="M70,22 A40,40 0 0 1 106,62"/><path d="M98,56 L106,64 L112,54"/>', 2.6, "ACC")
  + L('<path d="M86,44 L52,88"/>', 2) + HALO(90, 40, 10)),
"fracture_emitter": ("completed", "mage",
  S('<path d="M64,18 L92,46 L64,110 L36,46 Z"/>')
  + L('<path d="M36,46 L92,46"/>', 1.6, "ACC")
  + L('<path d="M64,26 L58,48 L70,62 L60,80 L66,100"/>', 2.6)
  + L('<path d="M98,30 L112,20 M102,52 L118,52 M26,30 L14,20 M24,52 L10,52"/>', 2.4, "ACC")
  + HALO(64, 52, 18)),
"signal_jammer": ("completed", "mage",
  S('<path d="M50,108 L60,52 L68,52 L78,108 Z"/><circle cx="64" cy="42" r="10"/>')
  + L('<path d="M40,26 A30,30 0 0 0 40,58 M88,26 A30,30 0 0 1 88,58"/>', 2.4, "ACC")
  + L('<path d="M28,16 A46,46 0 0 0 28,68 M100,16 A46,46 0 0 1 100,68"/>', 1.6, "ACC")
  + L('<path d="M30,96 L98,30"/>', 3.4) + DOT(64, 42, 4) + HALO(64, 42, 16)),
"riot_gauntlet": ("completed", "fighter",
  S('<path d="M36,58 L36,40 Q36,34 42,34 L86,34 Q92,34 92,40 L92,76 Q92,92 78,98 L50,98 Q36,92 36,78 Z"/><rect x="44" y="98" width="40" height="14" rx="3"/>')
  + L('<path d="M50,34 L50,52 M64,34 L64,52 M78,34 L78,52 M36,58 L92,58"/>', 1.8, "ACC")
  + '<g fill="WHT" filter="url(#g1)"><circle cx="50" cy="74" r="2.6"/><circle cx="64" cy="74" r="2.6"/><circle cx="78" cy="74" r="2.6"/></g>'
  + HALO(64, 74, 16)),
"lifeline_rig": ("completed", "enchanter",
  S('<circle cx="64" cy="64" r="38"/>')
  + L('<path d="M64,46 L64,82 M46,64 L82,64"/>', 4)
  + L('<path d="M64,64 m0,-46 a46,46 0 1 1 -40,24"/>', 1.6, "ACC")
  + L('<path d="M18,40 L26,46 L32,36"/>', 2, "ACC")
  + HALO(64, 64, 20)),
"ion_lance": ("completed", "mage",
  S('<path d="M26,98 L84,40 L94,50 L36,108 Z"/><path d="M22,90 L34,102 L24,112 L12,100 Z"/>')
  + L('<path d="M40,88 L80,48"/>', 1.6, "ACC")
  + L('<path d="M92,36 L100,22 L104,32 L116,26 L108,40"/>', 2.6)
  + DOT(96, 36, 5) + HALO(96, 36, 18)),
"burst_capacitor": ("completed", "marksman",
  S('<rect x="40" y="30" width="48" height="74" rx="10"/><rect x="52" y="20" width="10" height="12" rx="2"/><rect x="66" y="20" width="10" height="12" rx="2"/>')
  + L('<path d="M70,40 L56,68 L68,68 L58,94"/>', 3.4)
  + L('<path d="M40,52 L88,52 M40,84 L88,84"/>', 1.6, "ACC")
  + HALO(64, 66, 22)),
"amplifier_array": ("completed", "enchanter",
  S('<path d="M30,52 A34,34 0 0 0 82,86 Z"/><rect x="52" y="86" width="12" height="20" rx="2"/><rect x="40" y="104" width="36" height="8" rx="3"/>')
  + L('<path d="M56,69 L84,42"/>', 2.6)
  + L('<path d="M88,26 A20,20 0 0 1 100,38 M92,14 A34,34 0 0 1 112,34"/>', 2.2, "ACC")
  + DOT(86, 40, 4.5) + HALO(86, 40, 16)),
"stasis_projector": ("completed", "enchanter",
  S('<rect x="34" y="84" width="60" height="20" rx="6"/><path d="M50,84 L56,70 L72,70 L78,84 Z"/>')
  + L('<circle cx="64" cy="44" r="24"/>', 3, "ACC")
  + L('<path d="M52,44 L76,44 M64,32 L64,56 M56,36 L72,52 M72,36 L56,52"/>', 2)
  + HALO(64, 44, 22)),
"hardlight_cocoon": ("completed", "mage",
  S('<path d="M64,18 L94,40 L94,80 L64,110 L34,80 L34,40 Z"/>')
  + L('<path d="M64,18 L64,110 M34,40 L94,80 M94,40 L34,80"/>', 1.6, "ACC")
  + L('<circle cx="64" cy="64" r="12"/>', 2.6) + DOT(64, 64, 4) + HALO(64, 64, 22)),
"interceptor_harness": ("completed", "warden",
  S('<path d="M30,36 L58,36 L58,96 Q44,104 30,96 Z"/><path d="M70,36 L98,36 L98,96 Q84,104 70,96 Z"/>')
  + L('<path d="M58,56 L70,56 M58,72 L70,72"/>', 3)
  + L('<path d="M22,22 L36,30 M106,22 L92,30"/>', 2.4, "ACC")
  + HALO(64, 64, 16)),
"grapnel_launcher": ("completed", "fighter",
  S('<rect x="22" y="70" width="40" height="24" rx="6"/><path d="M62,76 L70,76 L70,88 L62,88 Z"/>')
  + L('<path d="M70,82 Q86,76 92,52"/>', 2, "ACC")
  + S('<path d="M92,52 L84,36 M92,52 L104,40 M92,52 L94,30" fill="none"/>')
  + DOT(92, 52, 4) + HALO(92, 48, 14)),
"survey_drone": ("completed", "warden",
  S('<ellipse cx="64" cy="54" rx="18" ry="12"/><rect x="22" y="44" width="22" height="6" rx="3"/><rect x="84" y="44" width="22" height="6" rx="3"/>')
  + L('<path d="M44,74 L32,104 M84,74 L96,104"/>', 1.6, "ACC")
  + L('<path d="M36,104 L92,104"/>', 2.4, "ACC")
  + DOT(64, 54, 5) + HALO(64, 54, 18)),
# ---- energy resist (Faraday mesh motif: a grid catching lightning)
"faraday_weave": ("component", "warden",
  S('<rect x="32" y="32" width="64" height="64" rx="10"/>')
  + L('<path d="M48,32 L48,96 M64,32 L64,96 M80,32 L80,96 M32,48 L96,48 M32,64 L96,64 M32,80 L96,80"/>', 1.4, "ACC")
  + L('<path d="M70,14 L60,30 L70,30 L62,44"/>', 2.6)
  + DOT(64, 64, 4) + HALO(64, 64, 18)),
"insulated_greaves": ("completed", "warden",
  boot(L('<path d="M60,40 L66,40 L66,62 L60,62 Z M50,48 L56,48 M70,48 L76,48 M50,56 L56,56 M70,56 L76,56"/>', 1.4, "ACC")
  + L('<path d="M98,16 L84,38 L96,38 L82,60"/>', 2.6)
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
"faraday_shroud": ("completed", "tank",
  S('<path d="M64,18 Q92,22 96,52 L104,108 L24,108 L32,52 Q36,22 64,18 Z"/>')
  + L('<path d="M44,60 L84,60 M40,76 L88,76 M36,92 L92,92 M52,44 L48,108 M64,36 L64,108 M76,44 L80,108"/>', 1.4, "ACC")
  + L('<path d="M58,40 Q64,34 70,40"/>', 2.4)
  + L('<path d="M110,20 L100,36 L108,36 L98,52 M18,20 L28,36 L20,36 L30,52"/>', 2.2)
  + HALO(64, 70, 22)),
"nebula_veil": ("completed", "mage",
  S('<path d="M28,30 Q64,18 100,30 L96,96 Q80,108 64,98 Q48,108 32,96 Z"/>')
  + L('<path d="M40,50 Q64,40 88,50 M38,70 Q64,60 90,70"/>', 1.6, "ACC")
  + L('<path d="M64,64 m-14,0 a14,8 0 1,0 28,0 a14,8 0 1,0 -28,0"/>', 2.2)
  + '<g fill="WHT" filter="url(#g1)"><circle cx="46" cy="86" r="2"/><circle cx="84" cy="84" r="2.5"/><circle cx="72" cy="40" r="1.8"/></g>'
  + DOT(64, 64, 4) + HALO(64, 64, 20)),
"polarity_edge": ("completed", "fighter",
  S('<path d="M30,100 L82,32 L94,26 L90,40 L40,108 Z"/><path d="M22,92 L28,86 L50,108 L44,114 Z"/>')
  + L('<path d="M86,62 L102,62 M94,54 L94,70"/>', 3.4, "ACC")
  + L('<path d="M26,40 L42,40"/>', 3.4, "ACC")
  + L('<path d="M46,46 Q60,58 56,76"/>', 2)
  + HALO(64, 66, 16)),
# ---- penetration (a sharp point driving through a plate line)
"tungsten_slug": ("component", "assassin",
  S('<path d="M40,96 L40,56 Q40,30 64,22 Q88,30 88,56 L88,96 Z"/><rect x="36" y="96" width="56" height="10" rx="3"/>')
  + L('<path d="M48,62 L80,62 M48,74 L80,74"/>', 1.6, "ACC")
  + L('<path d="M64,30 L64,50"/>', 2.4) + HALO(64, 40, 14)),
"phase_lens": ("component", "mage",
  S('<ellipse cx="54" cy="64" rx="18" ry="34"/>')
  + L('<ellipse cx="54" cy="64" rx="9" ry="22"/>', 1.6, "ACC")
  + L('<path d="M14,64 L40,64 M70,64 L114,64 M96,52 L114,64 L96,76"/>', 2.6)
  + DOT(54, 64, 4) + HALO(54, 64, 18)),
"quantum_shiv": ("completed", "assassin",
  '<g opacity="0.45">' + L('<path d="M46,96 L92,30 L98,26 L96,34 L54,102 Z" transform="translate(-10,6)"/>', 1.6, "ACC") + '</g>'
  + S('<path d="M46,96 L92,30 L102,24 L98,36 L54,104 Z"/><path d="M34,88 L40,82 L62,104 L56,110 Z"/>')
  + L('<path d="M20,58 L44,58 M84,58 L108,58"/>', 2.2, "ACC")
  + L('<path d="M64,72 L82,46"/>', 2) + HALO(76, 56, 14)),
"sabot_greaves": ("completed", "assassin",
  boot(S('<path d="M36,40 L14,30 L20,46 Z"/><path d="M36,62 L12,72 L22,56 Z"/>')
  + L('<path d="M78,22 L104,22 M84,32 L110,32 M78,42 L100,42"/>', 3, "ACC")
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
"pulsar_focus": ("completed", "mage",
  S('<circle cx="64" cy="64" r="22"/>')
  + L('<path d="M64,14 L64,40 M64,88 L64,114 M14,64 L40,64 M88,64 L114,64"/>', 2.6)
  + L('<path d="M30,30 L46,46 M98,98 L82,82 M98,30 L82,46 M30,98 L46,82"/>', 1.6, "ACC")
  + L('<circle cx="64" cy="64" r="11"/>', 2, "ACC") + DOT(64, 64, 5) + HALO(64, 64, 26)),
"overcharge_greaves": ("completed", "mage",
  boot(L('<path d="M74,16 L88,28 L74,40 M88,16 L102,28 L88,40"/>', 2.8)
  + L('<path d="M48,64 L62,64"/>', 2, "ACC")
  + L('<path d="M46,106 L46,114 M70,106 L70,116 M94,106 L94,114"/>', 3, "ACC"))),
# ---- critical hits
"targeting_lens": ("component", "marksman",
  S('<circle cx="64" cy="64" r="30"/>')
  + L('<circle cx="64" cy="64" r="18"/>', 1.8, "ACC")
  + L('<path d="M64,26 L64,44 M64,84 L64,102 M26,64 L44,64 M84,64 L102,64"/>', 2.4)
  + DOT(64, 64, 4) + HALO(64, 64, 16)),
"overload_coil": ("component", "mage",
  S('<rect x="58" y="34" width="12" height="70" rx="4"/><rect x="44" y="100" width="40" height="10" rx="3"/>')
  + L('<path d="M64,40 C96,40 96,52 64,52 C32,52 32,64 64,64 C96,64 96,76 64,76 C32,76 32,88 64,88 C96,88 96,100 64,100"/>', 4, "ACC")
  + L('<path d="M64,34 L57,27 L66,25 L60,18 M64,34 L74,28 L71,21"/>', 2.4) + HALO(64, 30, 12)),
"overclock_rail": ("completed", "marksman",
  S('<path d="M24,72 L92,40 L104,44 L100,54 L32,86 Z"/><path d="M40,80 L48,98 L58,94 L52,76 Z"/>')
  + L('<path d="M36,74 L96,46"/>', 2)
  + L('<circle cx="98" cy="30" r="10"/><path d="M98,16 L98,22 M98,38 L98,44 M84,30 L90,30 M106,30 L112,30"/>', 2, "ACC")
  + DOT(98, 30, 3) + HALO(98, 30, 12)),
"hairtrigger_carbine": ("completed", "marksman",
  L('<circle cx="80" cy="48" r="22"/><path d="M80,20 L80,34 M80,62 L80,76 M52,48 L66,48 M94,48 L108,48"/>', 2.4, "ACC")
  + S('<path d="M20,74 L88,74 L96,80 L88,86 L58,86 L54,104 L42,104 L44,86 L20,86 Z"/>')
  + L('<path d="M28,80 L84,80"/>', 1.8, "ACC")
  + L('<path d="M56,90 Q60,98 52,100"/>', 2.2) + DOT(80, 48, 4) + HALO(80, 48, 12)),
"nova_lattice": ("completed", "mage",
  S('<path d="M64,22 L106,98 L22,98 Z"/>')
  + L('<path d="M43,60 L85,60 L64,98 Z M64,22 L64,60 M22,98 L43,60 M106,98 L85,60"/>', 1.8, "ACC")
  + L('<path d="M64,62 L68,72 L78,76 L68,80 L64,90 L60,80 L50,76 L60,72 Z"/>', 2.4)
  + DOT(64, 76, 4) + HALO(64, 74, 22)),
"zenith_orb": ("completed", "mage",
  S('<circle cx="64" cy="60" r="30"/><path d="M48,92 L80,92 L74,106 L54,106 Z"/>')
  + L('<path d="M40,60 A24,24 0 0 1 88,60"/>', 1.8, "ACC")
  + L('<path d="M64,40 L64,52 M64,68 L64,80 M50,60 L56,60 M72,60 L78,60"/>', 2.6)
  + DOT(64, 60, 5) + HALO(64, 60, 22)),

# ---- named items (Codito's Cloak, Sword of Snow, Mask of Marples, Zerus Blade)
"codito_cloak": ("completed", "mage",
  S('<path d="M64,20 L84,30 L100,100 Q82,92 64,104 Q46,92 28,100 L44,30 Z"/>')
  + L('<path d="M64,26 L64,98"/>', 1.6, "ACC")
  + L('<path d="M46,58 Q55,50 64,60 Q73,70 82,60 M42,78 Q53,70 64,80 Q75,90 86,80"/>', 2.2)
  + L('<path d="M54,30 L64,40 L74,30"/>', 2.4)
  + DOT(64, 42, 3.5) + HALO(64, 64, 22)),
"sword_of_snow": ("completed", "fighter",
  S('<path d="M88,22 L100,26 L96,38 L46,90 L38,82 Z"/><path d="M30,74 L54,98 L48,104 L24,80 Z"/><path d="M34,94 L22,106 L28,112 L40,100 Z"/>')
  + L('<path d="M92,30 L50,82"/>', 2)
  + L('<path d="M70,62 m-9,0 l18,0 m-9,-9 l0,18 m-6,-12 l12,12 m0,-12 l-12,12"/>', 2.2, "ACC")
  + '<g fill="WHT" filter="url(#g1)"><circle cx="98" cy="58" r="2"/><circle cx="84" cy="76" r="1.6"/><circle cx="104" cy="44" r="1.4"/></g>'
  + HALO(70, 62, 16)),
"mask_of_marples": ("completed", "tank",
  S('<path d="M64,18 Q96,18 100,48 Q102,84 64,110 Q26,84 28,48 Q32,18 64,18 Z"/>')
  + '<g fill="VOID" stroke="ACC" stroke-width="2.4" filter="url(#g1)"><path d="M40,52 Q50,44 58,54 Q50,60 40,52 Z"/><path d="M88,52 Q78,44 70,54 Q78,60 88,52 Z"/></g>'
  + L('<path d="M52,84 L76,84 M64,62 L64,76"/>', 2.4)
  + L('<path d="M64,24 L64,40 M38,36 Q64,28 90,36"/>', 1.6, "ACC")
  + DOT(49, 53, 2.2) + DOT(79, 53, 2.2) + HALO(64, 64, 24)),
"zerus_blade": ("completed", "mage",
  S('<path d="M64,14 L74,30 L72,86 L56,86 L54,30 Z"/><path d="M40,86 L88,86 L88,94 L40,94 Z"/><path d="M58,94 L70,94 L68,112 L60,112 Z"/>')
  + L('<path d="M66,30 L58,52 L68,52 L60,76"/>', 3, "WHT")
  + L('<path d="M34,40 L26,52 L34,52 L26,64 M94,40 L102,52 L94,52 L102,64"/>', 2.2, "ACC")
  + DOT(64, 90, 3) + HALO(64, 52, 22)),
}

# ---- advanced (middle tier): two components fused, so each glyph pairs their shapes
GLYPHS.update({
"hull_mesh": ("advanced", "tank",
  S('<path d="M64,22 L96,34 L92,74 Q86,96 64,108 Q42,96 36,74 L32,34 Z"/>')
  + L('<path d="M44,46 L84,46 M42,62 L86,62 M46,78 L82,78"/>', 2, "ACC") + HALO(64, 64, 18)
  + L('<path d="M64,56 L64,72 M56,64 L72,64"/>', 4.5)),
"ion_mesh": ("advanced", "warden",
  S('<path d="M64,22 L96,34 L92,74 Q86,96 64,108 Q42,96 36,74 L32,34 Z"/>')
  + L('<path d="M42,44 Q53,36 64,44 T86,44 M40,62 Q52,54 64,62 T88,62 M44,80 Q54,72 64,80 T84,80"/>', 2, "ACC")
  + HALO(64, 62, 16) + DOT(64, 62, 5)),
"breach_knife": ("advanced", "fighter",
  S('<path d="M40,96 L84,30 L94,36 L54,102 Z"/><rect x="30" y="94" width="26" height="12" rx="4" transform="rotate(-34 43 100)"/>')
  + L('<path d="M58,78 L84,38"/>', 2) + HALO(88, 86, 14) + L('<path d="M88,78 L88,94 M80,86 L96,86"/>', 4)),
"tempo_knife": ("advanced", "fighter",
  L('<circle cx="64" cy="64" r="44"/>', 4, "ACC")
  + L('<path d="M64,24 L64,32 M104,64 L96,64 M64,104 L64,96 M24,64 L32,64"/>', 3)
  + S('<path d="M60,66 L84,28 L92,32 L68,70 Z"/><path d="M58,62 L70,70 L56,92 L46,86 Z"/>')
  + DOT(64, 66, 5) + HALO(64, 66, 16)),
"autoloader": ("advanced", "marksman",
  S('<rect x="30" y="50" width="62" height="22" rx="5"/><rect x="40" y="72" width="16" height="26" rx="4"/>')
  + L('<path d="M92,56 L104,56 M92,66 L104,66"/>', 3, "ACC") + L('<path d="M60,44 L66,36 L72,44 L78,36 L84,44"/>', 2.5)
  + DOT(48, 61, 4)),
"focus_matrix": ("advanced", "mage",
  S('<path d="M64,20 L90,64 L64,108 L38,64 Z"/>') + HALO(64, 64, 22)
  + L('<circle cx="64" cy="64" r="14"/><path d="M64,56 L64,64 L70,68"/>', 2.5, "ACC") + DOT(64, 64, 3)),
"flux_battery": ("advanced", "mage",
  S('<rect x="24" y="36" width="36" height="64" rx="7"/><rect x="34" y="28" width="16" height="9" rx="3"/>'
    '<rect x="70" y="50" width="34" height="50" rx="7"/><rect x="79" y="42" width="16" height="9" rx="3"/>')
  + L('<path d="M46,48 L36,68 L45,68 L40,88 L52,64 L44,64 Z"/>', 2.4)
  + L('<path d="M78,64 L96,64 M78,75 L96,75 M78,86 L96,86"/>', 3, "ACC")
  + L('<path d="M60,90 L70,90"/>', 3) + HALO(42, 68, 18)),
})

# ---- Nebula-Touched (Starless) items: each glyph sits on a dark crescent, the set's mark
CRESCENT = '<path d="M86,22 A44,44 0 1,0 106,96 A36,36 0 1,1 86,22 Z" fill="VOID" stroke="ACC" stroke-width="2" opacity="0.9" filter="url(#g1)"/>'
GLYPHS.update({
"umbral_lens": ("completed", "mage",
  CRESCENT + S('<circle cx="58" cy="64" r="22"/>') + HALO(58, 64, 16) + L('<circle cx="58" cy="64" r="10"/>', 2.5, "ACC") + DOT(58, 64, 4)),
"fixation_brand": ("completed", "fighter",
  CRESCENT + S('<path d="M58,30 L72,58 L60,58 L70,98 L44,60 L56,60 Z"/>') + L('<circle cx="58" cy="64" r="30"/>', 1.6, "ACC")),
"shardglass_repeater": ("completed", "marksman",
  CRESCENT + S('<rect x="26" y="54" width="58" height="18" rx="4"/><rect x="36" y="72" width="14" height="22" rx="4"/>')
  + L('<path d="M86,56 L98,48 M86,63 L102,63 M86,70 L98,78"/>', 2.5, "ACC")),
"quench_anchor": ("completed", "tank",
  CRESCENT + S('<path d="M58,28 L58,96 M40,80 Q58,104 76,80"/><circle cx="58" cy="30" r="7"/><rect x="44" y="44" width="28" height="8" rx="3"/>')
  + L('<path d="M58,36 L58,94 M42,80 Q58,100 74,80"/>', 2.5, "ACC")),
"hollow_signal": ("completed", "assassin",
  CRESCENT + S('<path d="M46,96 L58,40 L70,96 Z"/>') + L('<path d="M36,46 Q58,24 80,46 M42,54 Q58,38 74,54"/>', 2.5, "ACC")
  + DOT(58, 40, 4)),
})

# ---- mana items (Coolant Loop line, Charged Edge line, Reservoir Plating)
GLYPHS.update({
"coolant_loop": ("component", "enchanter",
  S('<path d="M64,26 A38,30 0 1 1 63.9,26 Z M64,42 A22,16 0 1 0 64.1,42 Z" fill-rule="evenodd"/>')
  + L('<path d="M34,56 L46,56 M82,72 L94,72"/>', 2.2, "ACC")
  + S('<path d="M64,62 Q74,78 64,88 Q54,78 64,62 Z"/>') + HALO(64, 78, 14) + DOT(64, 80, 3)),
"charged_edge": ("advanced", "marksman",
  S('<path d="M50,74 L92,24 L104,20 L100,34 L58,82 Z"/>')
  + S('<rect x="26" y="78" width="30" height="20" rx="4" transform="rotate(-45 41 88)"/>')
  + L('<path d="M34,92 L40,86 M40,98 L46,92"/>', 3)
  + L('<path d="M96,30 L84,44 L90,46 L76,60"/>', 2) + HALO(40, 88, 14)),
"reactor_loop": ("advanced", "mage",
  '<circle cx="64" cy="64" r="40" fill="none" stroke="ACC" stroke-width="5" filter="url(#g1)"/>'
  + L('<path d="M64,18 L64,30 M64,98 L64,110 M18,64 L30,64 M98,64 L110,64"/>', 3, "ACC")
  + S('<path d="M64,44 L81,54 L81,74 L64,84 L47,74 L47,54 Z"/>') + HALO(64, 64, 20) + DOT(64, 64, 5)),
"arc_driver": ("completed", "marksman",
  S('<path d="M16,60 L80,60 L88,54 L110,54 L110,68 L88,68 L82,74 L52,74 L46,96 L34,96 L38,74 L16,74 Z"/>')
  + S('<rect x="52" y="40" width="24" height="14" rx="3"/>')
  + L('<path d="M58,44 L58,50 M64,44 L64,50 M70,44 L70,50"/>', 2)
  + L('<path d="M110,40 L100,50 L108,52 L98,62 M110,82 L102,74"/>', 2.2) + DOT(110, 61, 4) + HALO(110, 61, 14)),
"thermal_cutter": ("completed", "fighter",
  S('<path d="M30,34 L94,34 L102,46 L94,70 L44,70 L44,58 L30,58 Z"/><rect x="50" y="70" width="14" height="36" rx="4"/>')
  + L('<path d="M42,46 L88,46"/>', 1.8, "ACC")
  + L('<path d="M70,82 Q76,90 70,98 Q64,106 70,114 M86,80 Q92,88 86,96 Q80,104 86,112"/>', 2.4)
  + HALO(57, 82, 12)),
"coolant_halo": ("completed", "enchanter",
  '<ellipse cx="64" cy="40" rx="40" ry="12" fill="none" stroke="ACC" stroke-width="5" filter="url(#g1)"/>'
  + S('<circle cx="64" cy="76" r="22"/>') + HALO(64, 76, 26)
  + '<circle cx="64" cy="76" r="9" fill="VOID" stroke="WHT" stroke-width="3" filter="url(#g1)"/>' + DOT(64, 76, 3.5)
  + S('<path d="M30,92 Q36,102 30,108 Q24,102 30,92 Z M98,92 Q104,102 98,108 Q92,102 98,92 Z"/>')),
"reservoir_plating": ("completed", "tank",
  S('<path d="M64,18 L100,30 L100,64 Q100,94 64,110 Q28,94 28,64 L28,30 Z"/>')
  + L('<path d="M64,18 L64,110"/>', 1.6, "ACC")
  + S('<rect x="44" y="46" width="40" height="28" rx="5"/>')
  + L('<path d="M54,52 L54,68 M64,52 L64,68 M74,52 L74,68"/>', 4) + HALO(64, 60, 20)),
})

# ---- anti-heal items (Razorwire Plating, Quarantine Field)
GLYPHS.update({
"razorwire_plating": ("completed", "tank",
  S('<path d="M36,34 L56,26 Q64,34 72,26 L92,34 L90,72 Q86,96 64,106 Q42,96 38,72 Z"/>')
  + L('<path d="M30,60 Q40,50 50,60 T70,60 T90,60 T104,58"/>', 2.4, "ACC")
  + L('<path d="M40,54 L44,48 M60,54 L64,48 M80,54 L84,48 M50,66 L46,72 M70,66 L66,72 M90,66 L86,72"/>', 2.2, "ACC")
  + L('<path d="M34,100 L94,30"/>', 3.4) + HALO(64, 62, 18)),
"quarantine_field": ("completed", "enchanter",
  S('<path d="M64,26 L96,44 L96,80 L64,98 L32,80 L32,44 Z"/>')
  + L('<path d="M64,26 L64,98 M32,44 L96,80 M96,44 L32,80"/>', 1.4, "ACC")
  + L('<ellipse cx="64" cy="104" rx="40" ry="8"/>', 2, "ACC")
  + L('<path d="M54,62 L74,62 M64,52 L64,72"/>', 4) + L('<path d="M40,88 L88,36"/>', 3.4)
  + HALO(64, 62, 20)),
})

# Per-glyph size, for glyphs that would otherwise cross the frame line at 8/120.
FIT = {
    "swift_boots": 0.86, "fleet_greaves": 0.84, "roaming_greaves": 0.8, "focus_greaves": 0.86,
    "plated_greaves": 0.9, "insulated_greaves": 0.9, "overcharge_greaves": 0.9, "sabot_greaves": 0.88,
    "amplifier_array": 0.9, "arc_driver": 0.9, "fracture_emitter": 0.9, "hairtrigger_carbine": 0.94,
    "ion_lance": 0.88, "iron_edge": 0.9, "polarity_edge": 0.92, "pulsar_focus": 0.92,
    "riot_gauntlet": 0.9, "scouts_lantern": 0.9, "storm_bow": 0.94, "zerus_blade": 0.92,
    "null_buoy": 0.95, "scout_ward": 0.95, "phase_lens": 0.94, "faraday_weave": 0.96, "thermal_cutter": 0.96,
}
# ---- item pool update (starters, crit, on-hit, drain, burns, speed, support, tank, assassin)
def flame(cx, cy, s=1.0):
    return (f'<path d="M{cx},{cy-22*s} Q{cx+16*s},{cy-4*s} {cx+12*s},{cy+10*s} Q{cx+8*s},{cy+20*s} {cx},{cy+20*s} '
            f'Q{cx-8*s},{cy+20*s} {cx-12*s},{cy+10*s} Q{cx-14*s},{cy-2*s} {cx-4*s},{cy-10*s} Q{cx-2*s},{cy-2*s} {cx+2*s},{cy} Q{cx+2*s},{cy-12*s} {cx},{cy-22*s} Z"/>')
def reticle(cx, cy, r):
    return L(f'<circle cx="{cx}" cy="{cy}" r="{r}"/><path d="M{cx},{cy-r-6} L{cx},{cy-r+8} M{cx},{cy+r-8} L{cx},{cy+r+6} M{cx-r-6},{cy} L{cx-r+8},{cy} M{cx+r-8},{cy} L{cx+r+6},{cy}"/>', 3, "ACC")
def drop(cx, cy, s=1.0):
    return f'<path d="M{cx},{cy-16*s} Q{cx+12*s},{cy} {cx+10*s},{cy+8*s} A{10*s},{10*s} 0 0 1 {cx-10*s},{cy+8*s} Q{cx-12*s},{cy} {cx},{cy-16*s} Z"/>'

GLYPHS.update({
# starters
"recon_sidearm": ("starter", "marksman",
  S('<path d="M28,46 L98,46 L98,62 L60,62 L54,92 L36,92 L42,62 L28,62 Z"/>')
  + L('<path d="M98,52 L106,52 M50,70 Q58,74 56,82"/>', 3) + HALO(84, 54, 10)),
"leech_coil": ("starter", "mage",
  L('<path d="M34,36 Q64,26 94,36 Q64,46 34,52 Q64,62 94,68 Q64,78 34,84 Q64,94 94,96"/>', 6, "ACC")
  + S(drop(64, 58, 0.9)) + HALO(64, 64, 18)),
"insulated_liner": ("starter", "tank",
  S('<path d="M40,26 L54,22 Q64,32 74,22 L88,26 L98,48 L88,54 L86,104 L42,104 L40,54 L30,48 Z"/>')
  + L('<path d="M70,44 L58,66 L68,66 L60,88"/>', 3.4) + HALO(64, 66, 16)),
"scout_fins": ("starter", "warden",
  S('<path d="M30,96 L58,30 L66,96 Z"/><path d="M60,96 L92,40 L96,96 Z"/>')
  + L('<path d="M26,104 L102,104"/>', 3, "ACC") + HALO(62, 70, 14)),
"medic_satchel": ("starter", "enchanter",
  S('<path d="M30,50 L98,50 L94,100 L34,100 Z"/>') + L('<path d="M48,50 Q48,30 64,30 Q80,30 80,50"/>', 4, "ACC")
  + L('<path d="M64,62 L64,90 M50,76 L78,76"/>', 6) + HALO(64, 76, 16)),
# components / advanced
"trim_fins": ("component", "shared",
  S('<path d="M26,84 Q54,30 100,30 Q74,52 70,84 Z"/>') + L('<path d="M38,96 L92,96 M50,84 L54,96 M66,84 L70,96"/>', 3, "ACC")),
"drain_filament": ("component", "mage",
  S('<circle cx="64" cy="50" r="24"/><rect x="52" y="74" width="24" height="18" rx="3"/>')
  + L('<path d="M54,56 Q58,40 64,52 Q70,40 74,56"/>', 3) + S(drop(64, 104, 0.6))),
"charged_rounds": ("component", "marksman",
  S('<path d="M34,96 L34,50 Q40,30 46,50 L46,96 Z"/><path d="M58,96 L58,40 Q64,22 70,40 L70,96 Z"/><path d="M82,96 L82,50 Q88,30 94,50 L94,96 Z"/>')
  + L('<path d="M30,104 L98,104"/>', 3, "ACC") + L('<path d="M66,56 L60,70 L68,70 L62,84"/>', 2.6)),
"igniter_cell": ("component", "mage",
  S('<path d="M50,96 L78,96 L74,110 L54,110 Z"/>') + S(flame(64, 62, 1.5)) + HALO(64, 70, 18)),
"mending_prism": ("component", "enchanter",
  S('<path d="M64,24 L98,96 L30,96 Z"/>') + L('<path d="M64,24 L64,96 M46,70 L82,70"/>', 2, "ACC") + HALO(64, 70, 14)),
"sight_rail": ("advanced", "marksman",
  S('<rect x="24" y="56" width="80" height="16" rx="5"/><rect x="44" y="40" width="40" height="16" rx="6"/>')
  + reticle(64, 90, 10) + L('<path d="M30,64 L98,64"/>', 2.5)),
"trigger_assembly": ("advanced", "marksman",
  S('<path d="M30,34 L98,34 L98,54 L72,54 L72,64 Q92,70 88,94 Q70,104 52,92 L56,54 L30,54 Z"/>')
  + L('<path d="M64,60 Q62,76 70,84"/>', 4) + HALO(76, 80, 10)),
"care_matrix": ("advanced", "enchanter",
  S('<path d="M64,24 L82,42 L64,60 L46,42 Z"/><path d="M64,68 L82,86 L64,104 L46,86 Z"/><path d="M40,46 L58,64 L40,82 L22,64 Z"/><path d="M88,46 L106,64 L88,82 L70,64 Z"/>')
  + DOT(64, 64, 5) + HALO(64, 64, 16)),
"ultralight_thrusters": ("completed", "shared",
  boot('') + S('<path d="M66,40 Q96,26 106,36 Q92,42 70,56 Z"/>') + L('<path d="M74,44 L96,36"/>', 2.5)),
# crit
"strider_optics": ("completed", "marksman",
  S('<circle cx="44" cy="62" r="18"/><circle cx="84" cy="62" r="18"/><rect x="56" y="54" width="16" height="12"/>')
  + L('<circle cx="44" cy="62" r="8"/><circle cx="84" cy="62" r="8"/>', 3) + L('<path d="M30,96 L60,96 M40,104 L76,104"/>', 3, "ACC")),
"ricochet_coilgun": ("completed", "marksman",
  S('<path d="M24,84 L62,84 L62,96 L24,96 Z"/><rect x="30" y="74" width="26" height="10" rx="3"/>')
  + L('<path d="M64,90 L82,52 L94,76 L104,34"/>', 3.6, "ACC") + DOT(82, 52, 4) + DOT(94, 76, 4) + HALO(104, 34, 10)),
"lifeline_tracer": ("completed", "marksman",
  S('<circle cx="64" cy="64" r="36"/>') + L('<path d="M30,66 L48,66 L56,46 L66,86 L74,58 L80,66 L98,66"/>', 4)
  + L('<path d="M64,22 L64,32 M64,96 L64,106"/>', 3, "ACC")),
"deadeye_scope": ("completed", "marksman",
  reticle(64, 64, 34) + S('<path d="M64,48 L80,64 L64,80 L48,64 Z"/>') + HALO(64, 64, 14)),
"hullbreaker_lance": ("completed", "marksman",
  S('<path d="M50,30 L90,30 L90,98 L50,98 Z"/>') + L('<path d="M58,40 L82,40 M58,88 L82,88"/>', 2, "ACC")
  + S('<path d="M24,104 L84,44 L96,36 L90,50 L30,110 Z"/>') + L('<path d="M86,46 L64,68"/>', 3)),
"crimson_scope": ("completed", "marksman",
  reticle(64, 64, 32) + S(drop(64, 64, 1.3))),
# on-hit
"grinder_rounds": ("completed", "marksman",
  S('<path d="M64,24 L72,36 L86,30 L88,46 L102,50 L94,64 L102,78 L88,82 L86,98 L72,92 L64,104 L56,92 L42,98 L40,82 L26,78 L34,64 L26,50 L40,46 L42,30 L56,36 Z"/>')
  + L('<circle cx="64" cy="64" r="12"/>', 4) + HALO(64, 64, 10)),
"arc_cartridge": ("completed", "mage",
  S('<path d="M44,40 L84,40 L84,104 L44,104 Z"/><path d="M48,40 L48,28 Q64,18 80,28 L80,40 Z"/>')
  + L('<path d="M70,50 L56,72 L68,72 L58,96"/>', 4) + L('<path d="M90,52 L102,46 M90,76 L104,80"/>', 2.6, "ACC")),
"spin_up_barrel": ("completed", "marksman",
  S('<circle cx="64" cy="64" r="38"/>')
  + "".join(DOT(64 + int(22 * c), 64 + int(22 * s_), 7, "VOID") for c, s_ in ((1, 0), (0.5, 0.87), (-0.5, 0.87), (-1, 0), (-0.5, -0.87), (0.5, -0.87)))
  + L('<path d="M64,64 m-30,-10 a32,32 0 0 1 20,-22"/>', 3) + DOT(64, 64, 5)),
"primer_gauntlet": ("completed", "fighter",
  S('<path d="M36,56 L36,40 Q36,32 44,32 L84,32 Q92,32 92,40 L92,70 Q92,82 82,86 L82,104 L46,104 L46,86 Q36,80 36,70 Z"/>')
  + L('<path d="M48,32 L48,52 M60,32 L60,52 M72,32 L72,52"/>', 3) + HALO(64, 70, 14) + DOT(64, 70, 5)),
"static_primer": ("completed", "engage",
  S('<path d="M50,24 L78,24 L78,44 L88,44 L88,70 L74,70 L74,104 L54,104 L54,70 L40,70 L40,44 L50,44 Z"/>')
  + L('<path d="M70,48 L58,62 L68,62 L60,78"/>', 3.4) + L('<path d="M30,34 L40,40 M98,34 L88,40"/>', 2.6, "ACC")),
# spell drain
"drain_prism": ("completed", "mage",
  S('<path d="M28,30 L100,30 L64,98 Z"/>') + L('<path d="M64,30 L64,98"/>', 2, "ACC") + S(drop(64, 52, 0.8)) + HALO(64, 54, 14)),
"void_siphon": ("completed", "mage",
  S('<circle cx="64" cy="64" r="36"/>')
  + L('<path d="M64,64 m0,-6 a6,6 0 1 1 -6,6 a12,12 0 0 1 12,-12 a18,18 0 0 1 18,18 a24,24 0 0 1 -24,24"/>', 3.4)
  + DOT(64, 64, 4, "VOID")),
"ravager_gauntlet": ("completed", "fighter",
  S('<path d="M30,98 Q42,62 70,30 L78,34 Q54,66 42,100 Z"/><path d="M48,104 Q60,68 88,36 L96,40 Q72,72 60,106 Z"/><path d="M68,106 Q78,80 100,56 L104,62 Q88,82 80,106 Z"/>')
  + HALO(84, 46, 10)),
"leech_core": ("completed", "engage",
  S('<circle cx="64" cy="62" r="30"/>') + L('<circle cx="64" cy="62" r="14"/>', 3, "ACC")
  + S('<path d="M48,90 L54,108 L60,92 Z"/><path d="M68,92 L74,108 L80,90 Z"/>') + DOT(64, 62, 6)),
"bloodglass_edge": ("completed", "assassin",
  S('<path d="M36,96 Q40,52 84,26 Q66,60 50,100 Z"/><rect x="28" y="96" width="30" height="8" rx="3"/>')
  + S(drop(82, 82, 0.7)) + L('<path d="M46,88 Q52,62 72,40"/>', 2.5)),
# burns
"thermite_codex": ("completed", "mage",
  S('<rect x="30" y="34" width="68" height="70" rx="8"/>') + L('<path d="M64,34 L64,104"/>', 2, "ACC")
  + S(flame(64, 60, 1.0)) + HALO(64, 64, 18)),
"pyre_matrix": ("completed", "mage",
  S(flame(40, 74, 0.9) + flame(64, 58, 1.2) + flame(88, 74, 0.9)) + L('<path d="M26,104 L102,104"/>', 3, "ACC")),
"scorch_mantle": ("completed", "mage",
  S('<path d="M64,26 L90,40 L100,104 L28,104 L38,40 Z"/>') + L('<path d="M64,26 L64,104"/>', 2, "ACC")
  + S(flame(64, 74, 0.8)) + L('<path d="M30,104 Q46,90 64,104 Q82,90 98,104"/>', 3, "ACC")),
# speed
"slipstream_mantle": ("completed", "warden",
  S('<path d="M48,28 L80,28 L94,100 Q64,92 34,100 Z"/>')
  + L('<path d="M24,58 Q36,52 44,58 M20,74 Q34,68 42,74 M24,90 Q36,84 44,90"/>', 3, "ACC")),
"couriers_halo": ("completed", "enchanter",
  L('<ellipse cx="64" cy="34" rx="28" ry="9"/>', 5, "ACC") + S('<circle cx="64" cy="74" r="20"/>')
  + S('<path d="M44,74 Q26,58 22,88 Q36,80 44,84 Z"/><path d="M84,74 Q102,58 106,88 Q92,80 84,84 Z"/>') + HALO(64, 74, 12)),
"pursuit_servos": ("completed", "fighter",
  S('<path d="M24,40 L50,64 L24,88 L36,88 L62,64 L36,40 Z"/><path d="M56,40 L82,64 L56,88 L68,88 L94,64 L68,40 Z"/>')
  + DOT(100, 64, 5)),
"wake_coil": ("completed", "mage",
  L('<path d="M22,64 Q32,34 42,64 T62,64 T82,64 T102,64"/>', 8, "ACC") + L('<path d="M22,64 Q32,34 42,64 T62,64 T82,64 T102,64"/>', 2.5)
  + HALO(62, 64, 14)),
"ghost_vane": ("completed", "assassin",
  S('<path d="M30,50 L92,50 L92,40 L108,58 L92,76 L92,66 L30,66 L20,76 L24,58 L20,40 Z"/>')
  + L('<path d="M64,66 L64,106 M50,106 L78,106"/>', 4)),
"inertia_plating": ("completed", "tank",
  S('<circle cx="60" cy="66" r="34"/>') + L('<path d="M60,32 L60,100 M26,66 L94,66 M36,42 L84,90 M84,42 L36,90"/>', 2.4, "ACC")
  + L('<path d="M98,52 L106,52 M98,66 L108,66 M98,80 L106,80"/>', 3) + DOT(60, 66, 6)),
"charge_beacon": ("completed", "engage",
  S('<path d="M54,104 L58,52 L70,52 L74,104 Z"/><circle cx="64" cy="42" r="12"/>')
  + L('<path d="M40,26 A30,30 0 0 0 40,58 M88,26 A30,30 0 0 1 88,58 M30,18 A42,42 0 0 0 30,66 M98,18 A42,42 0 0 1 98,66"/>', 3, "ACC")
  + HALO(64, 42, 12)),
# enchanter
"clarity_relay": ("completed", "enchanter",
  S('<path d="M22,64 Q64,24 106,64 Q64,104 22,64 Z"/>') + L('<circle cx="64" cy="64" r="14"/>', 4)
  + DOT(64, 64, 6, "ACC") + L('<path d="M64,20 L64,30 M64,98 L64,108"/>', 3, "ACC")),
"sanctum_lens": ("completed", "enchanter",
  S('<circle cx="64" cy="58" r="32"/><rect x="58" y="88" width="12" height="18" rx="3"/>')
  + L('<path d="M64,42 L64,74 M48,58 L80,58"/>', 6) + HALO(64, 58, 16)),
"harmonic_conduit": ("completed", "enchanter",
  S('<path d="M40,24 L52,24 L52,70 Q52,80 64,80 Q76,80 76,70 L76,24 L88,24 L88,70 Q88,92 70,94 L70,108 L58,108 L58,94 Q40,92 40,70 Z"/>')
  + L('<path d="M24,40 Q30,34 24,28 M104,40 Q98,34 104,28"/>', 3, "ACC")),
"overflow_vessel": ("completed", "enchanter",
  S('<path d="M44,40 L84,40 L80,52 Q100,64 92,88 Q84,106 64,106 Q44,106 36,88 Q28,64 48,52 Z"/>')
  + L('<path d="M44,40 Q36,30 28,40 M84,40 Q92,30 100,40"/>', 3, "ACC") + S(drop(64, 78, 0.7))),
"anchor_bond": ("completed", "warden",
  S('<circle cx="64" cy="30" r="8"/><rect x="59" y="38" width="10" height="56"/><path d="M28,70 Q30,104 64,104 Q98,104 100,70 L90,74 Q86,94 64,94 Q42,94 38,74 Z"/>')
  + L('<path d="M46,50 L82,50"/>', 5) + HALO(64, 30, 10)),
"resonant_chime": ("completed", "enchanter",
  S('<path d="M64,24 Q86,26 88,56 L92,86 L36,86 L40,56 Q42,26 64,24 Z"/>') + S('<circle cx="64" cy="96" r="8"/>')
  + L('<path d="M24,52 Q18,64 24,76 M104,52 Q110,64 104,76"/>', 3, "ACC")),
"starlight_censer": ("completed", "enchanter",
  L('<path d="M64,20 L64,40 M50,40 L64,30 L78,40"/>', 2.6, "ACC")
  + S('<path d="M38,52 L90,52 Q90,92 64,96 Q38,92 38,52 Z"/>')
  + S('<path d="M64,60 L68,72 L80,72 L70,80 L74,92 L64,84 L54,92 L58,80 L48,72 L60,72 Z"/>') + HALO(64, 76, 14)),
"mender_pylon": ("completed", "enchanter",
  S('<path d="M52,104 L56,34 L64,22 L72,34 L76,104 Z"/>') + L('<path d="M64,48 L64,76 M52,62 L76,62"/>', 4)
  + L('<ellipse cx="64" cy="104" rx="38" ry="6"/>', 2.6, "ACC")),
# tank
"recovery_matrix": ("completed", "tank",
  S('<path d="M64,98 L32,64 Q22,48 36,38 Q52,30 64,46 Q76,30 92,38 Q106,48 96,64 Z"/>')
  + L('<path d="M86,90 A30,30 0 1 1 100,58"/><path d="M100,58 L104,72 M100,58 L90,62"/>', 3, "ACC")),
"leech_furnace": ("completed", "tank",
  S('<rect x="30" y="34" width="68" height="70" rx="6"/>') + L('<path d="M42,52 L86,52 M42,62 L86,62"/>', 3)
  + S(flame(64, 86, 0.7)) + L('<path d="M44,34 L44,22 M84,34 L84,22"/>', 4, "ACC")),
"frostbound_hull": ("completed", "tank",
  S('<path d="M64,20 L98,32 L98,64 Q98,94 64,108 Q30,94 30,64 L30,32 Z"/>')
  + L('<path d="M64,40 L64,88 M43,52 L85,76 M85,52 L43,76 M58,44 L64,50 L70,44 M58,84 L64,78 L70,84"/>', 3.2)),
"gravlock_bulwark": ("completed", "tank",
  S('<rect x="24" y="30" width="80" height="54" rx="4"/>') + L('<path d="M24,48 L104,48 M24,66 L104,66 M50,30 L50,48 M78,48 L78,66 M50,66 L50,84"/>', 2, "ACC")
  + S('<rect x="50" y="86" width="28" height="20" rx="4"/>') + L('<path d="M56,86 Q56,74 64,74 Q72,74 72,86"/>', 3.4)),
"unyielding_core": ("completed", "tank",
  S('<path d="M22,100 L52,42 L64,60 L78,30 L106,100 Z"/>') + L('<path d="M70,44 L78,30 L86,48"/>', 3) + HALO(78, 62, 14)),
"colossus_frame": ("completed", "tank",
  S('<circle cx="64" cy="30" r="10"/><path d="M32,44 L96,44 L104,74 L90,74 L84,58 L82,104 L68,104 L64,80 L60,104 L46,104 L44,58 L38,74 L24,74 Z"/>')
  + L('<path d="M54,52 L74,52"/>', 3)),
"reactive_ablative": ("completed", "tank",
  S('<path d="M42,42 L86,42 L86,86 L42,86 Z"/>')
  + L('<path d="M64,20 L64,34 M64,94 L64,108 M20,64 L34,64 M94,64 L108,64 M32,32 L40,40 M96,32 L88,40 M32,96 L40,88 M96,96 L88,88"/>', 3.4, "ACC")
  + DOT(64, 64, 8)),
"lattice_bastion": ("completed", "warden",
  S('<path d="M64,20 L100,34 L98,70 Q94,96 64,108 Q34,96 30,70 L28,34 Z"/>')
  + L('<path d="M40,40 L88,88 M88,40 L40,88 M64,24 L64,104 M30,64 L98,64"/>', 2.2, "ACC")),
# assassin
"cutthroat_edge": ("completed", "assassin",
  S('<path d="M30,92 L90,32 L98,30 L96,38 L36,98 Z"/><path d="M24,86 L30,80 L48,98 L42,104 Z"/>')
  + L('<path d="M60,30 Q80,40 96,62"/>', 3.4, "ACC")),
"reaper_coil": ("completed", "assassin",
  S('<path d="M36,104 L74,30 L82,34 L44,108 Z"/><path d="M74,30 Q100,30 104,58 Q92,42 70,42 Z"/>')
  + L('<path d="M44,80 Q30,74 28,60 M50,68 Q38,62 38,52"/>', 3, "ACC")),
"nightfall_shard": ("completed", "assassin",
  S('<path d="M64,22 L84,56 L64,106 L44,56 Z"/>') + L('<path d="M64,22 L64,106 M44,56 L84,56"/>', 2, "ACC")
  + L('<path d="M96,30 A14,14 0 1 0 106,48 A10,10 0 1 1 96,30 Z"/>', 2.6)),
"bailout_harness": ("completed", "assassin",
  S('<path d="M22,56 Q64,10 106,56 Q94,50 84,56 Q74,48 64,56 Q54,48 44,56 Q34,50 22,56 Z"/>')
  + L('<path d="M24,56 L60,96 M104,56 L68,96 M64,56 L64,96"/>', 2.4, "ACC") + S('<rect x="56" y="94" width="16" height="14" rx="3"/>')),
"coup_blade": ("completed", "assassin",
  S('<path d="M28,52 L42,30 L56,46 L64,24 L72,46 L86,30 L100,52 L96,66 L32,66 Z"/>')
  + S('<path d="M58,70 L70,70 L68,104 L64,110 L60,104 Z"/>') + DOT(64, 46, 4)),
"phase_blinker": ("completed", "assassin",
  L('<circle cx="38" cy="78" r="14" stroke-dasharray="5 5"/>', 3, "ACC") + S('<circle cx="90" cy="46" r="14"/>')
  + L('<path d="M50,70 L76,52 M68,50 L78,52 L74,62"/>', 4)),
})

# Redraws that keep the new icons apart from older ones (audit diff >= 12).
GLYPHS.update({
"insulated_liner": ("starter", "tank",
  S('<ellipse cx="64" cy="34" rx="30" ry="10"/><path d="M34,34 L34,94 Q64,110 94,94 L94,34 Q64,48 34,34 Z"/>')
  + L('<path d="M34,54 Q64,68 94,54 M34,74 Q64,88 94,74"/>', 3, "ACC") + L('<path d="M70,40 L60,58 L68,58 L60,76"/>', 3)),
"cutthroat_edge": ("completed", "assassin",
  S('<path d="M40,88 Q30,40 76,26 Q56,46 58,84 Z"/>') + L('<circle cx="52" cy="98" r="10"/>', 5, "ACC")
  + L('<path d="M74,52 Q96,66 100,94"/>', 3.4)),
"ultralight_thrusters": ("completed", "shared",
  S('<path d="M24,82 Q30,66 54,66 L70,58 Q96,66 104,84 L104,94 L24,94 Z"/>')
  + S('<path d="M40,66 Q30,36 50,26 Q50,46 58,62 Z"/><path d="M56,62 Q56,32 78,26 Q70,46 70,58 Z"/>')
  + L('<path d="M30,86 L98,86"/>', 2.5)),
"crimson_scope": ("completed", "marksman",
  S('<rect x="24" y="34" width="80" height="18" rx="7"/><circle cx="38" cy="43" r="12"/>') + L('<circle cx="38" cy="43" r="5"/>', 2.5)
  + S(drop(72, 86, 1.3)) + HALO(72, 88, 12)),
"drain_filament": ("component", "mage",
  S('<rect x="34" y="22" width="60" height="12" rx="4"/><rect x="34" y="94" width="60" height="12" rx="4"/>')
  + L('<path d="M64,34 L48,46 L80,58 L48,70 L80,82 L64,94"/>', 4, "ACC") + HALO(64, 64, 16)),
"frostbound_hull": ("completed", "tank",
  L('<path d="M64,20 L64,108 M26,42 L102,86 M102,42 L26,86"/>', 7, "ACC")
  + L('<path d="M54,30 L64,40 L74,30 M54,98 L64,88 L74,98 M30,56 L44,52 L40,38 M98,72 L84,76 L88,90 M98,56 L84,52 L88,38 M30,72 L44,76 L40,90"/>', 3.2)
  + S('<path d="M64,50 L76,64 L64,78 L52,64 Z"/>')),
})

# ---- Forge Core (late-game stat pick): an anvil under a glowing core
GLYPHS.update({
"forge_core": ("consumable", "shared",
  S('<path d="M30,66 L98,66 L98,74 Q84,76 80,84 L80,92 L90,100 L90,108 L38,108 L38,100 L48,92 L48,84 Q44,76 30,74 Z"/><path d="M98,66 L110,62 L110,70 L98,74 Z"/>')
  + L('<path d="M30,66 L98,66"/>', 2.4, "ACC")
  + HALO(64, 40, 20) + L('<path d="M64,24 L78,40 L64,56 L50,40 Z"/>', 3.2)
  + L('<path d="M64,32 L70,40 L64,48 L58,40 Z"/>', 1.8, "ACC")
  + L('<path d="M40,30 L46,36 M88,30 L82,36 M36,48 L44,48 M92,48 L84,48"/>', 2.2, "ACC")),
})

# ---- Sweepers (find hidden Sensor Buoys): a flare canister and a scanning lens
GLYPHS.update({
"sweep_flare": ("consumable", "warden",
  S('<rect x="52" y="58" width="24" height="50" rx="5"/>')
  + L('<path d="M52,72 L76,72 M52,94 L76,94"/>', 2, "ACC")
  + L('<path d="M64,56 L64,40"/>', 3)
  + HALO(64, 32, 16) + DOT(64, 32, 6)
  + L('<path d="M40,26 A30,30 0 0 0 40,48 M88,26 A30,30 0 0 1 88,48 M30,18 A44,44 0 0 0 30,56 M98,18 A44,44 0 0 1 98,56"/>', 2, "ACC")),
"sweeper_lens": ("starter", "warden",
  L('<circle cx="58" cy="56" r="26"/>', 6)
  + S('<path d="M76,74 L82,68 L106,92 L100,98 Z"/>')
  + L('<path d="M58,36 L58,76 M38,56 L78,56"/>', 1.6, "ACC")
  + L('<path d="M58,56 L74,40"/>', 2.6, "ACC")
  + DOT(58, 56, 4) + HALO(58, 56, 16)),
})

# ---- 6 Dec 2026: carry and assassin resist items, tank shred auras
GLYPHS.update({
"dielectric_scope": ("completed", "marksman",
  reticle(64, 64, 32) + S('<path d="M64,40 L70,58 L62,58 L68,88 L56,64 L64,64 Z"/>')
  + L('<path d="M40,104 L88,104 M48,112 L80,112"/>', 3)),
"slipguard_blade": ("completed", "assassin",
  S('<path d="M34,96 L88,34 L98,30 L94,40 L40,102 Z"/><path d="M28,90 L34,84 L52,102 L46,108 Z"/>')
  + L('<path d="M22,48 Q34,30 54,26"/>', 4, "ACC") + L('<path d="M74,90 Q94,86 104,68"/>', 2.4)),
"arcguard_blade": ("completed", "assassin",
  S('<path d="M34,96 L88,34 L98,30 L94,40 L40,102 Z"/><path d="M28,90 L34,84 L52,102 L46,108 Z"/>')
  + L('<path d="M24,30 L36,44 L28,48 L42,62"/>', 3.4, "ACC") + L('<path d="M74,88 L86,96 L82,84 L98,90"/>', 2.6)),
"rustbloom_plating": ("completed", "tank",
  S('<path d="M64,26 L96,38 L94,72 Q90,94 64,104 Q38,94 34,72 L32,38 Z"/>')
  + L('<circle cx="64" cy="66" r="44" stroke-dasharray="3 7"/>', 2.4, "ACC")
  + DOT(54, 58, 5, "ACC") + DOT(74, 72, 4, "ACC") + DOT(62, 84, 3, "ACC")),
"staticbloom_mantle": ("completed", "tank",
  S('<path d="M64,24 L84,32 L98,98 Q82,90 64,102 Q46,90 30,98 L44,32 Z"/>')
  + L('<circle cx="64" cy="64" r="46" stroke-dasharray="3 7"/>', 2.4, "ACC")
  + L('<path d="M68,42 L58,62 L68,62 L58,84"/>', 3.4)),
})
# ---- NRG fighter items (Galvanic Shard, Surge Bracer, Snare Dynamo; Dec 15)
GLYPHS.update({
"galvanic_shard": ("advanced", "fighter",
  S('<path d="M64,20 L88,44 L80,96 L64,108 L48,96 L40,44 Z"/>')
  + L('<path d="M64,20 L64,108 M40,44 L64,58 L88,44"/>', 1.6, "ACC")
  + HALO(64, 70, 20) + L('<path d="M70,52 L58,72 L68,72 L58,92"/>', 3.6)),
"surge_bracer": ("completed", "fighter",
  S('<path d="M38,40 Q64,28 90,40 L90,88 Q64,100 38,88 Z"/>')
  + L('<path d="M38,52 Q64,40 90,52 M38,76 Q64,64 90,76"/>', 1.8, "ACC")
  + HALO(64, 64, 18) + L('<path d="M68,46 L58,64 L68,64 L58,84"/>', 3.4)
  + L('<path d="M24,54 L30,62 L24,70 M104,54 L98,62 L104,70"/>', 2.6, "ACC")),
"snare_dynamo": ("completed", "fighter",
  L('<circle cx="56" cy="64" r="32" stroke-dasharray="10 6"/>', 4, "ACC")
  + S('<circle cx="56" cy="64" r="20"/>')
  + L('<path d="M60,50 L50,66 L60,66 L52,80"/>', 3)
  + L('<path d="M88,64 Q100,52 108,62 Q100,76 88,64 Z M92,40 L104,30 M92,88 L104,98"/>', 2.6)
  + HALO(56, 64, 16)),
})
