shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 key;
varying vec2 side_light;
varying float distance_fade;

void vertex() {
	key = INSTANCE_CUSTOM;
	vec3 sun = vec3(.775,.407,.484);
	side_light = vec2(dot(normalize(MODEL_MATRIX[0].xyz),sun),
		dot(normalize(MODEL_MATRIX[2].xyz),sun));
	float d = distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	distance_fade = 1.-smoothstep(8.,18.,d);
	if (d>18.) VERTEX=vec3(0.);
}

void fragment() {
	float mirror = key.g>.5 ? 1. : -1.;
	vec2 p = (UV-.5)*vec2(mirror,1.);
	float seed = key.a*TAU;
	float weather = 1.-smoothstep(.16,.76,key.b);
	vec2 wear = vec2(sin(29.*p.y+seed)+.5*sin(93.*p.y-2.*seed),
		sin(32.*p.x-seed)+.4*sin(73.*p.x+seed));
	p += wear*vec2(.004,.002)*(.7+weather);
	vec2 tile = vec2((p.x+.5+floor(key.r*4.))*.25,p.y+.5);
	vec3 imprint = texture(relief,tile).rgb;
	vec2 slope = (imprint.gb-.5)*vec2(2.*mirror,2.);
	float glint = -dot(slope,side_light);
	float cavity = imprint.r*(.50-.09*weather);
	float shade = cavity - glint*(.42-.13*weather);
	float grain = .92+.05*sin(33.*p.y+seed*3.)+.03*wear.x;
	float weight = clamp(abs(shade)*grain,0.,.77);
	// Compression leaves cool darker snow. The raised lip reflects sky
	// on the sunward edge. Keep the underlying snow visible in both.
	vec3 shadow = vec3(.102,.161,.223);
	vec3 bright = vec3(.992,.986,.964);
	vec3 dye = shade>=0. ? shadow : bright;
	ALBEDO = OUTPUT_IS_SRGB ? dye : pow(dye,vec3(2.2));
	ALPHA = weight * key.b * distance_fade;
}
