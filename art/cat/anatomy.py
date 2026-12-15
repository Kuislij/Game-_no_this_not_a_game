"""Section drawings for Ginger II. Local coordinates in mm, nose along -Z."""

import numpy as np
from scipy.interpolate import PchipInterpolator


def section(axis, a, b, rings):
    # Cubic interpolation through successive measured silhouette sections.
    # Interpolating area rather than diameter rounds the nose and rump caps.
    knots = np.array(rings, dtype=float)
    positions = knots[:, 0]
    knots[:, 3:5] **= 2.
    local = np.clip(axis, positions[0], positions[-1])
    ca, cb, ra, rb = np.moveaxis(PchipInterpolator(positions, knots[:, 1:])(local), -1, 0)
    radius = np.sqrt(np.minimum(ra, rb))
    shell = (np.sqrt((a-ca)**2/ra + (b-cb)**2/rb)-1.)*radius
    return np.maximum(shell, np.maximum(positions[0]-axis, axis-positions[-1]))


def torso(x, y, z):
    # Longitudinal stations, withers over the shoulder and a second high
    # point at the sacrum. The lower contour draws up behind the last rib.
    return section(z, x, y, [
        (-208, 0, 238, 2, 3), (-203, 0, 236, 19, 25),
        (-191, 0, 231, 30, 44), (-172, 0, 223, 39, 61),
        (-149, 0, 222, 42, 70), (-117, 0, 224, 46, 77),
        (-83, 0, 221, 53, 78), (-52, 0, 219, 57, 78),
        (-20, 0, 222, 56, 75), (17, 0, 229, 51, 70),
        (55, 0, 236, 46, 65), (84, 0, 240, 44, 64),
        (114, 0, 243, 47, 64), (145, 0, 245, 50, 64),
        (167, 0, 242, 48, 62), (190, 0, 246, 36, 44),
        (202, 0, 251, 19, 26), (207, 0, 258, 2, 3)
    ])


def neck(x, y, z):
    # Diagonal sections from the sternum to the occiput.
    h = .60*(y-265)-.80*(z+174)
    v = .80*(y-265)+.60*(z+174)
    return section(h, x, v, [
        (-79, 0, 0, 4, 12), (-49, 0, 0, 38, 51), (-14, 0, -3, 46, 56),
        (16, 0, 1, 46, 55), (41, 0, -2, 45, 51), (68, 0, -4, 45, 46),
        (93, 0, -4, 38, 39), (110, 0, -6, 3, 5)
    ])


def skull(x, y, z):
    # The chin, projecting muzzle, arches over the cheekbones, temples
    # and flat skull roof are separate rings in this transverse drawing.
    return section(y, x, z, [
        (246, 0, -302, 2, 3), (251, 0, -299, 18, 19),
        (256, 0, -275, 28, 43), (262, 0, -264, 37, 55),
        (267, 0, -261, 43, 58), (275, 0, -260, 49, 61),
        (284, 0, -257, 54, 64), (291, 0, -254, 55, 62),
        (300, 0, -253, 56, 60), (309, 0, -253, 56, 58),
        (318, 0, -251, 54, 56), (328, 0, -249, 49, 48),
        (338, 0, -248, 36, 36), (344, 0, -246, 20, 19),
        (346, 0, -245, 2, 3)
    ])


def leg(front, x, y, z):
    # y, center x, center z, half-width, depth. Follow each muscle group
    # over the carpal pad or hock instead of extruding straight cylinders.
    if front:
        rings = [
            (12, 34, -156, 6, 7), (22, 34, -156, 14, 16),
            (33, 35, -154, 13.6, 14.8), (48, 36, -154, 13.7, 15.1),
            (57, 36, -151, 14.1, 16.3), (67, 37, -148, 13.2, 15.9),
            (88, 39, -140, 14, 17.5), (114, 40, -129, 15, 20),
            (135, 42, -119, 18, 24), (148, 41, -117, 18.5, 25),
            (165, 40, -128, 20.5, 28), (190, 39, -141, 22, 34),
            (218, 38, -146, 25, 40), (239, 37, -142, 25, 39),
            (257, 36, -131, 22, 35), (278, 32, -123, 19, 30),
            (294, 28, -105, 13, 25), (301, 24, -98, 3, 5)
        ]
    else:
        rings = [
            (11, 40, 139, 5, 5), (21, 40, 143, 13, 16),
            (34, 41, 149, 12, 14), (51, 42, 156, 12.5, 13.8),
            (67, 43, 162, 14.4, 15.4), (77, 43, 163, 15.1, 18.5),
            (86, 43, 159, 14.7, 22), (106, 44, 140, 16.8, 29),
            (127, 44, 122, 20, 38), (150, 43, 109, 24, 42),
            (166, 42, 107, 28, 46), (186, 40, 119, 30, 51),
            (211, 38, 134, 31.7, 54), (233, 37, 141, 32, 54),
            (260, 34, 144, 30, 51), (283, 30, 147, 23, 39),
            (298, 26, 144, 16, 26), (307, 23, 144, 3, 4)
        ]
    return section(y, x, z, rings)
