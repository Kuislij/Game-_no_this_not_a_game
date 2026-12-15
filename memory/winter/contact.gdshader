shader_type spatial;
// First transparent draw. Opposed samples cancel the slope of a flat road.
// Evaluate in metres, so a long lens does not put a dark border round the stands.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 planes;
uniform float gain = .48;
void vertex() {
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float metres(vec2 uv) {
	float d=textureLod(depths,uv,0.).x;
	return planes.x*planes.y/mix(planes.x,planes.y,d);
}
void fragment() {
	vec2 uv=SCREEN_UV;
	float z=metres(uv);
	float obscured=0.;
	if (z<88.) {
		float stride=2.*z/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
		float radius=clamp(.065+.011*z,.045,.58);
		float px=clamp(.64*radius/stride,3.,.022*VIEWPORT_SIZE.y);
		float a=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))*.155;
		vec2 n=vec2(cos(a),sin(a));
		for(int j=0;j<10;j++) {
			float width=px*(.18+.09*float(j));
			vec2 off=round(n*width);
			float r=length(off)*stride;
			off/=VIEWPORT_SIZE;
			vec2 h=z-vec2(metres(uv+off),metres(uv-off));
			vec2 s=h*inversesqrt(h*h+vec2(r*r));
			s*=1.-smoothstep(vec2(radius*.55),vec2(radius*2.),abs(h));
			obscured+=max(0.,s.x+s.y-.076);
			n=mat2(vec2(.309,.95106),vec2(-.95106,.309))*n;
		}
	}
	ALBEDO=vec3(.049,.051,.068);
	ALPHA=min(.32,.092*gain*obscured)*(1.-.7*smoothstep(3.,16.,z))*(1.-smoothstep(27.,88.,z));
}
