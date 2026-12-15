shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float t=UV.x;
	float u=UV.y;
	float strand=cos(TAU*(u*3.+t*39.));
	float other=cos(TAU*(u*3.-t*39.));
	float edge=smoothstep(.86,.99,other);
	float brass=1.-smoothstep(.021,.025,min(t,1.-t));
	vec3 braid=vec3(.198,.098,.047)*(.93+.22*strand+.12*other-.19*edge);
	vec3 trim=vec3(.62,.385,.14)*(.86+.14*cos(t*TAU*295.));
	ALBEDO=mix(braid,trim,brass);
	ROUGHNESS=mix(.59-.098*strand,.31,brass);
	METALLIC=brass*.62;
	SPECULAR=.26;
}
