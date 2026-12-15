extends RefCounted
## Одна выкройка для поля и повтора. У всех уровней детализации единицы — метры.
const MATCH := preload("res://memory/arena/squad/match.gdshader")
const KNIT := preload("res://memory/arena/squad/interlock.png")
const DIGITS := preload("res://memory/arena/squad/digits.png")

static var _badge: ImageTexture
static var _tried := false
static var _materials: Dictionary = {}

static func crest() -> ImageTexture:
	if not _tried:
		_tried = true
		var path := ProjectSettings.globalize_path("res://build/private/crest.png") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("private/crest.png")
		if FileAccess.file_exists(path):
			var bitmap := Image.load_from_file(path)
			if bitmap != null and not bitmap.is_empty():
				bitmap.convert(Image.FORMAT_RGBA8)
				bitmap.fix_alpha_edges()
				bitmap.generate_mipmaps()
				_badge = ImageTexture.create_from_image(bitmap)
	return _badge

static func apply(mesh: MeshInstance3D, kit: int, number: int, variant := 0) -> void:
	var key := Vector3i(kit, number, variant % 6)
	if not _materials.has(key):
		var outfit := ShaderMaterial.new()
		outfit.shader = MATCH
		outfit.set_shader_parameter("team", key.x)
		outfit.set_shader_parameter("number", clampi(number, 0, 99))
		outfit.set_shader_parameter("cut", key.z)
		outfit.set_shader_parameter("knit", KNIT)
		outfit.set_shader_parameter("digits", DIGITS)
		# В открытой копии на футболке остаётся только текстиль.
		var badge := crest() if kit in [0, 2] else null
		if badge != null:
			outfit.set_shader_parameter("badge", badge)
			outfit.set_shader_parameter("embroidered", true)
		_materials[key] = outfit
	mesh.material_override = _materials[key]
