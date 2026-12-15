shader_type spatial;
render_mode unshaded, specular_disabled, shadows_disabled;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying vec3 world;

void vertex() {
	point = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	// Six separate panels, brighter at the centre of the diffuser. Leave
	// cold glass where the upper and lower rebates catch condensation.
	float a = atan(point.z,point.x)*6./TAU;
	float x = 2.*sin((fract(a+.5)-.5)*TAU/6.);
	float y = 2.*(point.y-2.101)/.382-1.;
	float edge = 1.-max(abs(x),abs(y));
	float center = exp(-1.43*x*x-1.94*(y+.17)*(y+.17));
	float falloff = smoothstep(.02,.31,edge);
	float view = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	vec2 uv = vec2(world.x-.72*world.z,-world.y);
	float stain = texture(frost,uv*1.98).b-.56;
	float noise = texture(frost,uv*3.47).r-.51;
	float ripple = sin(27.*x+1.6*stain)*(1.-smoothstep(.034,.12,fwidth(x)));
	vec3 glass = mix(vec3(.66,.391,.214),vec3(1.,.831,.531),falloff);
	glass = mix(glass,vec3(1.,.973,.852),center);
	ALBEDO = glass*(.876+.12*view+.097*stain+.18*noise+.028*ripple);
}
