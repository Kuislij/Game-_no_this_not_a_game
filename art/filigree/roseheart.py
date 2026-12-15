"""Winter park screen. Keep the two scrolls and five ribs per side from
alley.gd::_screen (d5eaf03a35). Only the hot-worked cross-sections change.
The rose batch had already been submitted when that screen was constructed,
so the original game shows the bare openwork, without a floral garland.
"""
from smithy import A, Y, Z, spline, unit, surface, drift, np, pi


def stock(material, path, radius, depth, corner, roll):
    """Round the four arrises, keeping broad faces and a bevel on each cut end."""
    forward = unit(np.gradient(path, axis=0))
    side = np.cross(forward, Z)
    c, s = np.cos(roll)[:, None], np.sin(roll)[:, None]
    wide = side*c - Z*s
    deep = Z*c + side*s

    # Rounded rectangular stock in the plane normal to the centre line.
    arc = np.linspace(0., pi/2, 4)
    quadrant = 1.-corner+corner*A([np.cos(arc), np.sin(arc)]).T
    opposite = quadrant[:, ::-1]*(-1, 1)
    outline = np.concatenate((quadrant, opposite, -quadrant, -opposite))
    offset = (deep[:, None, :]*outline[None, :, 0, None]*depth[:, None, None] +
              wide[:, None, :]*outline[None, :, 1, None]*radius[:, None, None])
    rings = path[:, None, :] + offset
    for tip, sign in [(0, 1), (-1, -1)]:
        rings[tip] += sign*forward[tip]*radius[tip]*.15
    surface(material, [path[0]+.83*offset[0], *rings, path[-1]+.83*offset[-1]], cap=True)


def curves(sign):
    def curve(*xy):
        p = [(sign*x, y, 0.) for x, y in xy]
        # Same Catmull-Rom interpolation as forge.gd, twice the sample count.
        return spline(p, 10)

    stalk = curve((.31, 0.), (.19, .16), (.074, .56), (.18, 1.19),
                  (.52, 1.4), (.58, 1.61), (.37, 1.73), (.19, 1.63),
                  (.14, 1.48), (.19, 1.41), (.266, 1.5))
    brace = curve((.28, .04), (.56, .29), (.62, .73), (.41, .935),
                  (.27, .9), (.23, .755), (.33, .729), (.345, .812))
    for line, width, soften in [(stalk, .019, .31), (brace, .014, .41)]:
        t = np.linspace(0., 1., len(line))
        radius = width*(1. + .022*np.sin(29.*t) - .16*t**8)
        depth = width*(1.08 + .018*np.sin(31.*t) - .13*t**7)
        roll = sign*(.14*np.sin(11.*t) + .08*np.sin(21.*t))
        stock("Graphite", line, radius, depth, soften, roll)

    # Cap only the upward-facing shoulders, leaving the scrolls open.
    drift(stalk[55:64]+Y*.017, .021, .014, 8.+sign)
    drift(brace[27:36]+Y*.012, .016, .011, 4.+sign)

    for i in range(5):
        scale = 1.+i*.086
        rib = curve((0., .54), (.26, .93), (.24+.089*i, 1.325),
                    (.685*scale, 1.77), (.45*scale, 1.82+i*.05), (0., 1.64))
        t = np.linspace(0., 1., len(rib))
        # Stagger the forged flats in depth where the five roots coincide.
        # All original points stay in the same XY plane.
        radius = .009*(1. + .019*np.sin(32.*t+i))
        depth = .012+(i-2)*.0015*(.55+.45*np.cos(2.*pi*t))
        roll = sign*.095*np.sin(12.*t+i)
        stock("Graphite" if i in (0, 4) else "Blue", rib, radius, depth, .48, roll)
        if i == 4:
            drift(rib[34:44]+Y*.008, .016, .015, 12.+sign)


def form():
    for sign in (-1, 1):
        curves(sign)
