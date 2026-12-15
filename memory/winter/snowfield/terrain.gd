extends RefCounted
## The 5 cm survey keeps gameplay's flat floor. The field stores elevation,
## compaction, object shelter and wind exposure on exactly the mesh vertices.
const RELIEF := preload("res://memory/winter/snowfield/bed.png")
const WIDTH := 14.4
const LENGTH := 4.8
const COUNT := 12
const FIRST := -46.4
const LAST := FIRST + COUNT * LENGTH

static func mount(park) -> void:
	var lane := ShaderMaterial.new()
	lane.shader = preload("res://memory/winter/walk.gdshader")
	lane.set_shader_parameter("bed", RELIEF)
	lane.set_shader_parameter("powder", preload("res://memory/opera/thaw/loose_crh.jpg"))
	lane.set_shader_parameter("powder_n", preload("res://memory/opera/thaw/loose_n.jpg"))
	lane.set_shader_parameter("trodden", preload("res://memory/opera/thaw/press_crh.jpg"))
	lane.set_shader_parameter("trodden_n", preload("res://memory/opera/thaw/press_n.jpg"))
	var tile := PlaneMesh.new()
	tile.size = Vector2(WIDTH, LENGTH)
	tile.subdivide_width = RELIEF.get_width() - 2
	tile.subdivide_depth = roundi((RELIEF.get_height() - 1.) / COUNT) - 1
	for i in COUNT:
		_sheet(park, tile, lane, 0., FIRST + (i + .5) * LENGTH)
	# Four flat aprons join the constant border of the survey.
	var flank := PlaneMesh.new()
	flank.size = Vector2(60. - WIDTH * .5, 150.)
	for side in [-1, 1]:
		_sheet(park, flank, lane, side * (60. - flank.size.x * .5), 0.)
	var fore := PlaneMesh.new()
	fore.size = Vector2(WIDTH, FIRST + 75.)
	_sheet(park, fore, lane, 0., FIRST - fore.size.y * .5)
	var aft := PlaneMesh.new()
	aft.size = Vector2(WIDTH, 75. - LAST)
	_sheet(park, aft, lane, 0., LAST + aft.size.y * .5)

static func _sheet(park, plane: PlaneMesh, material: ShaderMaterial, x: float, z: float) -> void:
	var item: MeshInstance3D = park.part(park, plane, Vector3(x, 0., z), material)
	item.extra_cull_margin = .28
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func imprint(park, p: Vector3, yaw: float) -> void:
	if not park.paw_mesh:
		var plane := PlaneMesh.new()
		plane.size = Vector2(.073, .077)
		plane.subdivide_width = 5
		plane.subdivide_depth = 5
		var m := ShaderMaterial.new()
		m.shader = preload("res://memory/winter/print.gdshader")
		m.set_shader_parameter("bed", RELIEF)
		m.set_shader_parameter("stamp", preload("res://memory/winter/snowfield/pads.png"))
		plane.material = m
		park.paw_mesh = plane
	# Keep the original cadence, side and count. The controller emits a step
	# before posing the next frame. A hind foot's last anchor remains fixed
	# while the toes are lifting, unlike the moving ankle position.
	var side := 1.
	var parent: Node = park.get_parent()
	var player = parent.get("player") if parent else null
	if player and player.hero:
		side = player.side
		for paw in player.hero.legs:
			if paw.front or paw.side != side:
				continue
			var contact: Vector3 = paw.at + Vector3.FORWARD.rotated(Vector3.UP, paw.angle) * .008
			if absf(contact.y) < .02 and contact.distance_squared_to(p) < .086 * .086:
				p = contact
				yaw = paw.angle
			break
	var item: MeshInstance3D = park.part(park.prints, park.paw_mesh, Vector3(p.x, .0014, p.z), null)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.extra_cull_margin = .24
	item.transform.basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(side, 1., 1.))
	if park.prints.get_child_count() > 420:
		park.prints.get_child(0).queue_free()
