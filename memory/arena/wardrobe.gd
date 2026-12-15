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
	var denim: Color = DARK.lightened(.014*(variant%4))
	for side: int in [-1,1]:
		var p := Vector3(side*.108,0,side*(.015+.009*variant))
		a.loft(p,[
			Vector4(.077,.045,.045,0), Vector4(.103,.078,.073,.017),
			Vector4(.135,.065,.067,0), Vector4(.16,.073,.064,.003),
			Vector4(.183,.066,.059,.013),Vector4(.31,.081,.084,.013),
			Vector4(.423,.072,.077,-.032),Vector4(.462,.079,.086,-.041),
			Vector4(.5,.071,.085,-.037),Vector4(.68,.098,.11,.015),
			Vector4(.827,.105,.127,.039),Vector4(.94,.081,.093,.028)
		],denim,.84)
		var shoe := DARK if (variant+side)%3 else Color("62554a")
		a.loft(p,[
			Vector4(.013,.079,.15,-.065),Vector4(.029,.081,.154,-.065),
			Vector4(.042,.079,.151,-.065),Vector4(.078,.074,.144,-.055),
			Vector4(.117,.071,.1,-.005),Vector4(.148,.063,.071,0),
			Vector4(.15,.005,.005,0)
		],shoe,.7,Basis.IDENTITY,[DARK,CREAM.darkened(.41),CREAM.darkened(.37),shoe,shoe,shoe,DARK])
		for j in 3:
			a.rod(p+Vector3(-.035,.10+.008*j,-.124+.013*j),p+Vector3(.035,.10+.008*j,-.124+.013*j),.003,CREAM)
	return a.make(.86)

func coat(variant: int) -> ArrayMesh:
	var a := Shape.new()
	var jacket: Color = COATS[variant]
	var rings := [Vector4(.775,.07,.07,.025), Vector4(.78,.198,.148,.025)]
	var colors := [DARK,jacket.darkened(.44)]
	for i in 6:
		var y := .8+i*.1
		var x := .216-.027*sin(i*.88)
		var r := .159-.022*sin(i*.94)
		rings.append(Vector4(y,x,r,.017))
		rings.append(Vector4(y+.026,x+.01,r+.01,.015))
		rings.append(Vector4(y+.076,x+.007,r+.009,.012))
		rings.append(Vector4(y+.094,x,r,.015))
		colors.append(jacket.darkened(.26))
		colors.append(jacket)
		colors.append(jacket)
		colors.append(jacket.darkened(.15))
	rings.append_array([Vector4(1.43,.229,.148,.012),Vector4(1.47,.168,.13,.013),Vector4(1.485,.06,.085,.012)])
	colors.append_array([jacket,jacket,DARK])
	a.loft(Vector3.ZERO,rings,jacket,.93,Basis.IDENTITY,colors)
	a.sides = 8
	a.rod(Vector3(0,.79,-.144), Vector3(0,1.42,-.167),.008,DARK)
	for side: int in [-1,1]:
		a.rod(Vector3(.083*side,.86,-.14), Vector3(.142*side,.977,-.104),.007,DARK)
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
		var tail := Vector3(.052*side, 1.06+side*.05, -.186)
		var stripes := []
		var palette := []
		for i in 14:
			stripes.append(Vector4(.348*i/13.,.049,.011,.009*sin(.77*i)))
			palette.append(band if i%5 > 1 else reverse)
		a.loft(tail,stripes,band,.52,Basis.IDENTITY,palette)
	return a.make(.82)

func head(variant: int) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 16
	var skin: Color = SKINS[variant%SKINS.size()]
	var hair: Color = HAIR[variant%HAIR.size()]
	var hat := DARK if variant%3 else STRIPE
	var reverse := STRIPE if variant%3 else DARK
	var chin := skin.darkened(.32) if variant%2 else skin
	a.loft(Vector3(0,0,-.021),[
		Vector4(.047,.015,.013,-.064),Vector4(.054,.039,.037,-.06),
		Vector4(.079,.067,.075,-.028),Vector4(.113,.077,.088,-.01),
		Vector4(.135,.082,.093,-.012),Vector4(.155,.084,.089,-.009),
		Vector4(.172,.084,.095,-.011),Vector4(.211,.085,.1,-.006),
		Vector4(.251,.078,.079,.005),Vector4(.282,.041,.045,.006),
		Vector4(.289,.001,.001,.01)
	],skin,.93,Basis.IDENTITY,[chin,chin,chin,skin,skin,skin,skin,skin,hair,hair,hair])
	a.orb(Vector3(0,.142,-.124), Vector3(.015,.028,.021),skin)
	a.orb(Vector3(0,.094,-.126), Vector3(.023,.011,.004), Color("572d27"))
	a.orb(Vector3(0,.098,-.128), Vector3(.016,.004,.003), CREAM)
	a.orb(Vector3(0,.167,.029),Vector3(.089,.107,.079),hair)
	a.sides = 10
	for side: int in [-1,1]:
		a.orb(Vector3(.079*side,.142,-.019),Vector3(.014,.028,.019),skin.darkened(.05))
		a.orb(Vector3(.035*side,.154,-.115),Vector3(.013,.006,.003),Color("cebbaa"),4)
		a.orb(Vector3(.035*side,.154,-.118),Vector3(.005,.006,.002),DARK,4)
		a.rod(Vector3(.02*side,.171,-.125), Vector3(.054*side,.175,-.113),.005,hair)
		a.orb(Vector3(.078*side,.184,-.03), Vector3(.01,.038,.034),hair,4)
		if variant in [1,4]:
			a.orb(Vector3(.074*side,.099,.034),Vector3(.033,.127,.09),hair)
	a.sides = 16
	if variant != 1:
		a.loft(Vector3(0,0,-.02),[
			Vector4(.177,.083,.094,.008),Vector4(.183,.098,.119,.01),
			Vector4(.19,.099,.12,.01),Vector4(.2,.099,.12,.01),
			Vector4(.214,.1,.121,.011),Vector4(.222,.094,.115,.011),
			Vector4(.233,.097,.116,.014),Vector4(.266,.09,.11,.022),
			Vector4(.297,.067,.081,.03),Vector4(.31,.023,.047,.034),
			Vector4(.314,.003,.003,.039)
		],hat,1.,Basis(Vector3.RIGHT,-.074),[DARK,hat,reverse,reverse,hat,hat,hat,hat,hat,hat,hat])
		if variant%2 == 0:
			a.orb(Vector3(0,.311,.018), Vector3(.036,.039,.041),reverse)
	else:
		a.orb(Vector3(0,.239,-.019),Vector3(.098,.072,.12), hair)
	return a.make(.81)

func sleeve(variant: int, forearm: bool) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 12
	var col: Color = COATS[variant]
	var rim := DARK if forearm else col
	var radius := .885 if forearm else 1.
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
	return a.make(.74)

func mitten(variant: int) -> ArrayMesh:
	var a := Shape.new()
	var col := DARK.lightened(.028) if variant%3 else Color("523d32")
	a.sides = 8
	a.orb(Vector3(0,.027,0),Vector3(.048,.065,.048),col)
	for i in 4:
		a.orb(Vector3(i*.021-.032,.065,.013),Vector3(.014,.034,.038),col.lightened(.018*i))
	a.orb(Vector3(-.037,.044,.032),Vector3(.019,.032,.026),col)
	return a.make(.85)

func scarf(variant: int) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 10
	var hue := STRIPE if variant%2 else DARK.lightened(.03)
	var other := DARK if variant%2 else STRIPE
	var dir := Basis(Vector3.FORWARD,PI*.5)
	var profile := []
	var palette := []
	for i in range(-32,33):
		var x := i*.020
		var m := absf(x)
		var dip := pow(maxf(0,m-.425),1.6)*.53
		var ring := Vector4(x,.080,.009,dip+.007*sin(x*24.))
		profile.append(ring)
		var stripe := m>.289 and (m<.36 or m>.499 and m<.58)
		palette.append(other if stripe else hue)
	a.loft(Vector3.ZERO,profile,hue,.34,dir,palette)
	a.sides = 6
	for side: int in [-1,1]:
		for i in 12:
			var p := Vector3(.64*side,i*.012-.065,.049)
			a.rod(p,p+Vector3((.02+.009*cos(i*67.))*side,-.037,.041+sin(i*17.)*.013),.004,other if i%2 else hue)
	for y in [-.073,.073]:
		a.rod(Vector3(-.427,y,0),Vector3(.426,y,0),.006,other)
	for i in a.xyz.size():
		a.xyz[i].y -= pow(maxf(0.,absf(a.xyz[i].x)-.433),1.53)*2.38
	return a.make(.94)
