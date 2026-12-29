"""Item icons v2: Lit Hull style (painted, lit volumes; glow only on the energy part).

    python3 tools/item_icons/gen_v2.py <svg out dir> [ids...]

Same 128 px canvas and the same baked tier frame as gen.py (frame() is reused
untouched). What changes is the glyph: shapes are matte paint or metal with a
top-left key light, a dark ink outline and a drop shadow; the class color is
paint plus one small emissive accent (about a tenth of the glyph), instead of
every stroke glowing.
"""
import json, os, sys

_here = os.path.dirname(os.path.abspath(__file__))
_ns = {"__file__": os.path.join(_here, "gen.py")}
exec(open(os.path.join(_here, "gen.py")).read(), _ns)
frame, ACC, VOID = _ns["frame"], _ns["ACC"], _ns["VOID"]

INK = "#05070D"


def _rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def mix(a, b, t):
    x, y = _rgb(a), _rgb(b)
    return "#%02X%02X%02X" % tuple(round(p + (q - p) * t) for p, q in zip(x, y))


def defs(a):
    """Materials. P* = class paint, M* = steel, C* = copper, glass, energy."""
    lit, base, shade = mix(a, "#FFFFFF", 0.18), mix(a, VOID, 0.42), mix(a, VOID, 0.74)
    return f'''
<linearGradient id="P" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="{lit}"/><stop offset="0.45" stop-color="{base}"/><stop offset="1" stop-color="{shade}"/></linearGradient>
<linearGradient id="Pd" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="{base}"/><stop offset="1" stop-color="{mix(a, VOID, 0.86)}"/></linearGradient>
<linearGradient id="M" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#EEF2F8"/><stop offset="0.38" stop-color="#A3AEC2"/><stop offset="0.72" stop-color="#5A647C"/><stop offset="1" stop-color="#2B3245"/></linearGradient>
<linearGradient id="Mh" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#F4F7FC"/><stop offset="0.5" stop-color="#B8C2D4"/><stop offset="0.5" stop-color="#5E6880"/><stop offset="1" stop-color="#3A4258"/></linearGradient>
<linearGradient id="Md" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5C6780"/><stop offset="1" stop-color="#171C2A"/></linearGradient>
<linearGradient id="C" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD9A8"/><stop offset="0.45" stop-color="#C97A3C"/><stop offset="1" stop-color="#5A2C14"/></linearGradient>
<linearGradient id="Gl" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{mix(a, "#FFFFFF", 0.25)}" stop-opacity="0.85"/><stop offset="0.5" stop-color="{mix(a, VOID, 0.45)}" stop-opacity="0.9"/><stop offset="1" stop-color="{mix(a, VOID, 0.8)}"/></linearGradient>
<linearGradient id="W" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4F1EA"/><stop offset="0.6" stop-color="#B9B5AC"/><stop offset="1" stop-color="#5E5B57"/></linearGradient>
<linearGradient id="G" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.32"/><stop offset="0.5" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="#000000" stop-opacity="0.35"/></linearGradient>
<radialGradient id="E" cx="0.5" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="{mix(a, '#FFFFFF', 0.35)}"/><stop offset="1" stop-color="{a}"/></radialGradient>
<linearGradient id="L" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{mix(a, '#FFFFFF', 0.45)}"/><stop offset="0.35" stop-color="{a}"/><stop offset="1" stop-color="{mix(a, VOID, 0.55)}"/></linearGradient>
<radialGradient id="Eh"><stop offset="0" stop-color="{a}" stop-opacity="0.55"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
<filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="3" stdDeviation="2.4" flood-color="#000" flood-opacity="0.75"/></filter>
<filter id="gl" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="2.2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'''


def ink(el, fill, w=3):
    return f'<g fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round">{el}</g>'


def spec(d, w=2, o=0.75):
    """Specular highlight line along a lit (top/left) edge."""
    return f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'


def rim(d, w=2, o=0.8):
    """Class-color rim light along a shadow-side edge (bounce from the frame tint)."""
    return f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'


def glow(el):
    return f'<g filter="url(#gl)">{el}</g>'


def shadow(el):
    return f'<g filter="url(#sh)">{el}</g>'


GLYPHS = {}

_d = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_d, "motifs_v2.py")).read())
exec(open(os.path.join(_d, "glyphs_v2.py")).read())

# Shift and scale (dx, dy, scale) from fit_v2.py, so every glyph in glyphs_v2.py clears the frame line
# (8..120) by 4 px. The glyphs_v3*.py ones are drawn in frame space.
FIT = {k: tuple(v) for k, v in json.load(open(os.path.join(_d, "fit_v2.json"))).items()}

# Tier (sets the baked frame) and class (sets the color) of every item drawn in glyphs_v3*.py. The
# items in glyphs_v2.py give their own.
KIND = {_id: _kind for _kind, _ids in {
    ("consumable", "mage"): "plasma_ampoule",
    ("consumable", "tank"): "nanogel_injector",
    ("consumable", "warden"): "null_buoy sweep_flare",
    ("consumable", "shared"): "forge_core",
    ("starter", "marksman"): "duelists_blade recon_sidearm",
    ("starter", "mage"): "apprentice_tome leech_coil",
    ("starter", "enchanter"): "medic_satchel",
    ("starter", "tank"): "insulated_liner iron_buckler",
    ("starter", "warden"): "pathfinders_pouch scout_ward sweeper_lens",
    ("component", "marksman"): "charged_rounds quick_gloves targeting_lens",
    ("component", "fighter"): "iron_edge leech_fang",
    ("component", "assassin"): "tungsten_slug",
    ("component", "mage"): "amplifying_shard drain_filament igniter_cell overload_coil phase_lens sapphire_shard",
    ("component", "enchanter"): "coolant_loop focus_crystal mending_prism",
    ("component", "tank"): "cloth_vest ruby_shard",
    ("component", "warden"): "faraday_weave",
    ("component", "shared"): "swift_boots trim_fins",
    ("advanced", "marksman"): "autoloader charged_edge",
    ("advanced", "fighter"): "breach_knife galvanic_shard tempo_knife",
    ("advanced", "mage"): "flux_battery focus_matrix reactor_loop",
    ("advanced", "enchanter"): "care_matrix",
    ("advanced", "tank"): "hull_mesh",
    ("advanced", "warden"): "ion_mesh",
    ("completed", "marksman"): "arc_driver burst_capacitor crimson_scope deadeye_scope dielectric_scope "
        "fleet_greaves grinder_rounds hairtrigger_carbine hullbreaker_lance lifeline_tracer overclock_rail "
        "ricochet_coilgun spin_up_barrel storm_bow strider_optics",
    ("completed", "fighter"): "crimson_reaver cycle_edge fixation_brand grapnel_launcher polarity_edge "
        "primer_gauntlet surge_bracer sword_of_snow thermal_cutter",
    ("completed", "assassin"): "arcguard_blade armor_breaker bloodglass_edge coup_blade cutthroat_edge ghost_vane "
        "hollow_signal nightfall_shard phase_blinker quantum_shiv reaper_coil rending_edge sabot_greaves "
        "slipguard_blade",
    ("completed", "mage"): "arc_cartridge blazing_codex codito_cloak drain_prism hardlight_cocoon ion_lance "
        "nebula_veil nova_lattice overcharge_greaves pulsar_focus pyre_matrix scorch_mantle signal_jammer "
        "thermite_codex umbral_lens void_siphon wake_coil wellspring_orb zenith_orb zerus_blade",
    ("completed", "enchanter"): "amplifier_array chrono_charm clarity_relay coolant_halo couriers_halo focus_greaves "
        "harmonic_conduit mender_pylon resonant_chime sanctum_lens starlight_censer stasis_projector",
    ("completed", "tank"): "colossus_frame faraday_shroud gravlock_bulwark inertia_plating leech_furnace "
        "mask_of_marples quench_anchor reactive_ablative recovery_matrix reservoir_plating staticbloom_mantle",
    ("completed", "engage"): "bulwark_plate charge_beacon leech_core plated_greaves static_primer",
    ("completed", "warden"): "anchor_bond insulated_greaves interceptor_harness lattice_bastion roaming_greaves "
        "scouts_lantern slipstream_mantle survey_drone",
    ("completed", "shared"): "ultralight_thrusters",
}.items() for _id in _ids.split()}


# Redrawn items: one glyphs_v3*.py per batch, each with its own V3 dict. Batches never share names.
_lit = open(os.path.join(_d, "lit_hull.py")).read()
_new = {}
for _f in sorted(os.listdir(_d)):
    if _f.startswith("glyphs_v3") and _f.endswith(".py"):
        _batch = {}
        exec(_lit + "\n" + open(os.path.join(_d, _f)).read(), _batch)
        for _key, _body in _batch["V3"].items():
            if _key in _new:
                sys.exit(f"{_key} is drawn in both {_new[_key]} and {_f}")
            _new[_key] = _f
            GLYPHS[_key] = (*KIND[_key], _body)


def svg(k):
    tier, cat, body = GLYPHS[k]
    a = ACC[cat]
    dx, dy, sc = FIT.get(k, (0, 0, 1.0))
    body = body.replace("ACC", a)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="2.4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<radialGradient id="neb"><stop offset="0" stop-color="#7A5CC2" stop-opacity="0.45"/><stop offset="1" stop-color="#7A5CC2" stop-opacity="0"/></radialGradient>
<radialGradient id="tint"><stop offset="0" stop-color="{a}" stop-opacity="0.30"/><stop offset="0.7" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
{defs(a)}
</defs>
{frame(tier, a)}
<g transform="translate({64 + dx},{64 + dy}) scale({sc}) translate(-64,-64)">{body}</g>
</svg>'''


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for k in sys.argv[2:] or list(GLYPHS):
        open(os.path.join(out, k + ".svg"), "w").write(svg(k))
