shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint:source_color = vec4(1.,0.74,0.39,0.22);
uniform bool shaft = false;
void vertex() {
	if (shaft) {
		VERTEX.x *= 0.15+0.85*UV.y;
	}
}
void fragment() {
	vec2 v = abs(UV-0.5)*2.;
	float a = shaft ? pow(max(1.-v.x,0.),1.8)*smoothstep(0.,0.28,UV.y)*(1.-smoothstep(0.59,1.,UV.y)) :
			pow(max(1.0-length(v),0.),3.6);
	ALBEDO=tint.rgb;
	ALPHA=a*tint.a;
}
