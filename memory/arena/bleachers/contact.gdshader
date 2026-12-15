shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://memory/arena/bleachers/restless.gdshaderinc"
varying vec3 p;
varying float strength;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	strength = 1.-.773*heel(MODEL_MATRIX[3].xyz,VERTEX)*smoothstep(-.092,.07,VERTEX.z);
}
void fragment() {
	float edge = p.y>.45 ? smoothstep(.635,.659,p.z) : 1.;
	ALBEDO = vec3(.005,.007,.016);
	ALPHA = .71 * (1.-sqrt(COLOR.r))*edge*strength;
}
