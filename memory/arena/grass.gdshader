shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

varying vec2 field;
void vertex() {
	field = VERTEX.xz;
}

float rectangle(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return abs(max(d.x, d.y));
}

void fragment() {
	vec2 p = abs(field);
	vec2 penalty = vec2(p.x, 52.5 - p.y);
	float line = min(p.y, rectangle(p, vec2(34.0,52.5)));
	line = min(line, abs(length(p) - 9.15));
	line = min(line, length(p) - 0.13);
	line = min(line, rectangle(penalty - vec2(0.,8.25), vec2(20.16,8.25)));
	line = min(line, rectangle(penalty - vec2(0.,2.75), vec2(9.16,2.75)));
	line = min(line, length(penalty - vec2(0.,11.0)) - 0.13);
	if (penalty.y > 16.5) {
		line = min(line, abs(length(penalty - vec2(0.,11.0)) - 9.15));
	}
	if (p.x < 34.0 && p.y < 52.5) {
		line = min(line, abs(length(p-vec2(34.0,52.5))-1.0));
	}
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711, .005837))));
	float cut = step(0.5, fract((field.y-52.5)/10.5));
	vec3 turf = mix(vec3(0.239,0.531,0.282), vec3(0.277,0.593,0.313),cut);
	turf *= 0.95+grain*0.095 + 0.023*sin(field.x*2.7+sin(field.y*.25));
	turf *= 1.15 - .39 * smoothstep(25.,57.,length(p*vec2(1.13,.91)));
	float edge = max(p.x-34., p.y-52.5);
	turf = mix(turf, vec3(.101,.242,.175), smoothstep(.5,4.,edge));
	turf = mix(turf, vec3(0.8,0.93,0.86), 1. - smoothstep(.052,.11+min(1.0,length(fwidth(field)))*.34,line));
	ALBEDO = OUTPUT_IS_SRGB ? turf : pow(turf, vec3(2.2));
}
