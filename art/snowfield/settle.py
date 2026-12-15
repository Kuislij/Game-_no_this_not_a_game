"""Rebuild the winter park's field and cat contact data with numpy, scipy and Pillow.

No meshes, collision data or outside assets are changed. All distances in the park
use metres. The print SDF (a single physical impression) uses millimetres.
"""
from pathlib import Path
import re

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[2]
WINTER = ROOT / "memory/winter"
TARGET = WINTER / "snowfield"
SCANS = ROOT / "memory/opera/thaw"
STEP = .05


def sat(v):
    return np.clip(v, 0., 1.)


def soft(v, lo, hi):
    u = sat((v-lo)/(hi-lo))
    return u*u*(3.-2.*u)


def image(name, *channels):
    data = np.uint8(np.rint(sat(np.stack(channels, axis=-1))*255.))
    Image.fromarray(data).save(TARGET / name, optimize=True)
    return data


def survey(name):
    script = WINTER / "grove/orchard.gd"
    block = re.search(r"const\s+"+name.upper()+r"\s*:?=\s*\[(.*?)\]", script.read_text(encoding="utf-8"), re.S)
    values = re.findall(r"Vector4\(([^)]+)\)", block.group(1))
    return [tuple(map(float, s.split(","))) for s in values]


def snow():
    rng = np.random.default_rng(21654)
    a = np.linspace(-7.2, 7.2, 289, dtype="f")
    b = np.linspace(-46.4, 11.2, 1153, dtype="f")
    x, z = np.meshgrid(a, b)
    radius = np.abs(x)

    def field(dx, dz):
        grid = rng.normal(size=(int(58/dz)+5, int(15/dx)+5)).astype("f")
        return ndi.map_coordinates(grid, [(z+46.4)/dz+2, (x+7.2)/dx+2], order=3, mode="mirror")

    def height(name, sx, sz):
        # Cleaned packed Poly Haven Snow 01/02 from the existing scan library.
        pixels = np.asarray(Image.open(SCANS / (name+"_crh.jpg")), dtype="f")[:, :, 2] / 255.
        size = len(pixels)
        pixels = ndi.gaussian_filter(pixels, sigma=STEP*sx*size*.34, mode="wrap")
        return ndi.map_coordinates(pixels, [(z*sz % 1.)*size-.5, (x*sx % 1.)*size-.5], order=1, mode="grid-wrap")

    # A gust acts on the whole section. Small eddies pull a windrow in
    # towards the paving here and push it up the kerb on the other side.
    large = field(1.13, 1.78)
    ripple = field(.268, .43)
    chips = field(.076, .109)
    wind = field(.151, .91)
    powder = height("loose", .79, .79) - .56
    tread = height("press", .594, .594) - .43
    exposure = .128*large + .091*ripple + .039*chips + .21*powder
    edge = .073*large + .067*ripple + .023*chips
    drift = np.maximum(.44, 1.+.139*ripple+.083*chips+.43*powder)

    # Repeated passes, with a lightly dusted strip in between. Keep a
    # sheltered area near the photographer and a wider approach at the cup.
    lane = x - .139*np.sin(.363*z+.29) + .063*large
    outer = np.abs(lane) + edge
    worn = 1.-soft(outer, .99, 1.96)
    soles = np.exp(-((abs(lane+.062*ripple)-.62)/.37)**2)
    wear = worn*(.564 + .28*soles + .141*wind + .124*ripple + .074*chips - .064*large)
    wear *= 1.-.56*np.exp(-(x/.635)**2-((z-.13)/.84)**2)
    weather = .5 + exposure
    bank = np.zeros_like(wear)
    shade = np.zeros_like(wear)

    def patch(cx, cz, rx, rz, *, depth=0., contact=0., pressure=0., dust=0., lean=0.):
        # Clip each elliptical kernel to its own neighbourhood.
        aa, ab = np.searchsorted(a, [cx-3*rx-3*abs(lean*rz), cx+3*rx+3*abs(lean*rz)])
        ba, bb = np.searchsorted(b, [cz-3*rz, cz+3*rz])
        if aa == ab or ba == bb:
            return
        clip = np.s_[ba:bb, aa:ab]
        dz = z[clip] - cz
        value = np.exp(-((x[clip]-cx-lean*dz)/rx)**2 - (dz/rz)**2)
        bank[clip] += depth*value
        shade[clip] += contact*value
        wear[clip] += pressure*value
        weather[clip] += dust*value

    # Almost-buried granite and the scalloped lower lip of disturbed snow.
    curb = radius - 2.405
    crown = 1.-soft(np.abs(curb), .04, .108)
    shoulder = np.exp(-((curb-.13+edge*.52)/(.211+.029*wind.clip(-1,1)))**2)
    bank += .0064*crown + .018*shoulder*sat(.57+.36*large+.27*wind)
    bank += .006*soft(radius+edge, 2.71, 3.5)*sat(.49+.33*large+.25*ripple+.09*chips)
    shade += .13*np.exp(-((curb+.105)/.053)**2)
    weather -= .067*crown
    # Bench bays keep old scuffs and a shallow fan of loose snow behind the
    # feet. The right and left sides use independent prevailing wind.
    for side in (-1, 1):
        for y in (-1, -9, -16, -25, -33, -40):
            patch(side*2.94, y, .43, .967, contact=.27)
            patch(side*2.13, y, .6, .79, pressure=.36, dust=.13, lean=side*.16)
            patch(side*3.24, y+.22, .185, .941, depth=.028, contact=.14)
            for u in (-1, 1):
                for v in (-1, 1):
                    patch(2.94*side+.254*u, y+.79*v, .103, .093, depth=.016, contact=.66)
                patch(3.094*side, y+1.01*u, .304, .253, depth=rng.uniform(.016,.039), lean=.19)
        for y in (3, -4, -12, -20, -28, -36, -42):
            patch(side*2.42, y, .196, .206, depth=.021, contact=.875, dust=.36)
            patch(side*2.516, y+.064, .328, .28, contact=.14)
            patch(side*2.625, y+.103, .21, .301, depth=rng.uniform(.018,.049), lean=.18)
        for y in (-6, -14, -23, -31, -39):
            patch(side*1.95, y, .166, .173, depth=.014, contact=.844)
            patch(side*1.996, y, .287, .32, contact=.19, dust=.19)
            patch(side*2.052, y+.06, .117, .167, depth=.017)
        # Intermittent ridges of shovelled powder. The walkable centre
        # and approaches outside the benches stay at ground level.
        for y in (3.15, -.41, -3.48, -5.72, -10.14, -13.27, -18.9, -21.7, -25.28, -29., -32.93, -36., -39.4):
            y += rng.uniform(-.635,.635)
            at = rng.uniform(2.52,2.77)*side
            patch(at, y, rng.uniform(.151,.234), rng.uniform(.341,.891),
                  depth=rng.uniform(.017,.048), dust=.14, lean=rng.uniform(-.25,.25))

    for cx, cz in ((2.84,-6.84), (-3.02,-12.97)):
        patch(cx, cz, .31, .283, contact=.37)
        patch(cx, cz, .158, .142, depth=.011, contact=.341)
    # The figure has separate shoes and a tripod. Leave the start and
    # photograph sites clear when the cat becomes a living character.
    for cx, cz in ((-1.493,-17.858), (-1.176,-18.165)):
        patch(cx, cz, .153, .152, contact=.831, depth=.005)
        patch(cx, cz, .256, .239, contact=.174)
    patch(-2.12, -18., .218, .227, contact=.279, depth=.005)
    patch(-1.6, -17.395, .653, .49, pressure=.414)
    patch(1.7, -35., .31, .315, contact=.854, depth=.017)
    patch(1.7, -35., .46, .456, contact=.339)
    patch(1.7, -34.403, .653, .49, pressure=.414)
    patch(1.957, -35.094, .196, .159, depth=.017)

    # Windward crescents expose the buttress roots. Accumulations stay
    # close to the stems and taper to the same floor as the path.
    for cx, cz, yaw, size in survey("trees"):
        r = min(1.25, size)
        patch(cx, cz, .43*r, .45*r, contact=.256, depth=.013)
        patch(cx, cz, .217*r, .218*r, contact=.854, depth=.027)
        patch(cx+.1, cz+.055, .185*r, .207*r, depth=.037)
        patch(cx+.162*r, cz+.17*r, .234*r, .178*r, depth=.018, lean=.33)
    for cx, cz, yaw, size in survey("shrubs"):
        patch(cx, cz, .244*size, .264*size, contact=.271, depth=.039)
        patch(cx+.10, cz+.007, .184*size, .168*size, contact=.166, depth=.016)
    for cx, cz, yaw, size in survey("sprigs"):
        patch(cx, cz, .106*size, .123*size, contact=.221)
    rail = radius - 5.82
    bank += .061*np.exp(-((rail-.067+.48*edge)/.2)**2)
    bank += soft(rail+edge*.26, -.085, .284)*(.103+.025*large+.012*ripple)
    shade += (.131+.48*np.exp(-(np.sin(z*np.pi)/.219)**2))*np.exp(-(rail/.122)**2)
    bank += .073*soft(np.abs(z+17.5)+.093*large, 24.62, 25.76)

    # Visible scan relief stays within the 1.4 mm contact projection on
    # the main route. Pressed areas are slightly lower than fresh powder.
    detail = .00043*wind+.00032*chips+.0058*tread*sat(wear)+.0045*powder*(1.-sat(wear))
    h = .00116*np.tanh(detail/.00098)-.00012
    h += bank*drift
    h += (.0013+.0011*chips)*np.exp(-((outer-1.66)/.191)**2)
    h = ndi.gaussian_filter(h, .517)
    # Keep authored approaches and both interaction poses level. Off the
    # walk, shelter under fixed objects permits a deeper bank. The open
    # gaps between them stay shallow so the cat can still cross freely.
    open_snow = .012 + .095*soft(shade, .10, .7)
    outside = np.maximum(soft(radius,5.57,5.95), soft(np.abs(z+17.5),24.38,24.76))
    open_snow += .213*outside
    along = np.maximum(soft(radius,1.68,2.025),soft(shade,.21,.6))
    at_violin = soft(np.hypot((x+1.827)/.274, (z+17.29)/.302),1.,1.45)
    at_cup = soft(np.hypot((x-1.653)/.294, (z+34.415)/.303),1.,1.33)
    cap = .00125 + open_snow*along*at_violin*at_cup*soft(radius,1.3,1.58)
    h = np.maximum(h, -.00131)
    h = np.minimum(h, .00121) + (cap-.00121)*np.tanh(np.maximum(h-.00121,0.)/(cap-.00121))
    h = np.minimum(h,.213)
    shade += 2.7*np.maximum(0., ndi.gaussian_filter(h, 3.2)-h)
    fade = soft(7.2-radius,.134,.734)*soft(28.8-np.abs(z+17.6),.112,.87)
    h = h*fade+.089*(1.-fade)
    data = image("bed.png", np.sqrt(900.+h/.000004)/255., wear*fade, shade*fade, (.5+(weather-.5)*fade).clip(.036,.972))
    decoded = (data[:,:,0].astype("f")**2-900.)*.000004
    route = (radius<1.253) & (z>-41.99) & (z<6.99)
    route |= (at_violin==0.) | (at_cup==0.)
    route |= (np.abs(x-(.7+.127*(z-.27)))<.17) & (z>-17.) & (z<.57)
    route |= (np.abs(x-(-.83-.144*(z+17.47)))<.17) & (z>-34.) & (z<-17.24)
    print("walk and poses, mm",np.percentile(decoded[route]*1000,[0,1,50,99,100]), "high point",decoded.max())
    assert np.abs(decoded[route]).max() < .00141
    assert all(np.ptp(x) == 0. for x in (decoded[0], decoded[-1], decoded[:,0], decoded[:,-1]))


def paws():
    # One right hind paw in plan. +Z points towards the heel.
    size = 192
    u = (np.arange(size)+.5)/size-.5
    x, z = np.meshgrid(73*u, 77*u)
    rng = np.random.default_rng(605)
    def noise(radius):
        a = ndi.gaussian_filter(rng.normal(size=x.shape), radius)
        return a/np.std(a)
    medium = noise(3.19)
    flecks = noise(.94)

    def pad(cx, cz, rx, rz, angle=0.):
        s, c = np.sin(angle), np.cos(angle)
        left = (x-cx)*c + (z-cz)*s
        up = -(x-cx)*s+(z-cz)*c
        return (np.hypot(left/rx, up/rz)-1.)*min(rx, rz)

    # The upper two metatarsal lobes sit slightly off centre.
    # Three lobes share the back edge, with broad valleys between them.
    heel = np.minimum.reduce([
        pad(-4.4, 8.7, 6.1, 8.2, .37), pad(3.79, 9.18, 6.41, 8.02, -.36),
        pad(-9.8, 14.54, 6.43, 6.08, .11), pad(0., 16., 6.38, 6.47),
        pad(9.92, 14.93, 5.98, 6.21, -.29), pad(0., 12., 13.42, 6.8)])
    toes = np.minimum.reduce([
        pad(-18., -6.5, 4.77, 6.24, .452), pad(-6.48, -15.75, 5.12, 6.89, .148),
        pad(5.72, -14.66, 5.22, 6.79, -.111), pad(17.69, -5.56, 4.54, 6.09, -.498)])
    d = ndi.gaussian_filter(np.minimum(heel, toes), 1.43) + .37*medium+.161*flecks
    pattern = 1.-soft(d, -2.35, 1.81)
    rim = np.exp(-((d-2.04)/1.84)**2)*sat(.48+.227*medium+.153*flecks)
    body = 1.-soft(np.hypot(x, z*.981)+.57*medium, 15., 29.)
    edge = np.exp(-((np.hypot(x,z*.97)-26.4-.71*medium)/2.35)**2)
    scuff = edge*sat(.18+.19*medium+.13*flecks)
    depth = .68*body+2.42*pattern + .43*soft(-d, 1., 5.)-.81*rim-1.11*scuff
    dz, dx = np.gradient(ndi.gaussian_filter(depth, .93), 77./size, 73./size)
    shade = .225+.46*pattern+.091*body + .14*np.exp(-((d+1.44)/1.99)**2)-.29*rim-.28*scuff
    mask = .232*body + .79*pattern + .8*rim + .83*scuff
    image("pads.png", .5+.5*dx, .5+.5*dz, shade, mask)


if __name__ == "__main__":
    snow()
    paws()
