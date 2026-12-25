"""Ещё шесть пар рук и ног предмету и десять украшений. Мерки и оси — как в limbs.py: сустав в нуле, кость вниз, перёд -Y, лепится правая сторона."""
from limbs import *
LONG.update(glove=(.36, .36), noodle=(.40, .40), robo=(.36, .38), bony=(.38, .38), wing=(.34, .36), leaf=(.36, .38), sneaker=(.30, .30), robofoot=(.30, .30), bird=(.30, .30), bonefoot=(.30, .30), hoof=(.30, .30), slipper=(.30, .30))
ring = lambda q, z, n=8, k=1.0, zz=0, y=0: [A(q * math.cos(2 * math.pi * (j + .5) / n), y + q * k * math.sin(2 * math.pi * (j + .5) / n), z + (zz if j % 2 else -zz)) for j in range(n)]
def blob(p, slot, c, r, n=8, rows=((-.92, .4), (-.45, .9), (.1, 1), (.62, .78), (.95, .32)), pick=None):
    """Гранёный шар: c — центр, r — радиусы."""
    c, r = A(*c), A(*r); p.hull(slot, [c + A(r[0] * q * math.cos(2 * math.pi * (j + .5 * (i % 2)) / n), r[1] * q * math.sin(2 * math.pi * (j + .5 * (i % 2)) / n), r[2] * z) for i, (z, q) in enumerate(rows) for j in range(n)], pick); return p
def fingers(h, slot, xs, y, z, l, w, bend=.1, thumb=True):
    for i, x in enumerate(xs):
        k = 1.06 if i == len(xs) // 2 else 1; a, b = A(x, y, z), A(x * 1.12, y - bend * .55, z - l * .55 * k); h.bone(slot, a, b, (w, w * 1.05), (w * .96, w), (0, -1, 0), cut=.28); h.bone(slot, b + A(0, 0, .02), b + A(-x * .1, bend * .9, -l * .5 * k), (w * .94, w * .98), (w * .72, w * .76), (0, -1, 0), cut=.28)
    if thumb: a, b = A(xs[0] * 1.25, y * .5, z + .09), A(xs[0] * 1.95, y - .06, z - .01); h.bone(slot, a, b, (w * 1.05, w * 1.05), (w, w), (-1, 0, 0), cut=.28); h.bone(slot, b + A(.01, 0, .02), b + A(.03, -.05, -.1), (w * .95, w * .95), (w * .75, w * .75), (-1, 0, 0), cut=.28)

def glove():
    """Боксёр: обмотанные бинтом руки, перчатки больше головы, шнуровка и манжета."""
    a = Part('arm'); a.limb([(.09, .08, .09), (.02, .125, .135), (-.12, .13, .14), (-.24, .1, .105), (-.38, .1, .105)], ['main'], n=7, turn=.5)
    f = Part('fore'); f.limb([(.07, .085, .09), (-.02, .115, .12), (-.14, .125, .13), (-.24, .11, .115), (-.34, .12, .125)], ['main'], n=7, turn=.5)
    for z in (-.06, -.13, -.2): f.loft([ring(.118, z + .03, 7), ring(.142, z + .015, 7), ring(.142, z - .02, 7), ring(.118, z - .035, 7)], ['light'])
    h = Part('hand'); h.loft([ring(.13, .09), ring(.19, .075, zz=.012), ring(.185, -.05), ring(.15, -.07)], ['light']); blob(h, 'second', (0, -.03, -.25), (.245, .25, .235), 9); blob(h, 'second', (-.2, -.13, -.2), (.1, .125, .14), 6)
    h.hull('light', [A(x, y, z) for x, y, z in ((-.05, -.272, -.17), (.09, -.272, -.17), (-.07, -.283, -.26), (.11, -.283, -.26), (-.03, -.262, -.34), (.07, -.262, -.34), (0, -.2, -.25))]); [h.hull('dark', [A(x, .17 + y, z) for x in (-.06, .06) for y in (0, .06) for z in (q, q - .028)]) for q in (-.1, -.16, -.22)]
    return a, f, h
def noodle():
    """Мультяшный: гибкая рука-шланг, короткий рукав и огромная белая перчатка с тремя швами."""
    a = Part('arm'); a.limb([(.06, .05, .05), (0, .068, .068), (-.2, .06, .06), (-.42, .06, .06)], ['dark'], n=6); a.loft([ring(.06, .09), ring(.125, .04), ring(.15, -.13, zz=.018), ring(.11, -.13)], ['main'])
    f = Part('fore'); f.limb([(.05, .06, .06), (0, .068, .068), (-.2, .06, .06), (-.38, .062, .062)], ['dark'], n=6)
    h = Part('hand'); h.loft([ring(.08, .07), ring(.15, .085), ring(.16, .02), ring(.09, 0)], ['light']); blob(h, 'light', (0, 0, -.13), (.165, .12, .14)); fingers(h, 'light', (-.105, 0, .105), -.02, -.2, .22, .105, .12); [h.hull('dark', [A(x + u, y, z) for u in (-.011, .011) for y, z in ((.1, -.07), (.135, -.1), (.13, -.17), (.09, -.18))]) for x in (-.06, 0, .06)]
    return a, f, h
def robo():
    """Машина: шаровое плечо в чаше, поршень, предплечье-короб с лампой, клешня из трёх лап."""
    a = Part('arm'); blob(a, 'dark', (0, 0, 0), (.125, .125, .125)); a.hull('second', [A(x, y, z) for x, y, z in ((-.07, -.15, .13), (-.07, .15, .13), (.13, -.13, .13), (.13, .13, .13), (.215, -.1, -.05), (.215, .1, -.05), (.17, -.12, -.12), (.17, .12, -.12))]); a.limb([(-.05, .06, .06), (-.38, .06, .06)], ['dark'], n=6); a.bone('main', (0, 0, -.12), (0, 0, -.31), (.19, .2), (.16, .17), (0, -1, 0), cut=.25)
    f = Part('fore'); f.limb([(.0, .09, .09), (-.05, .09, .09)], ['dark'], n=8); f.bone('main', (0, 0, -.03), (0, 0, -.35), (.2, .21), (.29, .3), (0, -1, 0), cut=.2); f.hull('accent', [A(x, y, z) for x, z in ((-.05, -.13), (.05, -.13), (-.06, -.24), (.06, -.24)) for y in (-.09, -.157)]); [f.hull('second', [A(s * x, y, z) for x, y, z in ((.13, -.08, -.18), (.13, .08, -.18), (.185, -.07, -.22), (.185, .07, -.22), (.18, -.07, -.33), (.18, .07, -.33), (.13, -.08, -.35), (.13, .08, -.35))]) for s in (-1, 1)]
    h = Part('hand'); h.loft([ring(.11, .03), ring(.14, 0), ring(.14, -.07), ring(.1, -.1)], ['dark'])
    for i in range(3):
        t = 2 * math.pi * (i + .25) / 3; d = A(math.cos(t), math.sin(t), 0); p = [d * .08 + A(0, 0, -.06), d * .2 + A(0, 0, -.19), d * .07 + A(0, 0, -.37)]; h.bone('second', p[0], p[1], (.11, .1), (.1, .085), d, cut=.25); h.bone('second', p[1] + A(0, 0, .03), p[2], (.1, .085), (.045, .04), d, cut=.25)
    return a, f, h
def bony():
    """Кости: сустав-шишка, две лучевые, кисть из отдельных фаланг."""
    a = Part('arm'); [blob(a, 'light', (x, 0, .02), (.085, .08, .085), 6) for x in (-.05, .055)]; a.limb([(0, .07, .065), (-.12, .045, .045), (-.27, .045, .045), (-.36, .075, .065)], ['light'], n=6); [blob(a, 'light', (x, 0, -.36), (.065, .07, .06), 6) for x in (-.05, .05)]
    f = Part('fore'); [f.limb([(0, .05, .05, x, 0), (-.1, .033, .033, x * 1.15, 0), (-.27, .033, .033, x * 1.15, 0), (-.37, .05, .05, x, 0)], ['light'], n=5) for x in (-.052, .052)]; f.loft([ring(.1, .0, 7), ring(.13, -.02, 7), ring(.13, -.09, 7, zz=.02), ring(.09, -.08, 7)], ['main'])
    h = Part('hand'); blob(h, 'light', (0, 0, -.04), (.11, .075, .07), 6)
    for i, (x, l) in enumerate(((-.095, .9), (-.032, 1.05), (.035, 1.05), (.1, .9))): b = A(x * 1.3, -.02, -.19 * l); m = A(x * 1.5, -.05, -.3 * l); [h.bone('light', p, q, (w, w), (w * .8, w * .8), (0, -1, 0), cut=.28) for p, q, w in ((A(x * .8, 0, -.07), b, .055), (b + A(0, 0, .0), m, .062), (m, m + A(0, .05, -.09), .055))]
    h.bone('light', (-.09, -.02, -.05), (-.19, -.07, -.13), (.06, .06), (.055, .055), (-1, 0, 0)); h.bone('light', (-.19, -.07, -.13), (-.18, -.11, -.22), (.058, .058), (.04, .04), (-1, 0, 0)); return a, f, h
def wing():
    """Крылатый: мохнатое плечо, вместо кисти веер из пяти перьев."""
    a = Part('arm'); a.limb([(.09, .08, .09), (.02, .13, .13), (-.14, .12, .12), (-.36, .08, .085)], ['main'], n=7, turn=.5); [a.lock('second', [(.06, y, .05), (.2, y * 1.3, -.04), (.16, y * 1.4, -.24)], .085, .035, (1, 0, .2), n=3, w0=.9, peak=.3) for y in (-.07, .07)]
    f = Part('fore'); f.limb([(.05, .08, .085), (-.1, .09, .09), (-.36, .07, .07)], ['main'], n=6, turn=.5); [f.lock('second', [(.04, .05, z), (.16, .1, z - .06), (.13, .12, z - .26)], .075, .03, (1, .3, .2), n=3, w0=.9, peak=.3) for z in (.0, -.12)]
    h = Part('hand'); blob(h, 'main', (0, 0, -.03), (.1, .085, .1), 7)
    for t, l, c in ((-38, .3, 'second'), (-18, .4, 'light'), (2, .46, 'second'), (22, .42, 'light'), (42, .32, 'second')): b = math.radians(t); d = A(math.sin(b), 0, -math.cos(b)); h.lock(c, [d * .04, d * l * .55 + A(0, -.05, 0), d * l + A(0, .03, 0)], .078, .032, (0, -1, 0), n=3, w0=.55, peak=.5, tip='dark', at=.65)
    return a, f, h
def leaf():
    """Росток: стебель с узлами и листьями, кисть-бутон."""
    a = Part('arm'); a.limb([(.07, .055, .055), (0, .085, .085), (-.14, .06, .06, .015, 0), (-.24, .078, .078, .01, 0), (-.38, .058, .058)], ['main'], n=6); a.lock('second', [(.04, 0, -.02), (.2, 0, .12), (.33, 0, .02)], .1, .025, (0, -.3, 1), n=3, w0=.5, peak=.5); a.lock('second', [(-.02, .04, -.2), (.03, .2, -.12), (.04, .27, -.24)], .07, .02, (0, .3, 1), n=3, w0=.5, peak=.5)
    f = Part('fore'); f.limb([(.05, .058, .058), (0, .08, .08), (-.16, .06, .06), (-.38, .07, .07)], ['main'], n=6); f.lock('second', [(.04, 0, -.1), (.2, 0, -.02), (.28, 0, -.15)], .08, .022, (0, -.3, 1), n=3, w0=.5, peak=.5)
    h = Part('hand'); blob(h, 'main', (0, 0, -.08), (.12, .11, .11), 7)
    for i in range(5): t = 2 * math.pi * (i + .25) / 5; d = A(math.cos(t), math.sin(t), 0); h.lock('light' if i % 2 else 'accent', [d * .07 + A(0, 0, -.1), d * .24 + A(0, 0, -.2), d * .13 + A(0, 0, -.38)], .1, .035, d, n=3, w0=.6, peak=.45)
    return a, f, h
ARMS.update(glove=glove, noodle=noodle, robo=robo, bony=bony, wing=wing, leaf=leaf)

SOLE = [(-.12, .17), (.12, .17), (.14, .05), (.125, -.08), (.175, -.22), (.16, -.36), (.07, -.43), (-.08, -.43), (-.155, -.35), (-.155, -.2), (-.115, -.07), (-.13, .06)]
plan = lambda z, k=1.0, S=SOLE: [A(x * k, y * k, z) for x, y in S]
def thin(slot='dark', r=.062):
    l = Part('leg'); l.limb([(.07, r, r), (0, r * 1.15, r * 1.15), (-.32, r, r)], [slot], n=6); s = Part('shin'); s.limb([(.04, r, r), (0, r * 1.12, r * 1.12), (-.32, r, r)], [slot], n=6); return l, s
def sneaker():
    """Кеды: белая толстая подошва, язычок, шнурки, полосатый носок."""
    l, s = thin(); s.loft([ring(.075, -.12), ring(.105, -.13), ring(.105, -.19)], ['light'], cap=(True, False)); s.loft([ring(.105, -.19), ring(.105, -.24)], ['accent'], cap=(False, False)); s.loft([ring(.105, -.24), ring(.11, -.33)], ['light'], cap=(False, True))
    f = Part('foot'); f.loft([plan(-.125, .97), plan(-.105, 1.04), plan(-.045, 1.04), plan(-.03, .96)], ['light']); f.hull('second', [A(x * q, y, z) for q in (-1, 1) for x, y, z in ((.105, .16, -.04), (.1, .14, .1), (.12, .02, -.04), (.09, -.03, .13), (.14, -.2, -.04), (.09, -.19, .055), (.125, -.3, -.04))]); f.hull('light', [A(x * q, y, z) for q in (-1, 1) for x, y, z in ((.15, -.25, -.04), (.11, -.24, .045), (.145, -.35, -.035), (.1, -.33, .03), (.06, -.42, -.035))])
    f.hull('light', [A(x, y, z) for x in (-.05, .05) for y, z in ((-.02, .19), (-.06, .2), (-.2, .07), (-.02, .1))]); [f.hull('dark', [A(x, y + v, z + v * .9) for x in (-.085, .085) for v in (0, .026)] + [A(0, y - .02, z + .02)]) for y, z in ((-.19, .062), (-.14, .095), (-.09, .128))]; f.hull('accent', [A(x, y, z) for x, y, z in ((.12, .1, .06), (.128, -.02, -.02), (.15, .08, -.01), (.142, -.12, -.03), (.13, .04, .07))]); return l, s, f
def robofoot():
    """Машина: поршень в кожухе, коленная чашка, ступня-гусеница с двумя пальцами."""
    l = Part('leg'); blob(l, 'dark', (0, 0, 0), (.115, .115, .115)); l.bone('main', (0, 0, -.04), (0, 0, -.26), (.22, .24), (.18, .19), (0, -1, 0), cut=.22); l.limb([(-.2, .06, .06), (-.33, .06, .06)], ['dark'], n=6)
    s = Part('shin'); blob(s, 'dark', (0, 0, 0), (.09, .09, .09)); s.hull('accent', [A(x, y, z) for x, y, z in ((-.07, -.07, .07), (.07, -.07, .07), (-.09, -.08, -.05), (.09, -.08, -.05), (0, -.15, .01), (0, -.06, -.11))]); s.bone('main', (0, .01, -.05), (0, .01, -.28), (.17, .18), (.25, .27), (0, -1, 0), cut=.22); s.limb([(-.2, .07, .07), (-.33, .07, .07)], ['dark'], n=6)
    f = Part('foot'); f.hull('main', [A(x * q, y, z) for q in (-1, 1) for x, y, z in ((.15, .18, -.125), (.13, .19, -.04), (.17, -.1, -.125), (.15, -.09, .02), (.09, .1, .07), (.09, -.05, .09))]); [f.hull('second', [A(x + u, y, z) for u in (-.075, .075) for y, z in ((-.06, -.125), (-.06, .0), (-.24, .01), (-.4, -.06), (-.42, -.125))]) for x in (-.088, .088)]; [f.hull('dark', [A(q * x, y, z) for x in (.15, .195) for y, z in ((.14, -.12), (.14, -.05), (-.06, -.03), (-.06, -.12))]) for q in (-1, 1)]; return l, s, f
def bird():
    """Птичьи: пышные штаны из перьев, чешуйчатая голень, три пальца вперёд и один назад."""
    l = Part('leg'); l.limb([(.1, .1, .1), (.0, .17, .18), (-.13, .16, .17), (-.24, .08, .085)], ['main'], n=8, zig={3: .03}, turn=.5); [l.lock('second', [(x, y, -.02), (x * 1.7, y * 1.7, -.12), (x * 1.3, y * 1.4, -.3)], .08, .035, (x, y, .2), n=3, w0=.8, peak=.3) for x, y in ((.12, 0), (.03, -.14), (-.1, -.08), (.03, .14))]; l.limb([(-.18, .05, .05), (-.32, .05, .05)], ['accent'], n=6)
    s = Part('shin'); s.limb([(.03, .05, .05), (0, .072, .072), (-.08, .05, .05), (-.3, .052, .052)], ['accent'], n=6); [s.loft([ring(.05, z + .02, 6), ring(.066, z, 6), ring(.052, z - .025, 6)], ['accent']) for z in (-.1, -.17, -.24)]
    f = Part('foot'); blob(f, 'accent', (0, 0, -.04), (.075, .085, .075), 6)
    for t, L in ((-32, .32), (0, .38), (32, .32), (180, .2)): b = math.radians(t); d = A(math.sin(b), -math.cos(b), 0); m, e = d * L * .55 + A(0, 0, -.035), d * L + A(0, 0, -.085); f.bone('accent', d * .02 + A(0, 0, -.04), m, (.08, .08), (.085, .08), (0, 0, 1), cut=.28); f.bone('accent', m - d * .02, e, (.082, .078), (.06, .058), (0, 0, 1), cut=.28); f.lock('dark', [e + A(0, 0, .02) - d * .03, e + d * .07 + A(0, 0, .02), e + d * .11 + A(0, 0, -.038)], .03, .03, (0, 0, 1), n=2, w0=1, peak=.02)
    return l, s, f
def bonefoot():
    l = Part('leg'); [blob(l, 'light', (x, 0, .02), (.08, .08, .08), 6) for x in (-.05, .05)]; l.limb([(0, .07, .07), (-.1, .048, .048), (-.22, .048, .048), (-.3, .075, .07)], ['light'], n=6); [blob(l, 'light', (x, 0, -.3), (.062, .07, .055), 6) for x in (-.048, .048)]
    s = Part('shin'); blob(s, 'light', (0, -.07, .0), (.055, .035, .055), 6); [s.limb([(0, .045, .045, x, 0), (-.08, .032, .032, x, 0), (-.22, .032, .032, x, 0), (-.3, .045, .045, x, 0)], ['light'], n=5) for x in (-.045, .045)]
    f = Part('foot'); blob(f, 'light', (0, .09, -.06), (.09, .1, .07), 6); blob(f, 'light', (0, -.03, -.03), (.11, .1, .08), 7)
    for x, l_ in ((-.105, .27), (-.035, .33), (.035, .33), (.1, .27)): f.bone('light', (x * .7, -.06, -.04), (x * 1.15, -l_ * .75, -.075), (.055, .05), (.058, .055), (0, 0, 1)); f.bone('light', (x * 1.15, -l_ * .74, -.078), (x * 1.3, -l_ * 1.2, -.092), (.062, .062), (.045, .05), (0, 0, 1))
    return l, s, f
def hoof():
    """Копыта: рваная шерсть над тёмным раздвоенным копытом."""
    l = Part('leg'); l.limb([(.1, .1, .1), (.02, .155, .175), (-.14, .13, .145), (-.32, .08, .085)], ['main'], n=7, turn=.5); l.lock('second', [(.08, .02, .0), (.2, .04, -.08), (.14, .04, -.28)], .09, .04, (1, 0, .2), n=3, w0=.8, peak=.3)
    s = Part('shin'); s.limb([(.05, .08, .085), (0, .095, .1), (-.14, .075, .08), (-.3, .09, .095)], ['main'], n=7, turn=.5); [s.lock('light', [(math.cos(t) * .06, math.sin(t) * .06, -.13), (math.cos(t) * .2, math.sin(t) * .2, -.2), (math.cos(t) * .16, math.sin(t) * .17, -.37)], .08, .03, (math.cos(t), math.sin(t), .2), n=3, w0=.8, peak=.35) for t in (0, 1.05, 2.1, 3.14, 4.2, 5.24)]
    f = Part('foot'); f.limb([(.08, .09, .095), (-.02, .11, .12)], ['light'], n=8, turn=.5); [f.hull('dark', [A(q * x, y, z) for x, y, z in ((.012, .1, 0), (.1, .08, 0), (.012, .12, -.125), (.14, .1, -.125), (.012, -.12, .0), (.09, -.1, .0), (.015, -.27, -.125), (.12, -.24, -.125), (.155, -.06, -.125))]) for q in (-1, 1)]; return l, s, f
def slipper():
    """Тапки: пухлые, с ушами и носом, голые щиколотки с отворотом пижамы."""
    l = Part('leg'); l.limb([(.09, .1, .1), (0, .135, .14), (-.32, .12, .125)], ['main'], n=7, turn=.5); s = Part('shin'); s.limb([(.05, .11, .115), (0, .125, .13), (-.16, .13, .135)], ['main'], n=7, turn=.5); s.loft([ring(.11, -.12, 7), ring(.16, -.13, 7), ring(.155, -.2, 7), ring(.1, -.2, 7)], ['light']); s.limb([(-.15, .06, .06), (-.32, .062, .062)], ['light'], n=6)
    f = Part('foot'); f.loft([plan(-.125, 1.0), plan(-.1, 1.08), plan(-.075, 1.0)], ['dark']); blob(f, 'second', (0, -.23, -.02), (.18, .2, .12), 9, pick=lambda c, n: None); f.hull('second', [A(x * q, y, z) for q in (-1, 1) for x, y, z in ((.12, .16, -.09), (.11, .17, -.02), (.14, -.12, -.09), (.13, -.1, .04))]); [f.lock('second', [(q * .07, -.2, .06), (q * .16, -.17, .2), (q * .17, -.06, .26)], .05, .028, (0, -1, .3), n=3, w0=.8, peak=.5, tip='light', at=.6) for q in (-1, 1)]; blob(f, 'accent', (0, -.42, .02), (.045, .04, .035), 6); [blob(f, 'dark', (q * .075, -.375, .06), (.022, .022, .028), 5) for q in (-1, 1)]; return l, s, f
LEGS.update(sneaker=sneaker, robofoot=robofoot, bird=bird, bonefoot=bonefoot, hoof=hoof, slipper=slipper)

# ==== Украшения: нуль — точка крепления (top — макушка, face — лоб над глазами, back — спина, chest — грудь под лицом) ====
def crown():
    p = Part('crown'); q = [(.3, .0), (.31, .1), (.34, .16)]; p.loft([ring(.27, .0, 10), ring(.31, -.01, 10), ring(.33, .07, 10), ring(.29, .08, 10)], ['accent'])
    for i in range(5): t = 2 * math.pi * (i + .75) / 5; d, x = A(math.cos(t), math.sin(t), 0), A(-math.sin(t), math.cos(t), 0); p.hull('accent', [d * r + x * w + A(0, 0, z) for r, w, z in ((.28, -.15, .05), (.32, -.15, .05), (.28, .15, .05), (.32, .15, .05), (.35, 0, .3), (.32, 0, .3))]); blob(p, 'second', d * .34 + A(0, 0, .31), (.04, .04, .04), 5); p.hull('second', [d * .32 + x * a + A(0, 0, .035 + b) for a, b in ((-.045, 0), (.045, 0), (0, .045), (0, -.045))] + [d * .365 + A(0, 0, .035)])
    return p
def band():
    p = Part('band'); p.loft([ring(.49, -.06, 14, .96), ring(.53, -.05, 14, .96), ring(.53, .05, 14, .96), ring(.49, .06, 14, .96), ring(.49, -.06, 14, .96)], ['second'], cap=(False, False)); p.hull('light', [A(x, y, z) for x, z in ((-.16, -.06), (.16, -.06), (-.16, .06), (.16, .06)) for y in (-.5, -.55)]); p.hull('accent', [A(x, -.565, z) for x, z in ((-.05, 0), (.05, 0), (0, -.04), (0, .04))] + [A(0, -.53, 0)]); blob(p, 'second', (0, .53, 0), (.07, .05, .06), 6); [p.lock('second', [(s * .02, .55, 0), (s * .2, .75, .05), (s * .3, .95, -.2 - .1 * (s > 0))], .07, .018, (0, .3, 1), n=4, w0=.7, peak=.7) for s in (-1, 1)]; return p
def horns():
    p = Part('horns')
    for s in (-1, 1): p.lock('light', [(s * .24, 0, -.05), (s * .52, -.02, .12), (s * .42, -.08, .5)], .09, .085, (0, -1, 0), n=6, w0=1, peak=.05, tip='dark', at=.65); [p.loft([[A(s * (.29 + i * .055), -.004 * i, .0 + i * .05) + A(s * .5, 0, -.6) * .105 * math.cos(2 * math.pi * j / 6) * (1 - i * .12) + A(0, 1, 0) * .1 * math.sin(2 * math.pi * j / 6) * (1 - i * .12) + A(s * .035 * k, 0, .03 * k) for j in range(6)] for k in (0, 1)], ['dark']) for i in range(2)]
    return p
def bow():
    p = Part('bow'); blob(p, 'accent', (0, -.06, 0), (.06, .05, .065), 6)
    for s in (-1, 1): p.hull('second', [A(s * x, y, z) for x, y, z in ((.03, -.03, .05), (.03, -.03, -.05), (.03, -.09, .03), (.03, -.09, -.03), (.25, -.0, .15), (.25, -.0, -.13), (.24, -.1, .13), (.24, -.1, -.11), (.29, -.04, 0))]); p.hull('dark', [A(s * x, y, z) for x, y, z in ((.07, -.095, .02), (.07, -.095, -.02), (.18, -.112, .035), (.18, -.112, -.03), (.12, -.06, 0))])
    return p
def cape():
    p = Part('cape'); W = [(-.32, 0, .05, 0), (-.46, .1, -.45, .02), (-.56, .26, -1.0, .0)]; n = 6; rows = []
    for w, y, z, _ in W: rows.append([A(w + (-2 * w) * i / n, y + (.05 if i % 2 else -.02) * (1 + abs(z)), z + (0 if z > -.9 else (.09 if i % 2 else -.05))) for i in range(n + 1)])
    for off, c in ((0, 'second'), (.03, 'dark')):
        R = [[q + A(0, -off, 0) for q in r] for r in rows]
        for a, b in zip(R, R[1:]):
            for i in range(n): p.t += [(c, t if (np.cross(t[1] - t[0], t[2] - t[0])[1] > 0) == (off == 0) else t[[0, 2, 1]]) for t in (np.array((a[i], a[i + 1], b[i])), np.array((a[i + 1], b[i + 1], b[i])))]
    p.hull('second', [A(x, y, z) for x, y, z in ((-.36, -.06, .08), (.36, -.06, .08), (-.4, .06, -.03), (.4, .06, -.03), (-.33, .05, .1), (.33, .05, .1), (-.38, -.05, -.02), (.38, -.05, -.02))]); [blob(p, 'accent', (s * .34, -.06, .03), (.055, .045, .055), 6) for s in (-1, 1)]; return p
def antenna():
    p = Part('antenna'); p.loft([ring(.16, -.03), ring(.17, .03), ring(.11, .07)], ['dark']); p.limb([(.36, .022, .022, .05, 0), (.2, .025, .025, .0, 0), (.04, .035, .035, 0, 0)], ['dark'], n=5); blob(p, 'accent', (.055, 0, .4), (.075, .075, .075), 7); p.loft([ring(.045, .15, 6), ring(.075, .16, 6), ring(.075, .185, 6), ring(.045, .195, 6)], ['second']); return p
def wizard():
    p = Part('wizard'); p.loft([ring(.5, -.03, 12), ring(.6, -.015, 12, zz=.03), ring(.54, .03, 12, zz=.02), ring(.36, .05, 12)], ['second']); p.loft([ring(.36, .03, 8), ring(.3, .2, 8), ring(.2, .42, 8, y=.04), ring(.12, .56, 8, y=.12), [A(.05, .27, .62)]], ['second']); p.loft([ring(.355, .04, 8), ring(.39, .05, 8), ring(.36, .13, 8), ring(.32, .14, 8)], ['dark']); p.hull('accent', [A(x, y, z) for x, z in ((-.07, .03), (.07, .03), (-.07, .15), (.07, .15)) for y in (-.34, -.42)]); S = [(.075 * (1 if i % 2 else .42) * math.sin(math.pi * i / 5), .3 + .075 * (1 if i % 2 else .42) * math.cos(math.pi * i / 5)) for i in range(10)]; p.plate('accent', S, .3, back=-.2, y=0); return p
def halo():
    p = Part('halo'); T = [[A((.32 + .055 * math.cos(b)) * math.cos(a), (.32 + .055 * math.cos(b)) * math.sin(a), .3 + .05 * math.sin(b)) for b in (0, 1.57, 3.14, 4.71)] for a in [2 * math.pi * i / 12 for i in range(13)]]; p.loft(T, ['accent'], cap=(False, False)); return p
def patch():
    p = Part('patch')
    for r in (38, -38): q = Part('q'); q.plate('light', [(-.15, -.045), (-.17, 0), (-.15, .045), (.15, .045), (.17, 0), (.15, -.045)], .03, back=.05, bevel=.01); q.hull('second', [A(x, y, z) for x, z in ((-.045, -.035), (.045, -.035), (-.045, .035), (.045, .035)) for y in (-.02, -.05)]); q.move(r=(0, r, 0)); p.join(q)
    return p
def scarf():
    p = Part('scarf'); p.loft([ring(.44, .07, 12, .9), ring(.56, .05, 12, .9, zz=.02), ring(.58, -.05, 12, .9, zz=.02), ring(.46, -.09, 12, .9), ring(.44, .07, 12, .9)], ['second'], cap=(False, False)); blob(p, 'second', (.2, -.5, -.02), (.11, .08, .11), 7)
    for x, l, c in ((.13, .5, 0), (.29, .4, 1)):
        for i in range(4): z0, z1 = -.05 - l * i / 4, -.05 - l * (i + 1) / 4; p.hull('light' if i % 2 else 'second', [A(x + u * (.075 + .01 * i), y - .5 - .02 * i, z) for u in (-1, 1) for y in (-.045, .0) for z in (z0, z1)])
    return p
DECOR = dict(crown=(crown, 'top'), band=(band, 'top'), horns=(horns, 'top'), bow=(bow, 'chest'), cape=(cape, 'back'), antenna=(antenna, 'top'), wizard=(wizard, 'top'), halo=(halo, 'top'), patch=(patch, 'face'), scarf=(scarf, 'chest'))

if __name__ == '__main__':
    import sys; from sheet import stage, look, T
    bpy.ops.wm.read_factory_settings(use_empty=True); sc, cam = stage(1800, 1000, 12); C = [('#4fa3dc', '#e8833a'), ('#7fc06a', '#8a4fb0'), ('#d8433a', '#ffd35a'), ('#f0b88a', '#3f9b8e')]
    for i, n in enumerate(ARMS):
        c = dict(main=C[i % 4][0], second=C[i % 4][1], light='#f3e6c8', dark='#2b2730', accent='#ffc53d'); a, f, h = ARMS[n](); l0, l = LONG[n]; print(n, sum(p.tris() for p in (a, f, h))); show(a, c, T(i * 1.1, 0, 0)); show(f, c, T(i * 1.1, 0, -l0, (-35, 0, 0))); show(h, c, T(i * 1.1, -l * math.sin(math.radians(35)), -l0 - l * math.cos(math.radians(35)), (-35, 0, 0)))
    for i, n in enumerate(LEGS):
        c = dict(main=C[i % 4][0], second=C[i % 4][1], light='#f3e6c8', dark='#2b2730', accent='#ffc53d'); l, s, f = LEGS[n](); print(n, sum(p.tris() for p in (l, s, f))); l0, l1 = LONG[n]; show(l, c, T(i * 1.1, 0, -1.75)); show(s, c, T(i * 1.1, 0, -1.75 - l0)); show(f, c, T(i * 1.1, 0, -1.75 - l0 - l1))
    for i, n in enumerate(DECOR): p = DECOR[n][0](); print(n, p.tris(), DECOR[n][1]); show(p, dict(main='#4fa3dc', second=C[i % 4][1], light='#f3e6c8', dark='#2b2730', accent='#ffc53d'), T(-.2 + i * .9, 0, -3.6 + .35 * (n in ('cape', 'scarf')), k=.7))
    look(cam, (3.85, 0, -1.85), 25, 10, 9.4); sc.render.filepath = sys.argv[1]; bpy.ops.render.render(write_still=True)
