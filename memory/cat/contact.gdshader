shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float opacity : hint_range(0.0,1.0) = .58;

void fragment() {
	vec2 plane = 2.*UV-1.;
	float visible = max(0.,1.-dot(plane,plane));
	ALBEDO = vec3(.064,.102,.164);
	ALPHA = visible*visible*opacity;
}
