extends RefCounted
## Trees retain the original layout. Each site stores X, Z, yaw and scale.
## Trees in the fenced garden retain their existing collisions.

const TREES := [
	Vector4(-5.32441044, 6.36342716, 1.50285983, 1.04204428),
	Vector4(-4.95885372, 1.35783756, -2.28739977, 1.15018797),
	Vector4(-5.30209684, -2.44960475, 2.96839023, 1.44209433),
	Vector4(-4.06317711, -7.26151323, 0.294977427, 0.843279481),
	Vector4(-4.51393032, -10.4189291, 1.61477876, 1.40717554),
	Vector4(-4.58011055, -15.0515289, -0.643002033, 1.25393462),
	Vector4(-3.67517233, -20.5341816, 2.44, 1.06866109),
	Vector4(-3.71163154, -24.6099567, -0.0403048992, 1.26650572),
	Vector4(-5.34038353, -29.0491867, -1.70694232, 1.40865099),
	Vector4(-4.49200249, -35.0590591, 1.45519853, 1.47096241),
	Vector4(-3.65342903, -39.7867393, -2.66193223, 1.23628771),
	Vector4(-4.36857843, -42.4069481, 1.43532109, 0.870709777),
	Vector4(-9.48904991, 5.92926979, 0.550237417, 0.844012678),
	Vector4(-11.0399389, 4.27014351, 1.57808375, 1.27098608),
	Vector4(-6.67426872, -0.966200888, 1.0305059, 1.30826724),
	Vector4(-8.44129562, -4.31094742, -0.308213472, 1.28637719),
	Vector4(-10.9989243, -5.56244898, -2.82198191, 0.885655046),
	Vector4(-9.68077278, -10.9849977, 0.571083546, 1.03557217),
	Vector4(-9.97251606, -13.9783669, -2.0716455, 1.04589844),
	Vector4(-6.47769499, -16.6725922, 0.671856642, 0.997372091),
	Vector4(-7.62450933, -19.2546558, -1.38907194, 1.4191668),
	Vector4(-9.06003761, -23.5840263, -1.56102252, 1.05777907),
	Vector4(-8.65516472, -25.9019337, -2.94173265, 1.06978357),
	Vector4(-13.6490955, -29.3522968, 2.14984965, 1.27894557),
	Vector4(-13.2946291, -34.6973381, 1.74081779, 0.974226117),
	Vector4(-11.8415337, -36.6147842, 2.26664376, 0.905188501),
	Vector4(-11.719202, -41.387043, 1.75758004, 1.01802301),
	Vector4(-13.1112442, -42.8885345, 2.32423759, 1.42059875),
	Vector4(5.08753347, 6.15729141, 1.9677999, 1.47580528),
	Vector4(4.47016287, 1.93102336, 1.39885449, 1.3812623),
	Vector4(5.12488079, -1.79770517, -0.604109049, 0.892807245),
	Vector4(3.56258726, -5.89199543, -1.32130408, 1.02145076),
	Vector4(4.73353815, -11.3090763, 0.380962372, 0.93892169),
	Vector4(3.72955656, -16.4848289, -2.35174131, 0.87625891),
	Vector4(4.89631939, -19.7338123, 0.731568813, 1.15545273),
	Vector4(4.3202877, -24.8312321, 0.0388348103, 0.925543904),
	Vector4(4.79351139, -29.9273872, -1.28274167, 1.37818146),
	Vector4(4.19910049, -35.3857727, 3.09921575, 1.11310089),
	Vector4(4.90943384, -37.9928474, 2.35115647, 1.0712359),
	Vector4(4.71302509, -43.7382011, -0.609491825, 1.55633903),
	Vector4(10.5473423, 7.09883881, -3.06219959, 0.945755303),
	Vector4(9.21594143, 3.54168653, -1.03942609, 1.16648126),
	Vector4(8.40315914, 1.45254755, 2.91859794, 0.884343147),
	Vector4(11.309144, -2.91044235, -0.417192459, 0.965013802),
	Vector4(8.76403809, -7.62664461, 1.74512839, 1.02585554),
	Vector4(7.96961021, -11.067791, -2.31522584, 1.2578454),
	Vector4(7.58602047, -12.596591, 2.21037745, 1.40265155),
	Vector4(13.7392426, -17.4387798, 0.142822027, 1.39304483),
	Vector4(7.99641752, -20.2387238, -0.723636866, 1.36035693),
	Vector4(6.66248751, -24.6636829, -2.5736196, 0.893352926),
	Vector4(9.48665714, -28.2937565, 0.969740152, 1.19724083),
	Vector4(9.22028923, -30.4199505, 0.342529297, 0.969501197),
	Vector4(9.09006119, -34.9768829, 1.99431825, 1.23476052),
	Vector4(9.71020889, -38.4166107, 2.55145812, 0.833675921),
	Vector4(7.98002863, -41.1524811, 1.98693871, 1.0414257),
	Vector4(8.85444641, -44.4717903, 1.83747888, 1.35055757),
]

const SHRUBS := [
	Vector4(-4.252, 5.309, 1.983, 0.87),
	Vector4(-4.273, 1.47, 1.334, 0.79),
	Vector4(-4.488, -1.978, 2.448, 0.762),
	Vector4(-4.555, -8.431, 0.205, 0.941),
	Vector4(-4.386, -15.867, -2.507, 1.067),
	Vector4(-4.199, -19.613, -1.987, 0.806),
	Vector4(-4.326, -25.119, -2.795, 0.792),
	Vector4(-4.268, -28.058, -0.883, 0.846),
	Vector4(-4.403, -32.539, -2.569, 1.127),
	Vector4(-3.965, -35.791, -0.802, 0.865),
	Vector4(-4.187, -39.128, -3.02, 0.842),
	Vector4(4.139, 5.631, 0.629, 0.815),
	Vector4(4.646, -2.494, -0.209, 0.95),
	Vector4(3.931, -4.025, -0.855, 1.015),
	Vector4(4.437, -9.747, -0.191, 0.894),
	Vector4(4.71, -14.765, -2.525, 0.98),
	Vector4(4.886, -16.709, -0.089, 0.963),
	Vector4(4.206, -20.079, -2.45, 1.078),
	Vector4(4.6, -23.983, 2.642, 1.128),
	Vector4(4.686, -26.711, 2.969, 1.149),
	Vector4(4.237, -32.336, -2.814, 1.147),
	Vector4(4.687, -37.198, -0.931, 0.778),
	Vector4(4.161, -40.615, -2.012, 0.902),
]

const SPRIGS := [
	Vector4(-4.263, 3.992, 2.51, 1.111),
	Vector4(-4.418, 0.032, -0.524, 0.998),
	Vector4(-4.038, -3.346, -0.506, 0.995),
	Vector4(-3.704, -9.263, 0.732, 0.973),
	Vector4(-4.295, -11.709, -0.943, 1.155),
	Vector4(-4.043, -14.56, 0.903, 0.777),
	Vector4(-4.304, -17.006, -1.001, 0.978),
	Vector4(-3.817, -18.464, -2.812, 0.769),
	Vector4(-3.73, -23.919, -2.015, 0.958),
	Vector4(-3.631, -25.774, -3.136, 1.109),
	Vector4(-4.583, -27.206, -1.256, 0.806),
	Vector4(-3.644, -28.857, 1.9, 1.089),
	Vector4(-4.021, -33.99, -1.075, 1.07),
	Vector4(-4.348, -37.282, 3.004, 0.74),
	Vector4(-3.844, -37.74, 0.343, 1.07),
	Vector4(-4.39, -40.45, 0.622, 0.951),
	Vector4(3.984, 2.857, 1.132, 0.861),
	Vector4(4.02, 0.637, 0.445, 1.181),
	Vector4(4.306, -3.689, 2.213, 0.74),
	Vector4(3.782, -3.091, 2.51, 1.079),
	Vector4(4.586, -16.091, 1.709, 1.151),
	Vector4(4.599, -15.529, -1.14, 1.101),
	Vector4(4.253, -17.91, 1.002, 0.711),
	Vector4(3.966, -18.631, 2.227, 0.848),
	Vector4(4.279, -21.438, -1.971, 1.034),
	Vector4(4.093, -22.798, -2.32, 1.158),
	Vector4(3.82, -25.693, 1.429, 1.079),
	Vector4(3.72, -28.009, 2.084, 0.838),
	Vector4(3.803, -33.588, 2.373, 0.824),
	Vector4(3.991, -38.593, -0.888, 1.049),
	Vector4(4.331, -39.193, -0.412, 1.013),
	Vector4(4.536, -41.963, 0.033, 1.001),
]


const CANOPY := preload("res://memory/winter/grove/canopy.glb")
const TREES_BY_ROW := ["Linden", "Elm", "Ash", "Maple", "Elm", "Linden", "Maple", "Ash"]
const BORDER := ["Rosa", "Osier", "Briar", "Hips"]


static func _piece(parent: Node3D, mesh: Mesh, surface: Material, site: Vector4, limit: float) -> MeshInstance3D:
	var plant_mesh := MeshInstance3D.new()
	plant_mesh.mesh = mesh
	plant_mesh.material_override = surface
	plant_mesh.position = Vector3(site.x, 0., site.y)
	plant_mesh.rotation.y = site.z
	plant_mesh.visibility_range_end = limit
	parent.add_child(plant_mesh)
	return plant_mesh


static func _shadow(tree: MeshInstance3D, outline: Mesh) -> void:
	# The main limbs carry the shadows. Their curves coincide at both mesh
	# resolutions, so the sun can move without swapping the shadow silhouette.
	var shade := MeshInstance3D.new()
	shade.mesh = outline
	shade.lod_bias = .68
	shade.visibility_range_end = tree.visibility_range_end
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.add_child(shade)


static func plant(garden: Node3D, park) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://memory/winter/grove/rime.gdshader")
	surface.set_shader_parameter("bark_rgb", preload("res://memory/winter/bark_brown_02_Diffuse.jpg"))
	surface.set_shader_parameter("bark_n", preload("res://memory/winter/bark_brown_02_nor_gl.jpg"))
	surface.set_shader_parameter("bark_r", preload("res://memory/winter/bark_brown_02_Rough.jpg"))
	surface.set_shader_parameter("loose_crh", preload("res://memory/opera/thaw/loose_crh.jpg"))
	surface.set_shader_parameter("loose_n", preload("res://memory/opera/thaw/loose_n.jpg"))
	var nursery := CANOPY.instantiate()
	var stock := {}
	for item: MeshInstance3D in nursery.find_children("*", "MeshInstance3D", true, false):
		stock[String(item.name)] = item.mesh
	nursery.free()

	# The fence separates the high-detail specimens from the background trees.
	# Each mesh also has the importer's screen-space LODs, with no switch of
	# silhouettes as the player approaches. Use the same light as the sculptures.
	for i in TREES.size():
		var site: Vector4 = TREES[i]
		var near_path := absf(site.x) < 6.
		var species: String = TREES_BY_ROW[i % TREES_BY_ROW.size()]
		var model: String = species if near_path else species + "Far"
		var tree := _piece(garden, stock[model], surface, site, 36.)
		tree.lod_bias = .89 if near_path else .61
		if near_path:
			# Preserve the old 32 cm box at cat height as the crown changes size.
			var girth := lerpf(1., site.w, .26)
			tree.scale = Vector3(girth, .67 + .31*site.w, girth)
			_shadow(tree, stock[species + "Far"])
			park.solid(tree.position + Vector3.UP*1.7, Vector3(.32, 3.4, .32))
		else:
			tree.scale = Vector3.ONE*site.w
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for i in SHRUBS.size():
		var site: Vector4 = SHRUBS[i]
		var species: String = BORDER[i % BORDER.size()]
		var bush := _piece(garden, stock[species], surface, site, 29.)
		bush.scale = Vector3(.81, .78, .81)*site.w
		bush.lod_bias = .74
		_shadow(bush, stock[species + "Far"])
	for i in SPRIGS.size():
		var site: Vector4 = SPRIGS[i]
		var sprig := _piece(garden, stock["Weed" if i%2 else "Cane"], surface, site, 23.)
		sprig.scale = Vector3(.48, .79, .48)*site.w
		sprig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
