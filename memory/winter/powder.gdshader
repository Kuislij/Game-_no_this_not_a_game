shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
	float s=length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s,INV_VIEW_MATRIX[1]*s,INV_VIEW_MATRIX[2]*s,MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	float r=length(VERTEX);
	float sharp=mix(.05,.42,smoothstep(.2,1.3,r));
	float fade=smoothstep(.24,1.38,r);
	float disc=1.-smoothstep(sharp,1.,d);
	ALBEDO=vec3(1.,.984,.94);
	ALPHA=.84*disc*fade;
}
