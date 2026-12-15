"""Typical 2.5 m spans of the concourse. The layout follows the existing seats.
Godot instantiates individual spans on straight and circular portions of the bowl.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from fabricate import *
stone=('666f7c',0)
floor=('444c59',0)
zinc=('c7d0d5',1)
beam=('65758b',1)
rail=('8997a4',1)
cover=('343d50',1)
frame=('222931',1)
shadow=('151721',2)
exit_green=('319365',3)
bulb=('ffdeb2',3)
white=('cce9f8',3)
amber=('eb864e',3)
glass=('576d8a',4)
light=('fcce8d',5)
panel=('de4a19',6)
def surface(a,r,s,t,u,m,shade=(.65,.65,1.,1.)):
    a.f.append(tuple(a.vertex(p,m,v) for p,v in zip((r,s,t,u),shade)))
def tunnel():
    a=Fabricate()
    # Actual recessed access corridor. Vestibule, landing, wing walls and lintel.
    a.box((0,-.076,-1.991),(2.503,.146,4.244),floor)
    a.box((0,2.273,-2.047),(2.514,.149,4.105),stone)
    a.box((0,1.116,-3.987),(2.516,2.243,.209),shadow)
    for sx in (-1,1):
        a.box((sx*1.193,1.111,-1.952),(.18,2.205,4.078),floor)
        surface(a,(sx*1.091,.02,-3.931),(sx*1.091,.02,-.147),(sx*1.091,2.19,-.147),(sx*1.091,2.19,-3.931),
            stone,(.25,.84,.97,.45))
        a.box((sx*1.161,1.141,.061),(.205,2.264,.232),stone,.037,0.,1)
        a.box((sx*1.163,1.027,.179),(.111,2.04,.073),beam)
        a.box((sx*1.164,.314,.225),(.159,.452,.057),rail)
        a.box((sx*1.164,.411,.261),(.112,.097,.022),amber)
        a.rod((sx*.945,.935,-3.439),(sx*.945,.935,.683),.045,rail,6)
        a.rod((sx*.945,.921,.683),(sx*.945,-.133,.683),.043,rail,6)
        a.rod((sx*.945,.141,.683),(sx*.945,-.132,.683),.081,beam,6)
        for z in (-1.719,-.123):
            a.beam((sx*1.168,.771,z),(sx*.945,.935,z),.053,.068,beam)
        a.box((sx*.639,.929,-3.841),(.04,1.833,.193),beam)
        a.box((sx*.564,1.76,-3.816),(.168,.046,.169),bulb)
        a.box((sx*.638,2.136,.247),(.342,.077,.022),white)
        a.box((sx*.91,1.945,-.152),(.31,.041,.092),bulb)
        a.box((sx*.943,1.99,-.181),(.36,.056,.206),cover)
    a.box((0,2.171,.089),(2.524,.299,.315),cover,.042,0.,1)
    a.box((0,2.332,.115),(2.536,.064,.338),rail)
    a.box((0,2.126,.243),(.745,.306,.064),exit_green,.022,0.,1)
    a.box((.126,2.127,.28),(.087,.192,.028),white)
    a.box((-.075,2.128,.28),(.164,.045,.028),white)
    for side in (-1,1):
        a.beam((-.198,2.127,.28),(-.097,2.127+side*.079,.28),.043,.044,white,Z)
    for z in (-.632,-2.41):
        a.box((0,2.174,z),(1.061,.066,.188),beam)
        a.box((0,2.139,z),(.913,.042,.112),bulb)
    a.box((0,1.791,-3.811),(1.231,.043,.115),light)
    return a.mesh("Portal",14,1.13)
def suite():
    a=Fabricate()
    # Recessed windows, a separate steel sun-breaker and cantilevered concrete lip.
    a.box((.0,-2.537,-.339),(2.5,.221,.92),stone)
    a.box((.0,-1.102,-.338),(2.5,.176,.904),cover)
    a.box((.0,-1.846,-.344),(2.5,1.46,.32),shadow)
    a.box((.0,-2.362,-.035),(2.5,.114,.26),rail)
    a.box((.0,-1.219,-.007),(2.5,.107,.232),beam)
    for x in (-.835,0,.835):
        surface(a,(x-.414,-2.322,-.07),(x+.414,-2.322,-.07),(x+.414,-1.214,-.07),(x-.414,-1.214,-.07),
            glass,(.36,.41,1.,.89))
        a.box((x-.407,-1.762,.006),(.069,1.119,.174),frame)
        a.box((x,-1.414,-.046),(.423,.069,.03),light)
    a.box((.0,-1.933,.012),(2.5,.043,.127),cover)
    a.box((.0,-2.146,.254),(2.5,.043,.064),zinc)
    a.box((-1.117,-2.108,.247),(.041,.681,.071),rail)
    a.box((-1.117,-2.41,.138),(.052,.08,.226),rail)
    a.box((.0,-2.66,-.251),(2.5,.107,.663),frame)
    a.box((.0,-2.692,.109),(2.495,.065,.09),white)
    return a.mesh("Suite",14)
def marquee():
    a=Fabricate()
    # Behind each panel is a closed weather cover and visor. Display at local Z=0.
    a.box((0.,-.436,-.139),(2.497,1.061,.193),cover)
    surface(a,(-1.248,-.865,.0),(1.248,-.865,.0),(1.248,.021,.0),(-1.248,.021,.0),
        panel,(.84,.84,1.,1.))
    a.box((0,-.917,-.078),(2.5,.109,.212),frame)
    a.box((0,.079,-.067),(2.5,.111,.193),rail)
    a.box((0,-.948,.031),(2.489,.021,.014),amber)
    a.box((-1.238,-.423,-.009),(.021,.923,.052),cover)
    return a.mesh('Marquee',8)
portal=tunnel()
suites=suite()
sign=marquee()
save("Concourse")
for ob in (suites,sign):ob.hide_render=True
clay("tunnel",(-1.933,1.267,4.233),(0.,1.169,-.496),62,1260)
portal.hide_render=True
for ob in (suites,sign):
    ob.hide_render=False
    for i in (-1,1):
        twin=ob.copy()
        twin.location=blender((2.5*i,0,0))
        bpy.context.collection.objects.link(twin)
clay("suite",(2.236,-2.791,3.994),(0.,-1.42,.0),72.,1240)
