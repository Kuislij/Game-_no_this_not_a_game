shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pattern: source_color, filter_linear_mipmap,repeat_disable;
void fragment() {
	// Both sides use the follicle normal, independent of the strip winding.
	if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
	ALBEDO=texture(pattern,UV).rgb;
	SPECULAR=.11;
	RIM=.05;
	RIM_TINT=.86;
	ROUGHNESS=.84;
}
