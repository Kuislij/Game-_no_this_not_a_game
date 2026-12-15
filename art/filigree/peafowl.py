"""A winter bird with a raised train of riveted openwork eyes."""
from smithy import (A, X, Y, Z, O, unit, steps, angles, cos, sin, pi, spline, rail,
                    ring, surface, jewel, stud, brim, plate, drift, np)


def bird():
    # Spine from the tail socket to the poll. The tilted transverse sections
    # keep the keel of the breast distinct from the slender neck above it.
    sections = spline([
        (.248,.461,0.,.025,.036,-.32),(.175,.465,0.,.057,.069,-.11),
        (.031,.477,0.,.112,.125,.11),(-.082,.503,.004,.145,.138,.27),
        (-.162,.551,.011,.147,.124,.68),(-.214,.622,.016,.105,.094,1.16),
        (-.236,.703,.023,.074,.072,1.34),(-.272,.788,.032,.057,.055,1.06),
        (-.318,.865,.046,.048,.045,1.25),(-.333,.918,.056,.046,.043,1.59),
        (-.318,.964,.063,.050,.044,1.93),(-.303,.984,.067,.032,.029,1.81)], 3)
    surface('Blue',[[A([x,y,z])+(X*sin(a)+Y*cos(a))*r*cos(t)+Z*w*sin(t)
                     for t in angles(24)] for x,y,z,r,w,a in sections],cap=True)
    # A hammered skull, vaulted upper beak, shorter lower mandible and eye masks.
    shape = spline([(-.411,.984,.022,.021),(-.385,.996,.044,.046),
                    (-.344,1.002,.058,.06),(-.301,1.002,.055,.057),
                    (-.271,1.,.04,.04),(-.252,.991,.011,.01)],3)
    surface("Blue",[[A([x,y+r*cos(t),.063+w*sin(t)]) for t in angles(18)]
                    for x,y,r,w in shape],cap=True)
    rail('Bronze',[(-.386,.991,.063),(-.419,.989,.065),(-.457,.971,.071),(-.48,.952,.075)],
         [.026,.02,.012,.0013],10,3,Y,[.022,.023,.013,.0013])
    rail('Graphite',[(-.386,.968,.063),(-.428,.96,.066),(-.466,.952,.072)],
         [.012,.006,.0017],8,3,Y,[.022,.018,.002])
    for s in [-1,1]:
        z = Z*s
        p = A([-.359,1.002,.063])+z*.058
        plate("Steel",[p-X*.044-z*.021,p-X*.017,p+Y*.018,p+X*.028+Y*.028-z*.004,
                       p+X*.071+Y*.026-z*.015],[.001,.008,.007,.008,.001],z,.004)
        plate("Steel",[p-X*.021-Y*.016-z*.004,p+X*.009-Y*.019,p+X*.034-Y*.014,
                       p+X*.069+Y*.011-z*.006],[.002,.008,.007,.001],z,.003)
        jewel('Bronze',p,X*.016,Y*.013,z*.008,14,7)
        jewel('Graphite',p+z*.007,X*.009,Y*.010,z*.005,12,6)
        jewel('Steel',p+z*.011-X*.003+Y*.003,X*.002,Y*.002,z*.0016,7,5)
    for i, t in enumerate(steps(6)):
        a = -.25+1.24*t
        u = A([sin(a),cos(a),.33*sin(4*t)])
        p = A([-.323+t*.028,1.048,.063+.029*(t-.5)])
        end = p+u*(.135+.023*sin(t*pi))
        rail('Graphite',[p,p+u*.068-X*.009,end],[.004,.003,.004],6,3)
        plate("Bronze" if i%2==0 else "Steel",[end-.011*u,end+u*.006,end+u*.021,end+u*.029],
              [.003,.013,.012,.0015],Z,.006)
        jewel('Blue',end+u*.01,Z*.008,X*.006,Y*.008,7,5)

    # Laid-over wing plates are drawn from their tight tips towards the shoulder.
    # Each row follows the curvature of the torso, with a second layer over it.
    for s in [-1,1]:
        z = Z*s
        for i in range(7):
            t = i/6
            tip = A([.213+.063*t,.412+.142*t,.0])+z*(.056+.038*t)
            plate(['Graphite','Steel','Blue'][i%3],
                  [A([-.163,.512+.047*t,.004])+z*.096,
                   A([-.063,.447+.146*t,.003])+z*(.144-.032*(t-.5)**2),
                   A([.051,.419+.161*t,.003])+z*.14,
                   A([.178,.421+.142*t,.003])+z*.105,tip],
                  [.009,.03,.028,.017,.002],z,.013,2,.56*(t-.6),'Bronze' if i in (0,5) else None)
        for i in range(6):
            t = i/5
            plate("Blue" if i%2 else "Steel",
                  [A([-.211,.545+.03*t,.01])+z*.079,
                   A([-.134,.521+.078*t,.011])+z*.133,
                   A([-.036,.48+.126*t,.006])+z*.153,
                   A([.079+.038*t,.465+.103*t,.0])+z*.149],
                  [.006,.034,.029,.0018],z,.013,3,.17,'Graphite')
        # Reverse scroll at the shoulder and engraved breast hackles.
        # Fluted shoulder shield, bridged into the breast by three short quills.
        for j in range(3):
            plate("Blue" if j%2==0 else "Graphite",[
                A([-.228,.567+.024*j,.012])+z*.086,A([-.169,.506+.046*j,.009])+z*.135,
                A([-.097,.495+.047*j,.007])+z*.155,A([-.016,.482+.05*j,.01])+z*.161],
                [.003,.037,.03,.002],z,.014,3)
        rail("Bronze",A([[-.221,.556,.01],[-.194,.606,.01],[-.126,.622,.008],[-.067,.59,.006],
                          [-.061,.533,.007],[-.121,.511,.007],[-.151,.545,.007],[-.125,.576,.007],
                          [-.103,.556,.007]])+z*np.array([.086,.124,.144,.171,.171,.165,.16,.169,.17])[:,None],
             [.003,.007,.006,.006,.005,.005,.005,.005,.009],6,4)
        for i in range(4):
            t = i/3
            plate('Steel' if i%2 else 'Blue',[
                A([-.32+.05*t,.853,.045])+z*.029,A([-.286+.062*t,.74,.03])+z*.056,
                A([-.265+.097*t,.626,.016])+z*.087,A([-.221+.142*t,.549+.118*t,.013])+z*.09],
                [.003,.011,.02,.001],z,.011,3)
        stud("Bronze",A([-.195,.606,.011])+z*.124,.011,z)
    drift(spline([(-.169,.683,.018),(-.106,.655,.008),(-.01,.611,.006),
                  (.087,.568,-.012),(.185,.515,-.014)],4),.058,.031,11)
    drift(spline([(-.399,1.033,.069),(-.364,1.053,.066),(-.33,1.06,.076),
                  (-.284,1.046,.072)],3),.028,.012,8)


def mount():
    p = X*-.041
    brim('Graphite',p,[(-.037,.214),(.023,.219),(.029,.218),(.036,.202),
                       (.045,.188),(.051,.185),(.054,.171)],.84,40)
    brim('Bronze',p,[(.023,.216),(.026,.222),(.034,.219),(.037,.21)],.84,40)
    for i, a in enumerate(angles(8)+.394):
        q = p+Y*.054+X*(.156*cos(a))+Z*(.133*sin(a))
        stud("Bronze",q,.012)
    for a,b in [(-.16,1.6),(1.85,3.71),(3.8,5.86)]:
        drift([p+Y*.052+X*(.151*cos(t))+Z*(.128*sin(t))
               for t in np.linspace(a,b,13)],.044,.022,b*4.)
    for s in [-1,1]:
        # A bent hock, embossed scale cuffs and three curved toes over the foot.
        offset = X*(-.058-.052*s)+Z*(.068*s)
        rail("Graphite",offset+A([[.0,.049,0.],[.0,.084,.0],[.054,.208,0.],
                                  [.055,.232,0.],[.026,.31,0.],[.0,.427,0.]]),
             [.018,.017,.015,.022,.024,.036],9,3)
        for i in range(3):
            q = offset+Y*(.089+.039*i)+X*(.002+.016*i)
            rail("Bronze" if i==1 else "Steel",[q,q+Y*.008+X*.003],[.019,.018],10)
        for t in [-1,0,1]:
            vec = X*(-.089+.022*abs(t))+Z*.05*t
            rail("Steel",[offset+Y*.075,offset+vec*.52+Y*.064,offset+vec*.91+Y*.061,
                          offset+vec+Y*.048],[.013,.009,.006,.002],7,2)
        rail("Blue",[offset+Y*.061,offset+Y*.066+X*.042,offset+Y*.047+X*.062],[.013,.01,.004],6,3)


def plume(t, second):
    # The long contour at the tree side must stay below x=.87 m in this frame.
    # A shorter, nearer rank bows forward, revealing depth between the feathers.
    a = -.34+t*1.82
    offset = A([.052,.425,.014])
    radii = (.484,.427) if second else (.685,.694)
    bow = (.13+.068*sin(t*pi)) if second else .04-.209*t
    eye = offset+A([radii[0]*cos(a),radii[1]*sin(a),bow])
    u = unit(A([cos(a+.15),sin(a+.15),.14-.25*t]))
    n = unit(A([.34*cos(a),.19*sin(a),1.]))
    v = unit(np.cross(n,u))
    n = np.cross(u,v)
    scale = .68 if second else 1.
    pivot = A([.155-.109*t,.455+.064*t,.044 if second else -.016])
    start = eye-.19*u*scale
    p = pivot+X*.19-Y*(.097-.104*t)+Z*(.083 if second else -.053)
    c = start-.16*u
    spine = [(1-k)**3*pivot+3*k*(1-k)**2*p+3*k*k*(1-k)*c+k**3*start for k in steps(13)]
    rail("Blue" if second else "Graphite",spine,np.linspace(.015,.008,14)*scale,
         8,axis=n,depth=np.linspace(.011,.009,14)*scale,square=not second)
    # A rolled eye: the stem broadens into the outside curl and returns to a
    # hammered point. The opposing branch closes the almond around a blue insert.
    def xy(x,y):
        return eye+scale*(x*u+y*v)
    outline = [(-.19,0.),(-.119,-.042),(-.042,-.075),(.028,-.081),
               (.088,-.049),(.107,.008),(.077,.067),(.011,.078),(-.074,.049),(-.19,0.)]
    line = spline([xy(*p) for p in outline],3 if second else 4)
    rail('Steel' if second else 'Blue',line,.009*scale,6,axis=n,depth=.012*scale)
    curves = [(-.122,-.043),(-.04,-.049),(.018,-.044),(.058,-.017),(.054,.021),
              (.019,.041),(-.032,.029),(-.043,-.004),(-.019,-.012)]
    rail("Bronze",[xy(x,y) for x,y in curves],A([.009,.006,.005,.006,.006,.005,.005,.005,.009])*scale,
         6,3,axis=n)
    plate('Blue',[xy(-.052,.016),xy(-.025,.006),xy(.009,-.001),xy(.026,-.002),xy(.036,.003)],
          A([.002,.016,.026,.019,.004])*scale,n,.011*scale)
    jewel('Bronze',eye+u*.006,n*.012*scale,u*.009*scale,v*.009*scale,8,5)
    if not second:
        for s in [-1,1]:
            plate('Steel', [spine[4],spine[9]+s*v*.029,xy(-.182,.052*s),
                            xy(-.111,s*.082),xy(-.073,s*.077)],
                  [.005,.021,.015,.009,.001],n,.009,2)
        # Loose snow follows just the exposed upper part of each iron outline.
        i = min(max(int(np.argmax(line[:,1])),4),len(line)-5)
        drift(line[i-4:i+5]+Y*.01,.013,.011,4.+a)


def form():
    mount()
    for t in steps(6):
        plume(t, False)
    for t in steps(5):
        plume(.083+.834*t, True)
    bird()
