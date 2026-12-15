"""Snowcloth flats, lit paper ice crystals and cut birches for the winter ballet."""
from atelier import *

def pine(o,x,z,h,rng):
    # Five pitched wings on each tier. Snow lies along their ridges.
    y=.978
    o.pipe(SL,'30476a',[(x,y,z),(x,y+h,z)],[h*.028,.006],5)
    tiers=13 if h>1.5 else 6
    for k in range(tiers):
        t=k/tiers
        width=h*(.221-.178*t)*rng.uniform(.83,1.034)
        for j in ([0,1,2,4,5] if h>1.5 else [0,2,4]):
            a=tau*(j+.19*k)/6
            o.at((x,y+h*(.12+t*.808),z),turn(a))
            rows=[]
            for q in range(6):
                v=q*.2
                extent=width*(.063+.49*v**.72)
                base=-h*(.037*v+.071*(1-t)*sin(.5*pi*v))
                rows.append([(u*extent,base-h*.054*abs(u)*(.48+v*.75),v*width+(.08*h*(1-t)+.014)*rng.uniform(-1,.11)*abs(u)) for u in (-1,-.38,0,.38,1)])
            c=col('3b5076')*rng.uniform(.65,1.226)
            shade=A([.48,.78,1.569,.87,.49])[None,:,None]
            o.grid(SL,c*shade,rows,flip=True)
            if j<3 and k%3!=1:
                snow=A(rows)[:,1:4].copy()
                snow[:,:,1]+=.019
                o.grid(SL,col('99b9d1')*A([.74,1.05,.72])[None,:,None],snow,flip=True)
            if k%2==0 and j<3 and h>1.5:
                o.oval(G,'ffe2a1',rows[-1][-2],(.016,.022,.016),5,3)
        o.reset()

def silver(o,x,z,h,direction,rng):
    foot=A([x,.966,z])
    trunk=[foot]
    for k in range(20):
        trunk.append(trunk[-1]+[direction*rng.uniform(-.041,.133),h/20,rng.uniform(-.074,.042)])
    trunk=A(trunk)
    widths=np.linspace(.104,.014,len(trunk))*(h/6.)
    o.pipe(SL,'849dbd',trunk,widths,8)
    o.pipe(SL,'ccd5e4',trunk+widths[:,None]*[.545,.0,.685],widths*.198,5)
    for k in range(24):
        t=rng.random()*16
        i=int(t)
        start=trunk[i]+(trunk[i+1]-trunk[i])*(t-i)
        radius=widths[i]
        a=rng.uniform(-1.35,.612)
        o.pipe(SL,'374b69',[start+radius*A([sin(f),.09*cos(3*f),cos(f)]) for f in np.linspace(a,a+rng.uniform(.31,1.89),4)],radius*A([.031,.126,.092,.032]),4)
    for j in range(4,20):
        length=rng.uniform(.73,1.971)*(1-j*.023)
        side=1 if (j%2) else -1
        root=trunk[j]
        axis=A([side*rng.uniform(.46,.93),rng.uniform(.418,1.207),rng.uniform(-.247,.24)])*length
        path=bez(root,root+axis*.36+[0,.242,0],root+axis*.81-[0,.18,0],root+axis,7)
        o.pipe(SL,'98b1c8',path,np.linspace(widths[j]*.366,.003,7),5)
        for k in range(2,7):
            a=path[k]
            b=a+axis*.33+[.262*side*(-1)**k,rng.uniform(-.145,.319),.128*sin(k)]
            o.pipe(SL,'9fb9cd',[a,(a+b)*.5-[0,.059,0],b],[.013,.009,.0023],4)
            if rng.random()<.54:
                o.pipe(SL,'cedbee',[(a+b)*.5,b+[.068*side,.211,.033]],[.007,.001],4)
                o.oval(SL,'b9cddd',b,(.027,.058,.022),5,3)

def snowstar(o,x,y,z,r):
    o.reset()
    o.pipe(SL,'627f9a',[(x,y,z),(x,8.77,z)],.0018,4)
    for j in range(6):
        o.at((x,y,z),turn(.08*j,0,j*tau/6))
        o.pipe(SL,'deecf9',[(0,0,0),(0,r,0)],.048*r,5)
        for s in [-1,1]:
            for t in [.37,.66]:
                o.pipe(SL,'b9defa',[(0,r*t,0),(s*r*.218,(t+.234)*r,0)],[.045*r,.023*r],4)
        o.oval(SL,'d7f0ff',(0,r,0),(.077*r,.105*r,.077*r),5,3)
    o.reset()

def decor():
    o=Model('Soiree')
    rng=random.Random(801)
    for s in [-1,1]:
        for i in range(4):
            pine(o,(4.412+.849*i)*s-1.11,-8.386+.266*(i%2),rng.uniform(2.94,4.35)-.336*(3-i),rng)
        for i in range(3):
            x,z=(5.312+.784*i)*s-.83,-6.874+.28*i
            silver(o,x,z,rng.uniform(5.2,6.714),s if i%2 else -s,rng)
            o.oval(SL,'627fa6',(x,.966,z),(.638,.114,.478),12,5)
        for j in range(3):
            snowstar(o,(2.288+j*1.35)*s-1.179,5.777+.446*cos(j*2.554+s),-6.419+.37*j,.327-.061*j)
    # Broad, asymmetrical sweeps of stage snow. Use a single rolling field
    # behind the cast and break its margins into overlapping banks and brush.
    us=np.linspace(-12.2,12.2,191)
    rows=[]
    colors=[]
    for t in np.linspace(0.,1.,18):
        row=[]
        dye=[]
        for x in us:
            a=x+.94
            f=min(abs(a)/5.,1.)
            drift=exp(-((a+1.93)/1.44)**2)*.176+exp(-((a-3.311)/2.11)**2)*.695
            edge=7.784-.64*f-.143*sin(x*1.76)-.246*cos(x*2.777)
            z=-edge-t*(9.536-edge)
            h=.284+.43*f*f+drift+.094*sin(.81*x+2*t)+.093*cos(2.42*x+1.38*t)+.044*sin(3.355*x-3*t)+.031*sin(4.31*x+5.73*t)+.017*sin(6.11*x+9.47*t)
            crest=sin(t*2.18)**1.39
            row.append([x,.94+h*crest,z])
            color=col('7999bf')*(.13+.744*t+.126*crest+.057*cos(2.19*x+t)+.052*sin(3.78*x-t))
            dye.append(color)
        rows.append(row)
        colors.append(dye)
    o.grid(SL,A(colors),rows)
    for s in [-1,1]:
        for i in range(9):
            x=s*(4.224+i*.616)-1.203
            z=-7.733+rng.uniform(-.35,.711)
            h=rng.uniform(.36,1.45)
            pine(o,x,z,h,rng)
        for i in range(24):
            x=s*(3.816+i*.265)-.846
            z=-6.791+rng.uniform(-.482,.177)
            for k in range(3):
                path=[[x,.972,z],[x+k*.041,1.036,z],[x+.106*(k-1),rng.uniform(1.09,1.327),z+.036]]
                o.pipe(SL,'627c9e',path,[.014,.011,.002],4)
        for i in range(6):
            # Low snow caps tuck away the junction of the flats and stage.
            x=s*(4.727+.83*i)-1.02
            z=-6.397+rng.uniform(-.417,.233)
            rows=[]
            for t in np.linspace(0.,1.,7):
                row=[]
                for u in np.linspace(-1,1,19):
                    offset=.236+.121*cos(3*u+i)+.046*sin(8*u+.3*i)
                    row.append([x+u*1.42,.911+(1-u**2)*(offset+.044*cos(6*t+u*4))*sin(t*pi),z+1.235*t+.316*cos(3.31*u+i*.72)+.136*sin(5.33*u)])
                rows.append(row)
            o.grid(SL,col('7a9ec5')*A([.351,.58,.774,.91,.85,.67,.41])[:,None,None],rows,flip=True)
    o.instance()
