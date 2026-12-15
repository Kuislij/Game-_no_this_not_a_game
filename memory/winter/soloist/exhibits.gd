extends RefCounted
## Blender exports may wrap each static mesh in an inert Node3D. Keep the bow
## in the same model frame as the sculpture. park.animate moves its origin.

const MUSIC := preload("res://memory/winter/soloist/Serenade.glb")
const TROPHY := preload("res://memory/winter/soloist/Victory.glb")
const BASE := preload("res://memory/winter/forge/Gefest.glb")

static func _metalwork(owner, model: Node3D, palette: Dictionary) -> void:
	for item: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var key := String(item.name)
		if key == "Bow":
			owner.bow = item
		if key == "Snow":
			item.material_override = preload("res://memory/winter/snow.tres")
		elif key == "Enamel":
			var ceramic := StandardMaterial3D.new()
			ceramic.albedo_color = Color("eee9d9")
			ceramic.metallic = .16
			ceramic.roughness = .33
			item.material_override = ceramic
		elif palette.has(key):
			var finish: Array = palette[key]
			item.material_override = owner.metal(Color(finish[0]), finish[1], finish[2])
		else:
			push_warning("Unexpected forging " + key)
			item.material_override = owner.metal(Color("52545b"), .54, .38)


static func violin(owner, park) -> void:
	var model := MUSIC.instantiate() as Node3D
	owner.add_child(model)
	model.position = park.VIOLIN + Vector3.RIGHT * .25
	_metalwork(owner, model, {
		"Bronze": ["ae9075", .57, .17],
		"Graphite": ["3d3737", .50, .20],
		"Plates": ["575f69", .56, .42],
		"Blued": ["3b4149", .57, .41],
		"Trim": ["d8ac6a", .73, .13],
		"Chased": ["949896", .70, .20],
		"Ribbons": ["636c74", .61, .67],
		"Copper": ["753f2b", .57, .04],
		"Violin": ["b16942", .64, .13],
		"Bow": ["efbd6c", .81, .02],
		"Notation": ["303136", .43, .0]
	})
	assert(owner.bow != null)


static func cup(owner, park) -> void:
	var model := TROPHY.instantiate() as Node3D
	owner.add_child(model)
	model.position = park.CUP
	_metalwork(owner, model, {
		"Stand": ["444a50", .55, .43],
		"Panel": ["acb2b4", .68, .18],
		"Rim": ["cbd0d1", .84, .19],
		"Brass": ["cf994c", .66, .05],
		"Repousse": ["aab1b4", .75, .21],
		"Oxide": ["42484c", .43, .22]
	})
	_flags(model)
	var foot := BASE.instantiate() as Node3D
	owner.add_child(foot)
	foot.position = park.CUP
	for item: MeshInstance3D in foot.find_children("*", "MeshInstance3D", true, false):
		item.material_override = owner.metal(Color("444a50"), .55, .43)

# Two rows of vitreous enamel on the tapered foot. One vertex-coloured draw.
const COLORS := {
	"r": Color("c42330"), "b": Color("2653a0"), "w": Color("f5f4ed"),
	"k": Color("202025"), "y": Color("f7c74b"), "g": Color("187559")
}
const BANDS := ["wbr", "kyr", "rrr", "gwr", "ryr", "bwr", "byr", "rwr", "gwr", "rwb", "kry"]
const HORIZONTAL := [0, 2, 4, 7, 9, 10]


static func _tile(st: SurfaceTool, p: Vector3, dx: Vector3, dy: Vector3, tint: Color, normal: Vector3) -> void:
	st.set_normal(normal)
	st.set_color(tint)
	for corner: Vector3 in [p, p + dy, p + dx + dy, p, p + dx + dy, p + dx]:
		st.add_vertex(corner)


static func _flags(model: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 2:
		var y := .684 + .041 * row
		var radius := .239 - .30 * (y - .661) + .0013
		for j in range(-19, 20):
			if row == 1 and absi(j) < 4:
				continue
			var angle := TAU * j / 39.
			var n := Vector3.BACK.rotated(Vector3.UP, angle)
			var dx := Vector3.RIGHT.rotated(Vector3.UP, angle) * .029
			var dy := (n * .30 - Vector3.UP) * .0185
			var normal := (n + Vector3.UP * .30).normalized()
			var first := n * radius + Vector3.UP * y - (dx + dy) * .5
			var index := posmod(j + 2 + row * 3, BANDS.size())
			var line: String = BANDS[index]
			var horizontal := index in HORIZONTAL
			var across := dx if horizontal else dx / 3.
			var down := dy / 3. if horizontal else dy
			for i in 3:
				var p := first + (down if horizontal else across) * i
				_tile(st, p, across, down, COLORS[line[i]], normal)
			if index == 2:
				var center := first + .5 * (dx + dy) + n * .0005
				_tile(st, center - dx * .06 - dy * .36, dx * .12, dy * .72, Color.WHITE, normal)
				_tile(st, center - dx * .23 - dy * .09, dx * .46, dy * .18, Color.WHITE, normal)
	var enamel := StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo = true
	enamel.roughness = .33
	enamel.metallic = .10
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := MeshInstance3D.new()
	strip.mesh = st.commit()
	strip.material_override = enamel
	model.add_child(strip)
