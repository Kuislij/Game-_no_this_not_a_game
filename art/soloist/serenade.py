"""Winter recital, 1.65 m high. Lettering and physics remain external to the meshes."""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
from portrait import likeness
from rime import drift

# Metals correspond to separately shaded forgings in exhibits.gd.
IRON='Blued'
SILK='Plates'
CAST='Bronze'
WIRE='Chased'
BLACK='Graphite'
GILT='Trim'
WOOD='Copper'
BOW='Bow'
DRESS='Ribbons'
FIDDLE='Violin'
NOTES='Notation'
AIM=rot(Y,-1.23)
L=AIM@X
F=AIM@Z
HEAD=A([-.145,1.465,.021])
TURN=rot(Y,-.866)@rot(X,.225)@rot(Z,-.232)
def head(p):
    return HEAD+A(p)@TURN.T

def rosette(center,normal,rad):
    u=ortho(normal);v=np.cross(normal,u)
    for count,h,k in [(7,.10,.95),(5,.21,.65)]:
        for a in angles(count)+h:
            side=cos(a)*u+sin(a)*v
            face=np.cross(normal,side)
            p=center+normal*rad*h
            rows=[]
            for level,x,width in [(0,.2,.17),(.26,.64,.38),(.42,.93,.30),(.33,1.,.06)]:
                rows.append([p+rad*k*(side*(x-.15*t*t)+face*width*t+normal*(level+.16*t*t-.08*abs(t))) for t in np.linspace(-1,1,7)])
            surface(WIRE,rows,closed=False)
    stud(GILT,center+normal*rad*.28,rad*.30,normal)

def portrait(cache):
    v,f,j=likeness(cache)
    f=f[(v[f,1].max(1)>-.092)]
    ids,remap=np.unique(f,return_inverse=True)
    f=remap.reshape(f.shape)
    v=v[ids]
    bvh=BVHTree.FromPolygons(v.tolist(),f.tolist())
    # Turn the cut edge inward underneath the collar. Leave the chin intact.
    hv=head(v)
    lower=(v[:,2]<.047)&(v[:,1]<-.056)
    u=np.clip((-.056-v[lower,1])/.034,0,1)
    hv[lower]=lerp(hv[lower],[-.083,1.38,.001],u[:,None]**2)
    add(CAST,hv,f)
    def hit(p,d):
        q,_,_,_=bvh.ray_cast(p,d)
        if q is None:raise ValueError((p,d))
        return A(q)
    def scalp(a,t):
        phase=(a+pi)%tau-pi
        h=np.interp(abs(phase),[0,.21,.59,.9,1.15,1.27,1.46,1.68,1.79,1.97,2.4,pi],
                    [.438,.452,.49,.35,.13,-.04,.16,.15,-.06,-.53,-.82,-.89])+.071*sin(phase*3)
        b=h+(1.54-h)*t
        sweep=a+sin(phase-.31)*(.56*t+.065*sin(t*4))
        d=unit([.08*sin(sweep)*cos(b),.106*sin(b),.103*cos(sweep)*cos(b)])
        p=hit([0,.034,.005],d)
        height=.004+.012*sin(pi*t)**.54+.004*t+.0033*cos(18*a+2*sin(3*a)-2*t)*sin(pi*t)
        p=p+d*height
        return head(p)
    # Continuous rolled hairline, raised strands, looped chignon and a single flower.
    rows=A([[scalp(a,t) for a in angles(72)] for t in steps(14)])
    surface(BLACK,rows,cap=True)
    # A thin broken ridge on the upwind crown, clear of the face.
    drift([scalp(-.72,.29+.64*t)+Y*.0025 for t in steps(16)],.016,.008,2.4)
    for i,a in enumerate(angles(22)):
        strand=[scalp(a+.13*t+.042*sin(6*t+2*a),t) for t in np.linspace(.009,.98,15)]
        b=.002+np.sin(np.linspace(.05,3.12,len(strand)))**.6
        rail(IRON if i%4 else SILK,strand,.0009+b*.0053,n=7)
    for s in (-1,1):
        for k,x in enumerate((.072,.078)):
            lock=[[x*s,.062,.047],[.077*s,.041,.046],[.073*s,.020,.033],[.078*s,-.005,.047],
                  [.074*s,-.027,.041],[.064*s,-.044,.051],[.064*s,-.052,.065]]
            rail(IRON,head(A(lock)+Z*(.009*k)+Y*(.011*k)),[.006,.005,.0045,.004,.003,.0019,.00028],7,4)
        # Traced over the closed lids of this specific face.
        for dark,profile in [(True,[(.014,.028),(.024,.026),(.034,.026),(.044,.029),(.05,.032)]),
                              (False,[(.013,.044),(.023,.048),(.037,.05),(.047,.048),(.053,.046)])]:
            line=[]
            for x,y in spline(profile,3):
                line.append(hit([x*s,y,.20],-Z)+Z*.00035)
            r=np.sin(pi*steps(len(line)-1))*.0018+.00019
            rail(BLACK if dark else IRON,head(line),r,n=5)
        e=head([.081*s,-.019,.005])
        ring(GILT,e-Y*.009,TURN@Z*.008,Y*.011,.0015,16)
        jewel(WIRE,e-Y*.023,X*.004,Y*.009,Z*.004,8,5)
    knot=head([.004,.095,-.084])
    jewel(BLACK,knot,TURN@X*.071,TURN@Y*.064,TURN@Z*.062,22,12)
    for a in angles(11):
        path=[]
        for t in np.linspace(-1.36,1.55,17):
            wave=.71*t+a
            path.append(knot+TURN@A([.073*sin(wave)*cos(t),.063*sin(t),.063*cos(wave)*cos(t)]))
        rail(IRON,path,.004+.010*np.sin(pi*steps(16)),7,depth=.009)
    drift([knot+.066*Y+(t-.5)*.069*X-Y*.011*(2*t-1)**2 for t in steps(14)],.023,.008,3.8)
    rosette(knot+TURN@A([.06,-.018,.012]),unit(TURN@A([1,.0,.23])),.045)
    for i in range(3):
        at=knot+TURN@A([.05,-.018,.013])
        path=A([at,at+[.041,-.052,.014],at+[.086,-.108,.008],at+[.161,-.147,.048],at+[.224,-.15,.053],at+[.251,-.131,.04],at+[.26,-.127,.036]])
        path[:,1]+=np.linspace(0,-.025*i,7)+np.sin(np.linspace(0,tau*(.84+i*.18),7))*.036*i
        path[:,2]+=np.linspace(0,-.035*i,7)+np.sin(np.linspace(0,pi*2,7))*.019*i
        rail(SILK if i!=1 else GILT,path,[.004,.012,.014,.013,.008,.005,.0008],k=5,
            depth=.0024,axis=Y,twist=4.21+i*.84,square=True)

def torso():
    # Separate hammered panels are joined under a beaded corset band.
    profile=[
        (.867,.016,.113,.091),(.901,.012,.125,.092),(.985,-.005,.108,.082),
        (1.048,-.018,.096,.073),(1.095,-.03,.102,.080),(1.155,-.045,.120,.095),
        (1.205,-.068,.137,.106),(1.244,-.073,.143,.105),(1.273,-.064,.153,.092),
        (1.302,-.058,.173,.077),(1.326,-.061,.165,.065),(1.344,-.061,.121,.052),
        (1.359,-.066,.070,.041),(1.378,-.082,.041,.036),(1.405,-.094,.039,.037),
        (1.449,-.112,.045,.045),(1.487,-.117,.049,.043)]
    def point(row,a,dr=0):
        y,x,rx,rz=row
        slope=-.05*np.clip((y-1.11)*4.,0,1)
        return X*x+Y*(y+slope*rx*sin(a))+L*(rx+dr)*sin(a)+F*(rz+dr)*cos(a)
    cut=10
    q=spline(profile,3)
    surface(CAST,[[point(row,a) for a in angles(44)] for row in q[cut*3-5:]],cap=True)
    corset=q[:cut*3+1]
    plates=[]
    for i,row in enumerate(corset):
        row_points=[]
        for a in angles(80):
            taper=sin(pi*i/(len(corset)-1))
            p=point(row,a,.0021+.0016*cos(16*a))
            p+=Y*(.011*cos(a*2+.38)+.009*cos(a*4-.32))*(i/(len(corset)-1))**6
            row_points.append(p)
        plates.append(row_points)
    plates=A(plates)
    surface(SILK,plates,cap=True)
    rail(WIRE,plates[-1],.0042,loop=True)
    for i in range(0,80,5):
        rail(IRON,plates[4:,i,:],.0035,n=6)
    for j in (11,14,16):
        rail(GILT if j!=14 else IRON,plates[j],.0045 if j!=14 else .0125,loop=True)
    # Curved appliqué follows the bodice as it twists towards the instrument.
    for a in [1.32,-1.65,2.95,.08]:
        for side in (-1,1):
            values=[(15,0),(19,.25),(22,.37),(26,.30),(27,.12),(25,.075),(24,.16),(25,.18)]
            path=[point(corset[j],a+side*b,.009) for j,b in values]
            rail(WIRE,path,[.005,.006,.005,.004,.003,.0027,.002,.0014],k=4)
        stud(GILT,point(corset[14],a,.014),.012,unit(F*cos(a)+L*sin(a)))
    # Lift the armhole with two narrow embossed leaves, set into the collar.
    for s in [-1,1]:
        path=[point(row,s*1.35,.007) for row in corset[20:]]
        rail(IRON,path,.009,axis=F,depth=.004)
    ring(GILT,[-.084,1.386,.0],F*.041,L*.045,.0031)

def skirt():
    # A flared, asymmetric sheet built from 36 independent chamfered flats.
    # Their exposed edges draw the folds, then open into large negative spaces.
    def fold(a,t):
        drift=t*t
        twist=a+.45*t-.10*sin(3*a+2*t)*t
        f=sin(9*a+t*3+.4*sin(3*a))+.4*sin(5*a-t)
        z=.427+.10*cos(twist+.12)+.045*sin(twist*3+.55)+.016*f
        r=.115+.071*sin(t*pi)+.312*t**3.19+(.01+.019*t)*f*sin(2.34*t)
        y=1.026+(z-1.026)*t
        return A([-.014*(1-t)+.082*drift+r*cos(twist),y,r*.915*sin(twist)-.061*drift])
    # Curved waist roll hides the upper cut ends of the flats.
    flat=[fold(a,0) for a in angles(72)]
    rows=[]
    for y,k in [(-.015,.76),(-.019,1.08),(-.013,1.1),(.0,1.1),(.008,1.055),(.012,.98),(.012,.76)]:
        rows.append([p+Y*y+(p-X*-.014)*[k-1,0,k-1] for p in flat])
    surface(IRON,rows,loop=True)
    for row in [2,5]:
        rail(WIRE,rows[row],.0026,loop=True)
    for a,d in [(.21,1.18),(1.60,.53),(3.36,.71),(5.07,.67)]:
        drift([fold(a+t*d,0)+Y*.012 for t in steps(17)],.012,.011,a)
    for i,a in enumerate(angles(36)):
        t=steps(20)
        points=A([fold(a,u) for u in t])
        tangent=unit(A([fold(a+.005,u)-fold(a-.005,u) for u in t]))
        radius=np.minimum(.014+.007*sin(2.55*a)+.003*np.cos(t*7+a*2),.0093+.027*t)
        width=radius*(.75+np.sin(t*pi)**.9*.31)+.0023
        turn=.46*np.sin(t*5+4*a)*t
        rows=rail(DRESS if i%4 else IRON,points,width,k=1,axis=tangent,square=True,depth=.0039,twist=turn)
        if i%4==0:
            rail(WIRE,rows[:,0,:],.0018,n=5)
    for t in (1.,.37):
        path=[fold(a,t) for a in angles(144)]
        if t!=1.:
            path=[p-(p-X*.013)*A([.025,0,.025]) for p in path]
        rail(IRON,path,.0062 if t==1. else .0042,loop=True)
        for i,p in enumerate(path[::12]):
            stud(GILT,p,.0056,unit(p*[1,0,1]))
    for i,a in enumerate(angles(12)):
        # Welded C-scrolls, broader at the forged ends.
        path=[]
        for u,t in [(0,.57),(.037,.74),(.10,.87),(.19,.921),(.29,.902),(.32,.847),(.255,.805),(.19,.813),(.188,.849),(.23,.851)]:
            p=fold(a+u,t)
            path.append(p+unit(p*[1,0,1])*.007)
        rail(IRON,path,[.004,.005,.005,.006,.005,.0045,.004,.003,.003,.0056],n=6,k=3)

def shoes():
    for s in [1,-1]:
        p=A([-.073,.087,.118]) if s==1 else A([.242,.105,-.161])
        direction=unit([-1,0,.39 if s==1 else -.07])
        across=np.cross(Y,direction)
        knee=A([-.064,.46,.095]) if s==1 else A([.09,.48,-.114])
        thigh=A([.006,.88,.082*s])
        l=lerp
        path=[thigh,l(thigh,knee,.4),l(thigh,knee,.8),knee,l(knee,p,.21)+X*.012,l(knee,p,.43)+X*.022,
              l(knee,p,.81)+X*.006,p,p+direction*.05-Y*.023]
        rail(IRON,path,[.067,.061,.043,.039,.045,.042,.022,.024,.021],14,3,axis=Z)
        # A tensioned iron rib on each leg finishes in a bound ankle and shoe.
        rail(WIRE,[q+Z*.018+direction*d for q,d in zip(path[3:],(.032,.036,.034,.014,.018,.006))],
             [.002,.004,.004,.003,.002,.001],6,4)
        for i in (0,1):
            ring(GILT if i else SILK,p+Y*(.023+i*.013),X*.026,Z*.025,.0036,19)
        toe=p+direction*(.133 if s==1 else .129)
        toe[1]=.039
        center=lerp(p,toe,.51)-Y*.011
        shoe=[p-direction*.045-Y*.013,p-Y*.012,center,toe,toe+direction*.04]
        rail(SILK,shoe,[.011,.033,.036,.037,.006],14,4,axis=across,depth=[.011,.031,.023,.021,.005])
        rail(BLACK,A(shoe)+Y*-.018,[.013,.031,.037,.039,.008],10,3,axis=across,depth=.005)
        rail(IRON,[p-Y*.025-direction*.021,p* [1,0,1]+Y*.017-direction*.021],[.023,.014],10)
        # The close view of the bow also sees the shoe welts, stamped quarters
        # and embossed straps. The welts follow the curve of the last.
        for sign in (-1,1):
            t=A([p-direction*.034,p-Y*.012,center,toe,toe+direction*.023])
            welt=t+np.array([.016,.031,.034,.033,.026])[:,None]*sign*across-Y*.012
            rail(WIRE,welt,.00245,5,4)
            for k in range(5):
                d=k*.009
                q=center+sign*.035*across+direction*d
                q[1]=.055-d*.32 if s==1 else .064-d*.47
                stud(GILT,q,.0027,sign*across)
            strap=[p-direction*.029,p-direction*.018+sign*.027*across,p+direction*.01+sign*.026*across,
               p+direction*.041+sign*.017*across,p+direction*.049]
            rail(IRON,strap,.0058,6,3,axis=Y,depth=.0032)
        b=p+direction*.043
        stud(GILT,b,.008,direction)
        ring(WIRE,b,direction*.004+across*.013,Y*.011,.0023,16,5)
        ring(WIRE,toe+Y*.019-direction*.016,across*.018,direction*.011,.003,14)
        # Concealed anchor plate and two masonry bolts.
        mid=toe*.48+p*.52;mid[1]=.006
        lathe(IRON,[(-.037,.11),(.008,.11),(.015,.102)],22,mid)
        for x in (-1,1):stud(WIRE,mid+across*x*.074+Y*.014,.010)

# Instrument space. D points at the scroll, U is the soundboard normal,
# B is the bow stroke. The bow is a separate mesh with the same origin.
BRIDGE=A([-.364,1.278,.068])
D=unit([-1,-.204,0])
B=rot(D,-.17)@Z
U=np.cross(D,B)
def violin(u=0,h=0,z=0):
    return BRIDGE+D*u+U*h+B*z

def instrument():
    # Outline with bulbous bouts, pinched C-bouts and the four projecting corners.
    profile=[(-.182,.001),(-.178,.033),(-.164,.064),(-.146,.083),(-.119,.097),
        (-.093,.100),(-.064,.093),(-.037,.078),(-.031,.076),(-.026,.082),
        (-.023,.070),(-.015,.057),(.002,.051),(.024,.051),(.043,.058),
        (.057,.071),(.062,.079),(.064,.068),(.076,.070),(.093,.080),(.112,.083),
        (.137,.076),(.154,.059),(.166,.041),(.172,.015),(.173,.001)]
    edge=spline(profile,4)
    outline=np.vstack((edge,edge[::-1]*[1,-1]))
    xy=outline[:,0,None]*D+outline[:,1,None]*B
    surface(WOOD,[BRIDGE+xy*w+h*U for h,w in [(-.019,1),(-.017,1.014),(.017,1.014),(.019,1)]],cap=True)
    for s in (-1,1):
        # Curved plates and stepped edge overhang. Raised inlaid purfling on each face.
        rows=[]
        for t in (0,.05,.22,.52,.78,.94,1):
            width=np.cos(t*pi/2)
            height=.021+(.010*np.sin(t*pi/2))**1
            rows.append([violin(x,s*height,b*width) for x,b in edge])
        for a in [-1,1]:
            side=A(rows)
            if a<0:side-=2*(side-BRIDGE)@B[:,None]*B
            surface(FIDDLE,side,closed=False)
        rail(FIDDLE,BRIDGE+xy*1.015+s*U*.020,.0036,6,loop=True)
        rail(GILT,BRIDGE+xy*.976+s*U*.022,.00124,5,loop=True)
        # Recessed f-hole silhouettes and inlaid locating nicks.
        points=[(-.050,.044),(-.05,.037),(-.046,.036),(-.043,.044),(-.041,.046),(-.032,.046),(-.018,.038),
                (.006,.029),(.022,.027),(.035,.023),(.037,.017),(.033,.014),(.030,.017)]
        rail(BLACK,[violin(x,.03,z*s) for x,z in points],[.0035,.003,.001,.0011,.0013,.0024,.0033,.003,
             .0021,.0016,.0014,.0026,.0032],6,3)
        rail(BLACK,[violin(-.008,.030,z*s) for z in (.030,.042)],.00125,5)
    # Neck, peg box and a double spiral on the carved scroll.
    rail(WOOD,[violin(x,h) for x,h in [(.15,.008),(.171,.009),(.194,.011),(.294,.001),(.321,-.002),(.352,-.01),(.40,-.021)]],
         [.017,.019,.016,.013,.012,.014,.013],10,3,axis=B,depth=[.023,.020,.013,.011,.014,.020,.018])
    rail(BLACK,[violin(x,h) for x,h in [(.04,.045),(.157,.034),(.31,.014)]],[.024,.019,.014],k=5,axis=B,depth=.0057,square=True)
    for s in (-1,1):
        path=[violin(.342,-.026,.013*s)]
        for t in steps(31):
            a=-pi/2+2.9*pi*t
            r=.026-.022*t
            path.append(violin(.393+r*cos(a),-.004+r*sin(a),s*(.011+.006*t)))
        rail(FIDDLE,path,.0059,n=7)
    for j in range(4):
        p=violin(.325+.017*j,-.003-.003*j)
        sign=(-1)**j
        lathe(BLACK,[(-.021,.003),(.023,.0039),(.03,.003),(.032,.0065)],9,p,B*sign)
        jewel(BLACK,p+B*.035*sign,D*.0085,U*.0125,B*.0057,8,6)
        stud(GILT,p+B*.041*sign,.0032,B*sign)
    # A saddle, raised bridge with two feet and four strings under tension.
    rail(BLACK,[violin(x,h) for x,h in [(-.182,.01),(-.161,.036),(-.127,.046),(-.069,.05)]],
         [.005,.009,.014,.025],k=4,axis=B,depth=.006,square=True)
    for s in (-1,1):
        rail(GILT,[violin(-.013,.028,.021*s),violin(-.012,.045,.015*s),violin(-.012,.062,.021*s)],
             [.005,.003,.003],axis=B,k=3,square=True,depth=.0026)
    rail(GILT,[violin(-.012,.06,.021),violin(-.012,.067),violin(-.012,.06,-.021)],.0033,k=4)
    for i in range(4):
        r=i-1.5
        p=violin(-.078,.054,.009*r)
        stud(WIRE,p,.003,U)
        rail(WIRE,[p,violin(-.012,.0675-.00115*r*r,r*.009),violin(.31,.021,r*.006),violin(.325+i*.017,.0,r*.003)],.00093,n=5)
    for x in (-.169,-.147):
        rail(BLACK,[violin(x,.014,.021),violin(x,.064,.025)],.0034)
    jewel(BLACK,violin(-.162,.069,.015),D*.044,U*.012,B*.043,22,10)
    # Hair runs through the playable point. Keep the bent stick and tip fully
    # inside the same movable node so the contact animation can drop it.
    centre=violin(.052,.059)
    stroke=rot(U,.154)@B
    def bow(z,h=0,u=0):
        return centre+stroke*z+U*h+D*u
    rail(BOW,[bow(z,h) for z,h in [(-.333,.023),(-.258,.022),(-.03,.018),(.245,.018),(.411,.023),(.425,.022),(.431,.003)]],
         [.0051,.0051,.0046,.004,.0038,.0055,.0034],9,5)
    rail(BOW,[bow(-.298),bow(.431)],.0037,axis=D,depth=.00135,square=True)
    rail(BOW,[bow(-.317,.012),bow(-.295,.012),bow(-.274,.010)],[.006,.007,.0065],axis=D,depth=.012,square=True)
    for z in (-.282,-.264,-.246,-.227):
        ring(BOW,bow(z,.021),D*.0052,U*.0052,.0014,12,5)
    stud(BOW,bow(-.334,.023),.006,-stroke)
    wrap=[]
    for t in steps(64):
        wrap.append(bow(-.244+.045*t,.021+.0049*cos(t*tau*8),.0049*sin(t*tau*8)))
    rail(BOW,wrap,.001,5)
    for s in (-1,1):
        stud(BOW,bow(-.295,.012,.007*s),.0045,s*D)
    return bow

def arm(points):
    shoulder,elbow,wrist=A(points)
    upper=elbow-shoulder
    lower=wrist-elbow
    side=unit(np.cross(upper,lower))
    # One uninterrupted loft through the shoulder, elbow and flexed wrist.
    curve=[shoulder-upper*.092,shoulder,shoulder+upper*.23,shoulder+upper*.53,
           elbow-upper*.25,elbow-upper*.14,elbow+(lower-upper)*.034,elbow+lower*.13,elbow+lower*.27,
           elbow+lower*.48,elbow+lower*.73,wrist,wrist+lower*.046]
    radius=A([.025,.046,.048,.042,.034,.033,.031,.033,.036,.034,.026,.019,.017])
    rail(CAST,curve,radius,14,3,axis=side,depth=radius*[.94,.99,.99,.88,.90,.97,1,.95,.89,.87,.94,.87,.9])
    pad=rail(SILK,curve[:4],[.031,.053,.058,.045],20,4,axis=side)
    rail(GILT,pad[-1],.0042,6,loop=True)
    for i in range(0,20,4):
        rail(IRON,pad[:,i],.0029,n=6)
    for slope,r,name in [(.84,.026,WIRE),(.88,.0245,GILT),(.92,.0235,WIRE)]:
        h=unit(lower)
        ring(name,elbow+lower*slope,side*r,np.cross(h,side)*r,.0034,18,5)

def hands(bow):
    # Left thumb supports the neck. Each of four knuckles, nails and curved
    # finger pads turns over the fingerboard at a slightly different angle.
    wrist=violin(.136,-.052,.038)
    arm([[-.011,1.296,.139],[-.244,1.096,.196],wrist])
    rail(CAST,[wrist,violin(.173,-.042,.039),violin(.202,-.025,.033),violin(.227,-.005,.030)],
         [.019,.031,.038,.024],12,4,axis=D,depth=[.019,.022,.017,.013])
    rail(CAST,[violin(.189,-.036,.023),violin(.215,-.029,.001),violin(.242,-.011,-.019),
        violin(.246,.010,-.022),violin(.241,.014,-.021)],[.019,.015,.011,.009,.003],9,3)
    for i in range(4):
        u=.178+i*.020
        top=.050+.011*sin(1.7*i)
        line=[violin(u,-.024,.037),violin(u+.006,.009,.034+.002*i),violin(u+.008+.004*i,top,.025),
              violin(u+.005+.004*i,top+.001,.007),violin(u+.004+i*.003,.036,.006-.004*i),violin(u+.004+i*.003,.032,.006-.004*i)]
        rail(CAST,line,[.011,.010,.008,.0077,.0062,.0023],8,3)
    # Grip sits behind the frog. Finger tips overlap the stick but remain
    # detached from the moving bow, as required by the touch sequence.
    p=bow(-.301,.043,-.074)
    arm([[-.112,1.312,-.137],[-.248,1.215,-.346],p])
    jewel(CAST,p,B*.021,U*.022,D*.022,10,7)
    rail(CAST,[p,bow(-.282,.045,-.052),bow(-.26,.039,-.021),bow(-.249,.038,.003)],
         [.019,.032,.038,.028],12,4,axis=B,depth=[.018,.022,.017,.012])
    for i in range(4):
        z=-.281+.018*i
        path=[bow(z,.041,-.015),bow(z,.041,.005),bow(z+.003,.029,.017),
              bow(z+.003,.012,.014),bow(z,.007,.005),bow(z,.006,.003)]
        rail(CAST,path,[.011,.010,.008,.007,.006,.002],8,3)
    rail(CAST,[bow(-.252,.04,-.045),bow(-.226,.022,-.032),bow(-.228,.006,-.013),bow(-.246,.011,-.002)],
         [.016,.013,.009,.006],8,4)

def lectern():
    base=-.77*X
    for a in angles(3)-.74:
        forward=rim(a)
        side=rim(a+pi/2)
        def leg(r,h):return base+r*forward+Y*h
        foot=leg(.209,.011)
        lathe(IRON,[(-.028,.051),(.004,.051),(.014,.042),(.019,.02)],18,foot)
        path=[leg(.209,.017),leg(.19,.084),leg(.105,.207),leg(.032,.383),leg(.02,.583),leg(.013,.762)]
        rail(IRON,path,[.014,.014,.012,.012,.012,.01],k=5,axis=side,square=True,twist=pi)
        curl=[leg(r,h) for r,h in [(.181,.099),(.102,.142),(.029,.121),(.012,.077),(.032,.046),(.066,.055),(.062,.079),(.047,.075)]]
        rail(SILK,curl,[.01,.009,.009,.008,.007,.006,.003,.006],k=4,axis=side,depth=.005,square=True)
        for t in (0,1):
            stud(WIRE,foot+side*.033*(-1)**t+Y*.006,.006)
        # Scrolled brackets under the sloping desk meet a common pivot.
        upper=[leg(r,h) for r,h in [(.023,.52),(.071,.655),(.113,.682),(.128,.642),(.113,.616),(.094,.625),(.10,.644),(.11,.639)]]
        rail(SILK,upper,[.009,.008,.008,.007,.006,.006,.004,.005],k=4)
    for h in (.353,.54,.732):
        lathe(GILT,[(-.02,.035),(-.016,.043),(-.008,.04),(.001,.036),(.012,.039),(.016,.043),(.022,.035)],24,base+h*Y)
    lathe(IRON,[(.57,.013),(.778,.017),(.807,.026),(.838,.026)],18,base)
    hinge=base+Y*.815
    lathe(IRON,[(-.064,.026),(-.048,.033),(.048,.033),(.064,.026)],24,hinge,Z)
    for s in (-1,1):stud(GILT,hinge+Z*s*.065,.014,s*Z)
    width=unit([-.202,0,.98])
    normal=unit([.98,0,.202])
    up=Y*.683-normal*.73
    out=Y*.73+normal*.683
    center=hinge+out*.047
    def page(x,y,w=0):
        curl=.017*sin(pi*abs(x)/.216)**.81 if abs(x)<.216 else 0
        z=.005+curl+.012*abs(x)*4.5+.0027*sin(31*y+10*x)
        return center+x*width+y*up+(z+w)*out
    for end in (-1,1):
        for h in (-.173,.173):
            rail(IRON,[center+width*x+h*up for x in [0,.226*end]],.011,axis=up,depth=.012,square=True)
        for x in (0,.213):
            rail(IRON,[center+width*x*end+h*up for h in [-.166,.177]],.014,axis=width,depth=.011,square=True)
        # Bent, rolled book leaves with a turned outer corner.
        rows=[]
        for x in np.linspace(.001,.21,16):
            rows.append([page(x*end,y) for y in np.linspace(-.165,.165,14)])
        sheet=A(rows)
        surface(SILK,sheet,closed=False)
        surface(SILK,sheet-.009*out,closed=False,reverse=True)
        for edge in [sheet[0],sheet[-1],sheet[:,0],sheet[:,-1]]:
            surface(WIRE,[edge,edge-.009*out],closed=False)
            rail(GILT,edge,.0031,n=6)
        for top in [-1,1]:
            stud(GILT,page(.2*end,.157*top),.0053,out)
        for j in range(4):
            h=.119-.081*j
            # Five-line staves, tilt of note heads, rising and falling groups.
            def note(x,y,z=.0018):return page((x+.104*end),h+y,z)
            for row in range(-2,3):
                rail(WIRE,[note(x,row*.006) for x in np.linspace(-.085,.087,9)],.00093,n=4)
            clef=[(-.071,-.023),(-.068,-.025),(-.063,-.020),(-.073,.022),(-.068,.028),
                  (-.065,.024),(-.068,.014),(-.079,-.002),(-.076,-.011),(-.067,-.014),
                  (-.061,-.008),(-.064,-.002),(-.072,-.004)]
            rail(NOTES,[note(x,y,.0028) for x,y in clef],.00145,5,2)
            for k in range(7):
                x=-.048+k*.0205
                y=.003*round(3*sin(j+end*.54+1.11*k))
                jewel(NOTES,note(x,y,.003),width*.0051,up*.0036,out*.0026,7,4)
                rail(NOTES,[note(x+.004,y,.003),note(x+.004,y+.021,.003)],.0011,n=4)
                if k in (0,3,5):
                    other=.003*round(3*sin(j+end*.54+1.11*(k+1)))
                    rail(NOTES,[note(x+.004,y+.021,.003),note(x+.0245,other+.021,.003)],.0021,n=4)
    for x0,x1 in [(-.219,-.150),(-.121,.021),(.046,.204)]:
        drift([center+width*x+up*.18+out*.009 for x in np.linspace(x0,x1,18)],.012,.012,x0*55)
    drift([center+width*x-up*.166+out*.046 for x in np.linspace(.016,.222,21)],.011,.010,2.7)
    rail(IRON,[center+width*x-up*.186+out*.017 for x in [-.223,.223]],.011,axis=up,depth=.031,square=True)

def build(cache,preview):
    reset()
    portrait(cache)
    torso()
    skirt()
    shoes()
    hands(instrument())
    lectern()
    objects=flush()
    # Protect the silhouette: trim only the least visible rings and rolled seams.
    budgets={IRON:24000, SILK:11500, WIRE:11000, GILT:10800, FIDDLE:8100}
    for obj in objects:
        if obj.name in budgets:
            simplify(obj,budgets[obj.name])
    export('Serenade')
    if preview:
        grey()
        shot("serenade",(-.98,1.31,2.88),(-.23,.827,.0),1.98,(1140,1260),8)
        shot("violin",(-1.16,1.63,1.41),(-.317,1.341,.0),1.245,(1320,880),9)
        shot("strings",(.26,1.32,1.23),(-.31,1.27,.04),1.68,(1250,703),8)
        shot("reverse",(-.59,1.56,-2.63),(-.218,.858,.0),1.966,(852,950),6)

if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:]
    build(Path(args[0]),"preview" in args)
