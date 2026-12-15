shader_type spatial;
render_mode cull_disabled;

uniform float show_time = 0.0;
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap;
uniform float edge = 1.0;
uniform bool gauze = false;

varying float ridge;

void vertex() {
	float y = UV.y;
	float u = UV.x * 47.124;
	float wind = sin(show_time*1.65 + 1.4*edge - 2.5*y + UV.x*2.6);
	u += (0.18 + 0.28 * wind)*y;
	float wave = sin(u) + 0.31*cos(1.86*u);
	float width = mix(0.35, 1.0, smoothstep(0.12,1.0,y));
	float z = wave*width * (gauze ? 0.051 : 0.14);
	if (gauze) {
		VERTEX.x += 0.05*y*y*(wind + edge);
		VERTEX.z += z + (0.34+0.20*wind)*y*y;
	} else {
		VERTEX.z += z;
		VERTEX.x += edge*1.34*sin(PI*y) + y*y*0.095*wind;
	}
	VERTEX.y += wave*0.058*y*y;
	ridge = wave*0.42+0.52;
	NORMAL = normalize(vec3(-0.74*cos(u)*width,0.07,0.62));
}

void fragment() {
	vec3 weave = texture(fibres,UV * vec2(3.0,8.0)).rgb;
	float hem = 1.-smoothstep(0.002,0.005,abs(UV.y-0.961));
	vec3 velvet = weave*vec3(1.16,0.95,0.85);
	vec3 dye = gauze ? vec3(0.82,0.61,0.39) : velvet;
	dye = mix(dye, vec3(0.9,0.58,0.23), hem);
	ALBEDO = dye * (0.24+ridge*0.78);
	ROUGHNESS = 0.79;
	RIM = 0.34;
	RIM_TINT = 0.68;
	EMISSION = dye*(gauze ? 0.45 : 0.12)*ridge;
}
