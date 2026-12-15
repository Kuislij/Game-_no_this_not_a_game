extends "res://memory/opera/workshop.gd"
## Approach from the square. The playable strip along the side wing is original scenery.
var spawn := Vector3(22.65,0,15)
var steps: Array[Vector3] = [
	Vector3(22.65,0.48,1.3), Vector3(22.65,1.09,-0.1),
	Vector3(22.65,1.87,-1.5), Vector3(22.65,2.64,-2.9), Vector3(22.65,3.38,-4.3)
]
var window := Vector3(22.65,3.38,-9.6)
var wide_from := Vector3(24,5.1,29)
var wide_at := Vector3(3,8.5,-1)
const SNOW := Color("eaf3ff")
const GRANITE := Color("745554")
const CREAM := Color("e7cd9f")
const CHALK := Color("efe6d9")
const ASH := Color("c6cbc5")
const IRON := Color("344245")
const TEAL := Color("336056")
const PANEL := Color("533e37")

func build() -> void:
	setup()
	_square()
	_front()
	_walkway()
	flush()

func _square() -> void:
	solid(Vector3(0,-0.25,0), Vector3(180,0.5,180))
	box(Vector3(0,-0.25,0),Vector3(180,0.5,180),SNOW)
	# Broad stairs and terraced granite forecourt.
	for i in 6:
		var y := (i+1)*0.14
		var z := 5.95-i*0.36
		box(Vector3(0, y*0.5, z),Vector3(16.0,y,0.36),GRANITE)
		box(Vector3(0, y-0.017, z+0.006),Vector3(16.02,0.036,0.37),SNOW)
		solid(Vector3(0,y*0.5,z),Vector3(16.0,y,0.36))
	for side in [-1,1]:
		var x: float = side*13.4
		box(Vector3(x,0.46,4.35),Vector3(10.8,0.92,1.0),GRANITE)
		box(Vector3(x,0.935,4.35),Vector3(10.89,0.055,1.09),SNOW)
		solid(Vector3(x,0.48,4.35),Vector3(10.8,0.96,1.0))
	solid(Vector3(0,0.42,1.98),Vector3(39.8,0.84,3.98))
	box(Vector3(0,0.42,1.98),Vector3(39.8,0.84,3.98),GRANITE)
	box(Vector3(0,0.823,1.98),Vector3(39.8,0.034,3.98),SNOW)

func _front() -> void:
	solid(Vector3(0,9,-30),Vector3(44,18,60))
	box(Vector3(0,9.3,-17),Vector3(44,18.6,28),CREAM)
	box(Vector3(0,2.35,-1.5),Vector3(44,4.70,3),ASH)
	box(Vector3(0,2.35,0.04),Vector3(44.25,4.70,0.08),ASH)
	box(Vector3(0,4.71,-1.4),Vector3(44.25,0.19,3.7),IVORY)
	for side in [-1,1]:
		box(Vector3(side * 17.0,11.6,-1.5),Vector3(10.0,13.8,3),CREAM)
	box(Vector3(0,17.4,-1.5),Vector3(24,2.4,3),CREAM)
	for i in 6:
		var x := (i-2.5)*4.8
		column(Vector3(x,9.4,-0.53),1.16,9.4,CHALK)
		box(Vector3(x,13.96,-0.58),Vector3(1.48,0.44,1.48),IVORY)
	for i in range(-2,3):
		var x := i * 4.8
		box(Vector3(x,9.45,-2.9),Vector3(3.55,9.4,0.21),DARK)
		for j in 28:
			var a := PI/28*(j+0.5)
			box(Vector3(x+cos(a)*2.02,14.18+sin(a)*2.02,-0.66),Vector3(0.39,0.25,1.45),IVORY,STONE,Basis(Vector3.BACK,a))
		if abs(i)<2:
			box(Vector3(x,2.47,0.12),Vector3(2.56,3.25,0.1),DARK)

func _walkway() -> void:
	# Hand-built bench and progressively higher supports for contextual jumps.
	var bench := steps[0]
	solid(bench-Vector3.UP*0.055, Vector3(1.87,0.11,0.66))
	for i in 6:
		box(bench + Vector3(0,-0.054,0.11*(i-2.5)),Vector3(1.86,0.076,0.103),PANEL)
	box(bench-Vector3.UP*0.012,Vector3(1.87,0.024,0.66),SNOW)
	for side in [-1,1]:
		for z in [-0.26,0.26]:
			var foot := bench+Vector3(side*0.69,0,z)
			column(foot-Vector3.UP*0.27,0.07,0.42,IRON,METAL)
	var base := steps[1]
	box(base-Vector3.UP*0.53,Vector3(0.74,1.06,0.74),GRANITE)
	box(base-Vector3.UP*0.023,Vector3(0.85,0.046,0.85),SNOW)
	solid(base-Vector3.UP*0.545,Vector3(0.84,1.09,0.84))
	for i in [2,3]:
		var p := steps[i]
		box(p-Vector3.UP*0.11,Vector3(1.45,0.13,0.9),TEAL,METAL)
		box(p-Vector3.UP*0.025,Vector3(1.46,0.05,0.92),SNOW)
		solid(p-Vector3.UP*0.09,Vector3(1.45,0.18,0.92))
	var ledge := Vector3(22.48,3.38,-7.5)
	box(ledge-Vector3.UP*0.16,Vector3(1.18,0.22,7.3),CHALK)
	box(ledge-Vector3.UP*0.027,Vector3(1.18,0.054,7.3),SNOW)
	solid(ledge-Vector3.UP*0.135,Vector3(1.18,0.27,7.3))
	box(Vector3(22.035,4.7,-9.6),Vector3(0.12,2.65,1.55),LIGHT,LIT)
	bulb_at(Vector3(22.58,4.08,-9.6),Color("ffb365"),2.9,4.0)

