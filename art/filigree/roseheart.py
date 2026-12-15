"""An open heart on scrolled legs with a garland of individually turned roses."""
from smithy import (A, X, Y, Z, O, unit, steps, angles, cos, sin, pi, spline, rail,
                    ring, surface, jewel, stud, brim, plate, drift, np)


def bloom(base, axis, radius, turn, snowy):
    # The curled lip folds behind the preceding petal. These are open sheets,
    # seen on both sides by the forge shader, cut from one spiral of flat stock.
    n = unit(axis)
    u = unit(np.cross(Y, n))
    v = np.cross(n, u)
    for i in range(12):
        t = i/11
        a = turn + i*2.39996323
        spread = 1.09-.13*t
        rows = []
        for g in [0.,.31,.61,.8,.947,1.,1.021]:
            row = []
            for s in np.linspace(-1.,1.,7):
                angle = a+s*spread*(.78+.22*g)-.17*g
                radial = u*cos(angle)+v*sin(angle)
                curl = max(0.,(g-.82)/.2)
                r = (.12+.66*t)*(.44+.42*g+.14*g*g)
                r += (.039+.13*t)*curl*curl + .048*(1.-s*s)*g
                h = .073 + (.93-.319*t)*g*(1.03-.205*s*s+.066*sin(5*s+i))
                h += .018*sin(9*s+turn)*g - (.088+.061*t)*curl**3
                row.append(base+radius*(r*radial+h*n))
            rows.append(row)
        surface("Garnet" if i>5 else "Madder", rows, closed=False)
    # A cupped calyx covers the back of the flower, even on the reverse view.
    rail("Blue",[base-n*.021,base,base+n*.014], [.011,.028,.023],9,axis=u)
    for a in angles(4)+turn:
        d = u*cos(a)+v*sin(a)
        plate("Blue",[base-n*.012,base+radius*(.37*d+.07*n),base+radius*(.65*d+.23*n)],
              [.009,radius*.21,.0012],n,.006,k=2)
    if snowy:
        c = base+radius*(.717*v+.493*n)
        drift([c+radius*(u*x+v*(.127-.49*x*x)) for x in np.linspace(-.43,.44,8)],
              .235*radius,.184*radius,turn)


def foot(s):
    shoe = X*.191*s
    brim('Graphite',shoe,[(-.037,.091),(.021,.097),(.04,.096),(.053,.081),
                          (.074,.068),(.087,.054),(.092,.055),(.1,.053)],1.74,16)
    brim('Bronze',shoe,[(.039,.094),(.045,.095),(.052,.085)],1.74,16)
    for f in [-1,1]:
        stud('Bronze',shoe+Y*.047+Z*.137*f,.013)
        drift([shoe+Y*.044+Z*(.136*f*cos(a))+X*(.071*sin(a))
               for a in np.linspace(-.95,1.49,10)],.022,.025,1.5+f+s)


def flank(s):
    def pp(*pts):
        return A(pts)*A([s,1.,1.])
    def p(x,y,z=0.):
        return A([x*s,y,z])
    foot(s)
    # Drawn from a single twisted square bar, rising into the inner scroll.
    stalk = pp((.191,.067,0.),(.18,.169,.003),(.091,.361,.012),(.053,.56,.0),
               (.065,.814,.0),(.119,1.073,.005),(.197,1.221,.009),(.405,1.42,.012),
               (.47,1.577,.012),(.36,1.681,.019),(.209,1.627,.02),
               (.141,1.5,.025),(.182,1.423,.022),(.257,1.439,.014),(.256,1.496,.01),(.224,1.499,.016))
    twist = (np.clip((steps(75)-.044)*3.42,0.,1.))*pi*1.5*s
    rail("Graphite",stalk,[.032,.023,.02,.023,.018,.018,.02,.016,.018,.018,.015,.013,.012,.01,.008,.01],
         8,5,axis=Z,depth=.021,twist=twist,square=True)
    stud("Bronze",stalk[-1]+Z*.015,.015,Z)
    drift(spline(stalk[8:11],6)+Y*.016,.021,.015,8+s)
    # Outer brace with the reverse scroll. A short lower leaf and one climbing
    # S join the weight-bearing bar rather than floating inside the open loop.
    brace = pp((.182,.096,.0),(.447,.261,-.02),(.58,.47,-.02),(.602,.68,.0),
               (.53,.855,.011),(.385,.926,.009),(.259,.858,.0),(.257,.746,-.021),
               (.348,.724,-.017),(.391,.786,.0),(.359,.831,.002),(.332,.798,.008))
    rail("Graphite",brace,[.023,.018,.017,.017,.016,.015,.014,.013,.012,.011,.008,.012],
         8,5,axis=Z,depth=.016,square=True)
    stud("Bronze",brace[-1]+Z*.014,.015,Z)
    drift(spline(brace[4:7],4)+Y*.014,.017,.015,4.+s)
    inner = pp((.063,.44,.0),(.124,.557,.024),(.30,.579,.033),(.456,.46,.015),
               (.434,.332,-.011),(.326,.313,-.014),(.28,.394,-.014),(.344,.432,.002),(.36,.394,.021))
    rail("Blue", inner, [.011,.013,.012,.014,.012,.011,.009,.007,.011],7,5,axis=Z)
    rail("Graphite", pp((.404,.512,.018),(.523,.546,.018),(.598,.644,.001)),
         [.01,.013,.009],7,3)
    rail("Blue",pp((.058,.51,.0),(.124,.651,.036),(.242,.741,.001)),[.011,.012,.009],7,4)
    for q in [inner[-1],brace[5],inner[0]]:
        stud("Bronze",q+Z*.011,.014,Z)
    plate("Blue",pp((.395,.237,-.019),(.459,.341,.017),(.513,.481,.019),(.5,.593,.039)),
          [.006,.034,.029,.002],Z,.013,3,-.23*s,'Bronze')
    plate("Steel",pp((.144,.554,.026),(.224,.623,.043),(.358,.65,.038),(.436,.592,.006)),
          [.004,.028,.033,.002],Z,.012,3,.54*s,'Blue')

    # Five nested ribs fan out from the waist. The varying depth separates
    # their lines in a low three-quarter view and cradles the climbing vine.
    tips = []
    for i,t in enumerate(steps(4)):
        z = -.024-.129*sin(pi*t)
        outline = pp((.037,.562,-.014),(.116+.074*t,.79,.38*z),
                     (.23+.093*t,1.03,.82*z),(.318+.177*t,1.222,z),
                     (.49+.183*t,1.45,z+.049),(.551+.248*t,1.657,z+.036),
                     (.497+.218*t,1.76+.145*t,z-.01),(.366+.136*t,1.803+.17*t,z),
                     (.167+.078*t,1.756+.118*t,z*.72),(.0,1.623+.016*t,z*.12))
        main = i in (0,4)
        width = .016 if main else .010
        rail("Graphite" if main else "Blue",outline,width,8 if main else 6,
             5,axis=Z,depth=width*1.3,square=main)
        tips.append(outline[4])
        if i in (2,4):
            path = spline(outline[6:9],7)
            drift(path+Y*width,.024 if i==4 else .012,.022 if i==4 else .01,14+s+i)
    # Welded bridges through the basket depth.
    rail('Steel',tips,.009,7,3)
    vine = pp((.105,.984,.0),(.179,1.19,.046),(.281,1.282,.08),(.39,1.281,.066),
              (.501,1.355,.075),(.64,1.397,.076),(.725,1.516,.064),(.709,1.622,.043),
              (.632,1.65,.042),(.615,1.59,.065),(.655,1.574,.052))
    rail("Blue",vine,[.013,.013,.014,.012,.014,.011,.01,.009,.008,.007,.008],7,3)
    for i,(x,y,depth,r,angle) in enumerate([
        (.229,1.329,.117,.077,.14),(.32,1.211,.106,.064,-.16),
        (.443,1.351,.145,.111,.16),(.575,1.274,.115,.073,-.23),
        (.687,1.432,.101,.092,.17)]):
        base = p(x,y,depth)
        origin = vine[i+2]
        rail("Graphite",[origin,(origin+base)*.5+Y*.022,base],[.008,.01,.012],6,2)
        n = p(.21*s+.31*sin(i*1.8+s),angle,1.)
        bloom(base,n,r,.58*s+1.676*i,i in (0,2,4))
    for j,(x,y,root,side) in enumerate([(.147,1.351,2,1),(.41,1.107,3,-1),(.34,1.50,4,1),
                                          (.567,1.553,4,1),(.738,1.218,5,-1),(.835,1.473,6,1)]):
        a,b = vine[root],p(x,y,.09)
        curve = unit(np.cross(b-a,Z))*s*side*.043
        plate('Blue' if j%2 else 'Steel',[a,(a*.69+b*.31)+curve+Z*.01,
              (a*.32+b*.68)+curve+Z*.022,b],[.006,.032,.037,.002],
              Z,.015,2,.53*s*side,'Graphite')
    # A second blossom opens toward the garden, with its own wrought stem.
    base = p(.503,1.485,-.171)
    rail('Blue',[tips[2],base],[.013,.009],8)
    bloom(base,p(.12,.21,-1.),.092,2.4+s,True)


def form():
    for s in [-1,1]:
        flank(s)
    # A bronze ferrule gathers the paired shafts just above the rolled legs.
    brim('Graphite',O,[(.499,.078),(.514,.086),(.54,.083),(.592,.083),(.614,.087),(.625,.077)],.77,18)
    for h in [.514,.607]:
        brim('Bronze',O,[(h-.011,.083),(h-.005,.093),(h+.006,.093),(h+.011,.083)],.77,18)
    for s in [-1,1]:
        stud("Bronze",Y*.561+Z*s*.065,.024,Z*s)
    # Forged clasp at the apex.
    rail('Bronze',[(0,1.607,0),(0,1.624,0),(0,1.677,0),(0,1.704,0)],
         [.018,.037,.039,.008],10,axis=Z)
    stud("Graphite",Y*1.655+Z*.032,.018,Z)
