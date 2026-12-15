"""Blender action for the five parts. Authored in stage space, +Z to house.
Loaded by solo.py after fitting the mesh. All track times are in seconds.
Turn angles stay unwrapped through spotting. No time-based noise on joints.
"""
import math
import numpy as np


def keys(t, *rows):
    """Shape-preserving cubic through rehearsal marks, in physical time."""
    track = np.asarray(rows, dtype=float)
    x, y = track[:, 0], track[:, 1:]
    if t <= x[0]:
        return y[0]
    if t >= x[-1]:
        return y[-1]
    i = np.searchsorted(x, t, side='right') - 1
    slopes = np.diff(y, axis=0) / np.diff(x)[:, None]

    def tangent(n):
        if not 0 < n < len(y)-1:
            return 0.
        a, b = slopes[n-1:n+1]
        return 2*a*b / np.where(a*b > 0, a+b, np.inf)

    d = x[i+1]-x[i]
    r = (t-x[i])/d
    return (y[i] + (y[i+1]-y[i])*r*r*(3.-2*r)
            + d*r*(1-r)*((1-r)*tangent(i)-r*tangent(i+1)))


def unit(v):
    return np.asarray(v) / max(np.linalg.norm(v), 1.e-9)


def fan(a, b, w):
    return unit((1.-w)*np.asarray(a) + w*np.asarray(b))


def orient(a, b, pole_a, pole_b):
    def axes(u, pole):
        y = unit(u)
        x = unit(np.cross(y, pole))
        return np.stack((x,y,np.cross(x,y)),axis=1)
    return axes(b, pole_b) @ axes(a, pole_a).T


def support(side, axis, pole, bend, roll):
    """Two-bone IK. Pole keeps the knee tracking the turned-out shoe.
    Shorten the requested hip-to-ankle reach for plié, solving the angles
    using measured femur and tibia lengths, without stretching either."""
    a,b,c = [J[name+side] for name in ('upperleg01','lowerleg01','foot')]
    u,v = np.linalg.norm(b-a),np.linalg.norm(c-b)
    radius = math.sqrt(u*u+v*v+2*u*v*math.cos(bend))
    stride = unit(axis)
    lateral = unit(pole-np.dot(pole,stride)*stride)
    along = (radius*radius + u*u - v*v)/(2*radius)
    knee = stride*along+lateral*math.sqrt(max(0., u*u-along*along))
    shin = stride*radius-knee
    return unit(knee),unit(shin),unit([roll*pole[0],-1.,roll*pole[2]]),pole


def leg(ds, side, base_rot, thigh, calf, toes, pole):
    a,b,c = [name+side for name in ('upperleg01','lowerleg01','foot')]
    # Use one knee plane for thigh and calf to avoid twisting the patella
    # when lifting the working leg from retiré to développé.
    axis = unit(np.cross(thigh,pole))
    front = unit(np.cross(axis,calf))
    # Sign must be continuous even when the calf passes the knee pole.
    ds[a] = base_rot @ orient(J[b]-J[a],thigh,[0,0,1],pole)
    ds[b] = base_rot @ orient(J[c]-J[b],calf,[0,0,1],front)
    ds[c] = base_rot @ orient(TIP,toes,[0,0,1],front)


def reach(arm, side):
    # Elevation and azimuth of the upper arm, forearm and palm,
    # measured from second position, in torso coordinates.
    angles = np.radians(arm)
    def ray(elevation, forward):
        return np.array([side*math.cos(elevation)*math.cos(forward),
                         math.sin(elevation),
                         math.cos(elevation)*math.sin(forward)])
    return tuple(ray(*angles[i:i+2]) for i in range(0,6,2))


def port_de_bras(ds, side, chest, arm, breathing):
    s = 1 if side=='.L' else -1
    u, v, hand = reach(arm,s)
    shoulder, upper, fore, wrist, middle = [n+side for n in
        ('clavicle','upperarm01','lowerarm01','wrist','finger3-1')]
    # The clavicle follows the reach without shrugging. Keep the elbow
    # out and the palm oblique, distributing pronation over the forearm.
    ds[shoulder] = chest @ Z(s*(.19*max(0.,u[1])-.045+.018*breathing)) @ Y(-s*.10*u[2])
    da, db = J[fore]-J[upper], J[wrist]-J[fore]
    curl = unit([-.47*s,.54,.88])
    rotation = orient(da,u,db,curl)
    lower = align(rotation @ db,v) @ rotation
    ds[upper] = chest @ rotation
    ds[fore] = chest @ lower
    # Carry the thumb away from the little finger, never aim it straight
    # along the radius. Bend all three phalanges about the palm's width.
    D = unit(J[middle]-J[wrist])
    W = unit(J['finger2-1'+side]-J['finger5-1'+side])
    across = unit(np.cross(hand,[-s*.16,-1.,-.14]))*s
    # For a hand reaching to the side the index finger is upstage.
    across = -across
    # Carry forearm roll through the two radius segments and only a
    # small remainder through the carpus. The thumb leads the arm overhead.
    follow = align(lower @ D,hand) @ lower
    normal = unit(follow@W-np.dot(follow@W,hand)*hand)
    pronation = math.atan2(np.dot(np.cross(normal,across),hand),np.dot(normal,across))
    pronation = 1.32*math.tanh(pronation/1.32)
    def twist_axis(axis, angle):
        x,y,z = axis
        skew = np.asarray([[0,-z,y],[z,0,-x],[-y,x,0]])
        return np.eye(3)+math.sin(angle)*skew+(1.-math.cos(angle))*(skew@skew)
    ds[fore] = chest @ twist_axis(v,pronation*.24) @ lower
    ds['lowerarm02'+side] = chest @ twist_axis(v,pronation*.74) @ lower
    palm = twist_axis(hand,pronation) @ follow
    ds[wrist] = chest @ palm
    nrm = s*unit(np.cross(D,W))
    for n in range(1,6):
        spread = [.0,.052,.0,-.045,-.107][n-1]
        curl = [.09,.045,.211,.198,.136][n-1] + .02*breathing
        for p in (1,2,3):
            bone = 'finger%d-%d%s'%(n,p,side)
            old = T[bone]-J[bone]
            if n==1:
                bend = unit(.32*unit(old)+.79*D+(.21-.06*p)*W+.054*nrm)
            else:
                bend = unit(D + W*spread + nrm*(curl*(.26+.54*p)-.083))
            ds[bone] = ds[wrist] @ orient(old,bend,W,W)


def torso(ds, yaw, twist, tilt, arch, spot, chin, incline):
    # Pelvis starts the turn, ribs lead the opening, chin resolves last.
    base = Y(yaw)
    ds['root'] = base
    for name,p in [('spine05',.10),('spine04',.28),('spine03',.54),
                   ('spine02',.83),('spine01',1.)]:
        ds[name] = Y(yaw+twist*p) @ Z(tilt*p) @ X(arch*p)
    for name,p in [('neck01',.24),('neck02',.50),('neck03',.76),('head',1.)]:
        ds[name] = Y(yaw+twist+spot*p) @ Z(tilt+(incline-tilt)*p) @ X(arch+(chin-arch)*p)
    return base, ds['spine01']


# Poses for second, first, fifth, allongé and preparatory arm positions.
SECOND = (-4,11,-11,25,-20,34)
ROUND = (-28,42, 3,126, 4,155)
CROWN = (57,16,57,145,27,161)
LOW = (-51,32,-35,115,-26,138)
OPEN = (27,7,17,18,4,30)
TRAIL = (-20,-22,-28,3,-42,15)


def principal(t):
    ds={}
    # Facing, épaulement, lateral tilt, forward bend, spotting offset,
    # chin and incline. Keep the house in view, then whip the head around.
    marks=keys(t,
        (0., -.29, .15,.07,-.04,.56,-.075,.07),
        (.31,-.42,-.19,.07,.08,.46,.035,-.08),
        (.62,.56,-.21,.04,.01,-.33,-.03,.01),
        (.83,1.66,-.13,.01,-.03,-1.13,-.04,.04),
        (1.01,2.83,-.04,0.,-.03,-.48,-.04,.02),
        (1.22,4.14,.08,0.,-.02,1.08,-.08,-.03),
        (1.39,5.25,.12,.02,-.04,1.10,-.06,-.035),
        (1.77,6.42,.19,.075,-.08,-.21,-.055,-.05),
        (2.18,6.87,-.04,.162,-.16,-.37,-.23,-.09),
        (2.64,6.75,-.19,.194,-.19,.45,-.288,-.162),
        (2.99,6.85,-.26,.051,.041,.65,.056,.075),
        (3.27,7.36,-.23,-.085,.212,.48,.042,.074),
        (3.52,7.66,-.34,-.026,.117,.21,-.12,-.07),
        (3.78,7.81,-.56,.027,-.121,.255,-.27,-.071),
        (3.90,7.82,-.735,.045,-.132,.134,-.204,-.061))
    pelvis, chest = torso(ds,*marks)
    # Right toe is solved against the same board through the complete turn.
    x,z,bend,roll = keys(t,(0,.14,-.04,.085,.0),(.30,.114,-.106,.84,.184),
        (.6,.126,.01,.065,0.),(.85,.112,.028,.023,0.),(1.48,.112,.028,.025,0.),
        (1.84,.151,.02,.055,.0),(2.63,.163,.016,.034,.0),
        (2.96,.141,-.046,.34,.074),(3.26,.084,-.014,1.438,.264),
        (3.37,.054,-.057,1.353,.22),(3.46,.014,-.154,1.041,.124),
        (3.52,-.003,-.282,.419,.038),(3.58,-.028,-.486,.073,.0),
        (3.68,-.08,-.69,.048,0.))
    a,b,c,pole = support('.R',[x,-1.,z],np.array([-.82,.0,.564]),bend,roll)
    air = float(smooth(3.52,3.874,t))
    # Leading shoe reaches its high point a beat before the trailing shoe.
    leg(ds,'.R',pelvis,fan(a,[-.212,-.11,-.971],air),
        fan(b,[-.212,-.12,-.972],air),fan(c,[-.205,-.116,-.972],smooth(3.535,3.91,t)),
        fan(pole,[-.944,.3,.19],air))

    # From tendu through retiré, opening the knee, unfolding the foot,
    # gathering for a plié, then brushing straight into the jump.
    free = keys(t,
        (0., .575,-.794,.16,  .55,-.814,.153, .52,-.848,.102),
        (.29,.68,-.663,.32, -.31,-.887,-.295,-.56,-.793,-.22),
        (.62,.93,-.175,.32, -.694,-.637,-.116,-.477,-.843,-.083),
        (1.41,.94,-.159,.29,-.699,-.637,-.101,-.467,-.845,-.062),
        (1.79,.889,-.012,.47,-.242,-.93,.038,-.27,-.95,.11),
        (2.20,.903,.041,.419, .81,-.375,.42, .78,-.392,.46),
        (2.56,.909,.153,.391, .904,.126,.406,.91,.095,.41),
        (2.93,.814,-.493,.253, .746,-.582,.287,.73,-.642,.28),
        (3.18,.74,-.531,.381, -.36,-.78,-.488,-.444,-.77,-.44),
        (3.31,.619,-.646,.431, -.152,-.503,-.831,-.224,-.641,-.747),
        (3.44,.44,-.611,.664, .135,-.937,-.221,.257,-.915,-.294),
        (3.535,.334,-.271,.917,.294,-.642,.683,.31,-.727,.573),
        (3.73,.306,.115,.945,.31,.053,.949,.314,.001,.95),
        (3.9,.289,.106,.954,.287,.089,.955,.278,.052,.961))
    norm_pole=fan([.593,.780,.248],[.342,.924,-.17],smooth(3.23,3.71,t))
    leg(ds,'.L',pelvis,unit(free[:3]),unit(free[3:6]),unit(free[6:]),norm_pole)

    for side in ['.L','.R']:
        front = side=='.L'
        arm = keys(t,
            (0.,*(OPEN if front else SECOND)),
            (.32, *((-30,44,-20,75,-19,101) if front else (-3,-13,-15,2,-25,19))),
            (.73 if front else .68,*ROUND),
            (1.29,*ROUND),
            (1.79, *((9,6,-3,25,-20,38) if front else (-15,34,10,89,13,116))),
            (2.05 if front else 2.26,*(SECOND if front else CROWN)),
            (2.55, *((15,1,6,16,-7,26) if front else (61,24,57,138,33,157))),
            (2.87 if front else 3.01,*SECOND),
            (3.27, *(LOW if front else TRAIL)),
            (3.49, *((-26,67,-14,97,-5,107) if front else (-21,28,-19,42,-25,64))),
            (3.68, *((21,61,45,79,51,84) if front else (5,-11,11,0,9,10))),
            (3.90, *((45,36,55,61,45,68) if front else (26,-20,18,-6,9,3))))
        port_de_bras(ds,side,chest,arm,smooth(.3,1.3,t)-smooth(1.4,2.1,t))
    return ds


def snowflake(t, cast):
    """Two echoing couples frame the solo. Outside pair sustained in attitude,
    inside pair opens into a diagonal arabesque, eyes turned to the jump."""
    ds = {}
    outer = cast>=3
    sign = 1 if cast%2 else -1
    free = '.L' if sign==1 else '.R'
    stand = '.R' if sign==1 else '.L'
    t -= [0.,.04,.138,.235,.32][cast]*(1.-smooth(2.35,3.8,t))
    yaw,tilt,arch,spot,chin = keys(t,
        (0.,-.64,.034,.022,.34,-.03),
        (.64,-.18,.16,-.121,.40,-.072),
        (1.42,.22,.013,-.092,.47,-.15),
        (2.12,-.12,-.083,.095,-.47,.025),
        (2.67,-.51,-.153,.146,-.38,.05),
        (3.15,-.61,-.063,.06,-.32,-.094),
        (3.90,-.54 if outer else -.64,.042,.016 if outer else .215,-.31,-.246))
    pelvis, chest = torso(ds,sign*yaw,-sign*.13,tilt*sign,arch,sign*spot,chin,.04*sign)
    flex,roll,az = keys(t,(0.,.583,.11,.152),(.66,.035,.0,.165),(1.54,.038,.0,.113),
        (2.37,.96,.197,.09),(2.79,.65,.131,.126),(3.48,.038,0.,.15),
        (3.9,.021,0.,.117))
    leg(ds,stand,pelvis,*support(stand,[sign*az,-1.,-.01],np.array([-.738*sign,0.,.67]),flex,roll))
    knee = keys(t,(0.,.613,-.768,.171,-.28,-.85,-.44),
        (.75,.821,-.14,.55,.49,-.855,.17),
        (1.42,.84,.022,.53,-.497,-.837,-.171),
        (2.36,.546,-.688,.416,-.342,-.777,-.53),
        (2.83,.56,-.814,.021,.34,-.869,-.317),
        (3.35,.544,-.454,-.703,.419,-.348,-.838),
        (3.90,*((.896,-.304,-.307,-.366,-.853,-.35) if outer else (.556,-.209,-.804,.552,-.223,-.799))))
    knee[[0,3]] *= sign
    thigh, calf = unit(knee[:3]),unit(knee[3:])
    shoe = fan(calf, [0.,-1.,0.],.19 if outer else .057)
    leg(ds,free,pelvis,thigh,calf,shoe,np.array([sign*.504,.807,.354]))
    for side in ['.L','.R']:
        inside = side==stand
        arm=keys(t,(0.,*(LOW if inside else TRAIL)),
            (.77 if inside else .53,*(OPEN if inside else SECOND)),
            (1.51,*(CROWN if not inside else ROUND)),
            (2.31 if inside else 2.14,*LOW),
            (2.93, *((5,31,-16,45,-29,51) if inside else TRAIL)),
            (3.52,*((24,14,17,28,5,39) if inside else SECOND)),
            (3.9,*((CROWN if inside else (-8,4,-18,14,-27,22)) if outer else
                   ((51,26,44,47,38,55) if inside else (6,-14,0,-12,-12,5)))))
        port_de_bras(ds,side,chest,arm,.4)
    return ds


def pose(t):
    part = globals().get('CAST',0)
    return principal(t) if part==0 else snowflake(t,part)
