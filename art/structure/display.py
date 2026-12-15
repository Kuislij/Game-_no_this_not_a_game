"""One 92 square metre LED sign. All measurements in metres; the screen is a
separate live viewport at z=0. Maintain a clear 12.8 x 7.1875 opening.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from fabricate import *
coal=('272a34',1)
zinc=('959fa9',1)
blue=('525f75',1)
iron=('36404b',1)
alloy=('818895',1)
brushed=('a4a8ae',1)
dark=('1b1e29',2)
rim=('101219',2)
rubber=('14161b',2)
amber=('e99341',3)
white=('ffeed7',3)
safety=('bf6735',1)
cable=('202633',2)

rig=Fabricate()
def flange(x,y,z,w,h,m):
    rig.box((x,y,z),(w,h,.047),m,.029,.006,2)
    for sx in (-1,1):
        for sy in (-1,1):
            rig.bolt((x+sx*(w*.5-.059),y+sy*(h*.5-.059),z+.0235),Z,.022,zinc,False)

def girder(a,b,w,h,m,axis=Y):
    p,q=V(a),V(b)
    e=(q-p).normalized()
    n=proj(axis,e)
    rig.beam(p,q,.021,h-.025,m,n)
    for s in (-1,1):
        offset=n*s*(h*.5-.011)
        rig.beam(p+offset,q+offset,w,.022,m,n)

# Closed cabinet behind the live image. Double gasket, carrier ring and rain cowl.
# The very long lens compresses depth. Keep the rear skin at least 0.88 m
# behind the emissive face so the near-clipped aisle camera resolves both.
rig.box((0.,0.,-.899),(13.36,7.77,.039),dark,.156,.009,4)
for sign in (-1,1):
    rig.box((sign*6.576,.0,-.469),(.247,7.57,.839),dark,.021,.01)
    rig.box((.0,sign*3.743,-.469),(13.27,.214,.839),dark,.021,.01)
for s in (-1,1):
    x=6.40*s
    y=3.59375*s
    rig.box((x+.042*s,0.,.0),(.09,7.2875,.15),rubber,.034,.011)
    rig.box((0.,y+.042*s,.0),(12.855,.09,.15),rubber,.033,.011)
    rig.box((0.,y+.107*s,-.013),(12.967,.044,.127),blue,.011,.008)
    rig.box((x+.107*s,0.,-.013),(.044,7.373,.127),blue,.011,.008)
    rig.box((x+.212*s,0.,-.024),(.196,7.431,.083),coal,.041,.018)
    rig.box((x+.321*s,0.,-.12),(.063,7.556,.321),alloy,.017,.007)
    for j in range(8):
        yc=(j-3.5)*.903
        rig.box((x+.211*s,yc,.027),(.156,.889,.049),iron,.015,.006,1)
        rig.box((x+.211*s,yc,.051),(.112,.739,.018),rim,.01,.004,1)
        for k in range(9):
            rig.box((x+.211*s,yc+.081*(k-4),.065),(.103,.027,.039),blue if k%4 else alloy,
                rot=Matrix.Rotation(.43,3,'X'))
        for sy in (-1,1):
            rig.bolt((x+.205*s,yc+sy*.402,.052),Z,.019,alloy,False)
    for i in range(-8,9):
        x1=i*.769
        rig.box((x1,y+s*.211,.0),(.762,.156,.101),iron,.011,.004,1)
        rig.box((x1,y+s*.222,.047),(.601,.068,.035),dark,.013,.004,1)
        for sx in (-1,1):
            rig.bolt((x1+.348*sx,y+s*.221,.051),Z,.018,zinc,False)
        if i%4==0 and s<0:
            rig.box((x1,y+s*.221,.067),(.172,.028,.018),amber,.009,.003)
    for sx in (-1,1):
        rig.box((sx*6.568,y+.142*s,.046),(.337,.292,.147),blue,.073,.021,3)
        flange(sx*6.568,y+.146*s,.13,.282,.229,iron)
    rig.box((0,y+.303*s,-.114),(13.368,.113,.525),blue,.029,.013)
    rig.box((0,y+.331*s,.158),(13.315,.026,.067),alloy,.012,.005)

# Top safety fence and maintenance platform.
def platform(y,z,w,depth):
    rig.box((0.,y-.072,z),(w,.144,depth),iron,.029,.01)
    for s in (-1,1):
        girder((-w*.493,y-.146,z+depth*.39*s),(w*.493,y-.146,z+depth*.39*s),.153,.191,blue)
    rig.box((0.,y+.037,z+depth*.49),(w,.115,.045),blue,.021,.007)
    rig.box((0.,y+.099,z+depth*.49),(w-.053,.018,.052),alloy)
    for i in range(-7,8):
        rig.beam((i*.929,y-.214,z-depth*.491),(i*.929,y-.214,z+depth*.5),.107,.11,blue)
        rig.bolt((i*.929,y+.038,z+depth*.49+.022),Z,.021,brushed,False)
def fence(y,z):
    for i in range(-6,7):
        x=i*1.094
        rig.rod((x,y,z),(x,y+.963,z),.029,alloy,8)
        rig.rod((x,y,z),(x,y+.124,z),.054,blue,8)
        rig.rod((x,y+.905,z),(x,y+.98,z),.041,blue,8)
    for h in (.472,.961):
        rig.rod((-6.582,y+h,z),(6.582,y+h,z),.031,zinc,8)
    for sx in (-1,1):
        rig.beam((sx*5.47,y,z),(sx*6.563,y+.961,z),.043,.051,blue)
        rig.rod((sx*6.563,y,z),(sx*6.563,y+.921,z-.692),.028,alloy)
platform(3.616,-1.286,13.474,1.312)
fence(3.616,-.779)
platform(-4.183,-.594,13.91,2.139)
for i in range(-5,6):
    x=i*1.175
    girder((x,-4.032,-1.071),(x,3.588,-1.071),.196,.244,blue,Z)
    if i%2:rig.beam((x-.812,-4.03,-1.206),(x+.813,3.471,-1.206),.122,.095,alloy)
# Free-standing rear steel trestles, with true flanges, bolts, gussets and cables.
for sx in (-1,1):
    x=4.827*sx
    for s in (-1,1):
        p=V((x+s*.448,-6.315,-1.115))
        q=V((x+s*.448,3.429,-1.115))
        girder(p,q,.213,.246,blue,Z)
        girder(p-Z*2.424,q,.184,.236,iron,Z)
        rig.box((x+s*.448,-6.208,-1.115),(.409,.128,.462),iron,.057,.032)
        flange(x+s*.448,-4.632,-.947,.305,.441,alloy)
        for i in range(3):
            y=-6.107+i*.628
            edge=1 if i%2==0 else -1
            rig.beam((x+.43*s*edge,y,-1.107),(x-.43*s*edge,y+.628,-1.107),.096,.116,blue,Z)
            rig.beam((x+.44*s,y,-1.107),(x+.44*s,y+.628,-2.729),.086,.092,iron,Z)
            if s>0:rig.beam((x+.44*s,y,-1.107),(x-.44*s,y,-1.107),.079,.077,blue,Z)
    rig.beam((x-.415,-4.945,-1.116),(x-1.159,-4.357,-.692),.139,.166,alloy)
    rig.beam((x+.415,-4.945,-1.116),(x+1.159,-4.357,-.692),.139,.166,alloy)
    for offset in (-.078,.0,.074):
        x1=x+offset
        rig.bend([(x1,-6.31,-.827),(x1,-5.362,-.827),(x1,-5.216,-.709),
              (x1,-5.168,-.338),(x1,-5.036,-.207),(x1,-4.264,-.207)],.029,cable,8)
    for h in (-5.783,-5.421,-4.616):
        rig.box((x,h,-.824 if h<-5 else -.203),(.242,.052,.082),blue)
    rig.beam((x,-4.612,-1.085),(x,-4.612,-.204),.045,.059,iron)
    rig.beam((x,-5.782,-1.085),(x,-5.782,-.825),.045,.059,iron)
    # Access ladder on the outside of each cabinet.
    for col in (6.82,7.317):
        rig.rod((sx*col,-5.601,-.893),(sx*col,3.382,-.893),.044,alloy)
        rig.bend([(sx*col,3.361,-.893),(sx*col,4.104,-.893),(sx*col,4.241,-.952),
            (sx*col,4.286,-1.146),(sx*col,4.252,-1.371),(sx*col,3.64,-1.436)],.044,alloy,8)
    for k in range(30):
        y=-5.44+k*.301
        rig.rod((sx*6.822,y,-.893),(sx*7.318,y,-.893),.024,zinc,8)
        if k>=5 and k%5==1:
            rig.beam((sx*5.876,y-.242,-1.113),(sx*7.317,y,-.893),.069,.074,blue)
    # Corner marker lens and shield.
    for s in (-1,1):
        x1=6.597*sx
        y1=3.282*s
        rig.box((x1,y1,.065),(.089,.243,.069),blue,.016,.004)
        rig.box((x1,y1,.103),(.055,.175,.038),amber,.013,.006)
# Service flood lamps and a lower transverse truss. Leave the live image clear.
for h in (-4.414,-5.211):
    girder((-4.408,h,-1.443),(4.408,h,-1.443),.146,.146,blue)
for i in range(-4,4):
    x=i*1.102
    rig.beam((x,-5.211,-1.453),(x+.551,-4.416,-1.453),.092,.082,iron,Z)
    rig.beam((x+.551,-4.416,-1.453),(x+1.102,-5.211,-1.453),.092,.082,alloy,Z)
for i in range(-3,4):
    x=i*1.989
    rig.box((x,-4.306,.274),(.582,.136,.261),iron,.023,.013)
    rig.box((x,-4.333,.402),(.366,.057,.036),white,.012,.008)
rig.mesh('Housing',18)
save('Display')
clay('display',(4.92,1.376,20.788),(.0,-.644,-.496),47.,1720)
clay('ladder',(9.7,-5.8,3.4),(5.5,-3.9,-1.),62.,1280)
