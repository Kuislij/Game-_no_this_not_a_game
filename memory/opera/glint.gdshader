shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 1.0;
void vertex() {
	VERTEX.x += 0.21*VERTEX.z;
}
void fragment() {
	vec2 f = abs(UV-0.5);
	float panes = smoothstep(0.012,0.038,f.x) * smoothstep(0.01,0.041,f.y);
	float edge = (1.-smoothstep(0.34,0.5,f.x))*(1.-smoothstep(0.29,0.5,f.y));
	ALBEDO = vec3(1.,0.74,0.32);
	ALPHA = 0.38*strength*edge*panes;
}
