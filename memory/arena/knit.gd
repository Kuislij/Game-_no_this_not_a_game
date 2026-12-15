extends RefCounted
## Отдельное полотно с жаккардовым рисунком. Знаки набраны в петлях.
const ORANGE := Color("ea681f")
const DARK := Color("20232b")
const ECRU := Color("f6dfb4")
const CHART := {
	"Ш": [0,0,85,85,85,85,85,85,85,127,127],
	"А": [0,0,28,54,99,99,127,127,99,99,99],
	"Х": [0,0,99,99,54,28,28,28,54,99,99],
	"Т": [0,0,127,127,28,28,28,28,28,28,28],
	"Ё": [54,0,127,127,96,124,124,96,96,127,127],
	"Р": [0,0,126,127,99,99,127,126,96,96,96],
	"Д": [0,0,30,30,54,54,54,54,127,127,65],
	"О": [0,0,62,127,99,99,99,99,99,127,62],
	"Н": [0,0,99,99,99,127,127,99,99,99,99],
	"Е": [0,0,127,127,96,124,124,96,96,127,127],
	"Ц": [0,0,102,102,102,102,102,102,127,127,3],
	"К": [0,0,99,102,108,120,120,108,102,99,99]
}
const WIDTH := 512
const HEIGHT := 60
const CUT := 128
const H := 16
const GRIP := .434

func _pattern(number:int) -> ImageTexture:
	var image := Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	var ground := DARK if number%2==0 else ORANGE
	var accent := ORANGE if number%2==0 else DARK
	var yarn := ECRU if number%2==0 else DARK
	var text := "ДОНЕЦК" if number%2==0 else "ШАХТЁР"
	image.fill(ground)
	for i in 2:
		var y := 0 if i==0 else HEIGHT-8
		image.fill_rect(Rect2i(0,y,WIDTH,8),accent)
		image.fill_rect(Rect2i(0,y+3,WIDTH,2),ECRU)
		y = 10 if i==0 else HEIGHT-12
		image.fill_rect(Rect2i(0,y,WIDTH,2),accent)
		var b := 0 if i==0 else WIDTH-158
		for x in 158:
			var d := x if i==0 else 157-x
			var band:int = d%([48,52,43][number%3])
			var stripe:=31 if number<2 else 21
			if band<stripe:
				image.fill_rect(Rect2i(b+x,0,1,HEIGHT),accent)
			if band<4 or band>stripe-4 and band<stripe:
				image.fill_rect(Rect2i(b+x,0,1,HEIGHT),ECRU)
		for j in 9:
			var dy := 9-absi(j-4)*2
			image.fill_rect(Rect2i(161+181*i+j,30-dy,1,dy*2),accent)
	for i in text.length():
		var glyph: Array = CHART[text[i]]
		for j in glyph.size():
			for k in 7:
				if glyph[j] & (64>>k):
					image.fill_rect(Rect2i(178+i*27+k*3,11+j*3,3,3),yarn)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _point(x:float, v:float, style:float) -> Vector3:
	var d := absf(x)
	var outside := maxf(d-GRIP,0.)
	var side := signf(x)
	var clamp_folds := exp(-230.*(d-GRIP)*(d-GRIP))
	var tail := smoothstep(.0,.176,outside)
	var phi := 1.15*tail
	var w := .093*(1.-.76*clamp_folds)*v
	var b := minf(d,GRIP)+.104*(1.-exp(-outside*6.66))+.085*outside
	var curve := (1.-pow(minf(d,GRIP)/GRIP,2.0))*(-.067+.01*style)
	var height := curve-outside*.88+.004*sin(23.*x+style)
	var fold := .012*sin(v*7.7+6.*x)+.0032*cos(28.*v+3.*x)
	var wave := .012*sin(x*22.+v+style)+.006*sin(x*44.+2.*v)
	var twist := tail*(.023*sin(32.*outside+style)+.38*v*.093)
	var depth := fold*(.433+.245*clamp_folds+.62*tail)+wave*(1.-clamp_folds)+twist+outside*.132
	return Vector3(side*(b+w*sin(phi)),height+w*cos(phi),depth)

func make(number:int, cloth:ShaderMaterial) -> ArrayMesh:
	cloth.shader = preload("res://memory/arena/knit.gdshader")
	cloth.set_shader_parameter("pattern",_pattern(number))
	cloth.set_shader_parameter("variation",float(number))
	var xyz := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var norms := PackedVector3Array()
	var style := float(number%3)
	for i in CUT+1:
		var u := float(i)/CUT
		var x := (u-.5)*1.62
		for j in H+1:
			var v := 1.-2.*j/H
			var p := _point(x,v,style)
			xyz.append(p)
			uv.append(Vector2(u,float(j)/H))
			var a := _point(x+.001,v,style)-p
			var b := _point(x,v+.001,style)-p
			norms.append(a.cross(b).normalized())
			if i<CUT and j<H:
				var k := i*(H+1)+j
				index.append_array(PackedInt32Array([k,k+H+1,k+1, k+1,k+H+1,k+H+2]))
	# Скрученная бахрома. Ширина у основания соответствует отдельному узелку.
	for s in [-1,1]:
		for i in 32:
			var v := 1.-2.*(i+.5)/32.
			var jitter := sin((i+style)*97.17)
			var start := _point(.81*s,v,style)
			var offset := xyz.size()
			for j in 6:
				var t := j*.2
				var knot := .0037 if j==1 else .0021
				var p := start+Vector3((.006+v*.025)*s,-.074-.013*jitter,jitter*.021)*t
				p.z += .004*sin(25.*t+jitter*1.52)
				for k in [-1,1]:
					xyz.append(p+Vector3(k*knot,-.001*k,k*knot*sin(15.*t)))
					uv.append(Vector2(.5+s*.5,(i+.5)/32.))
					norms.append(Vector3.BACK)
				if j<5:
					var f := offset+j*2
					index.append_array(PackedInt32Array([f,f+1,f+2, f+2,f+1,f+3]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = xyz
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_NORMAL] = norms
	data[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,cloth)
	return mesh
