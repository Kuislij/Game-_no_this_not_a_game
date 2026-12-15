shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
void vertex() {
	vec3 pos = (MODELVIEW_MATRIX * vec4(0.,0.,0.,1.)).xyz;
	float width = max(.13,-pos.z*.019) * INSTANCE_CUSTOM.x;
	POSITION = PROJECTION_MATRIX*vec4(pos+vec3(VERTEX.xy*width,0.),1.);
}
void fragment(){
	float r=length(UV*2.-1.);
	float bulb=1.-smoothstep(.14,.28,r);
	float halo=pow(max(0.,1.-r),3.);
	ALBEDO=COLOR.rgb*(vec3(.99,.48,.12)*halo+.63*vec3(1.,.8,.46)*bulb);
	ALPHA=COLOR.a;
}
