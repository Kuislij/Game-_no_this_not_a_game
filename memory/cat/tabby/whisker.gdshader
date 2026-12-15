shader_type spatial;
render_mode cull_disabled, shadows_disabled;
void fragment() {
	float root=1.-smoothstep(.02,.24,UV.x);
	ALBEDO=mix(vec3(.758,.633,.485),vec3(.291,.163,.078),root);
	ROUGHNESS=.72;
	SPECULAR=.21;
}
