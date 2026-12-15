"""The original alley peacock. Dimensions in metres, from d5eaf03a35:_peacock."""
from smithy import A, X, Y, Z, unit, cos, sin, pi, spline, rail, ring, jewel, drift, np
from studio import bank, rot

IRON = 'PeahenIron'
PAINT = 'PeahenPaint'
COPPER = 'PeahenCopper'
GOLD = 'PeahenGold'


def wire(m, path, radii, count, k, flat=1.):
    """Match Wire.sweep's Catmull-Rom centre and linear taper at every knot."""
    line = spline(path, k)
    widths = np.interp(np.arange(len(line)) / k, np.arange(len(path)), radii)
    return rail(m, line, widths*flat, count, axis=Z, depth=widths)


def drawn_bar(m, p, q, first, last):
    """Round the cut ends of a drawn circular rod inside its original envelope."""
    tangent = unit(q - p)
    r = min(.0018, last*.34)
    f = min(.0018, first*.34)
    rail(m, [p, p+tangent*f*.31, p+tangent*f, q-tangent*r, q-tangent*r*.31, q],
         [first-f, first-f*.29, first, last, last-r*.29, last-r], 14, axis=Z)


def trunk():
    rows = wire(IRON, [(.26,.41,.13), (-.08,.44,0), (-.22,.55,0),
                       (-.241,.74,-.06), (-.33,.91,-.06), (-.29,1.,-.033)],
                [.032,.121,.113,.046,.039,.037], 40, 14)
    # The snow sits on the upper contour of the actual forged shoulder.
    back = rows[4:21]
    crest = back[np.arange(len(back)), np.argmax(back[:,:,1],axis=1)]
    drift(crest-Y*.0018,.032,.011,4)
    head = A([-.285,1.016,-.025])
    jewel(PAINT, head, X*.063, Y*.048, Z*.045, 36, 20)
    jewel(GOLD, A([-.292,1.029,.017]), X*.009, Y*.009, Z*.009, 18, 12)
    arc = np.linspace(-.97,.64,13)
    drift([head + X*.063*sin(t) + Y*.0473*cos(t) for t in arc],.017,.0055,3)

    # Six separate tapered shafts share the same socket in the cap.
    drawn_bar(COPPER, A([-.32,1.012,-.018]), A([-.427,.988,-.012]), .029, .001)
    for i in range(6):
        drawn_bar(COPPER, A([-.274,1.059,-.02]),
                  A([-.257+i*.016,1.158+i*.005,-.036+i*.012]), .002, .007)
    for s in (-1,1):
        foot = A([-.085,.024,.064*s])
        # Continue the original leg below the toe weld into the new snow bed.
        drawn_bar(IRON, foot-Y*.035, foot+Y*.366, .016, .016)
        for i in range(3):
            drawn_bar(IRON, foot, foot+A([-.14,-.014,(i-1)*.067]), .011, .003)
        for j in range(9):
            q = A([-.158,.469-.007*j,s*.085])
            wire(COPPER, [q,q+A([.115,.079,s*.064]),q+A([.379,.009*j,s*.097])],
                 [.006,.014,.002], 14, 9, .4)


def train():
    # Keep all fifteen individual scrolls, including the curled return within
    # each bronze eye. The low arc is a defining part of the old silhouette.
    q = A([.149,.419,.03])
    for i in range(15):
        a = i/14.
        e = A([1.29+.17*cos(a*pi),.236+a*.67,(a-.46)*.61])
        link = A([.715,.132+.31*a,(a-.5)*.51])
        rows = wire(IRON, [q,link,e, e+A([.129,.13,.02]), e+A([.137,.24,0]),
                           e+A([.048,.22,0]), e+A([.084,.169,0])],
                    [.014,.009,.007,.007,.005,.004,.009], 12, 12)
        ring(COPPER, e+A([.085,.18,0]), X*.068, Y*.073, .004, 40, 10)
        # Fine, interrupted wind deposits on the outward-facing scrolls.
        if i%3 != 1:
            upper = rows[46:58]
            top = upper[np.arange(len(upper)),np.argmax(upper[:,:,1],axis=1)]
            drift(top-Y*.0017,.0053,.0045,i+.47)


def form():
    trunk()
    train()
    # Pivot the complete sculpture about its original site to clear the
    # roots of the elm at (3.563, -5.892). No change of scale or train length.
    turn = rot(Y,-.70)
    for vertices, _, _ in bank.values():
        vertices[:] = list(A(vertices) @ turn.T)
