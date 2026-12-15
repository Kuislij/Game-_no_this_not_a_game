"""Hand-shaped velvet drops, sewn cords and tied swags in physical units."""
from atelier import *

CLOTH='Curtain'
BRAID='Braid'
def tassel(o,pos,size):
    p=A(pos)
    r=size
    profile=[(-.454,.073),(-.436,.078),(-.319,.042),(-.213,.034),(-.198,.053),(-.183,.061),(-.167,.048),(-.161,.04),(-.146,.053),(-.104,.068),(-.056,.058),(-.031,.037),(-.023,.031),(-.01,.036),(.011,.026)]
    o.loft(BRAID,GOLD,A(profile)*r,p,16,lambda t,k,v:v*A([1+.073*cos(t*8),1,1+.073*cos(t*8)]))
    for j in range(13):
        t=tau*j/13
        delta=A([sin(t),0,cos(t)])
        o.pipe(BRAID,CORN if j%2 else IVORY,[p+(delta*s+[0,y,0])*r for y,s in [(-.189,.048),(-.281,.044),(-.432,.079),(-.487+.022*sin(4*t),.088)]],.008*r,4)
    for y,rad in [(-.147,.052),(-.199,.055),(-.033,.042)]:
        o.ring(BRAID,BRONZE,p+[0,y*r,0],rad*r,.011*r,14,5,False)

def wing(s):
    o=Model('GrandDrape')
    low=4.84 if s>0 else 4.47
    def point(u,v):
        # Fabric under compression at the rope, fanning out into a heavy,
        # slightly pooled hem. Bias-cut pleats bend towards the selvage.
        t=1-v
        pinch=exp(-((t-.423)/.074)**2)
        gathered=exp(-((t-.435)/.303)**2)
        width=(7.016-low)*(1-.379*gathered)
        x=7.016-width*(1-u)-.293*(1-u)*v**3+.325*u*v**3
        phase=(u*7.65+.088*sin(u*19+.3)+.076*sin(7*t+u*5)+.086*v*v)*tau
        ridges=sin(phase)+.258*sin(phase*2+.43)+.127*sin(phase*3+1.6)+.209*sin(phase*.527+t*3)
        waves=(.155-.055*gathered)*(1-.718*pinch)
        x+=.047*sin(phase*.51-1.6)*v+.066*sin(t*9.18+u*2.9)+.084*cos(phase)*(1-.33*gathered)
        y=.974+t*7.307+.274*(1-u)*gathered+.028*(.35+.5*sin(u*13.4)+.48*cos(phase))*v**6
        z=-.664+.156*gathered+waves*ridges+.113*cos(4.2*u-.53)+.07*sin(8*t-u*3)*v+.066*sin(t*21+u*4.3)*v**2
        shadow=.675+.244*ridges+.089*sin(phase*.39+.73)-.248*pinch
        return A([x*s,y,z]),shadow
    us=np.linspace(0,1,152)
    vs=np.linspace(0,1,66)
    rows=[]
    colors=[]
    for v in vs:
        sample=[point(u,v) for u in us]
        rows.append([p for p,h in sample])
        colors.append([col('b21932')*h for p,h in sample])
    rows=A(rows)
    o.grid(CLOTH,A(colors),rows,flip=s==1)
    # Return the cloth at both selvages and sew a weighted hem.
    for i,dr in [(0,1),(-1,-1)]:
        p=rows[:,i]
        o.grid(CLOTH,CLARET,[p,p+[.033*s*dr,0,-.041],p+[.079*s*dr,0,-.06]],flip=s*dr<0)
    hem=rows[-1]
    o.grid(CLOTH,WINE,[hem,hem+[0,-.008,-.021],hem+[0,.037,-.051]],flip=s==1)
    # A backed lower turn and a jacquard galloon between laid gold cords.
    border=[[point(u,v)[0]+[0,0,.014] for u in us] for v in [.966,.974,.982]]
    o.grid(BRAID,'b57435',border,flip=s==1)
    o.grid(CLOTH,'5b1727',[hem+[.021*s,.037,-.051],hem+[.056*s,.097,-.081]],flip=s<0)
    for y,r in [(.138,.013),(.191,.014),(.247,.009)]:
        o.pipe(BRAID,GOLD,hem+[0,y,.014],r)
    for u,r,c in [(0,.019,GOLD),(.013,.009,CORN),(.042,.016,GOLD)]:
        path=[point(u,v)[0]+[0,0,.022] for v in vs]
        o.pipe(BRAID,c,path,r)
    p=point(0,.587)[0]
    path=bez(p+[.012*s,.0,-.013],(5.784*s,4.093,-.195),(6.44*s,4.061,-.19),(6.923*s,4.346,-.486),42)
    for i in [-1,0,1]:
        cord=path+[0,.039*i,0]
        o.pipe(BRAID,GOLD,cord,.023,8)
        o.pipe(BRAID,CORN,[p+[0,.016*cos(j*2.157),.017*sin(j*2.157)] for j,p in enumerate(cord)],.008,4)
    for k in [0,1]:
        knot=path[7+k*3]
        end=knot+[s*(-.246+.172*k),-.344-.121*k,.141]
        o.pipe(BRAID,GOLD,bez(knot,knot+[s*.06,.169,.049],end+[-.128*s,.025,.02],end,14),.017,6)
        tassel(o,end,1.04-.12*k)
    o.instance()

def swags():
    o=Model('Swag')
    # Three festoons, gathered over a continuous pleated backing.
    xs=np.linspace(-6.762,6.762,358)
    def flap(x,v):
        return [x,8.34-1.11*v+.078*sin(2.61*x)*v,-.523+.072*sin(x*14.36+.65*sin(4*x+1.4*v))]
    o.grid(CLOTH,'84142a',[[flap(x,v) for x in xs] for v in np.linspace(0,1,15)],flip=True)
    for j in range(3):
        x0=-4.48+4.48*j
        deep=1.176 if j==1 else 1.091
        def drop(t,v):
            arc=max(.001,sin(pi*t))**.687
            pinch=1-arc
            phase=(v*4.1+.44*t+.158*cos(4.2*t+v*1.29))*tau
            ripple=sin(phase)+.351*sin(phase*2-.55)+.166*pinch*sin(t*64+v*3)
            x=x0+(t-.5)*(4.67+.209*v)
            y=8.294-.134*v-arc*(.267+.068*cos(3.47*t+j)+deep*v)+.065*arc*cos(phase)
            z=-.276+.124*arc+.099*arc*ripple+.066*pinch*sin(t*58+v*2)+.07*v
            return A([x,y,z]),.649+.31*ripple+.107*arc-.114*pinch
        us=np.linspace(0,1,84)
        rows=[]
        colors=[]
        for v in np.linspace(0,1,62):
            line=[drop(t,v) for t in us]
            rows.append([p for p,h in line])
            colors.append([col('b31733')*h for p,h in line])
        o.grid(CLOTH,A(colors),rows,flip=True)
        for v,r in [(1,.023),(.959,.012),(.903,.008)]:
            o.pipe(BRAID,GOLD,[drop(t,v)[0]+[0,0,.028] for t in us],r)
        for i in range(72):
            p=drop((i+.5)/72,1)[0]
            o.pipe(BRAID,GOLD if i%2 else CORN,[p,p+[.002,-.081-.011*sin(i*1.27),.019]],[.018,.012],5)
    for s in [-1,1]:
        # A gathered vertical tail over each join.
        x=2.24*s
        rows=[]
        for v in np.linspace(0,1,23):
            row=[]
            for u in np.linspace(-1,1,29):
                row.append([x+u*(.127+.225*v*v)+.136*s*v,8.27-1.351*v-.215*s*u*v,.025+.072*cos(u*9.7)+.043*v*cos(5.42*v)])
            rows.append(row)
        o.grid(CLOTH,'9c0f2c',rows,flip=True)
        o.pipe(BRAID,GOLD,A(rows[-1])+[0,0,.011],.02)
        o.pipe(BRAID,GOLD,A(rows[-2])+[0,0,.013],.009)
        o.oval(BRAID,GOLD,(x,7.903,.113),(.12,.111,.084))
        tassel(o,(x,7.823,.112),.661)
    o.instance()

def curtains():
    wing(-1)
    wing(1)
    swags()
