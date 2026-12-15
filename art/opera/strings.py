"""Orchestra and stalls. Props use the Y-up company.py grip coordinates."""
from atelier import *
from house import leaf,flower
PEARL='efe1b8'
EBONY='241825'

def square(t):
    return np.sign(t)*abs(t)**.31

def seats():
    o=Model('KitArmchair')
    # Bent plywood shell, trapezoid cushion, tucked seam across the lumbar.
    def back(t,y,w,d):
        u=np.sign(sin(t))*abs(sin(t))**.61
        y+=max(.0,y-.807)*(.13-.161*u*u)
        z=.175+.165*(y-.45)-.035*u**2+d*square(cos(t))
        return A([u*w,y,z])
    rows=[]
    for y,w,d in [(.159,.212,.009),(.174,.236,.029),(.497,.247,.053),(.746,.253,.061),(.779,.255,.057),(.866,.251,.061),(.902,.242,.043),(.915,.22,.025)]:
        rows.append([back(tau*i/16,y,w,d) for i in range(16)])
    o.grid(V,A([.51,.64,.79,.87,.72,.95,1.08,.97])[:,None,None]*col('a12033'),rows,True)
    # Piping around the upper roll, enclosed back below the frame.
    o.pipe(V,'c03239',A(rows[-2]+[rows[-2][0]]),.005,4)
    for k in [0,-1]:
        o.grid(V,'9d2037',[rows[k],np.tile(np.mean(rows[k],axis=0),[16,1])],True,flip=k==0)
    for s in [-1,1]:
        o.pipe(V,'b73439',[back(s*1.17,y,w,d) for y,w,d in [(.274,.215,.039),(.497,.247,.053),(.746,.253,.061),(.779,.255,.057),(.866,.251,.061),(.902,.242,.043)]],.0045,4)
    o.loft(V,'94142a',[(.343,.206,.187),(.349,.236,.22),(.407,.248,.232),(.435,.235,.213),(.439,.166,.167),(.44,.0001,.0001)],(0,0,-.055),12,
        mod=lambda t,j,p:A([square(sin(t))*[.206,.236,.248,.235,.166,.0001][j],p[1]+(.0 if j>4 else .018)*cos(t),square(cos(t))*[.187,.22,.232,.213,.167,.0001][j]]))

    o.pipe(V,'bc2934',[(.24*square(sin(a)),.416+.018*cos(a),-.055+.23*square(cos(a))) for a in np.linspace(0,tau,13)],.005,4)
    for s in [-1,1]:
        x=s*.252
        o.pipe(W,'6e2d22',[(x,.003,.121),(x,.055,.12),(x,.362,.137),(x,.593,.158),(x,.781,.161),(x*.95,.854,.179)],[.019,.02,.028,.021,.015,.01],5)
        o.block(W,'612325',(s*.23,.177,-.019),(.035,.353,.145))
        o.block(M,BRONZE,(s*.23,.027,-.019),(.066,.054,.184))
        o.pipe(W,'7c3523',bez((x,.354,-.135),(x,.525,-.296),(x,.577,-.126),(x,.598,.103),7),[.012,.021,.026,.023,.021,.02,.023],6)
        o.pipe(W,'bc6b36',[(x,.566,-.238),(x,.589,-.224),(x,.599,-.183),(x,.614,.105),(x,.604,.168)],[.006,.026,.032,.029,.022],7)
        o.oval(M,GOLD,(x,.482,.149),(.019,.019,.019),6,3)
    o.oval(M,CORN,(0,.859,.303),(.033,.021,.008),8,3)
    o.instance()

def pit():
    o=Model('Fosse')
    # Recessed parquet and raised conductor's rostrum.
    o.block(W,'4d2a27',(0,-.243,1.947),(26.733,.132,4.511))
    o.block(W,'7e442b',(0,-.087,1.94),(.743,.179,.657),.018)
    o.block(M,CORN,(0,.001,1.94),(.749,.018,.664),.004)
    o.block(D,'211924',(0,.017,1.94),(.798,.029,.707),.009)
    # Continuous handrail and joinery along the actual ellipse.
    angles=np.linspace(-pi/2,pi/2,121)
    pts=A([[7.34*sin(a),0,.15+3.88*cos(a)] for a in angles])
    n=A([unit([sin(a)/7.34,0,cos(a)/3.88]) for a in angles])
    def rail(m,c,profile):
        o.grid(m,c,[pts+d*n+[0,y,0] for d,y in profile])
    rail(W,'9f512b',[(-.095,-.08),(-.097,.922),(-.062,.968),(.121,.961),(.126,.101),(.085,-.067)])
    rail(W,'b77447',[(.178,.01),(.178,.065),(.167,.096),(.156,.151),(.123,.167)])
    rail(W,'c68649',[(.113,.813),(.136,.876),(.168,.91),(.167,.929),(.18,.941),(.18,.966),(.173,.986),(.162,.993),(-.117,.99),(-.143,.974),(-.146,.925),(-.089,.927)])
    for d,y in [(.178,.113),(.18,.965),(.142,.885)]:
        rail(M,CORN,[(d-.005,y-.011),(d+.005,y),(d-.005,y+.011)])
    # Raised oak octagons, mitred inset and turned fillets.
    for j in range(40):
        a,b=angles[3*j],angles[3*j+3]
        p,q=pts[3*j],pts[3*j+3]
        axis=unit(q-p)
        w=np.linalg.norm(q-p)
        o.at((p+q)/2,turn(-atan2(axis[2],axis[0])))
        o.block(W,'b27445',(-w/2,.488,.128),(.053,.761,.072),.008)
        o.cove(W,'c08250',(0,.493,.137),w*.738,.568,[(0,0),(.009,.013),(.018,.021),(.041,.02),(.049,-.018)])
        rows=[]
        for r,z in [(.0,.143),(.87,.147),(.966,.161),(1.,.162),(1.054,.129)]:
            rows.append([(sin(t)*w*.327*r,.493+.255*cos(t)*r,z) for t in (tau*np.arange(8)/8+pi/8)])
        o.grid(W,A([.95,1.05,1.13,.97,.72])[:,None,None]*col('b56a3e'),rows,True,smooth=False)
    o.reset()
    # Full-depth stage apron with brass edge, pleated front and hooded footlights.
    o.block(W,'7a4538',(0,.292,.061),(15.008,.678,.491),.037)
    o.block(V,WINE,(0,.781,.223),(13.28,.346,.347),.044)
    o.block(M,BRONZE,(0,.933,.352),(13.28,.027,.087))
    o.block(W,OAK,(0,.935,.291),(13.28,.089,.242),.014)
    for i in range(-16,17):
        x=.39*i
        o.loft(M,'5e382c',[(.977,.077,.055),(.998,.071,.049),(1.01,.058,.044)],(x,0,.273),8)
        o.oval(G,FIRE,(x,1.021,.247),(.04,.023,.032),8,4)
        o.grid(M,BRONZE,[[(x+dx,1.008+.038*sin(t),.27+.055*cos(t)) for dx in [-.062,.062]] for t in np.linspace(-.31,1.45,7)])
    # A harp and two pedal timpani add contrasting profiles at the outer desks.
    harp(o,(-4.846,-.059,1.683))
    for j in range(2):
        o.at((4.301+.754*j,-.076,1.353))
        r=.36-.038*j
        o.loft(M,'bc633a',[(.18,.047),(.203,.141),(.31,r*.821),(.538,r),(.63,r),(.666,r+.021),(.69,r+.023)])
        o.loft(D,IVORY,[(.678,r),(.682,.003)],n=18)
        o.ring(M,GOLD,(0,.697,0),r+.004,.014,18,6,False)
        for k in range(8):
            a=tau*k/8
            x,z=sin(a)*r,cos(a)*r
            o.pipe(M,BRONZE,[(x,.681,z),(x*.813,.322,z*.813),(x*.324,.101,z*.324)],.013,5)
            if k%2:
                o.pipe(M,EBONY,[(x,.478,z),(x*.889,.079,z*.889)],.024,6)
    o.instance()

def harp(o,p):
    o.at(p,turn(-.37))
    o.block(W,OAK,(0,.084,.013),(.782,.183,.401),.038)
    o.loft(M,GOLD,[(.153,.125),(.23,.129),(.263,.074),(.299,.089),(.364,.064),(.887,.043),(1.576,.052),(1.608,.08),(1.641,.071),(1.758,.113),(1.811,.134),(1.853,.078)],(-.369,0,0),14,lambda t,k,v:v*A([1+.055*cos(7*t),1,1+.055*cos(7*t)]))
    for h in [.296,1.61,1.769]:
        o.ring(M,CORN,(-.369,h,0),.087,.015,13,6,False)
    crown=np.vstack([bez((-.369,1.741,0),(-.124,1.917,0),(.034,1.223,0),(.275,1.344,0),17),bez((.275,1.344,0),(.431,1.422,0),(.587,1.471,0),(.662,1.565,0),9)[1:]])
    o.pipe(W,'c47c37',crown,.066,9)
    o.pipe(M,GOLD,crown+[0,.033,.052],.018)
    o.pipe(M,CORN,crown+[0,-.027,.058],.008)
    o.loft(W,OAK,[(.108,.164,.236,0,.112),(.384,.139,.174,0,.174),(1.229,.063,.071,0,.571),(1.579,.052,.059,0,.664)],n=12)
    o.pipe(M,GOLD,[(0,.16,.057),(.601,1.519,.057)],[.035,.013])
    for j,x in enumerate(np.linspace(-.308,.526,36)):
        y=np.interp(x,crown[:,0],crown[:,1])
        o.pipe(M,'cf6c38' if j%7==0 else PEARL,[(x,.143+max(x,0)*2.301,.035),(x,y,.035)],.0046 if j%7==0 else .0027,4)
        o.oval(M,GOLD,(x,y,.066),(.011,.013,.018),5,3)
    for k in [-1,1]:
        flower(o,(-.363,1.718,k*.093),.104)

def desk():
    o=Model('KitStand')
    o.block(D,EBONY,(0,.381,-.045),(.382,.064,.385),.022)
    o.pipe(M,'54484b',[(0,0,-.05),(0,.386,-.05)],.034,7)
    o.instance()
    o=Model('KitScore')
    o.pipe(M,'4f4551',[(0,.043,.406),(0,.471,.406),(0,.538,.401),(0,.769,.465)],[.017,.017,.01,.01],7)
    o.loft(M,GOLD,[(.462,.018),(.475,.024),(.511,.021),(.519,.015)],(0,0,.406),8)
    for k in [-1,1]:
        o.pipe(M,EBONY,[(0,.138,.416),(k*.158,.047,.441)],.013,5)
    o.at((0,.843,.474),turn(pitch=.728))
    o.block(D,'211d2b',(0,.008,0),(.451,.313,.021),.009)
    o.block(W,'584036',(0,-.145,-.028),(.469,.019,.072),.006)
    o.block(M,'766044',(0,.143,.016),(.417,.017,.016))
    o.pipe(M,BRONZE,[(0,.145,.024),(0,.205,-.015),(0,.188,-.094)],.007,5)
    o.pipe(M,'48363a',[(-.068,.183,-.098),(.068,.183,-.098)],.016,7)
    o.pipe(G,'ffdda2',[(-.054,.172,-.092),(.054,.172,-.092)],.006,5)
    for sign in [-1,1]:
        o.grid('Score','fff5cc',[[[sign*x,y,-.021-.014*sin(17*x)] for x in np.linspace(.001,.205,7)] for y in [-.122,.145]],flip=sign>0)
    o.instance()

def instruments():
    desk()
    o=Model('KitStrad')
    # Matched ribs, overhanging spruce plates and recessed purfling line.
    widths=[(0,.009),(.007,.038),(.018,.064),(.033,.083),(.053,.098),(.081,.102),(.103,.097),(.117,.089),(.127,.083),(.132,.088),(.138,.072),(.149,.061),(.167,.054),(.187,.055),(.203,.066),(.209,.077),(.214,.073),(.229,.082),(.246,.084),(.268,.077),(.282,.063),(.293,.043),(.299,.021),(.301,.005)]
    profile=A(widths+[(y,-w) for y,w in widths[::-1]])
    for s in [-1,1]:
        rows=[]
        for r,z in [(.008,.028),(.64,.024),(.89,.018),(.92,.018),(.97,.02),(1,.019),(1,.015),(.952,.015),(.951,.0001)]:
            rows.append([(w*r,.151+(y-.151)*r,z*s) for y,w in profile])
        color=col('c56526')*A([1.13,1.08,.844,.436,1.08,1.12,.96,.78,.62])[:,None,None]
        o.grid(W,color,rows,True,flip=s==1)
    o.pipe(W,'bf6836',[(0,.267,0),(0,.299,.013),(0,.443,.021),(0,.472,.014)],[.024,.016,.012,.014],8)
    o.pipe(D,EBONY,[(0,.168,.034),(0,.304,.036),(0,.426,.04)],[.019,.015,.013],7)
    o.pipe(D,EBONY,[(0,.007,.023),(0,.024,.024),(0,.08,.037)],[.004,.008,.016],7)
    o.oval(D,'38262a',(-.045,.019,.027),(.039,.023,.009),10,4)
    for s in [-1,1]:
        o.pipe(W,PEARL,[(.017*s,.128,.024),(.013*s,.128,.047),(0,.128,.052)],[.004,.004,.003],5)
        path=bez((.043,.101,.027),(.056,.123,.027),(.032,.16,.027),(.036,.174,.027),8)*[s,1,1]
        o.pipe(D,'281619',path,[.004,.003,.001,.002,.003,.002,.001,.0035],4)
        o.pipe(D,'281619',[(.026*s,.141,.027),(.049*s,.137,.027)],.0015,4)
    # Ebony nut, pegbox and individual strings returned onto each pin.
    o.block(D,EBONY,(0,.427,.044),(.023,.007,.016),.002)
    o.block(W,OAK,(0,.446,.016),(.025,.056,.016),.003)
    for s in [-1,1]:
        o.pipe(W,OAK,[(.012*s,.425,.036),(.012*s,.449,.031),(.009*s,.478,.019)],[.005,.004,.004],6)
    for j in range(4):
        x=(j-1.5)*.0046
        o.pipe(M,'f8dfac',[(x,.076,.044),(x,.128,.054),(x*.71,.427,.052),(x*.71,.435+.011*j,.023)],.00084,3)
        s=1 if j%2 else -1
        height=.435+j*.011
        o.pipe(D,EBONY,[(0,height,.021),(s*.023,height,.021),(s*.028,height,.021)],[.003,.003,.007],5)
        o.oval(D,EBONY,(s*.03,height,.021),(.005,.007,.006),6,3)
    o.oval(W,OAK,(0,.488,.018),(.017,.018,.018),9,5)
    for s in [-1,1]:
        scroll=[(s*(.011+.008*t),.488+.017*(1-t)*sin(t*8.15),.018+.017*(1-t)*cos(t*8.15)) for t in np.linspace(0,1,16)]
        o.pipe(W,'df8048',scroll,.0038,6)
    o.instance()
    o=Model('KitBow')
    o.pipe(W,'b66935',bez((-.326,-.115,0),(-.116,-.032,0),(.143,.124,0),(.28,.164,0),11),np.linspace(.005,.0028,11),6)
    o.pipe(D,PEARL,[(-.29,-.116,0),(.283,.148,0)],.0026,4)
    o.pipe(D,EBONY,[(-.323,-.119,0),(-.275,-.096,0)],.01,6)
    o.pipe(W,PEARL,[(.28,.164,0),(.284,.146,0)],[.004,.002],4)
    o.instance()

def review(shoot):
    # Shift library pieces only for the close-up inspection session.
    objs=[o for o in bpy.context.scene.objects if '_Kit' in o.name]
    before={o:o.hide_render for o in bpy.context.scene.objects}
    for o in bpy.context.scene.objects:
        if o.type=='MESH':
            o.hide_render=True
    for o in objs:
        if 'KitArmchair' in o.name:
            o.hide_render=False
    shoot('fauteuil',(.97,1.016,-1.426),(0,.464,.014),38)
    shoot('dossier',(-.891,.814,1.211),(0,.513,.014),44,True)
    for o in objs:
        o.hide_render='KitScore' not in o.name
    shoot('pupitre',(.612,1.346,-.281),(0,.789,.461),32)
    for o in objs:
        o.hide_render='KitStrad' not in o.name
    shoot('violon',(.426,.236,.749),(0,.241,.001),39)
    shoot('vernis',(.426,.236,.749),(0,.241,.001),39,True)
    for o,val in before.items():
        o.hide_render=val
    shoot('harpe',(-3.523,1.748,4.384),(-4.759,.933,1.811),39)
    shoot('fosse',(5.03,4.277,9.41),(0,1.17,2.1),29)
