extends RefCounted
## Местные выкройки для объёмных зрителей. Высота плеча 1,4 м.
const Shape := preload("res://memory/arena/shape.gd")
const COATS := [Color("252837"),Color("a83511"),Color("352b36"), Color("243249"), Color("1d2232"), Color("c55018")]
const SKINS := [Color("bf8160"), Color("ca9479"), Color("98654a"), Color("b1775b")]
const HAIR := [Color("422f28"), Color("241e22"), Color("7a533a"), Color("221b19")]
const DARK := Color("181c27")
const STRIPE := Color("d54b0f")
const CREAM := Color("d8ba83")

func pants(variant: int) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 10
	var denim: Color = [Color("252940"),Color("273649"),Color("34333e"),Color("323646"),Color("4d463e"),Color("20242c")][variant]
	for side: int in [-1,1]:
		var p := Vector3(side*(.091+.007*(variant%4)),0,side*(.018+.006*variant))
		a.loft(p,[
			Vector4(.077,.045,.045,0), Vector4(.103,.078,.073,.017),
			Vector4(.135,.065,.067,0), Vector4(.16,.073,.064,.003),
			Vector4(.183,.066,.059,.013),Vector4(.31,.081,.084,.013),
			Vector4(.423,.072,.077,-.032),Vector4(.462,.079,.086,-.041),
			Vector4(.5,.071,.085,-.037),Vector4(.656,.096,.11,.015),
			Vector4(.737,.081,.087,.013),Vector4(.825,.048,.057,.004),Vector4(.923,.031,.061,.006)
		],denim,.84)
		var shoe: Color = [Color("493329"),Color("21252b"),Color("8c6743"),Color("25242c"),Color("333036"),Color("57382c")][variant]
		var sole := Color("292328") if variant%2 else Color("51473d")
		var upper := shoe.lightened(.07)
		var cord := Color("b79a71") if variant%3 else Color("777a84")
		a.loft(p,[
			Vector4(.003,.071,.132,-.051),Vector4(.017,.076,.139,-.055),
			Vector4(.032,.077,.14,-.055),Vector4(.039,.075,.139,-.054),
			Vector4(.044,.075,.139,-.054),Vector4(.066,.073,.131,-.048),
			Vector4(.081,.071,.108,-.023),Vector4(.121,.07,.084,-.005),
			Vector4(.141,.064,.076,.0),Vector4(.15,.004,.005,0)
		],shoe,.78,Basis.IDENTITY,[DARK,sole,sole,cord,shoe,shoe,upper,upper,shoe,DARK])
		a.sides = 6
		for j in 5:
			var n := Vector3(0,.076+.009*j,-.145+.0115*j)
			for k in [-1,1]:
				var eyelet := p+n+Vector3(.028*k,0,.0)
				var front := p+n+Vector3(-.028*k,.008,.01)
				a.orb(eyelet,Vector3.ONE*.005,sole,3)
				a.rod(eyelet,front+Vector3(0,.005,-.004),.0025,cord)
		for j in 8:
			var mark := p+Vector3(.071*side,.016,-.143+j*.026)
			a.rod(mark,mark+Vector3(0,.007,.009),.004,DARK)
		a.rod(p+Vector3(.073*side,.047,-.079),p+Vector3(.069*side,.103,.015),.006,cord.darkened(.33))
		a.rod(p+Vector3(.075*side,.048,-.043),p+Vector3(.071*side,.093,.033),.004,cord.darkened(.33))
		a.sides = 10
	return a.make(.86)

func coat(variant: int) -> ArrayMesh:
	var a := Shape.new()
	var jacket: Color = COATS[variant]
	var rings := [Vector4(.683,.144,.117,.012), Vector4(.694,.215,.178,.015), Vector4(.759,.228,.177,.015)]
	var colors := [DARK,jacket.darkened(.40),jacket.darkened(.12)]
	for i in 6:
		var y := .8+i*.1
		var x := .224-.027*sin(i*.88)
		var r := .174-.021*sin(i*.94)
		rings.append(Vector4(y,x,r,.017))
		rings.append(Vector4(y+.026,x+.01,r+.01,.015))
		rings.append(Vector4(y+.076,x+.007,r+.009,.012))
		rings.append(Vector4(y+.094,x,r,.015))
		colors.append(jacket.darkened(.31))
		colors.append(jacket)
		colors.append(jacket)
		colors.append(jacket.darkened(.18))
	rings.append_array([Vector4(1.43,.229,.148,.012),Vector4(1.47,.168,.13,.013),Vector4(1.485,.06,.085,.012)])
	colors.append_array([jacket,jacket,DARK])
	a.loft(Vector3.ZERO,rings,jacket,.93,Basis.IDENTITY,colors)
	a.sides = 8
	a.rod(Vector3(0,.757,-.168), Vector3(0,1.42,-.181),.006,DARK)
	for side: int in [-1,1]:
		a.rod(Vector3(.083*side,.824,-.158), Vector3(.142*side,.961,-.115),.007,DARK)
	a.sides = 14
	a.loft(Vector3(0,0,.118),[
		Vector4(1.20,.012,.014,.066),Vector4(1.27,.13,.054,.063),
		Vector4(1.38,.191,.079,.02),Vector4(1.447,.189,.083,.01),
		Vector4(1.508,.138,.07,.005), Vector4(1.488,.08,.048,-.014)
	],jacket.darkened(.18))
	var band := DARK if variant%2 else STRIPE
	var reverse := STRIPE if variant%2 else DARK
	a.loft(Vector3(0,1.396,-.015),[
		Vector4(.001,.08,.09,.015),Vector4(.032,.16,.154,0),
		Vector4(.055,.15,.142,0),Vector4(.08,.154,.139,0),
		Vector4(.102,.157,.13,0),Vector4(.121,.15,.122,-.002),
		Vector4(.143,.132,.11,-.011),Vector4(.149,.074,.071,-.011)
	],band,1.,Basis.IDENTITY,[DARK,band,band,reverse,band,band,band,DARK])
	a.sides = 8
	for side: int in [-1,1]:
		var tail := Vector3(.053*side, 1.06+side*.05, -.197)
		var stripes := []
		var palette := []
		for i in 14:
			stripes.append(Vector4(.348*i/13.,.049,.011,.009*sin(.77*i)))
			palette.append(band if i%5 > 1 else reverse)
		a.loft(tail,stripes,band,.52,Basis.IDENTITY,palette)
		for i in 12:
			var n := tail+Vector3((i-5.5)*.008,0,0)
			a.rod(n,n+Vector3(.003*side,-.053+.008*sin(i*8.),-.015),.0027,band if i%2 else reverse)
	return a.make(.82)

func head(variant: int) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 16
	var skin: Color = SKINS[variant%SKINS.size()]
	var hair: Color = HAIR[variant%HAIR.size()]
	var hat := DARK if variant%3 else STRIPE
	var reverse := STRIPE if variant%3 else DARK
	var chin := hair.lightened(.11) if variant in [3,5] else skin.darkened(.1) if variant == 2 else skin
	a.loft(Vector3(0,0,-.021),[
		Vector4(.047,.015,.013,-.064),Vector4(.054,.039,.037,-.06),
		Vector4(.079,.067,.075,-.028),Vector4(.113,.077,.088,-.01),
		Vector4(.135,.082,.093,-.012),Vector4(.155,.084,.089,-.009),
		Vector4(.172,.084,.095,-.011),Vector4(.211,.085,.1,-.006),
		Vector4(.251,.078,.079,.005),Vector4(.282,.041,.045,.006),
		Vector4(.289,.001,.001,.01)
	],skin,.93,Basis.IDENTITY,[chin,chin,chin,skin,skin,skin,skin,skin,hair,hair,hair])
	a.loft(Vector3(0,0,-.116),[
		Vector4(.114,.004,.013,-.012),Vector4(.122,.017,.013,-.013),
		Vector4(.132,.015,.017,-.015),Vector4(.146,.009,.012,-.01),
		Vector4(.183,.003,.008,.0)
	],skin)
	var calling := variant in [0,2,3]
	var aperture := .012 if calling else .006
	a.orb(Vector3(0,.092,-.125), Vector3(.026,aperture+.003,.005), Color("814a42"))
	a.orb(Vector3(0,.092,-.129), Vector3(.021,aperture,.005), Color("381e21"))
	a.orb(Vector3(0,.096,-.133), Vector3(.016,.004,.002), Color("e6dace"))
	a.orb(Vector3(0,.167,.029),Vector3(.089,.107,.079),hair)
	a.sides = 6
	for i in 26:
		var theta := (i-12.5)*.117
		var r := .073+.005*cos(i*24.)
		var lock := Vector3(sin(theta)*r,.142,.024+cos(theta)*r*.966)
		var dy := (.048 if variant in [3,0] else .073)+.009*cos(i*3.55)
		var tilt := Basis(Vector3.RIGHT,.043*cos(theta))*Basis(Vector3.FORWARD,.211*sin(i))
		a.orb(lock,Vector3(.015,dy,.013),hair.lightened(.033+.032*sin(i*32.2)),4,tilt)
	a.sides = 10
	for side: int in [-1,1]:
		a.orb(Vector3(.079*side,.142,-.019),Vector3(.014,.028,.019),skin.darkened(.05))
		a.orb(Vector3(.087*side,.144,-.02),Vector3(.008,.015,.011),skin.darkened(.21),4)
		a.orb(Vector3(.014*side,.12,-.137),Vector3(.005,.003,.004),skin.darkened(.36),4)
		var eyes := Basis(Vector3.UP,-.37*side)
		a.orb(Vector3(.034*side,.156,-.114),Vector3(.019,.011,.006),skin.darkened(.165),4,eyes)
		a.orb(Vector3(.034*side,.156,-.118),Vector3(.014,.006,.005),Color("cebeaa"),4,eyes)
		a.orb(Vector3(.034*side,.155,-.122),Vector3(.006,.006,.003),hair,4)
		a.orb(Vector3(.034*side,.157,-.124),Vector3(.003,.004,.002),DARK,4)
		a.orb(Vector3(.032*side,.158,-.126),Vector3.ONE*.0015,Color.WHITE,3)
		a.rod(Vector3(.017*side,.172,-.127), Vector3(.042*side,.178,-.119),.005,hair)
		a.rod(Vector3(.042*side,.178,-.119),Vector3(.06*side,.173,-.101),.004,hair)
		a.rod(Vector3(.015*side,.092,-.128),Vector3(.026*side,.099,-.122),.003,Color("82483b"))
		a.orb(Vector3(.078*side,.184,-.03), Vector3(.01,.038,.034),hair,4)
		if variant in [1,4]:
			a.orb(Vector3(.074*side,.099,.034),Vector3(.033,.127,.09),hair)
	a.sides = 16
	if variant not in [1,4]:
		a.loft(Vector3(0,0,-.02),[
			Vector4(.177,.083,.094,.008),Vector4(.183,.098,.119,.01),
			Vector4(.19,.099,.12,.01),Vector4(.2,.099,.12,.01),
			Vector4(.214,.1,.121,.011),Vector4(.222,.094,.115,.011),
			Vector4(.233,.097,.116,.014),Vector4(.266,.09,.11,.022),
			Vector4(.297,.067,.081,.03),Vector4(.31,.023,.047,.034),
			Vector4(.314,.003,.003,.039)
		],hat,1.,Basis(Vector3.RIGHT,-.074),[DARK,hat,reverse,reverse,hat,hat,hat,hat,hat,hat,hat])
		a.sides = 6
		for i in 40:
			var angle := TAU*i/40.
			var p := Vector3(.098*sin(angle),.19+.008*cos(angle),-.009+.119*cos(angle))
			a.rod(p,p+Vector3(0,.021,-.001),.0023,hat.lightened(.04))
			var base := Vector3(.096*sin(angle),.232,-.026+.115*cos(angle))
			var top := Vector3(.067*sin(angle),.297,-.013+.08*cos(angle))
			a.rod(base,top,.002,hat.lightened(.04))
		if variant%2 == 0:
			var at := Vector3(0,.311,.009)
			a.orb(at, Vector3(.036,.039,.041),reverse)
			for i in 25:
				var p := Vector3(cos(i),sin(i*14.),sin(i)).normalized()
				a.orb(at+p*.037,Vector3.ONE*.011,reverse.lightened(.04*sin(i*3.3)),4)
	else:
		a.orb(Vector3(0,.239,-.019),Vector3(.098,.072,.12), hair)
	return a.make(.81)

func sleeve(variant: int, forearm: bool) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 12
	var col: Color = COATS[variant]
	var rim := DARK if forearm else col
	var radius := .885 if forearm else 1.
	if variant in [2,3,5]:
		radius *= .94
	var rings := [
		Vector4(-.161,.018,.018,0), Vector4(-.061,.077,.077,0),
		Vector4(.01,.088,.088,0),Vector4(.184,.088,.088,0),
		Vector4(.22,.082,.083,0), Vector4(.245,.086,.086,0),
		Vector4(.43,.083,.084,0),Vector4(.47,.077,.076,0),
		Vector4(.5,.081,.082,0),Vector4(.71,.079,.078,0),
		Vector4(.76,.071,.074,0),Vector4(.802,.076,.073,0),
		Vector4(.899,.073,.072,0), Vector4(.92,.066,.065,0),
		Vector4(1.,.064,.062,0), Vector4(1.08,.031,.033,0)
	]
	for i in rings.size():
		rings[i] *= Vector4(1.,radius,radius,1.)
	var shadow := col.darkened(.21)
	a.loft(Vector3.ZERO,rings,col,1.,Basis.IDENTITY,[col,col,col,col,shadow,col,col,shadow,col,col,shadow,col,col,rim,rim,DARK])
	if not forearm:
		var accent := col.lightened(.07) if variant%2 else STRIPE.darkened(.25)
		for i in 2:
			var y := .286+i*.096
			a.loft(Vector3.ZERO,[Vector4(y,.090*radius,.091*radius,0),Vector4(y+.018,.091*radius,.092*radius,0),Vector4(y+.058,.089*radius,.092*radius,0)],accent)
	return a.make(.74)

func glove(variant: int, grip: bool) -> ArrayMesh:
	var a := Shape.new()
	var col := DARK.lightened(.039) if variant%3 else Color("65483c")
	var trim := STRIPE if variant%3 else Color("282430")
	var edge := col.darkened(.24)
	a.sides = 10
	a.loft(Vector3.ZERO,[
		Vector4(-.022,.042,.04,.019),Vector4(.006,.045,.039,.022),
		Vector4(.013,.046,.039,.025), Vector4(.019,.046,.038,.023),
		Vector4(.041,.045,.026,.031), Vector4(.077,.048,.022,.035),
		Vector4(.096,.026,.019,.03), Vector4(.101,.004,.004,.021)
	],col,.91,Basis.IDENTITY,[edge,col,trim,col,col,col,col,col])
	a.sides = 7
	for i in 4:
		var x := i*.022-.033
		var length := .061-.01*absf(1.-i)
		var base := Vector3(x,.073,.035)
		var end := base+Vector3(x*.25,length,-.038)
		var knuckle := base+Vector3(x*.056,length*.55,-.012)
		if grip:
			knuckle = base+Vector3(.0,.018,-.033)
			end = base+Vector3(.0,-.013,-.064)
		var tint := col.lightened(.013*i)
		a.rod(base,knuckle,.013,tint)
		a.orb(knuckle,Vector3.ONE*.013,tint,4)
		a.rod(knuckle,end,.012,tint)
		a.orb(end,Vector3.ONE*.012,edge,4)
		a.rod(base+Vector3(.0,-.019,.02),base+Vector3(.0,.001,.02),.0014,edge)
	var thumb := Vector3(-.044,.027,-.004)
	var end := Vector3(-.032,.053,-.034)
	a.rod(Vector3(-.029,.009,.023),thumb,.018,col)
	a.orb(thumb,Vector3.ONE*.018,col,4)
	a.rod(thumb,end,.016,col)
	a.orb(end,Vector3.ONE*.016,col,4)
	return a.make(.85)
