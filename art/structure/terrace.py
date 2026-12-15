"""Front pair of open seats, flip-ups, aisle fittings and cast terrace.
Run with Blender 4.5 in background, --factory-startup -noaudio -P.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from fabricate import *
orange=('e94d16',0)
pumpkin=('f16021',0)
sienna=('9c2c0f',0)
black=('1b1b20',2)
coal=('34303a',2)
iron=('39404c',1)
zinc=('959da2',1)
graphite=('555968',1)
sheet=('788190',1)
inox=('babcbd',1)
oxide=('db551d',1)
enamel=('fbeedb',0)
cast=('aeaeb2',4)
rubber=('363538',2)
lum=('ffcb84',3)

def chair(name,hero=False,raised=False):
    a=Fabricate()
    res=64 if hero else 24
    circles=[(cos(i*tau/res),sin(i*tau/res)) for i in range(res)]
    def back(x,y):
        return .255+.11*(y-.52)-.046*(x/.25)**2-.011*max(0.,(.696-y)/.246)**2
    # A teardrop dome rolling into a squarer bottom, with a returned edge.
    def back_shell(profile,m):
        rings=[]
        for w,h,z,shade in profile:
            ring=[]
            for ca,sa in circles:
                x=w*signed(ca,.888 if sa>=0. else .557)*(1.+.037*sa)
                y=.684+h*signed(sa,.905 if sa>=0. else .545)
                ring.append(a.vertex((x,y,back(x,y)+z),m,shade))
            rings.append(ring)
        if hero:
            # The centre must follow the double curvature, even near the recess.
            for j in range(1,len(rings[0])//2):
                k=-j
                if j==1:
                    a.f.append((rings[0][0],rings[0][-1],rings[0][1]))
                    a.f.append((rings[-1][0],rings[-1][1],rings[-1][-1]))
                if j==len(rings[0])//2-1:
                    a.f.append((rings[0][j],rings[0][k],rings[0][j+1]))
                    a.f.append((rings[-1][j],rings[-1][j+1],rings[-1][k]))
                else:
                    a.f.append((rings[0][j],rings[0][k],rings[0][k-1],rings[0][j+1]))
                    a.f.append((rings[-1][j],rings[-1][j+1],rings[-1][k-1],rings[-1][k]))
            a.rings(rings,False)
        else:
            a.rings(rings)
    if hero:
        back_shell([(.025,.025,-.019,.8),(.24,.23,-.019,.67),(.255,.244,-.022,.88),
            (.26,.248,-.019,.9),(.264,.252,-.013,1),(.264,.252,-.009,1),
            (.263,.251,-.008,1),(.263,.251,-.006,.9),(.264,.252,-.005,1),
            (.263,.251,.011,1),(.26,.248,.021,1),(.251,.239,.027,.95),
            (.244,.23,.028,.95),(.226,.213,.026,.87),(.21,.198,.025,.85),(.02,.018,.02,.97)],black)
        back_shell([(.016,.016,-.040,1),(.046,.044,-.040,1),(.085,.079,-.04,1),
            (.129,.121,-.039,1),(.175,.166,-.039,1),(.205,.198,-.036,1),
            (.216,.207,-.036,1),(.22,.211,-.035,.95),(.222,.213,-.032,.81),
            (.224,.215,-.032,.83),(.227,.218,-.036,.984),(.233,.224,-.038,1),
            (.24,.231,-.037,1),(.246,.236,-.034,1),(.249,.238,-.029,1),
            (.25,.239,-.025,.92),(.248,.237,-.019,.79),(.242,.23,-.011,.68),
            (.02,.018,-.015,.82)],orange)
        # Elastomer seam, coloured retaining cord and recessed seat number enamel.
        back_shell([(.26,.248,-.009,.8),(.264,.252,-.008,.92),
                    (.264,.252,-.006,1),(.26,.248,-.005,.9)],sienna)
        pos=V((0.,.834,back(0.,.834)))
        up=V((0.,1.,.11)).normalized()
        facing=up.cross(X)
        for k,r,h,d,t,m in ((.039,.056,.034,.009,.0054,sienna),
                    (.044,.051,.030,.007,.0031,black),
                    (.047,.048,.027,.006,.0032,inox),
                    (.049,.045,.0245,.005,.0022,enamel)):
            a.plate(pos+k*facing,X,up,2*r,2*h,d,m,h,t,8)
        for sx in (-1,1):
            for y in (.553,.711):
                x=.174*sx
                p=V((x,y,back(x,y)-.0369))
                n=V((-.257*sx,.113,-1.)).normalized()
                a.lathe(p,n,[(0.,.016,.71),(.002,.016),(.006,.013),(.006,.009),(.003,.008,.7)],sienna,20)
                a.lathe(p+n*.004,n,[(0.,.008),(.001,.008),(.003,.0056),(.003,.003)],sheet,16)
                a.rod(p+.0069*n,p+.00736*n,.0031,black,6)
    else:
        back_shell([(.241,.232,-.014,.72),(.261,.25,-.011,.87),
                    (.26,.25,.012,1),(.248,.238,.024,.95),(.061,.052,.025,.85)],black)
        back_shell([(.038,.037,-.04,1),(.193,.182,-.039,1),(.241,.227,-.035,.94),
            (.249,.238,-.027,1),(.248,.237,-.01,.76),(.027,.024,-.017,.72)],orange)
        a.plate((0,.834,.246),X,Y,.093,.05,.01,enamel,.022,0.,2)
    # Two-part cushion. Handled only on the two open game seats.
    pivot=V((0,.411,.167))
    turn=Matrix.Rotation(1.284 if raised else 0.,3,'X')
    def rotated(p):
        return turn@(V(p)-pivot)+pivot
    def cushion(profile,m):
        rings=[]
        for y,w,d,z,shade in profile:
            ring=[]
            for ca,sa in circles:
                x=w*signed(ca,.483)*(1.+.027*sa)
                q=z-d*signed(sa,.465)
                h=y+.027*(x/.257)**4+.011*max(0.,q/.23)**3
                ring.append(a.vertex(rotated((x,h,q)),m,shade))
            rings.append(ring)
        a.rings(rings)
    if hero:
        cushion([(.365,.014,.025,.021,.78),(.364,.174,.159,.01,.9),(.36,.195,.184,.01,.85),
            (.36,.208,.196,.006,.86),(.364,.216,.209,.005,.92),(.377,.241,.229,0.,.96),
            (.391,.248,.243,0.,1),(.398,.2485,.244,0.,1),(.406,.247,.245,0.,1),
            (.41,.241,.243,0.,.75),(.412,.013,.01,0.,.66)],black)
        cushion([(.401,.013,.02,0.,.67),(.401,.243,.243,.0,.76),(.405,.249,.248,0.,.9),
            (.411,.252,.252,0.,1),(.422,.253,.254,0.,1),(.441,.251,.254,0.,1),
            (.451,.248,.25,0.,1),(.456,.244,.245,0.,1),(.459,.238,.239,0.,1),
            (.46,.225,.219,0.,1),(.458,.218,.212,0.,.95),(.457,.215,.209,0.,.88),
            (.459,.212,.206,0.,.98),(.461,.202,.193,0.,1),(.46,.19,.174,.001,1),
            (.459,.143,.136,.021,1),(.459,.093,.087,.021,1),(.459,.028,.035,.021,1)],orange)
        cushion([(.411,.251,.25,0.,.91),(.412,.253,.253,0.,1),(.415,.253,.253,0.,1),(.416,.251,.25,0.,.85)],sienna)
        for j in range(-4,5):
            x=.039*j
            a.plate((x,.36,.02),X,Z,.007,.29-.005*abs(j),.021,coal,.003,.0015,2)
    else:
        cushion([(.361,.154,.147,.012,.7),(.374,.223,.213,.006,.92),
            (.392,.246,.243,0.,1),(.411,.248,.245,0.,1),(.411,.112,.112,.0,.7)],black)
        cushion([(.408,.148,.142,.006,.74),(.410,.251,.251,0.,.94),(.448,.25,.249,0.,1),
            (.459,.234,.226,0.,1),(.46,.178,.169,.0,1),(.459,.025,.025,.0,1)],orange)
    a.beam((-.266,.29,.151),(.266,.29,.151),.068,.068,iron,Y,.009)
    for sx in (-1,1):
        n=X*sx
        x=sx*.185
        if hero:
            a.plate((x,.0045,.124),X,Z,.084,.257,.009,black,.023,.002)
            a.plate((x,.012,.124),X,Z,.077,.247,.013,zinc,.019,.002)
            for z in (.032,.213):
                a.bolt((x,.018,z),Y,.012,inox)
            a.beam((x,.018,.129),(x,.275,.161),.055,.067,iron,Z,.008)
            for d in (-1,1):
                a.beam((x,.018,.122+d*.073),(x,.133,.137+d*.02),.013,.018,sheet,Z)
            a.plate((x,.027,.124),X,Z,.068,.091,.022,graphite,.014,.004)
            a.plate((x,.257,.151),X,Z,.079,.087,.022,graphite,.014,.004)
            a.plate((x,.294,.118),X,Y,.071,.071,.019,graphite,.009,.003)
            a.bolt((x,.289,.108),-Z,.01,zinc)
        else:
            a.beam((x,.014,.129),(x,.279,.161),.055,.067,iron,Z)
            a.plate((x,.01,.124),X,Z,.074,.244,.022,sheet,.013,0.,1)
        x=sx*.259
        a.bend([(x,.291,.15),(x,.339,.15),(x,.396,.171),(x,.472,.198),
                (x,.509,.209),(.241*sx,.563,.214)],.021,iron,10 if hero else 6)
        center=pivot+sx*.242*X
        if hero:
            a.lathe(center,n,[(0,.044),(.007,.054),(.016,.059),(.026,.059),
                        (.034,.052),(.037,.045),(.037,.038),(.034,.036)],coal,26)
            a.lathe(center,n,[(.033,.036),(.0375,.036),(.042,.033),
                        (.042,.031),(.039,.029),(.037,.023)],zinc,24)
            a.lathe(center,n,[(.038,.023),(.041,.023),(.045,.018)],iron,20)
            a.bolt(center+.045*n,n,.011,inox,False)
            a.rod(center+.055*n,center+.056*n,.006,black,6)
            a.beam((x,.26,.150),(x,.324,.150),.048,.074,graphite,Z,.006)
            a.bolt((sx*.283,.29,.15),n,.011,zinc)
            for q in (-.148,-.007,.115):
                a.bolt((.216*sx,.37,q),-Y,.008,sheet)
        else:
            a.lathe(center,n,[(0,.049),(.029,.049),(.037,.043)],coal,10)
            a.rod(center+.037*n,center+.043*n,.023,zinc,8)
            # Fixed armrests on other places, no obstacle on the two landing seats.
            arm=V((sx*.277,.0,.0))
            a.bend([center,arm+V((0.,.505,.165)),arm+V((0,.604,.131)),arm+V((0,.63,.091))],.018,iron,6)
            a.plate(arm+V((0,.641,.004)),X,Z,.053,.281,.036,black,.024,.007,1)
    return a.mesh(name,32 if hero else 10)

def distant(name,fold):
    """Outer seats obscured by the standing rows: preserve the silhouette only."""
    a=Fabricate()
    for sx in (-1,1):
        a.beam((sx*.185,.018,.12),(sx*.185,.295,.141),.056,.067,iron)
        a.box((sx*.185,.014,.124),(.075,.03,.231),sheet)
        a.beam((sx*.248,.29,.151),(sx*.248,.55,.189),.042,.046,coal)
        a.beam((sx*.27,.396,.167),(sx*.27,.641,.082),.039,.044,iron)
        a.box((sx*.267,.637,.005),(.05,.037,.254),black)
    a.beam((-.259,.295,.146),(.259,.295,.146),.061,.067,iron)
    loops=[]
    for d,w,h,m in ((-.041,.224,.217,orange),(-.035,.243,.231,orange),
                 (-.021,.26,.25,black),(.016,.259,.248,black)):
        loop=[]
        for i in range(14):
            angle=tau*i/14.
            x=w*signed(cos(angle),.77)
            y=.684+h*signed(sin(angle),.76)
            z=.255+.113*(y-.52)-.046*(x/.25)**2+d
            loop.append(a.vertex((x,y,z),m))
        loops.append(loop)
    a.rings(loops)
    pivot=V((0,.411,.167))
    turn=Matrix.Rotation(1.284 if fold else 0.,3,'X')
    loops=[]
    for h,w,d,m in ((.365,.218,.204,black),(.398,.247,.244,black),
                   (.412,.25,.251,orange),(.458,.237,.231,orange)):
        loop=[]
        for i in range(12):
            angle=tau*i/12.
            x=w*signed(cos(angle),.42)
            z=-d*signed(sin(angle),.45)
            loop.append(a.vertex(turn@(V((x,h+.019*(x/.252)**4,z))-pivot)+pivot,m,.9))
        loops.append(loop)
    a.rings(loops)
    return a.mesh(name,0,1.22)
def guard():
    a=Fabricate()
    # Shielded low rail. Length between posts is 1.35 m. The .82 eye line must stay open.
    for y,r,m in ((.236,.0265,inox),(.115,.0145,zinc)):
        a.rod((-.675,y,0),(.675,y,0),r,m,16)
        a.lathe((0,y,0),X,[(-.048,r,.7),(-.044,r+.003),(-.028,r+.004),
            (-.025,r+.007),(.025,r+.007),(.029,r+.004),(.044,r+.003),(.048,r,.75)],sheet,16)
        a.bolt((0,y,r+.0055),Z,.0075,zinc,False)
        for s in (-1,1):
            a.rod((s*.036,y,0),(s*.039,y,0),r+.0046,iron,14)
    a.lathe((0,0,0),Y,[(.008,.022,.7),(.054,.022),(.056,.019),(.209,.019),(.218,.023)],sheet,14)
    a.plate((0,.005,0),X,Z,.151,.117,.012,black,.024,.002)
    a.plate((0,.018,0),X,Z,.145,.111,.018,graphite,.019,.003)
    a.lathe((0,0,0),Y,[(.027,.038,.7),(.034,.038),(.04,.035),(.049,.024),(.062,.023)],sheet,16)
    for sx in (-1,1):
        a.bolt((sx*.052,.027,0),Y,.0115,inox)
        a.beam((sx*.017,.158,0),(sx*.079,.219,0),.014,.018,graphite,Z,.003)
    a.box((0,.034,-.047),(1.346,.064,.016),iron,.006,.003)
    a.box((0,.064,-.047),(1.345,.012,.022),sheet,.004,.002)
    a.box((0,.037,-.037),(1.328,.018,.004),oxide,.005,.0015)
    return a.mesh("Barrier",24)
def castings():
    a=Fabricate()
    b=Fabricate()
    # Real expansion gaps between softened edges of precast units.
    for mid,depth,y0,y1 in ((.266,2.18,-.34,0.),(1.059,.85,-.012,.47),(1.548,.2,.447,.9315)):
        a.plate((0.,(y0+y1)*.5,mid),X,Z,1.197,depth,y1-y0,cast,.009,.007,3)
        a.plate((0.,(y0+y1)*.5,mid),X,Z,1.20,depth-.025,y1-y0-.024,cast,.003,.0015,2)
    # Tread nosing with three separate EPDM ridges, capped ends and screw seats.
    b.box((0,.442,.627),(1.196,.047,.016),iron,.008,.002)
    b.box((0,.456,.621),(1.193,.02,.012),sheet,.004,.002)
    b.plate((0,.468,.665),X,Z,1.196,.093,.008,zinc,.004,.0015,2)
    for z in (.632,.647,.662):
        b.plate((0,.472,z),X,Z,1.193,.011,.004,black,.004,.001)
    for sx in (-1,1):
        for x in (.191,.531):
            b.rod((x*sx,.442,.618),(x*sx,.442,.614),.007,sheet,8)
            b.rod((x*sx,.442,.614),(x*sx,.442,.6135),.004,black,6)
    b.plate((0,.013,.624),X,Z,1.198,.024,.024,iron,.003,.002)
    return a.mesh('Cast'),b.mesh("Nosings",16)
def step_marker():
    a=Fabricate()
    a.box((0,.177,.627),(.238,.112,.031),black,.025,.004,3)
    a.box((0,.177,.611),(.224,.105,.024),graphite,.023,.005,4)
    a.box((0,.179,.597),(.184,.072,.012),iron,.013,.003,2)
    a.box((0,.178,.59),(.163,.051,.007),lum,.01,.002,2)
    a.plate((0,.212,.585),X,Z,.193,.046,.006,zinc,.005,.002)
    for y in (.165,.181,.197):
        a.plate((0,y,.585),X,Z,.167,.017,.004,graphite,.002,.001,1, )
    for sx in (-1,1):
        a.bolt((sx*.1,.177,.599),-Z,.005,zinc,False)
    return a.mesh("Marker",24)
open_seat=chair('Perch',True)
stall=chair('RowSeat')
raised=chair('RaisedSeat',False,True)
rail=guard()
castings,nose=castings()
marker=step_marker()
outer=distant("Outer",False)
far=distant("Far",True)
save('Terrace')
outer.hide_render=True
far.hide_render=True
for ob in (rail,castings,nose,marker,raised,stall):
    ob.hide_render=True
clay('chair',(-.911,.938,-1.15),(0,.48,.0),66,1540)
clay('axle',(-.86,.393,-.40),(-.214,.235,.092),52,1320)
for ob in (rail,castings,nose,marker,raised,stall):
    ob.hide_render=False
def place(ob,loc):
    inst=ob.copy()
    inst.location=blender(loc)
    bpy.context.collection.objects.link(inst)
for i in range(-4,3):
    for ob in (castings,nose):place(ob,(i*1.2-.60,0,0))
for i in range(-8,5):
    place(raised,(.60*i,.47,1.19))
    if i>0:place(stall,(.60*i,0,0))
for i in range(-4,3):
    place(rail,(1.35*i+.675,0,-.724))
for i in range(-2,1):place(marker,(2.4*i-.60,0,0))
for ob in (castings,nose,rail,raised,stall,marker):ob.hide_render=True
clay('aisle',(-2.27,.83,.0),(.0,.29,.0),79,1680)
clay('posts',(-1.22,.518,-.34),(-.43,.101,-.646),61,1320)
