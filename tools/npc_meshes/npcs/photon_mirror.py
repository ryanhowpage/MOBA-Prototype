"""Photon's mirror where she sets it. Made by Opus 5.6 (Dec 2026).

A big sister of the two that fly at her shoulders: a cut-glass pane in a brass
hexagon, hung on two pins in the navy yoke she unbolted from a lighthouse mast,
crowned with her lighthouse lamp in team light. It floats on the beam of a
small lamp stand: ivory enamel on three brass feet, a stepped lens on top.

Nodes: Stand (still), Panel (turns and bobs).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit, ngon, spin

IVORY, BRASS, NAVY, DARK, SEA = "F1ECDC", "D9A83C", "2B4660", "18222D", "7FA7B8"


def pane():
    """Cut glass: two flat faces with a wide bevelled border."""
    bm = vm.bmesh.new()
    loops = [[bm.verts.new((x, y, z)) for x, y in ngon(r)] for r, z in ((.330, -.030), (.430, -.008), (.430, .008), (.330, .030))]
    for a, c in zip(loops, loops[1:]):
        for n in range(6):
            bm.faces.new((a[n], a[(n + 1) % 6], c[(n + 1) % 6], c[n]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    return bm


def build(b):
    s = Kit(b, "Stand")
    # Three brass feet under an enamel drum.
    for m in spin(3, 60):
        s.metal(k.sweep([(0, .115, .085), (0, .100, .150), (0, .045, .205), (0, .016, .262)], (1, 0, 0), k.chamfered(.050, .030, .008)), NAVY, m, flat=True)
        s.metal(vm.lathe([(.040, 0), (.044, .010), (.034, .026), (.016, .034)], 10), BRASS, m @ tr(0, 0, .262))
    s(vm.lathe([(.070, .060), (.112, .074), (.124, .110), (.112, .165), (.088, .225), (.070, .262)], 18), IVORY)
    s.metal(vm.band(.150, .172, .124, .124, 2, .020, 18), BRASS)
    s.lit(vm.band(.084, .128, .142, .142, 2, .030, 18), "Team")
    for m in spin(6, 30):  # flutes in the enamel
        s(k.bar(.012, .060, .010), SEA, m @ tr(0, .210, .096) @ rot(x=-23))
    # The lamp room: a gallery rail round a stepped lens.
    s.metal(vm.lathe([(.070, .258), (.112, .268), (.112, .282), (.060, .290)], 18), NAVY)
    s.lit(vm.lathe([(.060, .286), (.074, .300), (.060, .312), (.066, .322), (.050, .334), (.054, .344), (.036, .358), (.020, .372)], 14), "Pylon")
    for m in spin(6):
        s.metal(vm.cylinder(.006, .006, .060, 5), BRASS, m @ tr(0, .280, .100))
    s.metal(vm.moved(vm.torus(.100, .007, 18, 4), tr(0, .342, 0)), BRASS)
    # The beam that holds the mirror up.
    s.lit(vm.lathe([(.024, .360), (.012, .620), (.007, .800)], 8), "Pylon")

    p = Kit(b, "Panel")
    p.lit(pane(), "Pane", flat=True)
    # A lit line inside the glass, and two slanted glints that say "mirror".
    p.lit(k.sweep([(x, y, 0) for x, y in ngon(.338)], (0, 0, 1), k.ring_pts(.010, .007, 4), close=True), "Frame")
    for x, w in ((-.075, .060), (.040, .024)):
        p.lit(vm.slab([(x - w - .110, -.190), (x + w - .110, -.190), (x + w + .110, .190), (x - w + .110, .190)], .068, 0), "Pane")
    p.metal(k.sweep([(x, y, 0) for x, y in ngon(.452)], (0, 0, 1), k.chamfered(.084, .064, .016), close=True), BRASS, flat=True)
    for n, (x, y) in enumerate(ngon(.462)):
        if n % 3:
            p.metal(k.block(.080, .062, .108, .010), NAVY, tr(x, y, 0) @ rot(z=60 * n), flat=True)
    # The yoke, its pins, and the stub of its mast with a lens to catch the beam.
    arc = [(-.462, .020), (-.520, -.060), (-.500, -.260), (-.370, -.450), (-.180, -.545), (0, -.568), (.180, -.545), (.370, -.450), (.500, -.260), (.520, -.060), (.462, .020)]
    p.metal(k.sweep([(x, y, 0) for x, y in arc], (0, 0, 1), k.chamfered(.060, .044, .012)), NAVY, flat=True)
    for q in (-1, 1):
        p.metal(vm.cylinder(.046, .036, .062, 10), BRASS, tr(.470 * q, .010, 0) @ rot(z=-90 * q))
        p.metal(vm.ellipsoid(.024, .016, .024, 8, 5), DARK, tr(.534 * q, .010, 0) @ rot(z=-90 * q))
        p(k.block(.070, .034, .062, .008), IVORY, tr(.300 * q, -.492, 0) @ rot(z=33 * q), flat=True)
    p.metal(vm.lathe([(.040, -.600), (.062, -.590), (.062, -.560), (.044, -.548)], 12), BRASS)
    p.lit(vm.ellipsoid(.030, .022, .030, 10, 6), "Pylon", tr(0, -.606, 0))
    # Her lighthouse on the crown, burning in the team's light.
    p.metal(vm.lathe([(.062, .470), (.070, .486), (.070, .500), (.046, .508)], 12), NAVY)
    p.lit(vm.cylinder(.044, .044, .082, 12), "Team", tr(0, .505, 0))
    for m in spin(4, 45):
        p.metal(k.bar(.012, .088, .012), BRASS, m @ tr(0, .546, .050))
    p.metal(vm.lathe([(.066, .584), (.068, .596), (.034, .630), (.022, .636)], 12), BRASS)
    p.lit(vm.ellipsoid(.032, .032, .032, 10, 7), "Team", tr(0, .660, 0))
