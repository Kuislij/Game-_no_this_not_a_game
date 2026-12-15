shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

varying vec3 p;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float edge = p.y>.45 ? smoothstep(.635,.659,p.z) : 1.;
	ALBEDO = vec3(.005,.007,.016);
	ALPHA = .71 * (1.-sqrt(COLOR.r))*edge;
}
