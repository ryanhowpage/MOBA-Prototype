"""Placeholder portrait for Summit until portraits.tscn can re-render it from
entities/models/summit.gd (needs Godot with a display). Same framing and
backdrop as portraits.gd: dark hull lit from the upper left in the Voyager's
tint (#ffd27a), thin tint frame, blocky model look with white rim edges.

usage: python3 placeholder_summit.py <svg_out_dir>
       node ../ability_icons/render.js <svg_out_dir> <png_out_dir> 128
"""
import sys, os

SVG = '''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<radialGradient id="bg" cx="0.38" cy="0.3" r="0.85"><stop offset="0" stop-color="#7E6943"/><stop offset="0.55" stop-color="#2E2D2C"/><stop offset="1" stop-color="#121824"/></radialGradient>
<radialGradient id="beacon"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="#FFD27A" stop-opacity="0.9"/><stop offset="1" stop-color="#FFD27A" stop-opacity="0"/></radialGradient>
<filter id="g" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="0.9" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
</defs>
<rect width="128" height="128" fill="url(#bg)"/>
<!-- peak with the beacon behind -->
<path d="M70,70 L100,22 L128,62 L128,70 Z" fill="#2A2C33"/>
<path d="M92,35 L100,22 L108,34 L102,31 L98,36 Z" fill="#E8F4FF" opacity="0.8"/>
<circle cx="100" cy="18" r="13" fill="url(#beacon)"/>
<circle cx="100" cy="18" r="2.4" fill="#FFFFFF"/>
<g stroke-linejoin="round" filter="url(#g)">
<!-- ice axe over the right shoulder -->
<path d="M84,40 L89,40 L95,128 L89,128 Z" fill="#4A4F57" stroke="#F2F6FF" stroke-width="1.6"/>
<path d="M74,38 Q86,30 104,40 L104,45 Q90,40 76,44 Z" fill="#C9CED6" stroke="#F2F6FF" stroke-width="1.6"/>
<!-- pack and rope coil behind the left shoulder -->
<rect x="20" y="58" width="22" height="48" rx="3" fill="#3A3528" stroke="#F2F6FF" stroke-width="1.6"/>
<ellipse cx="28" cy="58" rx="15" ry="7" fill="none" stroke="#D9443A" stroke-width="4"/>
<ellipse cx="28" cy="58" rx="15" ry="7" fill="none" stroke="#F2F6FF" stroke-width="0.8"/>
<!-- shoulders and chest: cream jacket, gold panels -->
<path d="M22,128 L26,92 Q30,82 44,80 L84,80 Q98,82 102,92 L106,128 Z" fill="#E9DCBC" stroke="#F2F6FF" stroke-width="2"/>
<path d="M26,96 Q30,84 44,82 L50,82 L46,100 Z" fill="#FFD27A"/>
<path d="M102,96 Q98,84 84,82 L78,82 L82,100 Z" fill="#FFD27A"/>
<path d="M44,128 L52,90 L60,128 Z" fill="#4A4F57"/>
<path d="M76,92 L96,128" stroke="#D9443A" stroke-width="5" fill="none"/>
<rect x="56" y="80" width="16" height="10" fill="#4A4F57"/>
<rect x="31" y="104" width="10" height="8" rx="1" fill="#FFD27A" stroke="#4A4F57" stroke-width="1"/>
<!-- head: climbing helmet, visor up, face visible -->
<rect x="44" y="34" width="40" height="44" rx="12" fill="#E9DCBC" stroke="#F2F6FF" stroke-width="2.2"/>
<rect x="50" y="48" width="28" height="26" rx="6" fill="#C08A62"/>
<rect x="44" y="34" width="40" height="13" rx="6" fill="#FFB347" stroke="#F2F6FF" stroke-width="1.6"/>
<rect x="56" y="57" width="4" height="4" fill="#2A2A30"/><rect x="68" y="57" width="4" height="4" fill="#2A2A30"/>
<rect x="59" y="67" width="10" height="2" fill="#7A4E36"/>
<rect x="60" y="28" width="8" height="7" rx="2" fill="#F2F6FF"/>
</g>
<rect x="1" y="1" width="126" height="126" fill="none" stroke="#CCA862" stroke-width="2"/>
</svg>'''

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, "summit.svg"), "w").write(SVG)
