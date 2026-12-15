"""Portal, gallery, lyres and cut glass. Art direction based on docs/OPERA.md."""
from atelier import *

def leaf(o,start,tip,w,lift,c=GOLD,m=M,bend=0,n=6):
    # Concave side lobes around a raised midrib, tip curved away from the ground.
    a,b=A(start),A(tip)
    right=unit(A([b[1]-a[1],a[0]-b[0],0]))
    rows=[]
    for i in range(n):
        t=i/(n-1)
        s=max(.001,sin(pi*t))**.61
        center=(1-t)*a+t*b+right*bend*sin(pi*t)
        r=w*s*(.90+.10*cos(t*5*pi))
        rows.append([center+right*(r*x)+A([0,0,lift*(s*y+.31*t)]) for x,y in [(-1,0),(-.32,.42),(0,1),(.32,.43),(1,0)]])
    o.grid(m,col(c)*A([.68,.92,1.08,.94,.71])[None,:,None],rows)

def flower(o,p,r,m=M,c=GOLD,n=8):
    x,y,z=p
    for j in range(n):
        a=tau*j/n
        leaf(o,p,(x+r*cos(a),y+r*sin(a),z),r*.24,r*.23,c,m,n=4)
    o.oval(m,c,(x,y,z+.08*r),(.265*r,.265*r,.32*r),8,4)

def scroll(width=.8):
    o=Model('Rinceau')
    for s in [-1,1]:
        a=bez((0,-.116,0),(.38,.095,.013),(.16,.18,.011),(.13,.105,0),9)
        o.pipe(P,IVORY,a*A([s,1,1]),np.linspace(.025,.01,9),5)
        leaf(o,(.045*s,-.073,0),(.238*s,.11,0),.044,.042,IVORY,P,.033*s)
        leaf(o,(.132*s,-.016,0),(.369*s,.057,0),.043,.038,GOLD,M,-.04*s)
        leaf(o,(.091*s,-.045,0),(.335*s,-.103,0),.052,.049,IVORY,P,.015*s)
        o.oval(M,GOLD,(.398*s,-.011,.023),(.039,.075,.035),7,4)
        o.oval(P,IVORY,(.264*s,-.056,.017),(.03,.025,.02),6,3)
    flower(o,(0,.032,.016),.114,M,GOLD,7)
    return o

def lyre(o,pos,r):
    x,y,z=pos
    for s in [-1,1]:
        path=bez((0,-.45,0),(.6,-.4,.046),(.11,.35,.08),(.44,.55,.12),14)
        o.pipe(M,GOLD,path*A([s,1,1])*r+pos,np.linspace(.07,.031,len(path))*r,9)
        o.ring(M,GOLD,(x+s*.43*r,y+.572*r,z+.091*r),.06*r,.021*r,12)
        leaf(o,(x,y-r*.46,z),(x+s*r*.36,y+.07*r,z+.12*r),r*.079,r*.061,CORN,M,.125*r*s)
    for i in range(-3,4):
        o.pipe(M,GOLD,[(x+i*.056*r,y-.32*r,z),(x+i*.062*r,y+.405*r,z+.054*r)],.008*r,5)
    o.pipe(M,GOLD,[(x-.35*r,y+.405*r,z+.07*r),(x+.35*r,y+.405*r,z+.07*r)],r*.038,9)
    o.oval(M,GOLD,(x,y-.35*r,z),(.23*r,.096*r,.09*r),10,5)

def applique(o,x,y,z):
    # Wall plate, acanthus and five cast arms with opal chimneys.
    o.at((x,y,z))
    o.oval(M,BRONZE,(0,-.47,.05),(.241,.52,.11))
    for j in range(13):
        a=tau*j/13
        leaf(o,(0,-.47,.08),(.315*cos(a),-.47+.65*sin(a),.12),.065,.047)
    o.pipe(M,BRONZE,[(0,-1.02,.08),(0,.3,.16)],.052,9)
    for j in range(-2,3):
        dx=.346*j
        dy=.05-.12*abs(j)
        dz=.74-.147*abs(j)
        arm=bez((0,-.69,.13),(dx*.55,-.24,dz*.65),(dx*1.28,-.87,dz),(dx,dy,dz),16)
        o.pipe(M,GOLD,arm,np.linspace(.031,.018,16))
        o.loft(M,GOLD,[(-.136,.032),(-.054,.058),(-.027,.121),(-.006,.145),(.018,.144),(.024,.101),(.085,.062),(.119,.078)],(dx,dy,dz),14)
        o.loft(G,FIRE,[(.083,.062),(.14,.099),(.30,.105),(.392,.089),(.479,.04),(.515,.004)],(dx,dy,dz),12)
        if j:
            leaf(o,arm[6],arm[11]+A([.123*np.sign(j),.13,.052]),.055,.046)
            for k in [-1,1]:
                o.oval(X,'dca76e',(dx+k*.087,dy-.121,dz),(.025,.105,.025),5,4,False)
    flower(o,(0,-.678,.253),.165)
    o.reset()

def portal():
    o=Model('Mirror')
    o.block(P,'d6b794',(0,10.38,-.60),(29,4.76,1.1))
    for s in [-1,1]:
        o.block(P,'d5b491',(10.5*s,4.,-.6),(7.7,8.,1.1))
        o.block(D,'191326',(13.45*s,4.1,-5.7),(1.6,8.6,10.2))
    # Nested quirk, bead, ogee and torus profiles. Portal clears 13.28 x 7.08 m.
    for m,c,prof in [
        (P,IVORY,[(-.035,-.44),(-.035,.112),(-.02,.173),(0,.195),(.056,.199),(.084,.164),(.102,.157),(.14,.189)]),
        (M,GOLD,[(.137,.188),(.151,.226),(.177,.237),(.198,.216),(.207,.182)]),
        (P,IVORY,[(.201,.178),(.238,.164),(.304,.164),(.323,.155),(.35,.133),(.397,.123),(.413,.151),(.426,.19)]),
        (P,CORN,[(.426,.189),(.488,.195),(.502,.216),(.552,.26),(.572,.266)]),
        (M,GOLD,[(.569,.262),(.579,.288),(.611,.294),(.631,.27),(.642,.19)]),
        (P,PLUM,[(.639,.189),(.691,.178),(.944,.178),(.975,.19)]),
        (M,GOLD,[(.973,.19),(.99,.251),(1.042,.265),(1.055,.212)]),
        (P,IVORY,[(1.051,.193),(1.074,.167),(1.105,.161),(1.16,.241),(1.201,.267),(1.229,.321),(1.269,.324),(1.285,.404),(1.34,.404),(1.358,.383),(1.37,-.08)])]:
        o.cove(m,c,(0,3.55,0),13.3,8.9,prof)
    band=scroll()
    for i in range(-9,10):
        band.instance((i*.793,8.806,.207))
    for s in [-1,1]:
        for j in range(11):
            band.instance((7.456*s,.45+.793*j,.207),turn(roll=s*pi/2))
        flower(o,(7.47*s,8.806,.21),.151,P,IVORY)
        # Recessed fields and twin pilasters facing the house.
        x=10.95*s
        o.cove(P,IVORY,(x,6.17,-.05),4.47,5.22,[(0,0),(.021,.055),(.048,.075),(.073,.035),(.105,.066),(.148,.095),(.179,.084),(.2,0)])
        o.cove(M,GOLD,(x,6.17,-.05),4.22,4.98,[(0,0),(.013,.029),(.037,.022),(.047,.0)])
        o.cove(P,'eccea6',(x,5.997,-.051),2.52,2.77,[(0,0),(.059,.051),(.097,.066),(.118,0)])
        for div in [-1,1]:
            dx=x+div*2.613
            o.loft(P,'f7e2bb',[(.2,.31),(.34,.313),(.41,.234),(.52,.269),(.638,.249),(.68,.21),(8.44,.184),(8.56,.226),(8.65,.194)],(dx,0,.03),24,
                mod=lambda t,j,p:p*A([1+.055*cos(t*12),1,1+.055*cos(t*12)]))
            o.loft(M,GOLD,[(8.58,.199),(8.626,.225),(8.67,.202),(8.99,.274),(9.05,.34),(9.153,.34)],(dx,0,.03),16)
            for j in range(-2,3):
                leaf(o,(dx+j*.067,8.682,.235),(dx+j*.12,9.01,.36),.065,.078)
            o.block(P,IVORY,(dx,9.217,.104),(.752,.172,.71),.029)
            for k in [-1,1]:
                o.ring(M,GOLD,(dx+.247*k,9.002,.357),.079,.024,12)
        for h in [2.74,9.74]:
            o.block(P,'ae674a',(x,h,-.007),(5.84,.517,.142))
            for k in [-1,1]:
                o.block(P,IVORY,(x,h+.33*k,.109),(5.86,.107,.194),.028)
                o.block(M,CORN,(x,h+.248*k,.067),(5.86,.038,.187),.01)
            for j in range(-4,5):
                flower(o,(x+.591*j,h,.094),.18)
                o.ring(P,IVORY,(x+.591*j,h,.085),.216,.025,15,5)
        for dx in [-1,1]:
            path=bez((x+1.91*dx,8.31,.119),(x+1.21*dx,7.36,.119),(x+.733*dx,7.52,.146),(x,7.61,.14),19)
            o.pipe(M,BRONZE,path,.036)
            for j in range(1,len(path)):
                leaf(o,path[j-1],path[j]+A([-.066*dx,.11*(-1)**j,.029]),.067,.057)
            flower(o,path[0],.13)
        lyre(o,(x,7.912,.154),.807)
        applique(o,x,6.597,.112)
        # Paired panelled doors in the lower field.
        o.block(W,DARK,(x,1.09,.076),(1.912,2.205,.235),.037)
        o.cove(P,IVORY,(x,1.17,.162),1.868,2.26,[(0,0),(.04,.053),(.084,.049),(.138,.114),(.23,.129),(.255,-.237)])
        o.block(P,IVORY,(x,2.36,.255),(2.57,.14,.53),.03)
        for d in [-1,1]:
            for y in [.67,1.61]:
                o.cove(W,OAK,(x+.457*d,y,.18),.58,.613,[(0,0),(.04,.06),(.075,.067),(.11,0)])
            o.oval(M,GOLD,(x+.117*d,.948,.267),(.043,.079,.046))
    for k in [-1,1]:
        for j in range(2):
            h=9.395+j*.747
            o.block(P,IVORY,(k*4.141,h,.166),(8.283,.11,.47),.021)
            o.block(M,CORN,(k*4.141,h+.084,.183),(8.283,.029,.422))
        for j in range(24):
            dx=k*(.17+.342*j)
            o.block(P,CORN,(dx,9.895,.107),(.197,.341,.341),.028)
            o.block(M,GOLD,(dx,9.817,.272),(.148,.146,.055),.016)
        # A low relief frieze with a central pair of laurel branches.
        path=bez((.11*k,9.23,.424),(.7*k,9.05,.428),(1.86*k,9.173,.462),(2.46*k,9.542,.327),19)
        o.pipe(M,GOLD,path,np.linspace(.037,.012,len(path)))
        for j in range(2,len(path)):
            leaf(o,path[j-2],path[j]+A([.06*k,.121*(-1)**j,.054]),.074,.072)
    lyre(o,(0,9.247,.456),1.22)
    o.instance()
def chandelier():
    o=Model('Cascade')
    base=(0,10.067,5.23)
    rng=random.Random(631)
    ebony='523126'
    o.loft(M,BRONZE,[(-1.414,.015),(-1.381,.103),(-1.21,.119),(.04,.087),(.21,.158),(.3,.136),(.71,.091),(.95,.165),(1.04,.198),(1.12,.122),(1.16,.06),(2.28,.074),(2.42,.27),(2.52,.41)],n=24)
    for y,r in [(.263,.267),(.67,.218),(.773,.184),(1.587,.133),(2.113,.189)]:
        o.loft(M,GOLD,[(y-.045,.044),(y-.036,r*.92),(y,r),(y+.046,r*.9),(y+.072,.053)],n=24)
    for j in range(16):
        o.at((0,0,0),turn(tau*j/16))
        o.pipe(M,BRONZE,[(0,1.56,0),(0,1.08,.56),(0,.061,1.587)],.014,6)
        o.pipe(M,GOLD,[(0,.073,.083),(0,.037,1.56)],.015,6)
        for t in [.37,.817]:
            o.oval(M,BRONZE,(0,1.56-1.47*t,1.58*t),(.041,.045,.041),7,4)
        o.loft(M,ebony,[(-.337,.052),(-.302,.069),(-.25,.04),(-.21,.019),(-.091,.017),(-.074,.039),(-.037,.041),(.042,.026),(.082,.036)],(0,0,1.654),10)
        o.oval(G,'fff2cd',(0,-.334,1.654),(.042,.018,.042),8,4)
        o.pipe(M,GOLD,[(0,-.032,1.532),(0,-.032,1.667)],.027)
        o.oval(M,GOLD,(0,.032,1.662),(.024,.024,.021),8,4)
        o.pipe(M,ebony,[(0,-.095,1.546),(0,-.501,1.332),(0,-.909,.661)],.008,5)
    o.reset()
    for y,r in [(0,1.592),(-.91,.703)]:
        o.loft(M,ebony,[(y-.077,r-.024),(y-.068,r+.02),(y+.057,r+.023),(y+.061,r-.028),(y-.077,r-.024)],n=96)
        for off in [-.062,.062]:
            o.ring(M,GOLD,(0,y+off,0),r+.019,.012,96,6,False)
        for j in range(48 if y==0 else 24):
            o.at((0,0,0),turn(j*tau/(48 if y==0 else 24)))
            o.block(M,CORN,(0,y,r+.022),(.117,.032,.011))
            o.oval(G,'efb56f',(.092,y,r+.028),(.014,.014,.006),7,4)
    o.reset()
    # Loosely staggered, crimped crystal bead cages. Each bead has its own
    # table and bevel facets; strand links continue between the two bowls.
    for y,r,h,count,depth,flutes in [(0,1.565,.753,160,14,16),(-.91,.692,.285,80,7,10),(.89,.314,.632,56,4,8)]:
        rows=[]
        for k in range(depth+1):
            t=k/depth
            if y>.8:
                R=r+.201*t
                Y=y-h*t
            else:
                R=r*cos(1.158*t)
                Y=y-.187-h*sin(1.276*t)
            rows.append((R,Y))
        o.loft(D,'8e5940',[(yy+.032,rr*.962) for rr,yy in rows[::-1]],n=48)
        for j in range(count):
            angle=tau*j/count
            pulse=cos(flutes*angle)
            o.at((0,0,0),turn(angle))
            env=.989+.021*pulse
            if y<.1:
                rad=r*env
                o.loft(X,'f0d7b6',[(-.249,.004,.004),(-.209,.027,.024),(-.114,.024,.021),(-.043,.028,.022)],(0,y+.016*pulse,rad),5,smooth=False)
            for k,((r1,y1),(r2,y2)) in enumerate(zip(rows,rows[1:])):
                b=A([0,y1,r1*env])
                e=A([0,y2,r2*env])
                along=unit(e-b)
                out=np.cross(along,A([1,0,0]))
                w=(r1+r2)*pi*.48/count
                d=np.linalg.norm(e-b)*.487
                mid=(b+e)*.5
                dr=rng.uniform(-.22,.22)
                skew=unit(out+dr*along+A([rng.uniform(-.34,.34),0,0]))
                v=[]
                for x,u in [(-1,-1),(1,-1),(1,1),(-1,1)]:
                    v.append(mid+along*d*u+[w*x,0,0])
                for x,u in [(-1,-1),(1,-1),(1,1),(-1,1)]:
                    v.append(mid+along*d*.66*u+[w*.612*x,0,0]+out*(.01+.41*w*(1+skew[0]*x+dr*u)))
                v.append(mid-out*.023)
                tint=col('f5d4ac')*rng.uniform(.65,1.17)
                o.add(X,tint,v,[[4,7,6,5]]+[[i,i+4,4+(i+1)%4,(i+1)%4] for i in range(4)],smooth=False)
                o.add(X,tint*.81,v[:4]+[v[-1]],[[i,(i+1)%4,4] for i in range(4)],smooth=False)
    o.reset()
    o.loft(M,BRONZE,[(-1.441,.012),(-1.41,.054),(-1.384,.158),(-1.372,.192),(-1.34,.2),(-1.318,.181),(-1.294,.188)],n=32)
    o.ring(M,GOLD,(0,-1.379,0),.168,.017,32,7,False)
    for j in range(6):
        o.at((0,-1.407,0),turn(tau*j/6,pitch=-pi/2))
        leaf(o,(0,0,0),(0,.153,.008),.052,.014)
    o.instance(base)
    # Radial plaster canopy and concentric, stepped ceiling roses.
    o=Model('Ceiling')
    for radius,y in [(2.43,12.213),(2.056,12.179),(1.824,12.237),(10.157,12.425),(11.434,12.27)]:
        o.loft(P,IVORY,[(y+.23,radius+.19),(y+.093,radius+.13),(y+.031,radius+.076),(y,radius+.074),(y,radius-.07),(y+.054,radius-.11),(12.59,radius-.16)],(0,0,5.23),96)
        o.ring(M,CORN,(0,y,5.23),radius,.042,96,7,False)
    # Recessed tambour with four pierced ceiling grilles and a ceiling boss.
    o.loft(P,'cfab7a',[(12.451,1.93),(12.47,1.901),(12.494,.001)],(0,0,5.23),64)
    o.ring(M,CORN,(0,12.447,5.23),1.68,.041,64,5,False)
    o.loft(M,BRONZE,[(12.251,.11),(12.314,.184),(12.398,.322),(12.442,.38),(12.517,.41)],(0,0,5.23),32)
    for j in range(4):
        o.at((0,12.418,5.23),turn(tau*j/4+pi/4,pitch=pi/2))
        o.block(D,BRONZE,(0,.961,.003),(.458,.458,.046))
        o.cove(P,IVORY,(0,.961,0),.432,.432,[(0,0),(.03,.07),(.054,.031),(.08,-.061)])
        flower(o,(0,.961,.032),.18)
    for j in range(72):
        o.at((0,0,5.23),turn(tau*j/72))
        o.block(P,'eed4ad',(0,12.551,6.84),(.084,.145,8.802),.028)
        o.block(P,PLUM,(0,12.468,9.332),(.392,.089,.49),.022)
        o.block(P,IVORY,(0,12.422,9.332),(.329,.036,.426))
        o.oval(M,GOLD,(0,12.385,9.332),(.114,.071,.153),8,4)
        o.block(P,CORN,(0,12.424,10.971),(.314,.309,.468),.037)
        if j%6==0:
            o.loft(M,GOLD,[(11.989,.059),(12.013,.105),(12.118,.087),(12.176,.126)],(0,0,2.1))
            o.oval(G,FIRE,(0,11.917,2.1),(.083,.166,.083))
        o.at((0,12.336,5.23),turn(tau*j/72,pitch=-pi/2))
        leaf(o,(0,2.421,0),(0,2.991,0),.12,.172,IVORY,P)
        leaf(o,(0,2.431,.032),(.101,2.783,.109),.053,.063)
    o.instance()

def gallery():
    o=Model('Gallery')
    # Ellipse rail, rounded returns at both ends, real hollow reveal under the lip.
    span=1.892
    pts=[A([8.914*sin(a),0,6.1+11.36*cos(a)]) for a in np.linspace(-span,span,132)]
    for s in [-1,1]:
        k=0 if s<0 else -1
        tail=bez(pts[k],pts[k]+A([-.467*s,0,-1.36]),(11.873*s,0,1.078),(14.36*s,0,1.107),18)
        if s<0:pts=list(tail[:0:-1])+pts
        else:pts+=list(tail[1:])
    pts=A(pts)
    norms=A([unit([-v[2],0,v[0]]) for v in np.gradient(pts,axis=0)])
    def rail(m,c,profile):
        o.grid(m,c,[pts+d*norms+[0,y,0] for d,y in profile],flip=True)
    rail(P,IVORY,[(2.212,4.504),(2.212,4.11),(.34,4.11),(.31,4.063),(.14,4.038),(-.019,4.103),(-.038,4.149),(-.042,4.19),(.018,4.204),(.021,4.253),(-.029,4.29),(-.044,4.356),(.033,4.411),(.011,4.676),(-.049,4.747),(-.065,4.782),(.003,4.815),(.01,5.234),(-.052,5.296),(-.049,5.37),(.33,5.37),(.31,4.503),(2.212,4.504)])
    rail(P,'9a4335',[(.004,4.382),(-.004,4.651)])
    for d,y in [(-.048,4.166),(-.011,4.343),(-.01,4.681),(-.036,4.768),(-.043,5.276),(-.052,5.349)]:
        rail(M,GOLD,[(d+.049,y-.026),(d,y-.022),(d-.026,y),(d,y+.024),(d+.031,y+.027)])
    rail(V,WINE,[(.19+.23*cos(t),5.383+.094*sin(t)) for t in np.linspace(pi,-pi,18)])
    rail(M,CORN,[(-.065,5.359),(-.069,5.377),(-.031,5.389)])
    a=distances(pts)
    def frame(s):
        p=A([np.interp(s,a,pts[:,i]) for i in range(3)])
        ang=atan2(np.interp(s,a,norms[:,0]),np.interp(s,a,norms[:,2]))
        return p,turn(ang+pi)
    for i in range(69):
        p,r=frame((i+.5)*a[-1]/69)
        o.at(p,r)
        o.oval(M,BRONZE,(0,5.026,.018),(.132,.177,.045),11,4)
        o.ring(M,GOLD,(0,5.026,.058),.141,.017,16,5)
        if i%2==0:
            o.oval(G,FIRE,(0,5.026,.073),(.101,.098,.096),10,5)
            o.loft(M,GOLD,[(-.111,.031),(-.094,.071),(-.066,.062)],(0,5.026,.075),9)
        else:
            for j in range(-2,3):
                w=.021*j
                o.pipe(P,CORN,[(w-.063,4.939,.066),(w+.063,5.113,.066)],.006,4)
                o.pipe(P,CORN,[(w+.063,4.939,.066),(w-.063,5.113,.066)],.006,4)
        flower(o,(0,4.252,.006),.073,M,GOLD,6)
    scrollwork=scroll()
    for j in range(61):
        p,r=frame((j+.5)*a[-1]/61)
        scrollwork.instance(p+[0,4.531,.028],r@np.diag([a[-1]/(61*.8),.768,.787]))
    o.instance()
    # Engaged columns, arch mouldings and a plinth for sculpted portrait heads.
    o=Model('Niche')
    o.block(P,'dbba91',(0,8.314,-.264),(1.308,7.928,.432))
    o.block(P,IVORY,(0,6.943,.097),(1.332,.188,.538),.035)
    o.block(M,CORN,(0,6.782,.137),(1.32,.07,.533))
    o.block(P,'b69675',(0,6.415,-.071),(1.32,.484,.133))
    o.cove(P,IVORY,(0,6.429,.019),.871,.243,[(0,0),(.021,.046),(.047,.036),(.074,.006)])
    o.block(V,CLARET,(0,8.262,-.063),(.762,2.184,.134))
    arch=[(.383*sin(t),9.35+.383*cos(t),.007) for t in np.linspace(-pi/2,pi/2,21)]
    o.grid(V,CLARET,[[(-.383+.766*i/20,9.341,.007) for i in range(21)],arch],flip=True)
    for d,r,m,c in [(.385,.043,P,IVORY),(.452,.025,M,CORN),(.483,.021,P,IVORY)]:
        arc=[(-d,7.14,.033)]+[(d*sin(t),9.35+d*cos(t),.033) for t in np.linspace(-pi/2,pi/2,19)]+[(d,7.14,.033)]
        o.pipe(m,c,arc,r)
    o.block(P,IVORY,(0,7.71,.067),(.452,1.408,.228),.025)
    o.block(P,'b8976f',(0,7.753,.203),(.259,.998,.041))
    o.block(P,IVORY,(0,8.387,.134),(.619,.114,.349),.025)
    o.oval(P,IVORY,(0,8.593,.124),(.288,.194,.155),12,7)
    o.loft(P,IVORY,[(8.44,.165),(8.57,.196),(8.771,.096),(8.829,.105)],(0,0,.123))
    for k in [-1,1]:
        leaf(o,(.105*k,8.631,.225),(.18*k,8.465,.224),.055,.046,IVORY,P)
        o.pipe(M,BRONZE,bez((.212*k,8.313,.254),(.175*k,8.073,.254),(.075*k,8.073,.254),(0,8.128,.254),7),.018,5)
    o.loft(P,IVORY,[(6.971,.189),(7.001,.211),(7.12,.211),(7.172,.153),(9.919,.127),(9.968,.168),(10.031,.176)],(.607,0,.118),12)
    o.loft(M,CORN,[(9.948,.135),(10.037,.148),(10.205,.211),(10.246,.234),(10.293,.215)],(.607,0,.118),12)
    for j in range(-2,3):
        leaf(o,(.607+j*.03,9.974,.24),(.607+j*.084,10.196,.29),.041,.039)
    o.block(P,IVORY,(.607,10.372,.118),(.524,.152,.532),.021)
    for y,h,d in [(10.5,.112,.51),(10.84,.041,.59),(11.073,.067,.65),(11.273,.268,.812),(11.51,.112,.97)]:
        o.block(P,IVORY,(0,y,.098),(1.32,h,d))
    o.oval(G,FIRE,(.607,10.675,.241),(.111,.177,.133))
    for j in range(-20,21):
        a=j*.089
        o.instance((13.26*sin(a),0,6.1+14.054*cos(a)),turn(a+pi))
    # Padded rim directly under the player's lens. Curved wooden apron and piping.
    o=Model('Parapet')
    def edge(y,z):
        return A([(x,y,z+.016*x*x) for x in np.linspace(-2.39,2.39,53)])
    o.grid(P,IVORY,[edge(y,z) for z,y in [(-.525,-1.532),(-.525,-.699),(-.577,-.666),(-.954,-.666),(-.964,-1.523)]])
    o.grid(V,'86102a',[edge(-.601+.081*sin(t),-.816+.172*cos(t)) for t in np.linspace(-pi,pi,29)])
    for z,y in [(-.822,-.519),(-.734,-.527),(-.948,-.551)]:
        o.pipe(V,'b72b39',edge(y,z),.005,7)
    for i in range(71):
        x=(i-35)*.063
        o.oval(M,GOLD,(x,-.530,-.719+.016*x*x),(.005,.005,.005),6,4)
    for s in [-1,1]:
        o.block(P,IVORY,(s*2.176,-1.135,1.619),(.408,1.101,4.921),.043)
        o.block(V,WINE,(s*2.176,-.565,1.619),(.496,.185,4.922),.071)
    o.block(W,DARK,(0,-1.581,1.411),(4.769,.243,4.747),.024)
    for z,y,r in [(-.962,-.698,.022),(-.981,-.812,.016),(-.983,-1.297,.036),(-.981,-1.446,.021),(-.961,-1.551,.027)]:
        o.pipe(M,GOLD,edge(y,z),r)
    o.grid(P,PLUM,[edge(-1.315,-.976),edge(-1.45,-.976)])
    for i in range(-5,6):
        x=i*.417
        z=-.984+.016*x*x
        o.ring(M,CORN,(x,-1.064,z),.113,.016,14,5)
        o.oval(G,FIRE,(x,-1.064,z),(.081,.081,.071),9,5)
        o.oval(M,GOLD,(x,-1.36,z),(.085,.061,.041),7,4)
    for k in [-1,1]:
        o.pipe(P,IVORY,bez((1.91*k,-1.553,-.836),(1.91*k,-1.613,.716),(1.91*k,-2.671,1.517),(1.91*k,-2.733,3.407),15),.137,8)
    o.block(P,IVORY,(0,-1.809,1.831),(4.706,.465,3.377),.061)
    o.block(P,IVORY,(0,-2.148,2.31),(4.495,.362,2.816),.046)
    o.block(M,CORN,(0,-1.744,1.758),(4.731,.057,3.448),.016)
    o.instance((4.35,7.23,15.63),turn(.246))

    # Orchestra-level panels and exits beneath the circle.
    o=Model('Returns')
    o.block(P,'d4b992',(0,1.993,-.16),(3.68,4.476,.217))
    o.cove(P,IVORY,(0,1.813,-.064),3.238,2.901,[(0,.0),(.037,.067),(.076,.043),(.12,.081)])
    o.block(W,DARK,(0,1.474,.018),(1.816,2.957,.188),.033)
    o.cove(P,'e6c48c',(0,1.49,.129),1.84,2.961,[(0,0),(.066,.082),(.128,.096),(.162,-.081)])
    for k in [-1,1]:
        o.cove(W,OAK,(k*.46,1.815,.162),.613,1.747,[(0,0),(.048,.073),(.101,.032)])
        o.oval(M,GOLD,(.119*k,1.21,.246),(.049,.071,.042),7,4)
        o.block(M,CORN,(k*1.472,2.021,.014),(.073,2.41,.148),.023)
    o.block(P,IVORY,(0,3.407,.096),(3.629,.146,.56),.031)
    o.block(M,CORN,(0,3.536,.186),(3.629,.059,.361),.016)
    o.oval(G,FIRE,(0,3.744,.198),(.198,.13,.166),10,5)
    for s in [-1,1]:
        for n in range(5):
            o.instance((13.191*s,0,2.171+3.625*n),turn(-s*pi/2))
    for n in range(-3,4):
        o.instance((n*3.615,0,20.056),turn(pi))

def portraits():
    # Reuse the CC0 company heads as stone studies. Avoid a second import of
    # their materials. Only the two reduced casts go into the gallery library.
    existing=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'memory/opera/company.glb'))
    portraits=[]
    for number in [1,3]:
        mesh=bpy.data.objects['Head'+str(number)].data.copy()
        mesh.materials.clear()
        mesh.name='Plaster_Portrait'+str(number)
        colors=mesh.color_attributes.active_color
        colors.data.foreach_set('color_srgb',np.tile(np.array([1.,.948,.843,1.],np.float32),len(colors.data)))
        colors.name='Enamel'
        portraits.append(mesh)
    for obj in set(bpy.data.objects)-existing:
        bpy.data.objects.remove(obj,do_unlink=True)
    for mesh in list(bpy.data.meshes):
        if mesh.users==0 and mesh not in portraits:
            bpy.data.meshes.remove(mesh)
    for j in range(-20,21):
        a=j*.089
        mesh=portraits[j%2]
        obj=bpy.data.objects.new(mesh.name,mesh)
        bpy.context.scene.collection.objects.link(obj)
        p=A((13.26*sin(a),0,6.1+14.054*cos(a)))+turn(a+pi)@[0,8.921,.168]
        trans=Matrix.Translation(Vector(p))
        rotation=Matrix(turn(a+pi+.206*sin(.647*j))).to_4x4()
        obj.matrix_world=BL@trans@rotation@Matrix.Scale(1.47,4)@BL.inverted()
