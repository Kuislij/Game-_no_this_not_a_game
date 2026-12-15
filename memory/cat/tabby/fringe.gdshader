shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pattern: source_color, filter_linear_mipmap,repeat_disable;
void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=texture(pattern,UV).rgb;
	SPECULAR=.12;
	ROUGHNESS=.84;
}
