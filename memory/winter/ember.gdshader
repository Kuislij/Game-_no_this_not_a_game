shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
void vertex() {
	float s=length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s,INV_VIEW_MATRIX[1]*s,INV_VIEW_MATRIX[2]*s,MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p=(UV-.5)*2.;
	float r=dot(p,p);
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a*(.92*exp(-103.*r)+.32*exp(-13.*r)+.05*exp(-3.*r));
}
