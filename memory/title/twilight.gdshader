shader_type spatial;
// Only the launch portrait uses this lens. Keep foreground whiskers and eyes sharp.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D plate : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 planes;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float z = planes.x * planes.y / mix(planes.x, planes.y, textureLod(depth, uv, 0.).x);
	float far_field = smoothstep(1.19, 2.47, z);
	vec3 rgb = vec3(0.);
	if (far_field > .001) {
		vec2 radius = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.) * .016 * far_field;
		// Rotated disk taps keep the park soft even on GL backends without mipmaps.
		float angle = 6.283185 * fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
		vec2 p = vec2(cos(angle),sin(angle));
		for(int i=0; i<24; i++) {
			vec2 off = p * radius * sqrt((float(i)+.5)/24.);
			rgb += textureLod(plate, uv + off, 1.65).rgb;
			p = mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737)) * p;
		}
		rgb *= 1./24.;
		float y = dot(rgb, vec3(.24,.66,.10));
		float lantern = smoothstep(.03,.29,rgb.r-rgb.b)*smoothstep(.35,.68,y);
		vec3 blue = mix(vec3(.016,.052,.109), vec3(.265,.488,.677), y*y);
		blue += smoothstep(.66,1.,y)*vec3(.17,.14,.12);
		blue += vec3(.33,.145,.05)*smoothstep(.50,.94,y)*smoothstep(.17,.87,uv.y);
		rgb = mix(blue,vec3(1.,.73,.35),lantern);
	}
	ALBEDO = rgb;
	ALPHA = far_field;
}
