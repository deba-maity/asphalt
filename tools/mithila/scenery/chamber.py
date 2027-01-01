"""Fire vessels and layered bronze grilles of the sleeping hall in Lanka."""
from math import cos, sin, tau

from mesh import Part, tint
import vault
import waking
from palace import BRONZE, GOLD, FRIEZE, flower

SLATE = ('423748', 0)
COPPER = ('8d4327', 4)
EMBER = ('ff862e', 7)
FLAME = ('fff5ad', 8)


def brazier():
    m = Part()
    m.profile(SLATE, 0, 0, [(0, 1.57), (.21, 1.58), (.37, 1.41), (.42, 1.21)], 12, caps=True)
    m.profile(BRONZE, 0, 0, [(.38, 1.27), (.5, 1.27), (.57, 1.08), (.61, .83),
                              (.77, .72), (.89, .79)], 24)
    m.profile(COPPER, 0, 0, [(.86, .79), (1.08, .64), (1.54, .47), (1.72, .63),
                              (1.91, .71)], 24, flutes=.19)
    for h, r in [(.77, .77), (.96, .753), (1.64, .65), (1.781, .716)]:
        m.profile(GOLD, 0, 0, [(h-.049, r-.056), (h, r), (h+.046, r-.026)], 20)
    m.profile(BRONZE, 0, 0, [(1.84, .68), (1.96, .94), (2.27, 1.426), (2.48, 1.496),
                               (2.48, 1.321), (2.28, 1.17)], 24)
    m.profile(FRIEZE, 0, 0, [(2.263, 1.457), (2.419, 1.509)], 24, repeat=16)
    m.profile(GOLD, 0, 0, [(2.414, 1.534), (2.49, 1.56), (2.54, 1.481), (2.49, 1.313)], 24)
    for i in range(16):
        with m.place(yaw=i*tau/16):
            m.face(GOLD, [(0, 1.916, .879), (.204, 2.154, 1.291),
                          (0, 2.299, 1.48), (-.204, 2.154, 1.291)])
            if i % 4 == 0:
                grip = [(0, 2.11, 1.17), (0, 2.17, 1.694), (0, 2.52, 1.828),
                        (0, 2.799, 1.579), (0, 2.71, 1.412)]
                for a, b in zip(grip, grip[1:]):
                    m.branch(BRONZE, a, b, .106, .096, 7, caps=True)
                m.branch(GOLD, grip[-1], (0, 2.58, 1.442), .128, .048, 7)
    m.profile(EMBER, 0, 0, [(2.28, 1.22), (2.45, 1.311), (2.572, .68)], 17, caps=True)
    for i in range(18):
        a = i*2.4
        r = .059*i
        h = 2.34-.057*i+.49*sin(i*7.33)
        x, z = cos(a)*r, sin(a)*r
        paint = FLAME if i < 10 else tint(FLAME, .86)
        m.profile(paint, x, z, [(2.433, .381), (2.624+h*.14, .318),
                                (2.452+h*.55, .216), (2.513+h, .017)], 6, flutes=.25)
    for i in range(19):
        with m.place((1.13*cos(4.1*i), 2.92+.213*i, 1.06*sin(3.2*i)), yaw=1.98*i):
            m.branch(('ffab37', 9), (0, 0, 0), (.019, .103, .017), .029, .007, 3)
    return m


def pedestal():
    m = Part()
    m.box(SLATE, (0, .476, 0), (10.28, .952, 10.28), bevel=.35)
    for i in range(4):
        with m.place(yaw=i*tau/4):
            m.box(FRIEZE, (0, .5, 5.148), (9.43, .47, .105), repeat=12)
            for j in range(-3, 4):
                flower(m, (1.3*j, .51, 5.242), .294, 7, True)
    for y in (.168, .837):
        m.box(BRONZE, (0, y, 0), (10.522, .113, 10.522), bevel=.44)
    m.profile(FRIEZE, 0, 0, [(3.009, 3.477), (3.318, 3.216)], 32, repeat=24)
    return m


def gallery():
    m = Part()
    for floor in (0, 10.24):
        for i in range(-3, 4):
            high = 5.92-.93*abs(i)
            with m.place((2.56*i, .84+floor, 0)):
                # Light leaks through two inset sections separated by a mullion.
                screen = ('ff982b', 2) if not floor else ('91a9d8', 2)
                for j in range(2):
                    y = j*high*.5
                    m.face(tint(screen, 1.-abs(i)*.125),
                           [(-.903, y, .59), (.903, y, .59),
                            (.903, y+high*.5, .59), (-.903, y+high*.5, .59)],
                           [(0, 1), (1, 1), (1, 0), (0, 0)])
                for y in (.0, high*.5, high):
                    m.box(BRONZE, (0, y, .666), (1.83, .112, .24))
                for side in (-1, 1):
                    x = side*.94
                    m.profile(COPPER, x, 1.148, [(0, .152), (.37, .165),
                                                 (.576, .107), (high-.344, .104),
                                                 (high, .171)], 6)
                    m.branch(BRONZE, (x, high, 1.125), (0, high+1.18, 1.125), .113, .124)
                flower(m, (0, high+1.21, 1.28), .332, 6, True)
        m.box(FRIEZE, (0, floor+.483, 1.061), (19.2, .46, .219), repeat=16)
        m.box(BRONZE, (0, floor+.765, 1.11), (19.45, .114, .34))
        for side in (-1, 1):
            with m.place((side*4.13, floor+8.84, 1.037)):
                flower(m, (0, -.76, 0), .816, 10, True)
                for j in range(3):
                    m.branch(BRONZE, (0, -.76, -.077),
                             (side*(2.9+.37*j), .285-.695*j, -.144), .127, .025)
    return m


def parts():
    return {"ResonanceBowl": waking.vessel(), "TempleConch": waking.shell(), "RitualJar": waking.jar(),
            "SwingLamp": waking.hanging(), "DrumVault": vault.soffit(), "GalleryBrace": vault.consoles(), "WarPennon": vault.pennon(),
            "TempleBrazier": brazier(), "LampScreen": gallery(), "HallFoot": pedestal()}
