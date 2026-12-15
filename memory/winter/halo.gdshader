shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color = vec3(1.,.61,.26);
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float r = length(UV*2.-1.);
	ALBEDO = tint;
	ALPHA = .32*pow(max(1.-r,0.),3.)+.33*exp(-r*13.);
}
