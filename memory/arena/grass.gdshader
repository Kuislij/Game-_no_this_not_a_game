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

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float soil(vec2 q){
	vec2 i=floor(q), f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 p = abs(field);
	vec2 penalty = vec2(p.x, 52.5 - p.y);
	float line = min(p.y, rectangle(p, vec2(34.0,52.5)));
	line = min(line, abs(length(p) - 9.15));
	line = min(line, length(p) - 0.082);
	line = min(line, rectangle(penalty - vec2(0.,8.25), vec2(20.16,8.25)));
	line = min(line, rectangle(penalty - vec2(0.,2.75), vec2(9.16,2.75)));
	line = min(line, length(penalty - vec2(0.,11.0)) - 0.082);
	if (penalty.y > 16.5) {
		line = min(line, abs(length(penalty - vec2(0.,11.0)) - 9.15));
	}
	if (p.x < 34.0 && p.y < 52.5) {
		line = min(line, abs(length(p-vec2(34.0,52.5))-1.0));
	}
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711, .005837))));
	float cut = smoothstep(.47,.50,fract((field.y-52.5+.056*soil(field*.58))/11.67));
	vec3 turf = mix(vec3(.184,.361,.215),vec3(.283,.476,.289),cut);
	float patch = soil(field*.42)*.29 + soil(field*3.3)*.33 + soil(field*13.8)*.24 + soil(field*37.4)*.14;
	float wear = 1.-smoothstep(.42,6.1,length(vec2(p.x*.83,penalty.y*1.52)));
	wear += .52*(1.-smoothstep(.7,1.86,length(penalty-vec2(0.,11.0))));
	wear += .22*(1.-smoothstep(.4,2.,length(p)));
	turf = mix(turf,vec3(.435,.396,.242),clamp(wear*(1.17-patch),.0,.79));
	turf *= .76+.49*patch;
	turf *= .949+grain*.103+.019*sin(field.x*3.64+sin(field.y*.31));
	turf *= 1.135 - .276 * smoothstep(24.,62.,length(p*vec2(1.1,.94)));
	float edge = max(p.x-34., p.y-52.5);
	turf = mix(turf, vec3(.101,.242,.175), smoothstep(.5,4.,edge));
	turf = mix(turf, vec3(0.76,0.84,0.79)*(.843+.286*patch), 1. - smoothstep(.052,.11+min(1.0,length(fwidth(field)))*.34,line));
	ALBEDO = OUTPUT_IS_SRGB ? turf : pow(turf, vec3(2.2));
}
