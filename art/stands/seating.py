"""Moulded two-part stall with separate curved rim and movable cushion.
Vertices are in metres, Y up. Surface numbers denote plastic, metal and rubber.
"""
import numpy as np
from math import sin,cos,pi,copysign

def create(surf,tube,drop,col,save):
    orange=col("ae3517")
    rim=col("28232a")
    rail=col("303039")
    steel=col("717681")
    bright=col("c94d22")
    def power(x,n):return copysign(abs(x)**n,x)
    def back(x,y):return -.238-.13*(y-.52)+.051*(x/.25)**2
    for mode,name in enumerate(('Perch','RowSeat','RaisedSeat')):
        # Arched, reclined shell with the sides curved forward.
        profile=[(.449,.19),(.462,.216),(.489,.231),(.54,.249),(.58,.253),
                 (.676,.254),(.758,.247),(.811,.234),(.853,.215),(.886,.185),
                 (.911,.142),(.927,.087),(.934,.021),(.935,.002)]
        for outer in (True,False):
            rows=[]; colors=[]
            for y,rx in profile:
                if not outer:
                    y=.686+.937*(y-.686)
                    rx*=.948
                row=[]; pigment=[]
                for a in np.arange(60)*pi/30:
                    x=rx*power(sin(a),.73)
                    z=back(x,y)+(.021 if outer else .018)*power(cos(a),.276)
                    z+=-.011 if outer else .009
                    d=1.-.171*abs(sin(a))**4
                    if not outer:
                        z+=.002*cos(x*126.)*max(0.,cos(a))**2
                        d-=.103*max(0.,.658-y)
                    row.append([x,y,z])
                    pigment.append((rim if outer else orange)*d)
                rows.append(row);colors.append(pigment)
            surf(rows,colors,2 if outer else 0)
        # Rivets and the recessed number disc.
        center=back(0.,.834)+.031
        drop((0,.834,center),(.052,.031,.004),rim,2,28,8)
        drop((0,.834,center+.003),(.047,.026,.004),col("f2e7d5"),0,28,8)
        for s in (-1,1):
            for y in (.553,.711):
                x=.174*s
                p=np.array([x,y,back(x,y)+.029])
                drop(p,(.009,.009,.004),rail,1)
                drop(p+[0,0,.002],(.006,.006,.003),steel,1)
        # Cushion sides curve up around the pelvis and taper at the front.
        rows=[]; colors=[]
        for y,w,d,z in [(.366,.081,.081,-.025),(.37,.218,.204,-.016),(.38,.244,.24,-.003),
                        (.396,.259,.256,0),(.408,.262,.256,0),(.414,.261,.254,0),
                        (.426,.259,.253,.0),(.446,.256,.249,.0),(.455,.248,.246,.0),
                        (.459,.236,.227,.0),(.46,.22,.215,.0),(.458,.155,.166,-.009),
                        (.455,.065,.09,-.011),(.454,.001,.001,-.017)]:
            row=[]; palette=[]
            for a in np.arange(56)*pi/28:
                x=w*power(sin(a),.459)
                q=z+d*power(cos(a),.481)
                h=y+.031*(x/.264)**4 +.011*max(0.,-q/.24)**3
                if mode==2:
                    angle=1.311
                    q,h=(q+.205)*cos(angle)-(h-.419)*sin(angle)-.205,.419+(q+.205)*sin(angle)+(h-.419)*cos(angle)
                row.append([x,h,q])
                palette.append((rim if y<.416 else orange)*(.916+.073*cos(a)))
            rows.append(row);colors.append(palette)
        surf(rows,colors,0)
        # Anchors, hinge, crossbar and side rail.
        tube([(-.286,.29,-.159),(.286,.29,-.159)],.034,rail,1,8)
        for s in (-1,1):
            x=s*.185
            tube([(x,.019,-.191),(x,.23,-.187),(x,.296,-.154)],.03,rail,1,8)
            tube([(x,.018,-.217),(x,.018,-.031)],.018,steel,1,8)
            for d in (-.208,-.055):
                drop((x,.035,d),(.012,.009,.012),steel,1,8,4)
            x=.244*s
            tube([(x,.292,-.148),(x,.341,-.171),(x,.414,-.193),(x,.523,-.207),(x,.567,-.208)],.024,rail,1,10)
            tube([(x,.285,-.168),(x,.39,-.194),(x,.471,-.209)],.018,steel,1,10)
            drop((x,.416,-.182),(.022,.048,.048),rim,2,18,8)
            drop((x+s*.018,.416,-.182),(.009,.027,.027),steel,1,12,7)
            if mode!=0:
                x=.277*s
                tube([(x,.366,-.17),(x,.573,-.18),(x,.63,-.147),(x,.646,-.091)],.015,rail,1,10)
                tube([(x,.637,-.128),(x,.65,-.098),(x,.655,.005),(x,.643,.102),(x,.634,.123)],
                     [.011,.023,.023,.022,.009],rim,2,16)
        save(name,6+mode*.56)
