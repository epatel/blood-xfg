#!/usr/bin/env python3
"""Draws the pictures in xfg/assets/ again: python3 examples/recept/xfg/draw.py [NAME...]

Each function below is one picture of 1200 by 800, as SVG. rsvg-convert makes PNG files of them.
With "icons" it draws the icons of the app instead, in all sizes. That needs ImageMagick too.
"""

import math
import pathlib
import random
import subprocess
import sys

BLUE, SKY, SUN, BERRY, ROSE, DILL, MINT = '#2D4B8E', '#BFD4EE', '#F6C445', '#B3283B', '#F0B8B4', '#2F6B45', '#C4E0CC'
WHITE, SHADE, INK, STEEL, IRON = '#FFFFFF', '#E3E9EC', '#17242B', '#AEBBC2', '#33434B'
CRUST, GOLD, DOUGH, BROWN, COCOA = '#C98545', '#EFBE6A', '#F3DFB8', '#8A4B24', '#4A2A1C'


def circle(x, y, r, fill, more=''):
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{fill}" {more}/>'


def oval(x, y, rx, ry, fill, more=''):
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}" {more}/>'


def box(x, y, w, h, fill, r=0, more=''):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" {more}/>'


def shape(d, fill, more=''):
    return f'<path d="{d}" fill="{fill}" {more}/>'


def line(d, colour, width, more=''):
    return f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round" {more}/>'


def turned(x, y, angle, *parts):
    """Parts that are drawn around 0,0, put at a place and turned."""
    return f'<g transform="translate({x} {y}) rotate({angle})">{"".join(parts)}</g>'


def arrow(d, tip_x, tip_y, angle, colour=BERRY):
    head = turned(tip_x, tip_y, angle, shape('M-8 -30 L38 0 L-8 30 Z', colour, f'stroke="{colour}" stroke-width="8" stroke-linejoin="round"'))
    return line(d, colour, 16) + head


def scattered(count, x, y, r, least, make):
    """What make(x, y) draws, at places within a circle that aren't too close to each other."""
    places = []
    for _ in range(4000):
        if len(places) == count:
            break
        angle, far = random.uniform(0, math.tau), r * math.sqrt(random.random())
        px, py = x + far * math.cos(angle), y + far * math.sin(angle)
        if all(math.hypot(px - a, py - b) >= least for a, b in places):
            places.append((px, py))
    return ''.join(make(px, py) for px, py in places)


def plate(x, y, r, rim=WHITE):
    return circle(x + 10, y + 16, r, INK, 'opacity=".14"') + circle(x, y, r, rim) + circle(x, y, r * .76, 'none', f'stroke="{SHADE}" stroke-width="7"')


def sprig(x, y, angle, size=1.0):
    leaves = ''.join(
        line(f'M0 {-24 * k} q{side * 22} -8 {side * (46 - 4 * k)} -34', DILL, 6) for k in range(6) for side in (-1, 1)
    )
    return f'<g transform="translate({x} {y}) rotate({angle}) scale({size})">{line("M0 40 L0 -150", DILL, 7)}{leaves}</g>'


def table(colour=GOLD):
    return box(0, 560, 1200, 240, colour) + box(0, 560, 1200, 12, INK, 0, 'opacity=".10"')


# The dishes, seen from above


def kanelbullar():
    def bun(x, y, angle):
        points = []
        for k in range(90):
            turn, far = k / 89 * math.tau * 2.6, 12 + 92 * k / 89
            points.append(f'{far * math.cos(turn):.1f} {far * math.sin(turn):.1f}')
        sugar = scattered(26, 0, 0, 104, 22, lambda a, b: box(round(a), round(b), 11, 11, WHITE, 3))
        return turned(x, y, angle, circle(6, 10, 128, INK, 'opacity=".16"'), circle(0, 0, 128, CRUST), circle(0, 0, 114, GOLD), line('M' + ' L'.join(points), BROWN, 15), sugar)

    return SKY, plate(600, 400, 345) + bun(600, 252, 20) + bun(464, 480, 140) + bun(736, 480, 260)


def kladdkaka():
    cut = 'M600 400 L852 332 A262 262 0 1 1 742 180 Z'
    dust = scattered(150, 560, 420, 215, 14, lambda a, b: circle(a, b, random.uniform(2, 5), WHITE, 'opacity=".85"'))
    berries = ''.join(circle(x, y, 27, BERRY) + circle(x - 8, y - 8, 7, ROSE) for x, y in [(846, 566), (892, 520), (800, 604)])
    cream = circle(812, 520, 54, WHITE, f'stroke="{SHADE}" stroke-width="6"') + line('M786 526 q26 -38 52 -6', SHADE, 7)
    return ROSE, plate(600, 400, 345) + shape(cut, '#2F1910', 'transform="translate(8 14)"') + shape(cut, COCOA) + dust + cream + berries


def pannkakor():
    stack = ''
    for k in range(7):
        x, y = 600 + [0, 9, -8, 6, -4, 8, 0][k], 560 - k * 34
        stack += oval(x, y + 16, 268, 74, CRUST) + oval(x, y, 268, 74, GOLD)
    spots = ''.join(oval(x, y, rx, rx * .3, CRUST, 'opacity=".7"') for x, y, rx in [(440, 352, 34), (498, 312, 22), (742, 326, 30), (770, 368, 24), (560, 396, 26)])
    jam = shape('M500 350 q20 -44 106 -40 q104 4 100 44 q-2 26 -40 28 q0 66 -20 66 q-22 0 -18 -62 q-34 8 -66 2 q2 36 -16 36 q-18 0 -14 -44 q-34 -8 -32 -30 Z', BERRY)
    berries = ''.join(circle(x, y, 24, c) + circle(x - 7, y - 8, 6, WHITE, 'opacity=".6"') for x, y, c in [(576, 324, BLUE), (622, 312, BLUE), (604, 344, BLUE)])
    return SUN, oval(608, 640, 420, 88, INK, 'opacity=".14"') + oval(600, 618, 420, 88, WHITE) + oval(600, 608, 300, 56, SHADE) + stack + spots + jam + berries


def kottbullar():
    sauce = shape('M350 300 q120 -120 280 -60 q90 40 40 160 q-60 130 -220 110 q-180 -30 -100 -210 Z', '#B98555')
    balls = ''.join(
        circle(x + 4, y + 7, 52, INK, 'opacity=".18"') + circle(x, y, 52, BROWN) + circle(x - 14, y - 16, 15, CRUST, 'opacity=".75"')
        for x, y in [(436, 306), (546, 280), (400, 412), (508, 388), (612, 366), (478, 490)]
    )
    mash = shape('M640 480 q40 -80 130 -60 q100 20 80 110 q-30 90 -140 80 q-110 -20 -70 -130 Z', '#F7E3A0') + line('M690 520 q50 -50 110 -10 M690 560 q50 -44 100 -4', '#E2C46C', 8)
    lingon = scattered(24, 762, 300, 66, 25, lambda a, b: circle(a, b, 17, BERRY) + circle(a - 5, b - 5, 4, ROSE))
    cucumber = ''.join(circle(x, y, 44, DILL) + circle(x, y, 36, '#DDF0D2') + circle(x, y, 14, MINT) for x, y in [(560, 610), (620, 634), (500, 584)])
    return MINT, plate(600, 400, 345) + sauce + balls + mash + lingon + cucumber


def artsoppa():
    peas = scattered(70, 560, 400, 226, 40, lambda a, b: circle(a, b, 19, '#D9A32E') + circle(a - 4, b - 5, 6, '#FBE39A'))
    ham = ''.join(turned(x, y, a, box(-32, -22, 64, 44, ROSE, 9), box(-32, 8, 64, 14, WHITE, 7)) for x, y, a in [(470, 330, 20), (640, 300, -30), (560, 500, 8), (690, 440, 50), (430, 470, -15)])
    bowl = circle(570, 418, 330, INK, 'opacity=".22"') + circle(560, 400, 330, WHITE) + circle(560, 400, 276, SHADE) + circle(560, 400, 264, '#EDC04C')
    spoon = turned(1010, 400, 0, oval(0, -170, 58, 84, STEEL), oval(0, -176, 42, 64, '#C9D3D8'), box(-13, -96, 26, 400, STEEL, 13))
    return BLUE, bowl + peas + ham + sprig(560, 420, 60, .8) + spoon


def vasterbottenpaj():
    wave = 'M' + ' L'.join(
        f'{600 + (318 + 15 * math.cos(24 * a)) * math.cos(a):.1f} {400 + (318 + 15 * math.cos(24 * a)) * math.sin(a):.1f}' for a in [k * math.tau / 480 for k in range(480)]
    ) + ' Z'
    spots = scattered(30, 600, 400, 226, 52, lambda a, b: oval(a, b, random.uniform(14, 34), random.uniform(10, 22), CRUST, 'opacity=".55"'))
    cuts = line('M600 400 L600 138 M600 400 L827 269 M600 400 L827 531', '#B9772F', 7)
    lifted = shape('M600 400 L600 128 A272 272 0 0 1 836 264 Z', GOLD, 'transform="translate(34 -34)"') + shape('M600 128 A272 272 0 0 1 836 264 L858 250 A298 298 0 0 0 600 102 Z', CRUST, 'transform="translate(34 -34)"')
    gap = shape('M600 400 L600 118 A282 282 0 0 1 844 259 Z', SHADE)
    toast = oval(708, 226, 24, 14, CRUST, 'opacity=".55"') + oval(690, 300, 18, 11, CRUST, 'opacity=".55"')
    return SKY, shape(wave, INK, 'opacity=".15" transform="translate(9 15)"') + shape(wave, WHITE) + circle(600, 400, 300, CRUST) + circle(600, 400, 272, GOLD) + spots + cuts + gap + lifted + toast + sprig(500, 500, -35, .85)


# The steps of what is shown how to do, seen from the side


def hand(x, y, angle, sleeve=BLUE):
    """An arm from above that ends in a hand which presses down."""
    skin = '#E8B48C'
    return turned(x, y, angle, box(-46, -520, 92, 330, sleeve, 20), box(-36, -215, 72, 150, skin), shape('M-52 -90 q52 -34 104 0 l10 62 q2 30 -30 30 l-66 0 q-32 0 -28 -32 Z', skin), line('M-22 -34 l0 28 M4 -34 l0 28 M30 -34 l-2 28', '#C98B62', 6))


def knada_1():
    dough = shape('M250 560 q-14 -110 130 -128 q120 -10 230 34 q190 30 330 20 q70 10 50 74 Z', DOUGH) + line('M330 500 q80 -40 170 -20', WHITE, 12, 'opacity=".7"')
    return MINT, table() + dough + hand(560, 470, 32) + hand(690, 500, 32) + arrow('M880 400 L1050 400', 1054, 400, 0)


def knada_2():
    dough = shape('M330 560 q-40 -150 130 -190 q210 -40 330 30 q130 80 80 160 Z', DOUGH) + shape('M430 420 q180 -110 340 -30 q70 40 30 90 q-130 50 -290 20 q-110 -20 -80 -80 Z', '#FBEBCB') + line('M452 446 q120 70 330 40', '#D8BC87', 9)
    return MINT, table() + dough + arrow('M900 420 C900 210 640 170 520 262', 512, 268, 142)


def knada_3():
    dough = oval(600, 566, 260, 26, INK, 'opacity=".12"') + shape('M350 560 q-30 -270 250 -270 q280 0 250 270 Z', DOUGH) + line('M440 420 q40 -80 130 -88', WHITE, 16, 'opacity=".8"')
    stars = ''.join(turned(x, y, 0, shape(f'M0 {-s} Q0 0 {s} 0 Q0 0 0 {s} Q0 0 {-s} 0 Q0 0 0 {-s} Z', SUN)) for x, y, s in [(260, 300, 58), (940, 260, 74), (850, 160, 36)])
    return MINT, table() + dough + stars


def onion(x, y, half=False):
    """An onion with its root at the left. Half of one lies on its flat side."""
    if half:
        body = shape('M-230 0 q0 -215 230 -215 q200 6 250 215 Z', '#F4E9F3', f'stroke="#8C5A8E" stroke-width="12" stroke-linejoin="round"')
        rings = line('M-150 0 q20 -145 150 -150 q120 6 165 150 M-70 0 q14 -80 72 -84 q60 4 84 84', '#D7BCD8', 9)
    else:
        body = shape('M-230 0 q10 -205 220 -215 q180 0 300 190 q14 25 0 50 q-120 190 -300 190 q-210 -10 -220 -215 Z', '#C9854E')
        rings = line('M-190 0 q180 -170 470 0 M-190 0 q180 170 470 0 M-200 0 L280 0', '#A5632F', 8)
    root = line('M-232 -8 l-40 -22 M-234 -2 l-46 0 M-232 -14 l-30 -44', '#8A6A45', 9)
    return turned(x, y, 0, body, rings, root)


def knife(x, y, angle):
    return turned(x, y, angle, shape('M0 0 L430 0 L430 -86 L70 -86 Q14 -60 0 0 Z', '#D5DDE1'), line('M6 -4 L430 -4', WHITE, 8), box(424, -92, 210, 60, IRON, 22), circle(480, -62, 8, STEEL), circle(570, -62, 8, STEEL))


def board():
    return table(MINT) + box(90, 560, 1020, 60, CRUST, 18) + box(90, 560, 1020, 16, GOLD, 8)


def lok_1():
    return ROSE, board() + onion(560, 344) + line('M250 344 L900 344', BERRY, 10, 'stroke-dasharray="4 26"') + knife(700, 250, -24)


def lok_2():
    cuts = ''.join(line(f'M{x} 558 L{x} {top}', '#8C5A8E', 8) for x, top in [(480, 366), (540, 350), (600, 348), (660, 366), (720, 408), (770, 470)])
    return ROSE, board() + onion(560, 560, True) + cuts + turned(840, 470, 0, knife(0, 0, -62)) + arrow('M960 250 L960 410', 960, 414, 90) + circle(300, 520, 62, 'none', f'stroke="{BERRY}" stroke-width="9"')


def lok_3():
    def bit(x, y):
        return turned(round(x), round(y), random.randint(0, 80), box(-19, -19, 38, 38, WHITE, 6, 'stroke="#D7BCD8" stroke-width="6"'))

    pile = ''.join(bit(x + random.randint(-8, 8), 538 - row * 34) for row in range(5) for x in range(250 + row * 42, 700 - row * 42, 40))
    return ROSE, board() + pile + knife(700, 548, -8)


def pan(y, handle=1):
    return box(840, y - 26, 330, 38, IRON, 19) + shape(f'M250 {y - 40} L880 {y - 40} L830 {y + 60} Q824 {y + 72} 800 {y + 72} L330 {y + 72} Q306 {y + 72} 300 {y + 60} Z', IRON) + box(236, y - 52, 658, 22, INK, 11)


def pan_above(inside):
    return box(860, 368, 380, 64, IRON, 32) + circle(520, 414, 366, INK, 'opacity=".16"') + circle(520, 400, 366, IRON) + circle(520, 400, 316, '#22303A') + inside


def vanda_1():
    batter = shape('M520 170 q190 -10 220 190 q20 210 -170 260 q-230 40 -280 -170 q-30 -240 230 -280 Z', DOUGH)
    return SUN, pan_above(batter + arrow('M400 520 A170 170 0 1 1 650 510', 646, 516, 128)) + turned(700, 210, 45, box(-12, -260, 24, 220, STEEL, 12), oval(0, -20, 66, 54, STEEL), oval(0, -24, 50, 38, DOUGH))


def vanda_2():
    cake = circle(520, 400, 268, CRUST) + circle(520, 400, 246, GOLD) + scattered(26, 520, 400, 200, 52, lambda a, b: oval(a, b, 17, 13, CRUST, 'opacity=".6"'))
    spatula = turned(300, 590, 42, box(-64, -110, 128, 170, STEEL, 16), box(-34, -84, 12, 116, IRON, 6), box(-6, -84, 12, 116, IRON, 6), box(22, -84, 12, 116, IRON, 6), box(-14, 56, 28, 240, INK, 14))
    return SUN, pan_above(cake) + spatula


def vanda_3():
    cake = turned(560, 250, -16, oval(0, 12, 236, 40, CRUST), oval(0, 0, 236, 40, GOLD), oval(-90, -4, 40, 9, CRUST, 'opacity=".7"'), oval(70, 6, 52, 10, CRUST, 'opacity=".7"'))
    stove = box(0, 690, 1200, 110, STEEL) + box(280, 664, 560, 28, INK, 10)
    return SUN, stove + pan(590) + cake + arrow('M250 440 C190 300 230 160 380 110', 388, 108, -18) + arrow('M880 130 C980 200 980 330 900 420', 894, 426, 130)


# The icon of the app


def icon(size, ground=BLUE):
    """A bun in a square of 100 by 100, so wide. The ground is None for a bun that stands free."""
    points = []
    for k in range(120):
        turn, far = k / 119 * math.tau * 2.15 - 1.2, 4 + 31 * k / 119
        points.append(f'{far * math.cos(turn):.2f} {far * math.sin(turn):.2f}')
    sugar = ''.join(turned(x, y, a, box(-2.4, -2.4, 4.8, 4.8, WHITE, 1.2)) for x, y, a in [(-21, -22, 15), (6, -31, 40), (27, -9, 5), (20, 22, 30), (-9, 28, 60), (-30, 6, 20), (8, 9, 25), (-9, -9, 50)])
    bun = circle(0, 0, 44, CRUST) + circle(0, 0, 39, GOLD) + line('M' + ' L'.join(points), BROWN, 7) + sugar
    behind = box(0, 0, 100, 100, ground) if ground else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">{behind}<g transform="translate(50 50) scale({size / 88})">{bun}</g></svg>'


def draw_icons():
    """Draws over the icons that flutter create made, each in the size that it has."""
    app = pathlib.Path(__file__).parent.parent
    phone = [*app.glob('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png'), *app.glob('android/app/src/main/res/mipmap-*/ic_launcher.png')]
    # Android cuts a shape out of these, and may show no more than the middle two thirds.
    front = [path.with_name('ic_launcher_foreground.png') for path in phone if path.name == 'ic_launcher.png']
    for path in phone:
        write_icon(path, icon(74), wide(path), opaque=True)
    for path in front:
        write_icon(path, icon(56, None), wide(path.with_name('ic_launcher.png')) * 108 // 48)
    for path in app.glob('web/icons/*.png'):
        write_icon(path, icon(62 if 'maskable' in path.name else 74), wide(path), opaque=True)
    write_icon(app / 'web/favicon.png', icon(98, None), 64)


def wide(path):
    """How many pixels a PNG file is wide, which is at a fixed place in it."""
    return int.from_bytes(path.read_bytes()[16:20], 'big')


def write_icon(path, svg, size, opaque=False):
    png = subprocess.run(['rsvg-convert', '-w', str(size)], input=svg.encode(), capture_output=True, check=True).stdout
    # Apple refuses an icon that could be seen through.
    kind = ['-alpha', 'off', f'PNG24:{path}'] if opaque else [f'PNG32:{path}']
    subprocess.run(['magick', 'png:-', '-strip', *kind], input=png, check=True)


PICTURES = {
    f.__name__: f
    for f in (kanelbullar, kladdkaka, pannkakor, kottbullar, artsoppa, vasterbottenpaj, knada_1, knada_2, knada_3, lok_1, lok_2, lok_3, vanda_1, vanda_2, vanda_3)
}


def main():
    if sys.argv[1:] == ['icons']:
        return draw_icons()
    folder = pathlib.Path(__file__).parent / 'assets'
    folder.mkdir(exist_ok=True)
    for name in sys.argv[1:] or PICTURES:
        random.seed(name)  # the same picture each time
        ground, parts = PICTURES[name]()
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 800">{box(0, 0, 1200, 800, ground)}{parts}</svg>'
        subprocess.run(['rsvg-convert', '-w', '900', '-o', folder / f'{name}.png'], input=svg.encode(), check=True)


if __name__ == '__main__':
    main()
