shader_type spatial;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
float hash(vec2 a) {
	vec3 b = fract(a.xyx * vec3(0.1031,0.1030,0.0973));
	b += dot(b,b.yzx + 33.33);
	return fract((b.x+b.y)*b.z);
}
float noise(vec2 q) {
	vec2 i=floor(q), f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 q = p.xz + p.y * vec2(.1,1.);
	float wear = noise(q*17.);
	float grain = noise(q*139.);
	float crack = smoothstep(.003,.008,abs(fract(q.x/1.2+.008*wear)-.5));
	vec3 stone = vec3(.32,.33,.365) * (.54 + .47*grain+.26*wear) * mix(.39,1.,crack);
	stone *= 1. - .58*smoothstep(.35,.8, p.z);
	stone *= 1. - .33*(1.-smoothstep(-.82,-.37,p.z));
	if (p.z < -.48 && p.z > -.535 && p.y > -.05) {
		stone = mix(stone,vec3(.91,.67,.29), smoothstep(.09,.27,grain*wear));
	}
	ALBEDO = OUTPUT_IS_SRGB ? stone : pow(stone,vec3(2.2));
	ROUGHNESS = .87;
	SPECULAR = .23;
}
