extends Node3D
## Собственный раздельный риг. Продольная ось конечности — локальная Y.
## Горизонтальные смещения стоп задаются пройденным расстоянием.
const Shape := preload("res://memory/arena/shape.gd")
const ORANGE := Color("ea590f")
const COAL := Color("1f2027")
const GREEN := Color("0d6b43")
const WHITE := Color("ede6db")
const SKIN := [Color("c68a63"),Color("92563c"),Color("8b563d"),Color("c89776"),Color("aa6949")]
const HAIR := [Color("251e1d"),Color("18171b"),Color("201715"),Color("634831"),Color("34211d")]

enum Kit { HOME, AWAY, HOME_KEEPER, AWAY_KEEPER, OFFICIAL }
enum Action { RUN, OPEN, ARMS_UP, FIST, CLAP, EMBRACE, CALL, TIRED, WAIVE, DIVE, HOLD }

var body: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var kit: int
var actor: int
var phase: float
var relaxed: Mesh
var closed: Mesh
var palms: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]

static func _hand(skin: Color, keeper: bool, fist: bool) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 8
	var hue := WHITE if keeper else skin
	# Ладонь и пять отдельных пальцев. Захват и расправленные пальцы
	# переключаются в момент завершения жеста. Поворот задан запястьем.
	a.loft(Vector3.ZERO,[
		Vector4(-.019,.029,.026,0),Vector4(.019,.037,.026,.004),
		Vector4(.044,.045,.026,.001),Vector4(.075,.042,.023,.002),
		Vector4(.085,.028,.019,-.002),Vector4(.09,.003,.003,0)
	],hue,.82)
	a.sides = 6
	for i in 4:
		var x := i*.021-.032
		var length := .066-.014*absf(1.-i)
		var base := Vector3(x,.071,.002)
		var hinge := base+Vector3(x*.12,length*.57,-.012)
		var tip := base+Vector3(x*.45,length,-.038)
		if fist:
			hinge = base+Vector3(0,.021,-.021)
			tip = base+Vector3(0,-.013,-.04)
		a.rod(base,hinge,.011,hue)
		a.orb(hinge,Vector3.ONE*.011,hue,3)
		a.rod(hinge,tip,.0097,hue)
		a.orb(tip,Vector3.ONE*.0097,hue,3)
	var thumb := Vector3(.039,.042,-.028) if fist else Vector3(.053,.046,-.024)
	var end := Vector3(.013,.065,-.047) if fist else Vector3(.061,.069,-.041)
	a.rod(Vector3(.023,.011,-.007),thumb,.016,hue)
	a.orb(thumb,Vector3.ONE*.015,hue,4)
	a.rod(thumb,end,.013,hue)
	a.orb(end,Vector3.ONE*.013,hue,4)
	if keeper:
		for i in a.xyz.size():
			a.xyz[i] *= 1.21
		a.rod(Vector3.ZERO,Vector3.UP*.021,.043,COAL)
	return a.make(.9)

static func _shirt(a: Shape, hue: Color, trim: Color) -> void:
	var shadow := hue.darkened(.21)
	a.loft(Vector3.ZERO, [
		Vector4(-.05,.13,.099,.0),Vector4(-.038,.171,.128,.018),
		Vector4(.02,.18,.13,.015),Vector4(.049,.17,.12,.016),
		Vector4(.095,.174,.127,.013),Vector4(.119,.169,.122,.012),
		Vector4(.133,.171,.123,.009),Vector4(.17,.16,.118,.016),
		Vector4(.183,.162,.116,.012),Vector4(.25,.171,.124,.006),
		Vector4(.316,.19,.134,-.002),Vector4(.39,.204,.137,-.006),
		Vector4(.46,.22,.115,-.012),Vector4(.51,.189,.101,-.008),
		Vector4(.55,.086,.084,-.011),Vector4(.56,.063,.071,-.011)
	],hue,.9,Basis.IDENTITY,[shadow,trim,hue,shadow,hue,hue.darkened(.07),hue,hue.darkened(.08),hue,hue,hue,hue,hue,hue,trim,trim])
	for i in a.xyz.size():
		var p := a.xyz[i]
		var intensity := 1.-smoothstep(.15,.43,p.y)
		var fold := sin(17.*p.x+42.*p.y+13.*p.z)*intensity
		p.y += .011*fold
		p.z += .004*fold
		a.xyz[i] = p
		a.rgb[i] = a.rgb[i].darkened(.035+.039*fold)
	a.sides = 7
	for side: int in [-1,1]:
		a.rod(Vector3(.104*side,.544,-.005),Vector3(.191*side,.506,-.005),.015,trim)
		a.rod(Vector3(.067*side,.534,-.09),Vector3(0.,.482,-.126),.011,trim)
		a.rod(Vector3(.065*side,.527,-.089),Vector3(0.,.478,-.124),.003,WHITE)
		a.rod(Vector3(.096*side,.526,-.068),Vector3(.182*side,.466,-.073),.008,trim)
		a.rod(Vector3(.166*side,.115,-.047),Vector3(.187*side,.394,-.064),.008,trim)
		a.rod(Vector3(.165*side,.072,.0),Vector3(.199*side,.378,.0),.011,trim)
	# Миниатюрная нашивка и кант по шву.
	a.orb(Vector3(-.085,.414,-.13),Vector3(.021,.027,.005),trim,5)
	a.orb(Vector3(-.085,.414,-.134),Vector3(.015,.021,.005),hue.lightened(.47),5)
	a.rod(Vector3(.059,.395,-.138),Vector3(.105,.404,-.128),.006,trim)

# Повторное использование выкроек между 3D-сценой игры и повтором на экране.
static func clothes(style: int, variant: int) -> Array:
	var keeper := style in [Kit.HOME_KEEPER,Kit.AWAY_KEEPER]
	var jersey: Color = [ORANGE, WHITE,Color("eed45a"),Color("4e8fb3"),Color("171928")][style]
	var trim: Color = [COAL, GREEN, COAL, WHITE, Color("f5d960")][style]
	var pants: Color = [COAL,GREEN,COAL,Color("30354b"),COAL][style]
	var skin: Color = SKIN[variant]
	var hair: Color = HAIR[variant]
	var parts := []
	var a := Shape.new()
	a.sides = 18
	_shirt(a,jersey,trim)
	a.orb(Vector3(0,-.045,.019),Vector3(.168,.098,.126),pants)
	a.rod(Vector3(0,.521,-.013),Vector3(0,.642,-.023),.06,skin)
	parts.append(a.make(.73))
	a = Shape.new()
	a.sides = 20
	a.loft(Vector3.ZERO,[
		Vector4(.006,.009,.006,-.079),Vector4(.012,.035,.038,-.065),
		Vector4(.036,.054,.072,-.025),Vector4(.051,.063,.078,-.019),Vector4(.081,.073,.092,-.008),
		Vector4(.122,.078,.092,-.006),Vector4(.161,.081,.099,.0),
		Vector4(.211,.068,.071,.003), Vector4(.225,.005,.006,.003)
	],skin)
	a.orb(Vector3(0,.182,.009),Vector3(.083,.047+(variant%3)*.009,.102),hair)
	a.orb(Vector3(0,.142,.048),Vector3(.078,.081,.063),hair)
	a.orb(Vector3(0,.091,-.099),Vector3(.012,.019,.014),skin)
	a.orb(Vector3(0,.128,-.095),Vector3(.012,.025,.009),skin)
	a.sides = 6
	for sign_x: int in [-1,1]:
		a.orb(Vector3(.075*sign_x,.09,-.004),Vector3(.012,.023,.014),skin)
		a.rod(Vector3(.014*sign_x,.12,-.098),Vector3(.049*sign_x,.123,-.079),.006,hair)
		a.orb(Vector3(.028*sign_x,.109,-.093),Vector3(.012,.004,.003),Color("cdb7a1"))
		a.orb(Vector3(.028*sign_x,.109,-.096),Vector3(.005,.004,.002),COAL)
		a.rod(Vector3(.069*sign_x,.12,-.037),Vector3(.077*sign_x,.17,-.007),.009,hair)
	a.orb(Vector3(0,.05,-.095),Vector3(.021,.008,.006),skin.darkened(.42))
	if style in [Kit.HOME,Kit.HOME_KEEPER]:
		a.orb(Vector3(0,.054,-.10),Vector3(.016,.003,.003),Color("e0d0bd"))
	for i in 12:
		var x := .053*sin(i*1.381)
		var z := .066*cos(i*1.381)
		a.orb(Vector3(x,.209+.009*sin(2.99*i),z),Vector3(.026,.013+.006*(variant%2),.036),hair.lightened(.017),4)
	parts.append(a.make(.8))
	for upper in [true,false]:
		a = Shape.new()
		a.sides = 8
		if upper:
			a.loft(Vector3.ZERO, [
				Vector4(-.18,.016,.018,0),Vector4(-.08,.068,.073,0),
				Vector4(.1,.085,.081,0),Vector4(.448,.074,.078,0),Vector4(.469,.076,.079,0),Vector4(.54,.075,.078,0),
				Vector4(.6,.077,.075,0),Vector4(.63,.057,.056,0),
				Vector4(.79,.055,.05,0),Vector4(1.09,.042,.044,0)
			],jersey,1.,Basis.IDENTITY,[jersey,jersey,jersey,jersey,trim,jersey,trim,trim,jersey if keeper else skin,jersey if keeper else skin])
		else:
			a.loft(Vector3.ZERO,[
				Vector4(-.11,.042,.043,0),Vector4(.21,.054,.052,0),
				Vector4(.71,.038,.043,0),Vector4(1.02,.03,.031,0)
			],jersey if keeper else skin)
		parts.append(a.make(.81))
	parts.append(_hand(skin,keeper,false))
	a = Shape.new()
	a.sides = 10
	a.loft(Vector3.ZERO,[
		Vector4(-.09,.080,.088,0),Vector4(.16,.095,.113,0),
		Vector4(.55,.095,.109,0),Vector4(.587,.096,.11,0),Vector4(.652,.093,.106,0),
		Vector4(.683,.086,.083,0),Vector4(.894,.066,.075,0),
		Vector4(1.076,.05,.058,0)
	],skin,.9,Basis.IDENTITY,[pants,pants,pants,jersey,pants,skin,skin,skin])
	parts.append(a.make(.74))
	a = Shape.new()
	a.sides = 8
	var sock := jersey if style in [Kit.HOME,Kit.AWAY] else pants
	a.loft(Vector3.ZERO,[
		Vector4(-.087,.053,.054,0),Vector4(.104,.055,.066,0),
		Vector4(.19,.059,.067,0),Vector4(.229,.063,.07,0),Vector4(.257,.064,.071,0),
		Vector4(.38,.063,.078,0),Vector4(.86,.039,.043,0),Vector4(1.,.039,.044,0)
	],sock,1.,Basis.IDENTITY,[skin,skin,trim,sock,trim,sock,sock,sock])
	parts.append(a.make(.8))
	a = Shape.new()
	a.sides = 8
	var boot: Color = [COAL,WHITE,COAL,Color("dd8049"),COAL][variant]
	a.loft(Vector3.ZERO,[
		Vector4(-.075,.052,.13,-.071),Vector4(-.047,.057,.139,-.075),
		Vector4(-.018,.054,.119,-.058),Vector4(.024,.043,.063,.0),
		Vector4(.029,.002,.001,0)
	],boot,.76,Basis.IDENTITY,[COAL,boot,boot,boot,COAL])
	for i in 3:
		a.rod(Vector3(-.027,-.004-i*.007,-.058-i*.017),Vector3(.027,-.004-i*.007,-.058-i*.017),.003,WHITE.darkened(.2))
	parts.append(a.make(.66))
	parts.append(_hand(skin,keeper,true))
	return parts

func _piece(mesh: Mesh) -> Node3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func dress(style: int, number: int, wardrobe: Dictionary) -> void:
	kit = style
	actor = number
	var variant := posmod(actor*7+kit,SKIN.size())
	var key := style*10+variant
	if not wardrobe.has(key):
		wardrobe[key] = clothes(style,variant)
	var models: Array = wardrobe[key]
	relaxed = models[4]
	closed = models[8]
	body = _piece(models[0])
	head = _piece(models[1])
	for i in 2:
		for j in 3:
			arms.append(_piece(models[2+j]))
			legs.append(_piece(models[5+j]))
	phase = fposmod(actor*2.35+kit*.314,TAU)
	scale = Vector3.ONE*(.976+.049*(.5+.5*cos(actor*4.32+kit)))

func _bone(node:Node3D, a:Vector3, b:Vector3) -> void:
	var d := b-a
	var axis := Basis(Quaternion(Vector3.UP,d.normalized()))
	axis.y *= d.length()
	node.transform = Transform3D(axis,a)

func _joint(a:Vector3, b:Vector3, hint:Vector3, radius:float) -> Vector3:
	var d := (b-a).normalized()
	var bend := (hint-d*hint.dot(d)).normalized()
	return a.lerp(b,.512) + bend*sqrt(maxf(.00032,radius*radius-.25*a.distance_squared_to(b)))

func pose(t:float, travel:float, speed:float, action:int, amount:float) -> void:
	var run := clampf(speed/3.6,.0,1.0)
	var walking := smoothstep(.015,.75,speed)
	var angle := phase + TAU*travel/(1.58 if kit in [Kit.AWAY, Kit.AWAY_KEEPER,Kit.OFFICIAL] else 2.04)
	var cycle := sin(angle)
	var pulse := .5+.5*sin(t*5.91+phase)
	var jump := .0
	if action in [Action.ARMS_UP,Action.FIST,Action.OPEN,Action.HOLD]:
		jump = maxf(0.,2.2*(pulse-.55))*amount*(.085+.059*sin(phase))
	var lift := .01*sin(t*3.+phase)+walking*(.017+.039*run)*absf(cycle)+jump
	var tired := amount if action == Action.TIRED else .0
	var hip := Vector3(.026*cycle*walking,.953+lift,.0)
	var lean := -.089-.20*run-.38*tired+.15*amount*(1.-tired)
	var shoulder_turn := .153*walking*cycle+.079*sin(t*3.2+phase)
	body.transform = Transform3D(Basis.from_euler(Vector3(lean,shoulder_turn,-.038*cycle*walking)),hip)
	head.position = body.transform*Vector3(0,.579,-.028)
	head.rotation = Vector3(lean*.22-.24*tired+.083*sin(t*2.6+phase),.24*sin(t*1.61+phase),.068*cos(t*2.+phase))
	for j in 2:
		var s := j*2.-1.
		var step := sin(angle+PI*j)
		var up := maxf(0.,cos(angle+PI*j))
		var root := hip+Vector3(s*.088,-.03,.0)
		var ankle := Vector3(s*(.139+.025*cycle),.081+jump+walking*up*(.098+.19*run),-step*(.22+.153*run)*walking+.058*s*(1.-walking))
		var knee := _joint(root,ankle,Vector3(s*.11,0.,-1.),.438)
		_bone(legs[j*3],root,knee)
		_bone(legs[j*3+1],knee,ankle)
		legs[j*3+2].position = ankle
		legs[j*3+2].rotation = Vector3(-up*run*.76,-s*.13,.0)
		var shoulder := body.transform*Vector3(.181*s,.443,-.003)
		var running := Vector3(.059*s,-.54+.177*run,.305*step*walking-.095)
		var motion := running
		var sway := .09*sin(t*5.25+phase+j)
		match action:
			Action.OPEN: motion = Vector3(s*(.446+sway*.5),.136+sway+.108*s,-.287)
			Action.ARMS_UP: motion = Vector3(s*(.183+sway),.464+sway*.76,-.157-.095*s)
			Action.FIST: motion = Vector3(s*.109,.436+sway,-.169) if j==1 else Vector3(-.248,-.093+sway,-.386)
			Action.CLAP: motion = Vector3(s*(-.151+.102*(1.+cos(t*13.+phase))),.364,-.333)
			Action.EMBRACE: motion = Vector3(s*.254,.069+sway*.4,-.438) if j==0 else Vector3(.394,.215+sway,-.153)
			Action.CALL: motion = Vector3(-.173,.187,-.149) if j==1 else Vector3(-.558,.104,-.158)
			Action.TIRED: motion = Vector3(s*.063,-.52,.04)
			Action.WAIVE: motion = Vector3(s*.342,.248+sway,-.362)
			Action.HOLD: motion = Vector3(s*(-.035),.326+.193*amount,-.22)
		var wrist := shoulder+running.lerp(motion,amount if action!=Action.HOLD else 1.)
		var elbow := _joint(shoulder,wrist,Vector3(s*.447,-.52,.633),.305)
		_bone(arms[j*3],shoulder,elbow)
		_bone(arms[j*3+1],elbow,wrist)
		var hand := arms[j*3+2] as MeshInstance3D
		hand.position = wrist
		var fist := action in [Action.FIST,Action.HOLD] or (j==1 and action==Action.ARMS_UP) or (amount<.2 and run>.5)
		var form := closed if fist else relaxed
		if hand.mesh != form:
			hand.mesh = form
		var up_hand := ((wrist-elbow).normalized()+Vector3(0,.15,-.17)).normalized()
		var right := up_hand.cross(Vector3(s,.05,.171)).normalized()
		hand.basis = Basis(right,up_hand,right.cross(up_hand))
		palms[j] = wrist
# После шага всех участников используем окончательное положение плеча
# партнёра. Кисть остаётся на форме при движении и подпрыгивании вдвоём.
func embrace(j: int, partner: Node3D, at: Vector3, weight: float) -> void:
	if weight<=0.:
		return
	var s := j*2.-1.
	var goal := to_local(partner.to_global(at))
	var shoulder := arms[j*3].position
	var hand := arms[j*3+2] as MeshInstance3D
	var wrist := hand.position.lerp(goal,weight)
	wrist = shoulder+(wrist-shoulder).limit_length(.603)
	var outside := Vector3(s*.43,.33,.544)
	var elbow := arms[j*3+1].position.lerp(_joint(shoulder,wrist,outside,.305),weight)
	_bone(arms[j*3],shoulder,elbow)
	_bone(arms[j*3+1],elbow,wrist)
	hand.mesh = relaxed
	hand.position = wrist
	var dir := (wrist-elbow).normalized()
	var y := (dir+Vector3(0.,-.46,-.23)).normalized()
	var x := y.cross(Vector3(s,.05,.171)).normalized()
	hand.basis = Basis(x,y,x.cross(y))
	palms[j] = wrist
